import SwiftUI

/// 1 山の画面（ナビゲーションから開く）
struct ClimbScreen: View {
    let stage: Stage
    @State private var model: ClimbModel

    init(stage: Stage) {
        self.stage = stage
        _model = State(initialValue: ClimbModel(stage: stage))
    }

    var body: some View {
        ClimbView(model: model)
    }
}

/// 登る画面：上に山の名前・標高・体力・空の札、まん中に崖と木札、下に 1 列（めくる・手元の札・もどす）
struct ClimbView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(\.horizontalSizeClass) private var hSize
    @Environment(\.locale) private var locale
    let model: ClimbModel

    private var climb: Climb { model.climb }
    private var wide: Bool { hSize == .regular }

    var body: some View {
        ZStack {
            Theme.sky().ignoresSafeArea()
            VStack(spacing: 0) {
                header
                    .padding(.horizontal, 14)
                    .padding(.top, 4)
                board
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) { controls }
            if climb.atHut {
                HutPanel(model: model)
                    .transition(.scale(scale: 0.9).combined(with: .opacity))
            }
            if climb.isOver {
                ResultPanel(model: model)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { model.calm = app.options.calm }
        .onChange(of: climb.isOver) { _, over in
            guard over, !model.recorded, !app.options.isEphemeral else { return }
            model.recorded = true
            app.finish(climb)
        }
    }

    // MARK: - 上

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top, spacing: 10) {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Theme.ink)
                        .frame(width: 40, height: 40)
                        .snowSlab(radius: 20)
                }
                .accessibilityLabel(Text("もどる"))
                .accessibilityIdentifier("climb.back")
                VStack(alignment: .leading, spacing: 1) {
                    Text(stage.isDaily ? LocalizedStringKey("今日の山") : LocalizedStringKey("第 \(stage.id) 山"))
                        .font(Theme.label(12, weight: .bold))
                        .foregroundStyle(Theme.dawnDeep)
                    Text(verbatim: stage.displayName(locale))
                        .font(Theme.title(wide ? 24 : 19))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(verbatim: "\(Stage.altitude(steps: climb.state.height).formatted()) m")
                            .font(Theme.title(17))
                            .monospacedDigit()
                            .contentTransition(.numericText())
                            .foregroundStyle(Theme.ink)
                        Text(verbatim: "/ \(stage.summitAltitude.formatted()) m")
                            .font(Theme.label(12, weight: .bold))
                            .monospacedDigit()
                            .foregroundStyle(Theme.inkSoft)
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                forecast
            }
            stamina
        }
    }

    private var stage: Stage { model.stage }

    private var stamina: some View {
        HStack(spacing: 3) {
            Image(systemName: "flame.fill")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Theme.jacketOrange)
            ForEach(0..<stage.stamina, id: \.self) { i in
                Capsule()
                    .fill(i < climb.state.stamina ? (climb.state.stamina * 2 >= stage.stamina ? Theme.jacketOrange : Theme.dawn) : Theme.ink.opacity(0.15))
                    .frame(maxWidth: wide ? 14 : 10, minHeight: 10, maxHeight: 10)
            }
            Text("体力 \(climb.state.stamina)")
                .font(Theme.label(12, weight: .heavy))
                .monospacedDigit()
                .foregroundStyle(Theme.ink)
                .fixedSize()
                .padding(.leading, 4)
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    /// 空の札：いまの天気と次の天気（あと何手）
    private var forecast: some View {
        VStack(alignment: .trailing, spacing: 6) {
            HStack(spacing: 8) {
                VStack(spacing: 2) {
                    WeatherIcon(weather: climb.weather, size: wide ? 26 : 22)
                    Text(climb.weather.title)
                        .font(Theme.label(11, weight: .bold))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .frame(width: wide ? 84 : 58, height: wide ? 64 : 52)
                .snowSlab(radius: Theme.radiusS)
                .phaseAnimator([1.0, 1.18, 1.0], trigger: model.weatherPulse) { v, scale in v.scaleEffect(scale) }
                if app.settings.showForecast {
                    VStack(spacing: 2) {
                        Text("あと \(climb.movesUntilWeather) 手")
                            .font(Theme.label(10, weight: .heavy))
                            .monospacedDigit()
                            .foregroundStyle(Theme.dawnDeep)
                        WeatherIcon(weather: climb.nextWeather, size: wide ? 22 : 18)
                        Text(climb.nextWeather.title)
                            .font(Theme.label(10, weight: .bold))
                            .foregroundStyle(Theme.ink)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                    }
                    .frame(width: wide ? 84 : 58, height: wide ? 64 : 52)
                    .woodSlab(radius: Theme.radiusS)
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("climb.forecast")
                }
            }
            if wide {
                Text(app.settings.showForecast ? climb.nextWeather.detail : climb.weather.detail)
                    .font(Theme.label(12, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .snowSlab(radius: Theme.radiusS)
            }
        }
    }

    // MARK: - まん中

    private var board: some View {
        GeometryReader { proxy in
            let m = BoardMetrics(size: proxy.size, maxCard: wide ? 96 : 66)
            let summitFraction = Double(climb.state.height) / Double(max(1, stage.summit))
            let climberAt = m.point(onTrail: summitFraction)
            let hutAt = m.point(onTrail: Double(stage.hut) / Double(stage.summit))
            ZStack(alignment: .topLeading) {
                MountainBackdrop(size: proxy.size, trail: m.trail, hutPoint: hutAt)
                    .equatable()
                // 標高の文字（左の目盛り）
                altitudeLabels(m)
                // 頂上の旗
                SummitFlag(raised: climb.reachedSummit)
                    .position(x: (m.trail.last?.x ?? 0) + 10, y: (m.trail.last?.y ?? 0) - 18)
                // 登山者
                Climber(color: Theme.jacket(app.jacket), resting: climb.isStuck || climb.atHut)
                    .position(x: climberAt.x, y: climberAt.y - 14)
                    .animation(model.calm ? nil : .spring(response: 0.45, dampingFraction: 0.55), value: climb.state.height)
                // 連続
                comboBadge
                    .position(x: proxy.size.width - 62, y: m.cliffTop - 22)
                // 崖と札
                ForEach(0..<Layout.count, id: \.self) { k in
                    if !climb.state.isRemoved(k) {
                        card(k, m)
                    }
                }
                // 霧
                if climb.weather.kind == .fogLeft || climb.weather.kind == .fogRight {
                    FogBank(left: climb.weather.kind == .fogLeft, size: proxy.size, top: m.cliffTop - 10)
                        .transition(.opacity)
                        .zIndex(20)
                }
                // 吹雪のすじ
                if climb.weather.kind == .blizzard {
                    BlizzardStreaks(size: proxy.size)
                        .transition(.opacity)
                        .zIndex(20)
                }
            }
        }
    }

    private func altitudeLabels(_ m: BoardMetrics) -> some View {
        let base = m.trail.first?.y ?? 0
        let top = m.trail.last?.y ?? 0
        return ZStack(alignment: .topLeading) {
            Text(verbatim: "\(stage.summitAltitude.formatted()) m")
                .position(x: 52, y: top)
            Text(verbatim: "\(Stage.altitude(steps: 0).formatted()) m")
                .position(x: 52, y: base)
        }
        .font(Theme.label(11, weight: .heavy))
        .monospacedDigit()
        .foregroundStyle(Theme.ink)
        .accessibilityHidden(true)
    }

    private var comboBadge: some View {
        let combo = climb.state.combo
        let step = Rules.step(forCombo: combo + 1)
        return VStack(spacing: 0) {
            Text("連続 \(combo)")
                .font(Theme.title(combo >= 5 ? 20 : 16))
                .monospacedDigit()
                .contentTransition(.numericText())
                .foregroundStyle(combo >= 5 ? Theme.dawnDeep : Theme.ink)
            Text("次は \(step) 段")
                .font(Theme.label(11, weight: .heavy))
                .foregroundStyle(Theme.ink)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .snowSlab(radius: Theme.radiusS)
        .phaseAnimator([1.0, 1.3, 1.0], trigger: model.comboPulse) { v, scale in v.scaleEffect(scale) }
        .accessibilityElement(children: .combine)
    }

    private func card(_ k: Int, _ m: BoardMetrics) -> some View {
        let up = climb.state.isFaceUp(k)
        let frozen = up && climb.weather.kind == .blizzard && climb.weather.blocks(k)
        let playable = climb.canTake(k)
        let p = m.center(k)
        return Button { model.tap(k) } label: {
            WoodCard(value: stage.layout[k], faceUp: up, width: m.cardW, playable: playable, frozen: frozen)
        }
        .buttonStyle(PressStyle())
        .disabled(!up)
        .offset(x: model.shaking == k ? -5 : 0)
        .animation(model.calm ? nil : .spring(response: 0.08, dampingFraction: 0.15), value: model.shaking)
        .position(p)
        .zIndex(Double(Layout.rows - Layout.cells[k].row))
        .transition(.asymmetric(insertion: .opacity, removal: .scale(scale: 1.2).combined(with: .opacity).combined(with: .offset(y: 30))))
        .accessibilityLabel(up ? Text(verbatim: Theme.rankText(stage.layout[k])) : Text("伏せた札"))
        .accessibilityIdentifier("card.\(k)")
    }

    // MARK: - 下（1 列）

    private var controls: some View {
        HStack(alignment: .center, spacing: 12) {
            // 山札をめくる
            Button { model.flip() } label: {
                HStack(spacing: 8) {
                    ZStack {
                        ForEach(0..<min(3, climb.stockLeft), id: \.self) { i in
                            WoodCard(value: 0, faceUp: false, width: 30)
                                .offset(x: CGFloat(i) * 2, y: CGFloat(-i) * 2)
                        }
                    }
                    .frame(width: 36, height: 44)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("めくる")
                            .font(Theme.title(17))
                            .foregroundStyle(Theme.ink)
                        Text("残り \(climb.stockLeft)・体力 −1")
                            .font(Theme.label(11, weight: .bold))
                            .monospacedDigit()
                            .foregroundStyle(Theme.ink)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                }
                .padding(.horizontal, 10)
                .frame(maxWidth: .infinity, minHeight: 62)
                .woodSlab()
            }
            .buttonStyle(PressStyle())
            .disabled(!climb.canFlip)
            .opacity(climb.canFlip ? 1 : 0.55)
            .accessibilityIdentifier("main.flip")

            // 手元の札
            WoodCard(value: climb.state.waste, faceUp: true, width: wide ? 66 : 56)
                .id(climb.state.waste * 1000 + climb.state.moves)
                .transition(.asymmetric(insertion: .scale(scale: 0.6).combined(with: .opacity), removal: .opacity))
                .accessibilityLabel(Text("手元の札 \(Theme.rankText(climb.state.waste))"))
                .accessibilityIdentifier("climb.waste")

            // もどす
            Button { undo() } label: {
                VStack(spacing: 2) {
                    Image(systemName: "arrow.uturn.backward")
                        .font(.system(size: 18, weight: .bold))
                    Text("もどす")
                        .font(Theme.title(15))
                    Text(undoNote)
                        .font(Theme.label(10, weight: .bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .foregroundStyle(Theme.ink)
                .frame(width: wide ? 120 : 88)
                .frame(minHeight: 62)
                .snowSlab()
            }
            .buttonStyle(PressStyle())
            .disabled(!model.canUndo)
            .opacity(model.canUndo ? 1 : 0.55)
            .accessibilityIdentifier("main.undo")
        }
        .padding(.horizontal, 14)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .frame(maxWidth: wide ? 640 : .infinity)
        .frame(maxWidth: .infinity)
        .background(
            Theme.snow.opacity(0.9)
                .overlay(alignment: .top) { Rectangle().fill(Theme.snowShade).frame(height: 1) }
                .ignoresSafeArea(edges: .bottom)
        )
    }

    private var undoNote: LocalizedStringKey {
        if model.undoUsed { return "この山は使った" }
        if app.isPro { return "1 山に 1 回" }
        return app.progress.undoTrialUsed ? "Pro" : "お試し 1 回"
    }

    private func undo() {
        guard model.canUndo else { return }
        if !app.canUndoTrial {
            app.showPaywall = true
            return
        }
        app.useUndoTrial()
        model.undo()
    }
}

/// 吹雪の斜めのすじ（止まった絵）
struct BlizzardStreaks: View {
    let size: CGSize

    var body: some View {
        Canvas { ctx, size in
            for i in 0..<40 {
                let x = CGFloat((i * 97) % 400) / 400 * size.width
                let y = CGFloat((i * 61) % 300) / 300 * size.height
                var p = Path()
                p.move(to: CGPoint(x: x, y: y))
                p.addLine(to: CGPoint(x: x - 14, y: y + 6))
                ctx.stroke(p, with: .color(.white.opacity(0.85)), style: StrokeStyle(lineWidth: 2, lineCap: .round))
            }
        }
        .frame(width: size.width, height: size.height)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// 山小屋：休むか進むか
struct HutPanel: View {
    let model: ClimbModel

    var body: some View {
        ZStack {
            Theme.ink.opacity(0.25).ignoresSafeArea()
            VStack(alignment: .leading, spacing: Theme.gapM) {
                HStack(spacing: 10) {
                    Image(systemName: "house.lodge.fill")
                        .font(.system(size: 26, weight: .bold))
                        .foregroundStyle(Theme.woodDark)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("山小屋に着いた")
                            .font(Theme.title(22))
                            .foregroundStyle(Theme.ink)
                        Text(verbatim: "\(model.stage.hutAltitude.formatted()) m")
                            .font(Theme.label(13, weight: .bold))
                            .foregroundStyle(Theme.ink)
                    }
                }
                Text("休むと体力が満タンになるが、日が傾いて山札が 3 枚減る。休んだ山は星 3 にならない。")
                    .font(Theme.label(14, weight: .medium))
                    .foregroundStyle(Theme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 10) {
                    Button { model.hut(rest: true) } label: {
                        VStack(spacing: 2) {
                            Text("休む").font(Theme.title(18))
                            Text("体力 \(model.climb.state.stamina) → \(model.stage.stamina)")
                                .font(Theme.label(11, weight: .bold))
                                .monospacedDigit()
                        }
                        .foregroundStyle(Theme.ink)
                        .frame(maxWidth: .infinity, minHeight: 58)
                        .woodSlab()
                    }
                    .buttonStyle(PressStyle())
                    .accessibilityIdentifier("main.hut.rest")
                    Button { model.hut(rest: false) } label: {
                        VStack(spacing: 2) {
                            Text("進む").font(Theme.title(18))
                            Text("星 3 をねらう")
                                .font(Theme.label(11, weight: .bold))
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 58)
                        .snowSlab(Theme.dawn)
                    }
                    .buttonStyle(PressStyle())
                    .accessibilityIdentifier("main.hut.go")
                }
            }
            .padding(Theme.gapL)
            .frame(maxWidth: 420)
            .snowSlab(radius: Theme.radiusL)
            .padding(.horizontal, 20)
        }
    }
}

/// 頂上・力尽きた
struct ResultPanel: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    let model: ClimbModel

    private var climb: Climb { model.climb }

    var body: some View {
        ZStack(alignment: .bottom) {
            Theme.ink.opacity(0.18).ignoresSafeArea()
            VStack(alignment: .leading, spacing: Theme.gapM) {
                if climb.reachedSummit {
                    HStack(alignment: .firstTextBaseline) {
                        Text("頂上！").font(Theme.title(34)).foregroundStyle(Theme.dawnDeep)
                        Spacer()
                        stars
                    }
                    Text(verbatim: "\(model.stage.displayName(locale))  \(model.stage.summitAltitude.formatted()) m")
                        .font(Theme.title(18))
                        .foregroundStyle(Theme.ink)
                    HStack(spacing: Theme.gapM) {
                        stat("体力", "\(climb.state.stamina)/\(model.stage.stamina)")
                        stat("いちばんの連続", "\(climb.state.bestCombo)")
                        stat("山小屋", climb.state.rested ? LocalizedStringKey("休んだ") : LocalizedStringKey("休まず"))
                            .lineLimit(1)
                    }
                    hint
                } else {
                    Text("力尽きた").font(Theme.title(30)).foregroundStyle(Theme.ink)
                    Text("ここまで \(Stage.altitude(steps: climb.state.height).formatted()) m。同じ配りで、もう一度登れます（減点なし）。")
                        .font(Theme.label(14, weight: .medium))
                        .foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("こつ：吹雪や霧が来る前に、そこにある札を先に取る。")
                        .font(Theme.label(13, weight: .bold))
                        .foregroundStyle(Theme.dawnDeep)
                        .fixedSize(horizontal: false, vertical: true)
                }
                buttons
            }
            .padding(Theme.gapL)
            .frame(maxWidth: 520)
            .snowSlab(radius: Theme.radiusL)
            .padding(.horizontal, 14)
            .padding(.bottom, 10)
        }
        .onAppear {
            if climb.reachedSummit { app.offerProIfEarned(climb) }
        }
    }

    private var stars: some View {
        HStack(spacing: 4) {
            ForEach(0..<3, id: \.self) { i in
                Image(systemName: i < climb.stars ? "star.fill" : "star")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(i < climb.stars ? Color(hex: 0xE5A91E) : Theme.ink.opacity(0.3))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("星 \(climb.stars)"))
    }

    @ViewBuilder
    private var hint: some View {
        if climb.stars < 3 {
            Text(climb.state.rested ? LocalizedStringKey("休まずに頂上へ着くと星 3。") : LocalizedStringKey("体力を半分残すと星 2、休まずに着けば星 3。"))
                .font(Theme.label(13, weight: .bold))
                .foregroundStyle(Theme.dawnDeep)
        }
    }

    private func stat(_ title: LocalizedStringKey, _ value: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(Theme.label(11, weight: .bold)).foregroundStyle(Theme.inkSoft)
            Text(value).font(Theme.title(18)).monospacedDigit().foregroundStyle(Theme.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var buttons: some View {
        HStack(spacing: 10) {
            Button { model.restart() } label: {
                Text(climb.reachedSummit ? LocalizedStringKey("もう一度") : LocalizedStringKey("もう一度登る"))
                    .font(Theme.title(16))
                    .foregroundStyle(Theme.ink)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .woodSlab()
            }
            .buttonStyle(PressStyle())
            .accessibilityIdentifier("main.retry")
            if climb.reachedSummit {
                if let next = app.nextStage(after: model.stage) {
                    Button {
                        dismiss()
                        Task { @MainActor in
                            try? await Task.sleep(for: .milliseconds(350))
                            app.open(next)
                        }
                    } label: {
                        Text("次の山へ")
                            .font(Theme.title(16))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .snowSlab(Theme.dawn)
                    }
                    .buttonStyle(PressStyle())
                    .accessibilityIdentifier("main.next")
                } else {
                    ShareLink(item: shareText) {
                        Label("結果を共有", systemImage: "square.and.arrow.up")
                            .font(Theme.title(16))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .snowSlab(Theme.dawn)
                    }
                    .accessibilityIdentifier("main.share")
                }
            }
        }
    }

    private var shareText: String {
        let s = String(repeating: "★", count: climb.stars) + String(repeating: "☆", count: 3 - climb.stars)
        let ja = (locale.language.languageCode?.identifier ?? "en") == "ja"
        let name = model.stage.displayName(locale)
        return ja
            ? "雪山のぼりソリティア：\(name) \(model.stage.summitAltitude) m \(s)・いちばんの連続 \(climb.state.bestCombo)"
            : "Summit Solitaire: \(name) \(model.stage.summitAltitude) m \(s) · best chain \(climb.state.bestCombo)"
    }
}
