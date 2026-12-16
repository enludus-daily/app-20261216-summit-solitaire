import SwiftUI

/// ホーム：今日の山・次の山・累計の標高・30 山の地図
struct HomeView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.horizontalSizeClass) private var hSize
    @Environment(\.locale) private var locale

    private var wide: Bool { hSize == .regular }

    var body: some View {
        ZStack {
            Theme.sky().ignoresSafeArea()
            HomeRidge().ignoresSafeArea()
            VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.gapL) {
                    top
                    if wide {
                        HStack(alignment: .top, spacing: Theme.gapL) {
                            VStack(spacing: Theme.gapL) {
                                today
                                totals
                            }
                            .frame(maxWidth: .infinity)
                            map.frame(maxWidth: .infinity)
                        }
                    } else {
                        today
                        totals
                        map
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
            }
            .scrollIndicators(.hidden)
            playBar
            }
        }
    }

    private var top: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 0) {
                Text("雪山のぼり")
                    .font(Theme.label(13, weight: .heavy))
                    .foregroundStyle(Theme.dawnDeep)
                Text("ソリティア")
                    .font(Theme.title(30))
                    .foregroundStyle(Theme.ink)
            }
            Spacer()
            Button { app.showSettings = true } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(Theme.ink)
                    .frame(width: 44, height: 44)
                    .snowSlab(radius: 22)
            }
            .accessibilityLabel(Text("設定"))
            .accessibilityIdentifier("home.settings")
        }
        .padding(.top, 6)
    }

    /// 今日の山（日替わり。同じ日は同じ配り）
    private var today: some View {
        let stage = app.dailyStage
        let stars = app.progress.dailyBest[app.today] ?? 0
        let streak = app.progress.streak(today: app.today)
        return Button { app.open(stage) } label: {
            VStack(alignment: .leading, spacing: Theme.gapM) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("今日の山")
                            .font(Theme.label(13, weight: .heavy))
                            .foregroundStyle(Theme.dawnDeep)
                        Text(verbatim: "\(stage.summitAltitude.formatted()) m")
                            .font(Theme.title(34))
                            .monospacedDigit()
                            .foregroundStyle(Theme.ink)
                        Text("きょうの天気の札")
                            .font(Theme.label(12, weight: .bold))
                            .foregroundStyle(Theme.ink)
                        HStack(spacing: 6) {
                            ForEach(0..<6, id: \.self) { i in
                                WeatherIcon(weather: stage.weather[i], size: 16)
                                    .frame(width: 30, height: 30)
                                    .snowSlab(radius: 8)
                            }
                        }
                    }
                    Spacer(minLength: 8)
                    MiniPeak(stars: stars, size: 92)
                }
                HStack {
                    Label {
                        Text(streak > 0 ? LocalizedStringKey("連続 \(streak) 日") : LocalizedStringKey("今日から連続をはじめよう"))
                            .monospacedDigit()
                    } icon: {
                        Image(systemName: "flame.fill").foregroundStyle(Theme.jacketOrange)
                    }
                    .font(Theme.label(14, weight: .heavy))
                    .foregroundStyle(Theme.ink)
                    Spacer()
                    Text(stars > 0 ? LocalizedStringKey("登った・もう一度") : LocalizedStringKey("登る"))
                        .font(Theme.title(16))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 9)
                        .background(Capsule().fill(Theme.dawn))
                }
            }
            .padding(Theme.gapL)
            .frame(maxWidth: .infinity, alignment: .leading)
            .snowSlab(radius: Theme.radiusL)
        }
        .buttonStyle(PressStyle())
        .accessibilityIdentifier("main.daily")
    }

    /// 累計の標高（積み上げ）
    private var totals: some View {
        let p = app.progress
        return VStack(alignment: .leading, spacing: Theme.gapS) {
            Text("これまでに登った高さ")
                .font(Theme.label(13, weight: .heavy))
                .foregroundStyle(Theme.ink)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(verbatim: "\(p.climbedMeters.formatted())")
                    .font(Theme.title(30))
                    .monospacedDigit()
                    .foregroundStyle(Theme.ink)
                Text(verbatim: "m")
                    .font(Theme.title(18))
                    .foregroundStyle(Theme.ink)
                Spacer()
                Text("富士山 \(p.fujiCount.formatted(.number.precision(.fractionLength(1)))) 個ぶん")
                    .font(Theme.label(13, weight: .heavy))
                    .foregroundStyle(Theme.dawnDeep)
            }
            // 富士山 1 個ぶんの目盛り
            GeometryReader { g in
                let f = min(1, p.fujiCount.truncatingRemainder(dividingBy: 1))
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.snowShade.opacity(0.6))
                    Capsule().fill(LinearGradient(colors: [Theme.skyPink, Theme.dawn], startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(8, g.size.width * f))
                }
            }
            .frame(height: 10)
            HStack(spacing: Theme.gapM) {
                stat("頂上", "\(p.summits)")
                stat("星", "\(p.totalStars)/90")
                stat("いちばんの連続", "\(p.bestCombo)")
            }
        }
        .padding(Theme.gapL)
        .snowSlab(radius: Theme.radiusL)
    }

    private func stat(_ title: LocalizedStringKey, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title).font(Theme.label(11, weight: .bold)).foregroundStyle(Theme.inkSoft)
            Text(verbatim: value).font(Theme.title(18)).monospacedDigit().foregroundStyle(Theme.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// 30 山の地図
    private var map: some View {
        VStack(alignment: .leading, spacing: Theme.gapM) {
            HStack {
                Text("30 の山").font(Theme.title(20)).foregroundStyle(Theme.ink)
                Spacer()
                if !app.isPro {
                    Button { app.showPaywall = true } label: {
                        Label("11〜30 は Pro", systemImage: "lock.fill")
                            .font(Theme.label(12, weight: .heavy))
                            .foregroundStyle(Theme.dawnDeep)
                    }
                    .accessibilityIdentifier("home.pro")
                }
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 5), spacing: 10) {
                ForEach(Catalog.stages) { stage in
                    peakCell(stage)
                }
            }
        }
        .padding(Theme.gapL)
        .snowSlab(radius: Theme.radiusL)
    }

    private func peakCell(_ stage: Stage) -> some View {
        let stars = app.progress.best[stage.id] ?? 0
        let locked = !app.progress.isUnlocked(stage.id)
        let pro = Catalog.isPro(stage) && !app.isPro
        return Button { app.open(stage) } label: {
            VStack(spacing: 2) {
                ZStack {
                    MiniPeak(stars: stars, size: 44, dim: locked)
                    if pro || locked {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Theme.ink)
                            .offset(y: 8)
                    }
                }
                Text(verbatim: "\(stage.id)")
                    .font(Theme.label(12, weight: .heavy))
                    .monospacedDigit()
                    .foregroundStyle(Theme.ink)
                HStack(spacing: 1) {
                    ForEach(0..<3, id: \.self) { i in
                        Image(systemName: i < stars ? "star.fill" : "star")
                            .font(.system(size: 7, weight: .bold))
                            .foregroundStyle(i < stars ? Color(hex: 0xD99A12) : Theme.ink.opacity(0.35))
                    }
                }
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(PressStyle())
        .disabled(locked && !pro)
        .accessibilityLabel(Text("第 \(stage.id) 山 \(stage.displayName(locale))"))
        .accessibilityIdentifier("peak.\(stage.id)")
    }

    /// 次の山へ（下に固定）
    private var playBar: some View {
        let next = app.nextStage
        return Button { app.open(next) } label: {
            HStack(spacing: 12) {
                MiniPeak(stars: 0, size: 38)
                VStack(alignment: .leading, spacing: 1) {
                    Text("第 \(next.id) 山・\(next.summitAltitude.formatted()) m")
                        .font(Theme.label(12, weight: .heavy))
                        .monospacedDigit()
                        .foregroundStyle(.white.opacity(0.95))
                    Text(verbatim: next.displayName(locale))
                        .font(Theme.title(19))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                Spacer()
                Text("登る")
                    .font(Theme.title(18))
                    .foregroundStyle(Theme.dawnDeep)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                    .background(Capsule().fill(Theme.snow))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
            .background(RoundedRectangle(cornerRadius: Theme.radiusL, style: .continuous).fill(Theme.dawn))
            .padding(.horizontal, 14)
            .padding(.bottom, 6)
        }
        .buttonStyle(PressStyle())
        .accessibilityIdentifier("main.play")
    }
}

/// 小さな山の絵（星の数で雪の多さが変わる）
struct MiniPeak: View {
    var stars: Int
    var size: CGFloat
    var dim = false

    var body: some View {
        Canvas { ctx, s in
            let w = s.width, h = s.height
            var m = Path()
            m.move(to: CGPoint(x: 0, y: h))
            m.addLine(to: CGPoint(x: w * 0.5, y: h * 0.12))
            m.addLine(to: CGPoint(x: w, y: h))
            m.closeSubpath()
            ctx.fill(m, with: .color(dim ? Theme.snowShade : Color(hex: 0x7A7499)))
            // 雪（星が多いほど下まで白い）
            let snowLine = 0.42 + 0.12 * CGFloat(stars)
            var cap = Path()
            cap.move(to: CGPoint(x: w * 0.5, y: h * 0.12))
            cap.addLine(to: CGPoint(x: w * (0.5 + 0.5 * snowLine), y: h * (0.12 + 0.88 * snowLine)))
            cap.addLine(to: CGPoint(x: w * 0.5, y: h * (0.08 + 0.88 * snowLine)))
            cap.addLine(to: CGPoint(x: w * (0.5 - 0.5 * snowLine), y: h * (0.12 + 0.88 * snowLine)))
            cap.closeSubpath()
            ctx.fill(cap, with: .color(Theme.snow))
            if stars > 0 {
                var flag = Path()
                flag.move(to: CGPoint(x: w * 0.5, y: h * 0.12))
                flag.addLine(to: CGPoint(x: w * 0.5, y: 0))
                ctx.stroke(flag, with: .color(Theme.ink), lineWidth: 1.4)
                var cloth = Path()
                cloth.move(to: CGPoint(x: w * 0.5, y: 0))
                cloth.addLine(to: CGPoint(x: w * 0.68, y: h * 0.04))
                cloth.addLine(to: CGPoint(x: w * 0.5, y: h * 0.09))
                ctx.fill(cloth, with: .color(Theme.dawn))
            }
        }
        .frame(width: size, height: size * 0.8)
        .accessibilityHidden(true)
    }
}

/// ホームの下の遠い尾根
struct HomeRidge: View {
    var body: some View {
        Canvas { ctx, s in
            let w = s.width, h = s.height
            var p = Path()
            p.move(to: CGPoint(x: 0, y: h * 0.72))
            p.addLine(to: CGPoint(x: w * 0.2, y: h * 0.6))
            p.addLine(to: CGPoint(x: w * 0.35, y: h * 0.68))
            p.addLine(to: CGPoint(x: w * 0.6, y: h * 0.52))
            p.addLine(to: CGPoint(x: w * 0.8, y: h * 0.64))
            p.addLine(to: CGPoint(x: w, y: h * 0.58))
            p.addLine(to: CGPoint(x: w, y: h))
            p.addLine(to: CGPoint(x: 0, y: h))
            p.closeSubpath()
            ctx.fill(p, with: .color(Theme.farRidge.opacity(0.8)))
            var q = Path()
            q.move(to: CGPoint(x: 0, y: h * 0.86))
            q.addLine(to: CGPoint(x: w * 0.3, y: h * 0.74))
            q.addLine(to: CGPoint(x: w * 0.55, y: h * 0.84))
            q.addLine(to: CGPoint(x: w * 0.85, y: h * 0.72))
            q.addLine(to: CGPoint(x: w, y: h * 0.8))
            q.addLine(to: CGPoint(x: w, y: h))
            q.addLine(to: CGPoint(x: 0, y: h))
            q.closeSubpath()
            ctx.fill(q, with: .color(Theme.snow))
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
