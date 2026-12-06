import SwiftUI

/// Мини-игра: Clawd бежит, тап — прыжок через баги. Скорость растёт, рекорд запоминается.
/// Числа взяты из Android-версии (dp ≈ pt).
final class GameModel {
    struct Obstacle { var x: CGFloat; var count: Int }

    static let bug = ["..1...1..", "...1.1...", ".1111111.", "112111211", "111111111", ".1.1.1.1."]
    static let bugPx: CGFloat = 5
    static let scale: CGFloat = 0.16          // Clawd: точек на единицу рисунка
    static var clawdW: CGFloat { Clawd.size.width * scale }
    static var clawdH: CGFloat { Clawd.size.height * scale }

    var y: CGFloat = 0, vy: CGFloat = 0
    var speed: CGFloat = 220, distance: CGFloat = 0, nextGap: CGFloat = 320
    var obstacles: [Obstacle] = []
    var score = 0, best = 0
    var running = false, over = false
    var last: Date?
    var onBest: ((Int) -> Void)?

    func reset() {
        obstacles = []; y = 0; vy = 0; speed = 220; distance = 0; score = 0; nextGap = 320; over = false
    }

    func tap() {
        if over { reset(); running = true } else if !running { running = true }
        if y == 0 && !over { vy = 680 }
        last = Date()
    }

    func step(now: Date, width: CGFloat) {
        guard running else { return }
        let dt = CGFloat(min(0.05, now.timeIntervalSince(last ?? now)))
        last = now
        y += vy * dt
        vy -= 1900 * dt
        if y <= 0 { y = 0; vy = 0 }
        speed += 6 * dt
        let dx = speed * dt
        distance += dx
        score = Int(distance / 40)
        for i in obstacles.indices { obstacles[i].x -= dx }
        obstacles.removeAll { $0.x < -120 }
        nextGap -= dx
        if nextGap <= 0 {
            obstacles.append(Obstacle(x: width + 20, count: 1 + (score > 30 && Int.random(in: 0..<3) == 0 ? 1 : 0)))
            nextGap = speed * CGFloat.random(in: 0.9...1.8) + 60
        }
        if hit(width: width) {
            over = true; running = false
            if score > best { best = score; onBest?(best) }
        }
    }

    func clawdLeft(_ width: CGFloat) -> CGFloat { width * 0.15 }

    private func hit(width: CGFloat) -> Bool {
        let left = clawdLeft(width), right = left + Self.clawdW
        let inset: CGFloat = 4
        let bugW = CGFloat(Self.bug[0].count) * Self.bugPx
        let bugTop = CGFloat(Self.bug.count) * Self.bugPx - Self.bugPx   // высота жука над землёй
        for o in obstacles {
            let ol = o.x + Self.bugPx, or = o.x + bugW * CGFloat(o.count) - Self.bugPx
            if ol < right - inset && or > left + inset && y < bugTop { return true }
        }
        return false
    }
}

struct GameView: View {
    @EnvironmentObject var store: Store
    @Environment(\.palette) private var p
    @State private var model = GameModel()

    var body: some View {
        NavigationStack {
            TimelineView(.animation) { tl in
                GeometryReader { geo in
                    let _ = model.step(now: tl.date, width: geo.size.width)
                    Canvas { ctx, size in draw(ctx, size, tl.date) }
                        .contentShape(Rectangle())
                        .onTapGesture { model.tap() }
                }
            }
            .background(p.bg.ignoresSafeArea())
            .navigationTitle(tr("Игра с Clawd", "Clawd game"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(p.card, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .onAppear {
                model.best = store.s.gameBest
                model.onBest = { store.s.gameBest = $0 }
            }
        }
    }

    private func draw(_ ctx: GraphicsContext, _ size: CGSize, _ date: Date) {
        let ground = size.height * 0.5
        let line = Path { $0.move(to: CGPoint(x: 0, y: ground)); $0.addLine(to: CGPoint(x: size.width, y: ground)) }
        ctx.stroke(line, with: .color(p.secondary), lineWidth: 2)
        // земля бежит: штрихи
        let dash: CGFloat = 24
        var x = -(model.distance.truncatingRemainder(dividingBy: dash * 2))
        while x < size.width {
            let d = Path { $0.move(to: CGPoint(x: x, y: ground + 10)); $0.addLine(to: CGPoint(x: x + dash * 0.4, y: ground + 10)) }
            ctx.stroke(d, with: .color(p.secondary), lineWidth: 2)
            x += dash * 2
        }
        let bugW = CGFloat(GameModel.bug[0].count) * GameModel.bugPx
        for o in model.obstacles {
            for k in 0..<o.count { drawBug(ctx, x: o.x + CGFloat(k) * bugW, ground: ground) }
        }
        let mode: ClawdMode = model.over ? .dead : model.y > 0 ? .jump : model.running ? .run : .idle
        Clawd.draw(ctx, at: CGPoint(x: model.clawdLeft(size.width), y: ground - model.y - GameModel.clawdH),
                   scale: GameModel.scale, mode: mode, time: date.timeIntervalSinceReferenceDate)

        let score = Text("\(tr("Рекорд", "Best")) \(model.best)   \(model.score)").font(.system(size: 18, weight: .medium)).foregroundColor(p.text)
        ctx.draw(score, at: CGPoint(x: size.width - 16, y: 24), anchor: .trailing)
        if !model.running {
            let msg = model.over ? tr("Баг! Коснись, чтобы ещё раз", "Bug! Tap to retry") : tr("Коснись, чтобы прыгнуть", "Tap to jump")
            ctx.draw(Text(msg).font(.system(size: 20, weight: .medium)).foregroundColor(p.text),
                     at: CGPoint(x: size.width / 2, y: size.height * 0.2))
        }
    }

    private func drawBug(_ ctx: GraphicsContext, x: CGFloat, ground: CGFloat) {
        let px = GameModel.bugPx
        let top = ground - CGFloat(GameModel.bug.count) * px
        for (r, row) in GameModel.bug.enumerated() {
            for (c, ch) in row.enumerated() where ch != "." {
                let rect = CGRect(x: x + CGFloat(c) * px, y: top + CGFloat(r) * px, width: px, height: px)
                ctx.fill(Path(rect), with: .color(ch == "2" ? Color(argb: 0xFF101010) : Color(argb: 0xFFD97757)))
            }
        }
    }
}
