import SwiftUI

/// Сезонные эффекты поверх экрана: снег, листья, лепестки или звёзды.
struct SeasonalOverlay: View {
    let kind: String

    static func resolve(_ setting: String, date: Date = Date()) -> String? {
        switch setting {
        case "off": return nil
        case "auto":
            switch Calendar.current.component(.month, from: date) {
            case 12, 1, 2: return "snow"
            case 3, 4, 5: return "petals"
            case 6, 7, 8: return "stars"
            default: return "leaves"
            }
        default: return setting
        }
    }

    private func rnd(_ i: Int, _ k: Double) -> Double {
        let v = sin(Double(i) * 12.9898 + k * 78.233) * 43758.5453
        return v - floor(v)
    }

    var body: some View {
        TimelineView(.animation) { tl in
            Canvas { ctx, size in
                let t = tl.date.timeIntervalSinceReferenceDate
                for i in 0..<36 {
                    let speed = 18 + rnd(i, 1) * 40
                    let r = 1.5 + rnd(i, 2) * 3.5
                    let baseX = rnd(i, 3) * size.width
                    var x = baseX + sin(t * (0.4 + rnd(i, 4)) + Double(i)) * 18
                    var y = (t * speed + rnd(i, 5) * size.height).truncatingRemainder(dividingBy: size.height + 20) - 10
                    switch kind {
                    case "stars":
                        x = baseX
                        y = rnd(i, 6) * size.height
                        let a = 0.3 + 0.7 * abs(sin(t * (0.5 + rnd(i, 7)) + Double(i)))
                        ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r, height: r)), with: .color(.white.opacity(a)))
                    case "leaves":
                        let c = [Color(argb: 0xFFD97757), Color(argb: 0xFFC6613F), Color(argb: 0xFFE0A030)][i % 3]
                        ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r * 3, height: r * 1.6)), with: .color(c.opacity(0.8)))
                    case "petals":
                        ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r * 2.4, height: r * 1.4)),
                                 with: .color(Color(argb: 0xFFF4A8C4).opacity(0.85)))
                    default:
                        ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r * 1.4, height: r * 1.4)), with: .color(.white.opacity(0.85)))
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .ignoresSafeArea()
    }
}
