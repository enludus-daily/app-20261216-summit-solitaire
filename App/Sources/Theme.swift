import SwiftUI

/// 朝焼けの雪山（縦の断面）と、山小屋の木札。
/// 空は上が水色・地平が桃色、山は雪の白と青い影、札は木目に墨の数字、登山者は橙の上着。
enum Theme {
    // 空（上 → 下）
    static let skyTop = Color(hex: 0x9FCFEC)
    static let skyMid = Color(hex: 0xD9DDF2)
    static let skyPink = Color(hex: 0xF8CBD6)
    static let skyPeach = Color(hex: 0xFCD9BE)
    static let sun = Color(hex: 0xFFE3A3)

    // 山
    static let snow = Color(hex: 0xFCFCFF)
    static let snowShade = Color(hex: 0xC6CCEB)
    static let snowDeep = Color(hex: 0x9EA6D3)
    static let rock = Color(hex: 0x5E5A7C)
    static let farRidge = Color(hex: 0xE6CFE3)

    // 木札
    static let wood = Color(hex: 0xDDB07E)
    static let woodLight = Color(hex: 0xECCB9F)
    static let woodDark = Color(hex: 0xA7713F)
    static let grain = Color(hex: 0xC08C57)
    static let woodBack = Color(hex: 0x7B4A2A)
    static let sumi = Color(hex: 0x2A211C)
    static let cinnabar = Color(hex: 0xC2412D)

    // 人と天気
    static let jacketOrange = Color(hex: 0xF0782C)
    static let frost = Color(hex: 0xBFE7F8)
    static let fog = Color(hex: 0xF4F1F8)

    // 文字（明るい地の上は濃い色だけ。小さい灰色は使わない）
    static let ink = Color(hex: 0x2C2740)
    static let inkSoft = Color(hex: 0x4D4766)
    static let dawn = Color(hex: 0xC9416B)
    static let dawnDeep = Color(hex: 0x9E2F53)
    static let pine = Color(hex: 0x2F6B5B)

    // 角丸の段階
    static let radiusS: CGFloat = 8
    static let radiusM: CGFloat = 14
    static let radiusL: CGFloat = 22
    // 余白の段階
    static let gapS: CGFloat = 6
    static let gapM: CGFloat = 12
    static let gapL: CGFloat = 20

    /// 見出し：山の名前・標高（明朝の太字）
    static func title(_ size: CGFloat) -> Font { .system(size: size, weight: .heavy, design: .serif) }
    /// 札の数（墨の太い数字）
    static func numeral(_ size: CGFloat) -> Font { .system(size: size, weight: .black, design: .serif) }
    /// ラベル（丸い文字）
    static func label(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font { .system(size: size, weight: weight, design: .rounded) }

    static func sky() -> LinearGradient {
        LinearGradient(stops: [
            .init(color: skyTop, location: 0),
            .init(color: skyMid, location: 0.38),
            .init(color: skyPink, location: 0.7),
            .init(color: skyPeach, location: 1),
        ], startPoint: .top, endPoint: .bottom)
    }

    /// 上着の色（Pro で 4 色）
    static func jacket(_ c: JacketColor) -> Color {
        switch c {
        case .orange: jacketOrange
        case .red: Color(hex: 0xD8323B)
        case .teal: Color(hex: 0x1F8C8A)
        case .violet: Color(hex: 0x7656C2)
        case .yellow: Color(hex: 0xE5B21E)
        }
    }

    static func rankText(_ v: Int) -> String {
        switch v {
        case 1: "A"
        case 11: "J"
        case 12: "Q"
        case 13: "K"
        default: "\(v)"
        }
    }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }
}

/// 雪の板（明るい面・細い影）。ボタンや札の台に使う
struct SnowSlab: ViewModifier {
    var fill: Color = Theme.snow
    var radius: CGFloat = Theme.radiusM

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(fill)
                    .shadow(color: Theme.snowDeep.opacity(0.45), radius: 0, x: 0, y: 3)
            )
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(Theme.ink.opacity(0.12), lineWidth: 1)
            )
    }
}

/// 木の板（山小屋の札・ボタン）
struct WoodSlab: ViewModifier {
    var radius: CGFloat = Theme.radiusM

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(LinearGradient(colors: [Theme.woodLight, Theme.wood], startPoint: .top, endPoint: .bottom))
                    .overlay(WoodGrain().stroke(Theme.grain.opacity(0.5), lineWidth: 1).clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous)))
                    .shadow(color: Theme.woodBack.opacity(0.55), radius: 0, x: 0, y: 3)
            )
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(Theme.woodDark, lineWidth: 1.2)
            )
    }
}

extension View {
    func snowSlab(_ fill: Color = Theme.snow, radius: CGFloat = Theme.radiusM) -> some View {
        modifier(SnowSlab(fill: fill, radius: radius))
    }

    func woodSlab(radius: CGFloat = Theme.radiusM) -> some View {
        modifier(WoodSlab(radius: radius))
    }
}

/// 木目（ゆるい波の線を数本）
struct WoodGrain: Shape {
    var lines = 4

    func path(in rect: CGRect) -> Path {
        var p = Path()
        for i in 0..<lines {
            let y = rect.minY + rect.height * (CGFloat(i) + 0.6) / CGFloat(lines)
            p.move(to: CGPoint(x: rect.minX - 2, y: y))
            p.addCurve(to: CGPoint(x: rect.maxX + 2, y: y + (i.isMultiple(of: 2) ? 3 : -3)),
                       control1: CGPoint(x: rect.minX + rect.width * 0.3, y: y - 5),
                       control2: CGPoint(x: rect.minX + rect.width * 0.7, y: y + 6))
        }
        return p
    }
}

/// 押すと少し沈む
struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .offset(y: configuration.isPressed ? 2 : 0)
            .animation(.spring(response: 0.22, dampingFraction: 0.6), value: configuration.isPressed)
    }
}
