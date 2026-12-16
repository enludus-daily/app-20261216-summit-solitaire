import SwiftUI

/// 盤の大きさ（札の幅から全部が決まる）
struct BoardMetrics {
    let size: CGSize
    let spacing: CGFloat
    let cardW: CGFloat
    let cardH: CGFloat
    let rowStep: CGFloat
    let bottomPad: CGFloat

    init(size: CGSize, maxCard: CGFloat) {
        self.size = size
        // 幅いっぱいに 7 枚。縦に入らないときだけ縮める（崖の高さが盤の 6 割まで）
        let byWidth = (size.width - 8) / 7
        let byHeight = (size.height * 0.56) / (1.36 + 4 * 0.5) + 3
        spacing = max(30, min(maxCard, byWidth, byHeight))
        cardW = spacing - 3
        cardH = cardW * 1.36
        rowStep = cardH * 0.5
        bottomPad = 10
    }

    var cliffHeight: CGFloat { cardH + 4 * rowStep }
    var cliffTop: CGFloat { size.height - bottomPad - cliffHeight }

    func center(_ k: Int) -> CGPoint {
        let c = Layout.cells[k]
        let x = size.width / 2 + CGFloat(Layout.x(k) - Layout.center) * spacing
        let y = size.height - bottomPad - cardH / 2 - CGFloat(c.row) * rowStep
        return CGPoint(x: x, y: y)
    }

    /// 頂上
    var peak: CGPoint { CGPoint(x: size.width / 2, y: max(30, size.height * 0.05)) }

    /// 登山道：崖のすぐ上の左のふもとから、右・左と 3 回折り返して頂上へ
    var trail: [CGPoint] {
        let w = size.width
        let bottom = cliffTop - 8
        let top = peak.y + 12
        let ys: [CGFloat] = [0, 0.3, 0.58, 0.82, 1].map { bottom - (bottom - top) * $0 }
        let xs: [CGFloat] = [w * 0.16, w * 0.78, w * 0.3, w * 0.62, w / 2]
        return zip(xs, ys).map { CGPoint(x: $0, y: $1) }
    }

    /// 道の上の位置（0〜1）
    func point(onTrail f: Double) -> CGPoint {
        let pts = trail
        var lengths: [CGFloat] = []
        var total: CGFloat = 0
        for i in 1..<pts.count {
            let d = hypot(pts[i].x - pts[i - 1].x, pts[i].y - pts[i - 1].y)
            lengths.append(d)
            total += d
        }
        var target = total * CGFloat(max(0, min(1, f)))
        for i in 1..<pts.count {
            let d = lengths[i - 1]
            if target <= d || i == pts.count - 1 {
                let u = d > 0 ? min(1, target / d) : 0
                return CGPoint(x: pts[i - 1].x + (pts[i].x - pts[i - 1].x) * u, y: pts[i - 1].y + (pts[i].y - pts[i - 1].y) * u)
            }
            target -= d
        }
        return pts.last ?? .zero
    }
}

/// 朝焼けの雪山の断面（止まっている間は描き直さない：大きさが変わったときだけ）
struct MountainBackdrop: View, Equatable {
    let size: CGSize
    let trail: [CGPoint]
    let hutPoint: CGPoint

    nonisolated static func == (a: Self, b: Self) -> Bool { a.size == b.size && a.hutPoint == b.hutPoint }

    var body: some View {
        Canvas { ctx, size in
            let w = size.width, h = size.height
            // 朝日
            let sun = CGRect(x: w * 0.08 - 70, y: h * 0.42 - 70, width: 140, height: 140)
            ctx.fill(Path(ellipseIn: sun.insetBy(dx: -40, dy: -40)), with: .color(Theme.sun.opacity(0.25)))
            ctx.fill(Path(ellipseIn: sun), with: .color(Theme.sun.opacity(0.55)))
            // 遠くの尾根（桃色がかった紫）
            var far = Path()
            far.move(to: CGPoint(x: 0, y: h * 0.5))
            far.addLine(to: CGPoint(x: w * 0.12, y: h * 0.36))
            far.addLine(to: CGPoint(x: w * 0.22, y: h * 0.44))
            far.addLine(to: CGPoint(x: w * 0.82, y: h * 0.32))
            far.addLine(to: CGPoint(x: w * 0.92, y: h * 0.4))
            far.addLine(to: CGPoint(x: w, y: h * 0.34))
            far.addLine(to: CGPoint(x: w, y: h))
            far.addLine(to: CGPoint(x: 0, y: h))
            far.closeSubpath()
            ctx.fill(far, with: .color(Theme.farRidge))
            // 本の山
            let peak = CGPoint(x: w / 2, y: max(30, h * 0.05))
            var m = Path()
            m.move(to: CGPoint(x: -10, y: h))
            m.addLine(to: CGPoint(x: w * 0.04, y: h * 0.62))
            m.addLine(to: CGPoint(x: w * 0.16, y: h * 0.5))
            m.addLine(to: CGPoint(x: w * 0.24, y: h * 0.42))
            m.addLine(to: CGPoint(x: w * 0.33, y: h * 0.26))
            m.addLine(to: CGPoint(x: w * 0.41, y: h * 0.2))
            m.addLine(to: peak)
            m.addLine(to: CGPoint(x: w * 0.58, y: h * 0.16))
            m.addLine(to: CGPoint(x: w * 0.66, y: h * 0.24))
            m.addLine(to: CGPoint(x: w * 0.78, y: h * 0.38))
            m.addLine(to: CGPoint(x: w * 0.86, y: h * 0.45))
            m.addLine(to: CGPoint(x: w * 0.97, y: h * 0.6))
            m.addLine(to: CGPoint(x: w + 10, y: h))
            m.closeSubpath()
            ctx.fill(m, with: .linearGradient(Gradient(colors: [Theme.snow, Color(hex: 0xF1EEF8)]),
                                              startPoint: CGPoint(x: 0, y: 0), endPoint: CGPoint(x: 0, y: h)))
            // 右の影の面
            var shade = Path()
            shade.move(to: peak)
            shade.addLine(to: CGPoint(x: w * 0.58, y: h * 0.16))
            shade.addLine(to: CGPoint(x: w * 0.66, y: h * 0.24))
            shade.addLine(to: CGPoint(x: w * 0.78, y: h * 0.38))
            shade.addLine(to: CGPoint(x: w * 0.86, y: h * 0.45))
            shade.addLine(to: CGPoint(x: w * 0.97, y: h * 0.6))
            shade.addLine(to: CGPoint(x: w + 10, y: h))
            shade.addLine(to: CGPoint(x: w * 0.62, y: h))
            shade.addLine(to: CGPoint(x: w * 0.56, y: h * 0.55))
            shade.addLine(to: CGPoint(x: w * 0.53, y: h * 0.3))
            shade.closeSubpath()
            ctx.fill(shade, with: .color(Theme.snowShade.opacity(0.55)))
            // 登山道（点線）
            var trailPath = Path()
            trailPath.addLines(trail)
            ctx.stroke(trailPath, with: .color(Theme.woodBack.opacity(0.4)),
                       style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round, dash: [2, 6]))
            // 標高の目盛り（左）
            for i in 0...10 {
                let y = trail[0].y - (trail[0].y - (trail.last?.y ?? 0)) * CGFloat(i) / 10
                var tick = Path()
                tick.move(to: CGPoint(x: 6, y: y))
                tick.addLine(to: CGPoint(x: i.isMultiple(of: 5) ? 20 : 13, y: y))
                ctx.stroke(tick, with: .color(Theme.ink.opacity(0.4)), lineWidth: 1.4)
            }
            // 山小屋
            drawHut(ctx, at: hutPoint)
        }
        .frame(width: size.width, height: size.height)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func drawHut(_ ctx: GraphicsContext, at p: CGPoint) {
        let w: CGFloat = 26, h: CGFloat = 16
        let base = CGRect(x: p.x - w / 2, y: p.y - h, width: w, height: h)
        ctx.fill(Path(roundedRect: base, cornerRadius: 2), with: .color(Theme.woodDark))
        var roof = Path()
        roof.move(to: CGPoint(x: base.minX - 5, y: base.minY + 2))
        roof.addLine(to: CGPoint(x: p.x, y: base.minY - 11))
        roof.addLine(to: CGPoint(x: base.maxX + 5, y: base.minY + 2))
        roof.closeSubpath()
        ctx.fill(roof, with: .color(Theme.snow))
        ctx.stroke(roof, with: .color(Theme.woodBack), lineWidth: 1.4)
        ctx.fill(Path(CGRect(x: p.x - 4, y: base.minY + 4, width: 8, height: 7)), with: .color(Theme.sun))
    }
}

/// 頂上の旗
struct SummitFlag: View {
    var raised: Bool

    var body: some View {
        Canvas { ctx, size in
            var pole = Path()
            pole.move(to: CGPoint(x: 3, y: size.height))
            pole.addLine(to: CGPoint(x: 3, y: 2))
            ctx.stroke(pole, with: .color(Theme.ink), lineWidth: 2)
            var flag = Path()
            let top: CGFloat = raised ? 2 : size.height * 0.55
            flag.move(to: CGPoint(x: 4, y: top))
            flag.addLine(to: CGPoint(x: size.width, y: top + 6))
            flag.addLine(to: CGPoint(x: 4, y: top + 12))
            flag.closeSubpath()
            ctx.fill(flag, with: .color(raised ? Theme.dawn : Theme.dawn.opacity(0.55)))
        }
        .frame(width: 22, height: 30)
    }
}

/// 橙の上着の登山者（小さく）
struct Climber: View {
    var color: Color
    var resting = false

    var body: some View {
        Canvas { ctx, size in
            let w = size.width, h = size.height
            // ザック
            ctx.fill(Path(roundedRect: CGRect(x: w * 0.12, y: h * 0.34, width: w * 0.3, height: h * 0.34), cornerRadius: 3),
                     with: .color(Theme.woodBack))
            // 上着
            ctx.fill(Path(roundedRect: CGRect(x: w * 0.28, y: h * 0.3, width: w * 0.44, height: h * (resting ? 0.36 : 0.42)), cornerRadius: 5),
                     with: .color(color))
            // 足
            var legs = Path()
            legs.move(to: CGPoint(x: w * 0.42, y: h * 0.7))
            legs.addLine(to: CGPoint(x: w * (resting ? 0.62 : 0.36), y: h * (resting ? 0.86 : 0.98)))
            legs.move(to: CGPoint(x: w * 0.58, y: h * 0.7))
            legs.addLine(to: CGPoint(x: w * (resting ? 0.82 : 0.66), y: h * (resting ? 0.86 : 0.98)))
            ctx.stroke(legs, with: .color(Theme.rock), style: StrokeStyle(lineWidth: 3, lineCap: .round))
            // 頭と帽子
            ctx.fill(Path(ellipseIn: CGRect(x: w * 0.36, y: h * 0.08, width: w * 0.3, height: w * 0.3)), with: .color(Color(hex: 0xF6D2B8)))
            ctx.fill(Path(roundedRect: CGRect(x: w * 0.33, y: h * 0.03, width: w * 0.36, height: h * 0.12), cornerRadius: 3),
                     with: .color(Theme.dawnDeep))
            // ストック
            if !resting {
                var pole = Path()
                pole.move(to: CGPoint(x: w * 0.78, y: h * 0.38))
                pole.addLine(to: CGPoint(x: w * 0.92, y: h * 0.98))
                ctx.stroke(pole, with: .color(Theme.ink), lineWidth: 1.6)
            }
        }
        .frame(width: 24, height: 30)
        .accessibilityHidden(true)
    }
}

/// 山小屋の木札（1 枚）
struct WoodCard: View {
    let value: Int
    let faceUp: Bool
    let width: CGFloat
    var playable = false
    var frozen = false

    var body: some View {
        let h = width * 1.36
        let r = width * 0.16
        ZStack(alignment: .top) {
            RoundedRectangle(cornerRadius: r, style: .continuous)
                .fill(faceUp ? AnyShapeStyle(LinearGradient(colors: [Theme.woodLight, Theme.wood], startPoint: .top, endPoint: .bottom))
                             : AnyShapeStyle(LinearGradient(colors: [Color(hex: 0xC39468), Color(hex: 0xA3734A)], startPoint: .top, endPoint: .bottom)))
            WoodGrain(lines: 5)
                .stroke((faceUp ? Theme.grain : Color(hex: 0x8A5C36)).opacity(0.55), lineWidth: 1)
                .clipShape(RoundedRectangle(cornerRadius: r, style: .continuous))
            // 札をさげる穴
            Circle()
                .fill(faceUp ? Theme.woodDark.opacity(0.7) : Color(hex: 0x6E4628))
                .frame(width: width * 0.12, height: width * 0.12)
                .padding(.top, width * 0.07)
            if faceUp {
                Text(verbatim: Theme.rankText(value))
                    .font(Theme.numeral(width * (value == 10 ? 0.42 : 0.5)))
                    .foregroundStyle(Theme.sumi)
                    .padding(.top, width * 0.18)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                // 下の小さな山の印（数で段の色が変わる：小さい数は青、大きい数は朱）
                MountainMark()
                    .fill(value <= 4 ? Theme.snowDeep : (value >= 10 ? Theme.cinnabar : Theme.woodDark))
                    .frame(width: width * 0.42, height: width * 0.2)
                    .padding(.top, h * 0.72)
            } else {
                // 段に積もった雪
                SnowCap()
                    .fill(Theme.snow)
                    .frame(width: width, height: width * 0.22)
                    .clipShape(UnevenRoundedRectangle(topLeadingRadius: r, topTrailingRadius: r, style: .continuous))
                MountainMark()
                    .stroke(Theme.woodLight.opacity(0.7), lineWidth: 1.5)
                    .frame(width: width * 0.5, height: width * 0.3)
                    .padding(.top, h * 0.36)
            }
            if frozen {
                RoundedRectangle(cornerRadius: r, style: .continuous)
                    .fill(Theme.frost.opacity(0.78))
                Image(systemName: "snowflake")
                    .font(.system(size: width * 0.34, weight: .bold))
                    .foregroundStyle(Color(hex: 0x3D7FA8))
                    .padding(.top, width * 0.25)
            }
        }
        .frame(width: width, height: h)
        .overlay(
            RoundedRectangle(cornerRadius: r, style: .continuous)
                .stroke(playable ? Theme.dawn : Theme.woodBack.opacity(0.8), lineWidth: playable ? 3 : 1.2)
        )
        .shadow(color: Theme.woodBack.opacity(0.35), radius: 0, x: 0, y: 2)
    }
}

/// 札の上に積もった雪（下のふちが波）
struct SnowCap: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY * 0.7))
        let n = 4
        for i in (0..<n).reversed() {
            let x0 = rect.minX + rect.width * CGFloat(i) / CGFloat(n)
            let x1 = rect.minX + rect.width * CGFloat(i + 1) / CGFloat(n)
            p.addQuadCurve(to: CGPoint(x: x0, y: rect.maxY * 0.7),
                           control: CGPoint(x: (x0 + x1) / 2, y: rect.maxY * (i.isMultiple(of: 2) ? 1.25 : 1.05)))
        }
        p.closeSubpath()
        return p
    }
}

/// 札の下の小さな山の印
struct MountainMark: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX + rect.width * 0.35, y: rect.minY + rect.height * 0.25))
        p.addLine(to: CGPoint(x: rect.minX + rect.width * 0.5, y: rect.minY + rect.height * 0.5))
        p.addLine(to: CGPoint(x: rect.minX + rect.width * 0.68, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

/// 霧（左か右の半分にかかる雲）
struct FogBank: View {
    let left: Bool
    let size: CGSize
    let top: CGFloat

    var body: some View {
        Canvas { ctx, size in
            let w = size.width / 2 + 10
            let x0 = left ? -10 : size.width / 2
            let h = size.height - top
            ctx.addFilter(.blur(radius: 6))
            for i in 0..<9 {
                let fx = CGFloat((i * 37) % 9) / 9
                let fy = CGFloat((i * 53) % 9) / 9
                let r = 44 + CGFloat((i * 13) % 5) * 10
                let c = CGRect(x: x0 + fx * w - r / 2, y: top + fy * h - r / 2, width: r * 1.6, height: r)
                ctx.fill(Path(ellipseIn: c), with: .color(Theme.fog.opacity(0.92)))
            }
            ctx.fill(Path(CGRect(x: x0 + 8, y: top + 18, width: w - 16, height: h - 30)), with: .color(Theme.fog.opacity(0.9)))
        }
        .frame(width: size.width, height: size.height)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// 空の札（天気）の絵
struct WeatherIcon: View {
    let weather: Weather
    var size: CGFloat = 22

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size, weight: .bold))
            .symbolRenderingMode(.palette)
            .foregroundStyle(primary, Theme.snowDeep)
            .accessibilityHidden(true)
    }

    private var symbol: String {
        switch weather.kind {
        case .clear: "sun.max.fill"
        case .fogLeft, .fogRight: "cloud.fog.fill"
        case .blizzard: "wind.snow"
        }
    }

    private var primary: Color {
        switch weather.kind {
        case .clear: Color(hex: 0xE59A1E)
        case .fogLeft, .fogRight: Theme.inkSoft
        case .blizzard: Color(hex: 0x3D7FA8)
        }
    }
}

extension Weather {
    var title: LocalizedStringKey {
        switch kind {
        case .clear: "晴れ"
        case .fogLeft: "霧（左）"
        case .fogRight: "霧（右）"
        case .blizzard: "吹雪（\(row + 1) 段目）"
        }
    }

    var detail: LocalizedStringKey {
        switch kind {
        case .clear: "どの札も取れる"
        case .fogLeft: "左半分の札が雲に隠れる"
        case .fogRight: "右半分の札が雲に隠れる"
        case .blizzard: "下から \(row + 1) 段目が凍って取れない"
        }
    }
}
