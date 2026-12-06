import SwiftUI

enum ClawdMode { case idle, run, jump, typing, dead }

/// Clawd, нарисованный прямоугольниками по контуру из иконки приложения.
enum Clawd {
    /// Размер рисунка в его собственных единицах (x 12…389, y 91…343).
    static let size = CGSize(width: 377, height: 252)
    private static let origin = CGPoint(x: 12, y: 91)

    private static let body: [CGRect] = [
        CGRect(x: 72, y: 91, width: 259, height: 29),
        CGRect(x: 72, y: 120, width: 35, height: 32),
        CGRect(x: 137, y: 120, width: 125, height: 32),
        CGRect(x: 294, y: 120, width: 37, height: 32),
        CGRect(x: 12, y: 152, width: 377, height: 60),
        CGRect(x: 72, y: 212, width: 259, height: 64),
    ]
    private static let legs: [CGRect] = [
        CGRect(x: 72, y: 276, width: 35, height: 67),
        CGRect(x: 137, y: 276, width: 33, height: 67),
        CGRect(x: 231, y: 276, width: 31, height: 67),
        CGRect(x: 294, y: 276, width: 37, height: 67),
    ]
    private static let eyes: [CGRect] = [
        CGRect(x: 107, y: 120, width: 30, height: 32),
        CGRect(x: 262, y: 120, width: 32, height: 32),
    ]

    /// Рисует Clawd с верхним левым углом в `at`; `scale` — точек на единицу рисунка.
    static func draw(_ ctx: GraphicsContext, at: CGPoint, scale s: CGFloat, mode: ClawdMode,
                     time t: Double, color: Color = Color(argb: 0xFFD97757)) {
        var bob: CGFloat = 0
        switch mode {
        case .idle: bob = CGFloat(sin(t * 2.2)) * 3
        case .typing: bob = CGFloat(sin(t * 18)) * 2
        default: bob = 0
        }
        func rect(_ r: CGRect, dy: CGFloat = 0, shrink: CGFloat = 0) -> Path {
            Path(CGRect(x: at.x + (r.minX - origin.x) * s,
                        y: at.y + (r.minY - origin.y + dy + shrink + bob) * s,
                        width: r.width * s, height: (r.height - shrink) * s))
        }
        let dark = Color(argb: 0xFF101010)
        for r in body { ctx.fill(rect(r), with: .color(color)) }
        for (i, r) in legs.enumerated() {
            var lift: CGFloat = 0
            if mode == .run { lift = (sin(t * 16) > 0) == (i % 2 == 0) ? 22 : 0 }
            if mode == .jump { lift = 14 }
            ctx.fill(rect(r, shrink: lift), with: .color(color))
        }
        let blink = mode == .idle && t.truncatingRemainder(dividingBy: 4) < 0.12
        for r in eyes {
            if mode == .dead {
                // глаза-крестики
                var p = Path()
                let x0 = at.x + (r.minX - origin.x) * s, y0 = at.y + (r.minY - origin.y + bob) * s
                p.move(to: CGPoint(x: x0, y: y0)); p.addLine(to: CGPoint(x: x0 + r.width * s, y: y0 + r.height * s))
                p.move(to: CGPoint(x: x0 + r.width * s, y: y0)); p.addLine(to: CGPoint(x: x0, y: y0 + r.height * s))
                ctx.stroke(p, with: .color(dark), lineWidth: max(1, 5 * s))
            } else if blink {
                ctx.fill(rect(CGRect(x: r.minX, y: r.minY + 22, width: r.width, height: 10)), with: .color(dark))
            } else {
                ctx.fill(rect(r), with: .color(dark))
            }
        }
        if mode == .typing {
            // ноутбук и лапы, которые стучат по клавишам
            ctx.fill(rect(CGRect(x: 52, y: 292, width: 299, height: 51)), with: .color(Color(argb: 0xFF3A3A38)))
            ctx.fill(rect(CGRect(x: 52, y: 292, width: 299, height: 8)), with: .color(Color(argb: 0xFF5A5A57)))
            let up = sin(t * 30) > 0
            ctx.fill(rect(CGRect(x: 110, y: up ? 268 : 280, width: 40, height: 24)), with: .color(color))
            ctx.fill(rect(CGRect(x: 250, y: up ? 280 : 268, width: 40, height: 24)), with: .color(color))
        }
    }
}

struct ClawdView: View {
    var height: CGFloat = 56
    var mode: ClawdMode = .idle

    var body: some View {
        let s = height / Clawd.size.height
        TimelineView(.animation) { tl in
            Canvas { ctx, _ in
                Clawd.draw(ctx, at: .zero, scale: s, mode: mode, time: tl.date.timeIntervalSinceReferenceDate)
            }
        }
        .frame(width: Clawd.size.width * s, height: height)
    }
}

/// Питомец над полем ввода: перетаскивается, прыгает по тапу, печатает, пока Claude отвечает.
struct PetView: View {
    var typing: Bool
    @State private var offset = CGSize.zero
    @State private var drag = CGSize.zero
    @State private var jumpStart: Date?

    private func pose(_ date: Date) -> (lift: CGFloat, mode: ClawdMode) {
        if let j = jumpStart {
            let k = date.timeIntervalSince(j) / 0.6
            if k < 1 { return (CGFloat(sin(k * .pi)) * 36, .jump) }
        }
        return (0, typing ? .typing : .idle)
    }

    var body: some View {
        TimelineView(.animation) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            let ps = pose(tl.date)
            Canvas { ctx, _ in
                Clawd.draw(ctx, at: CGPoint(x: 0, y: 40 - ps.lift), scale: 0.2, mode: ps.mode, time: t)
            }
            .frame(width: Clawd.size.width * 0.2, height: 40 + Clawd.size.height * 0.2)
        }
        .offset(x: offset.width + drag.width, y: offset.height + drag.height)
        .gesture(DragGesture()
            .onChanged { drag = $0.translation }
            .onEnded { offset.width += $0.translation.width; offset.height += $0.translation.height; drag = .zero })
        .onTapGesture { jumpStart = Date() }
    }
}
