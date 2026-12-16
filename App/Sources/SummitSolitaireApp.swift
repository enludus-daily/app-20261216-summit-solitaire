import SwiftUI

@main
struct SummitSolitaireApp: App {
    @State private var app = AppModel()

    init() {
        // UI テスト（-uiTestFresh）では画面の切り替えの動きを止める（遅いシミュレータで「押せない」と誤って落ちないように）
        if ProcessInfo.processInfo.arguments.contains("-uiTestFresh") {
            UIView.setAnimationsEnabled(false)
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(app)
                .environment(\.locale, app.options.japaneseScene ? Locale(identifier: "ja_JP") : Locale.current)
                .preferredColorScheme(.light)
                .tint(Theme.dawn)
        }
    }
}

struct RootView: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        @Bindable var app = app
        Group {
            if app.options.demo {
                DemoPlayer()
            } else if let scene = app.options.sceneName {
                ScreenshotScene(name: scene)
            } else {
                NavigationStack(path: $app.path) {
                    HomeView()
                        .toolbar(.hidden, for: .navigationBar)
                        .navigationDestination(for: Route.self) { route in
                            switch route {
                            case .climb(let id): ClimbScreen(stage: Catalog.stage(id)).id(id)
                            case .daily: ClimbScreen(stage: app.dailyStage)
                            }
                        }
                }
                .fullScreenCover(isPresented: $app.showOnboarding) {
                    OnboardingView()
                }
            }
        }
        .transaction { t in
            if app.options.calm { t.disablesAnimations = true }
        }
        .sheet(isPresented: $app.showPaywall) { PaywallView() }
        .sheet(isPresented: $app.showSettings) { SettingsView() }
        .task { await app.store.load() }
    }
}

/// 撮影とデモで使う山
enum ShotStage {
    /// 霧と吹雪が出る Pro の山
    static let play = 12
    /// デモ（無料の山）
    static let demo = 4
}

/// -demo：無料の山を人の操作なしで登る（YouTube の録画用。保存はしない）
struct DemoPlayer: View {
    @State private var model = ClimbModel(stage: Catalog.stage(ShotStage.demo))

    var body: some View {
        NavigationStack { ClimbView(model: model).toolbar(.hidden, for: .navigationBar) }
            .task {
                try? await Task.sleep(for: .seconds(1.4))
                for move in model.stage.solution {
                    switch move {
                    case .take(let k): model.tap(k)
                    case .flip: model.flip()
                    case .hut(let rest):
                        try? await Task.sleep(for: .milliseconds(700))
                        model.hut(rest: rest)
                    }
                    try? await Task.sleep(for: .milliseconds(560))
                }
            }
    }
}

/// -screenshotScene <名前> で開く画面（CI の撮影）。名前の後ろの _ja は日本語で開く
struct ScreenshotScene: View {
    @Environment(AppModel.self) private var app
    let name: String
    @State private var model: ClimbModel?
    @State private var ready = false

    var body: some View {
        Group {
            if ready { content } else { Theme.sky().ignoresSafeArea() }
        }
        .task { prepare() }
    }

    @ViewBuilder
    private var content: some View {
        switch name {
        case "onboarding": OnboardingView(startPage: 0)
        case "onboarding2": OnboardingView(startPage: 1)
        case "onboarding3": OnboardingView(startPage: 2)
        case "paywall": PaywallView()
        case "settings": SettingsView()
        case "demo": DemoPlayer()
        case "play", "first", "fog", "blizzard", "hut", "result", "lost":
            if let model { NavigationStack { ClimbView(model: model).toolbar(.hidden, for: .navigationBar) } }
        case "wide":
            if let model { WideFrame { NavigationStack { ClimbView(model: model).toolbar(.hidden, for: .navigationBar) } } }
        case "widehome":
            WideFrame { NavigationStack { HomeView().toolbar(.hidden, for: .navigationBar) } }
        default:
            NavigationStack { HomeView().toolbar(.hidden, for: .navigationBar) }
        }
    }

    private func prepare() {
        app.progress = name == "empty" || name == "first" ? Progress(onboarded: true) : SampleProgress.make(today: app.today)
        let stage = Catalog.stage(ShotStage.play)
        switch name {
        case "first":
            model = calm(ClimbModel(stage: Catalog.stage(1)))
        case "play", "wide":
            model = replayed(stage) { c, i in i >= 7 && c.state.combo >= 2 }
        case "fog":
            model = replayed(stage) { c, _ in c.weather.kind == .fogLeft || c.weather.kind == .fogRight }
        case "blizzard":
            model = replayed(stage) { c, _ in c.weather.kind == .blizzard }
        case "hut":
            model = replayed(stage) { c, _ in c.atHut }
        case "result":
            model = replayed(stage) { _, _ in false }
        case "lost":
            let lost = Catalog.stages.first { $0.naiveStars == 0 } ?? stage
            let m = calm(ClimbModel(stage: lost))
            m.load(Players.naive(lost))
            model = m
        default:
            break
        }
        ready = true
    }

    /// 解き手の手順を、stop が true になるところまで流す
    private func replayed(_ stage: Stage, stop: (Climb, Int) -> Bool) -> ClimbModel {
        let m = calm(ClimbModel(stage: stage))
        for (i, move) in stage.solution.enumerated() {
            if stop(m.climb, i) { break }
            m.replay([move])
        }
        return m
    }

    private func calm(_ m: ClimbModel) -> ClimbModel {
        m.calm = true
        return m
    }
}

/// 撮影用の見本の記録
enum SampleProgress {
    static func make(today: Int) -> Progress {
        var p = Progress(onboarded: true)
        let stars = [3, 3, 2, 3, 1, 3, 2, 3, 3, 2, 3, 2]
        for (i, s) in stars.enumerated() { p.best[i + 1] = s }
        for back in [1, 2, 3, 5, 6] { p.dailyBest[today - back] = back == 1 ? 3 : 2 }
        p.climbedMeters = 41_300
        p.summits = 19
        p.bestCombo = 11
        return p
    }
}

/// 広い画面（iPhone Duo の内側）の並びを、普通の画面に縮めて撮る
struct WideFrame<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        GeometryReader { proxy in
            // 画面と同じ縦横の比で、幅 900 の広い画面として描いて縮める（下を空けない）
            let size = CGSize(width: 900, height: 900 * proxy.size.height / max(1, proxy.size.width))
            let scale = proxy.size.width / size.width
            content()
                .environment(\.horizontalSizeClass, .regular)
                .frame(width: size.width, height: size.height)
                .scaleEffect(scale, anchor: .topLeading)
                .frame(width: proxy.size.width, height: size.height * scale, alignment: .topLeading)
                .frame(maxHeight: .infinity, alignment: .center)
        }
        .background(Theme.sky().ignoresSafeArea())
    }
}
