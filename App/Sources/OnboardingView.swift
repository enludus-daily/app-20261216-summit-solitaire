import SwiftUI

/// はじめの案内（3 枚）。絵は本物の札と天気の部品で見せる
struct OnboardingView: View {
    @Environment(AppModel.self) private var app
    @State private var page: Int

    init(startPage: Int = 0) {
        _page = State(initialValue: startPage)
    }

    var body: some View {
        ZStack {
            Theme.sky().ignoresSafeArea()
            HomeRidge().ignoresSafeArea()
            VStack(spacing: Theme.gapL) {
                HStack {
                    Spacer()
                    Button("とばす") { app.finishOnboarding() }
                        .font(Theme.label(15, weight: .bold))
                        .foregroundStyle(Theme.ink)
                        .accessibilityIdentifier("onboarding.skip")
                }
                .padding(.horizontal, 20)
                TabView(selection: $page) {
                    pageView(0).tag(0)
                    pageView(1).tag(1)
                    pageView(2).tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                HStack(spacing: 8) {
                    ForEach(0..<3, id: \.self) { i in
                        Capsule().fill(i == page ? Theme.dawn : Theme.ink.opacity(0.25))
                            .frame(width: i == page ? 22 : 8, height: 8)
                    }
                }
                Button {
                    if page < 2 {
                        withAnimation { page += 1 }
                    } else {
                        app.finishOnboarding()
                    }
                } label: {
                    Text(page < 2 ? LocalizedStringKey("つぎへ") : LocalizedStringKey("最初の山へ"))
                        .font(Theme.title(19))
                        .foregroundStyle(.white)
                        .frame(maxWidth: 480, minHeight: 56)
                        .frame(maxWidth: .infinity)
                        .background(RoundedRectangle(cornerRadius: Theme.radiusL, style: .continuous).fill(Theme.dawn))
                }
                .buttonStyle(PressStyle())
                .padding(.horizontal, 20)
                .padding(.bottom, 8)
                .accessibilityIdentifier("main.onboarding.next")
            }
        }
    }

    @ViewBuilder
    private func pageView(_ i: Int) -> some View {
        VStack(spacing: Theme.gapL) {
            Spacer(minLength: 0)
            Group {
                switch i {
                case 0: linkPicture
                case 1: stepPicture
                default: weatherPicture
                }
            }
            .frame(maxWidth: 440)
            .frame(height: 230)
            VStack(spacing: 10) {
                Text(title(i))
                    .font(Theme.title(28))
                    .foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.center)
                Text(detail(i))
                    .font(Theme.label(16, weight: .medium))
                    .foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 24)
            Spacer(minLength: 0)
        }
    }

    private func title(_ i: Int) -> LocalizedStringKey {
        switch i {
        case 0: "1 つ違いで、つなげて登る"
        case 1: "続けるほど、足が速い"
        default: "空の札を読む"
        }
    }

    private func detail(_ i: Int) -> LocalizedStringKey {
        switch i {
        case 0: "手元の札より 1 つ上か下の札をタップ。K と A もつながる。取るたびに登山者が登る。"
        case 1: "めくらずに続けると、5 枚目から 1 歩 2 段、10 枚目から 3 段。山札をめくると体力が 1 減る。"
        default: "霧は半分の札を隠し、吹雪は 1 段を凍らせる。次の天気が見えるので、隠れる札を先に取ろう。"
        }
    }

    private var linkPicture: some View {
        HStack(alignment: .bottom, spacing: 14) {
            WoodCard(value: 6, faceUp: true, width: 66, playable: true)
            WoodCard(value: 9, faceUp: true, width: 66)
            WoodCard(value: 8, faceUp: true, width: 66, playable: true)
            Image(systemName: "arrow.left.and.right")
                .font(.system(size: 20, weight: .heavy))
                .foregroundStyle(Theme.dawnDeep)
            WoodCard(value: 7, faceUp: true, width: 76)
                .overlay(alignment: .bottom) {
                    Text("手元")
                        .font(Theme.label(12, weight: .heavy))
                        .foregroundStyle(Theme.ink)
                        .offset(y: 22)
                }
        }
        .padding(.bottom, 20)
    }

    private var stepPicture: some View {
        HStack(alignment: .bottom, spacing: 8) {
            ForEach(1...10, id: \.self) { c in
                VStack(spacing: 4) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(c >= 10 ? Theme.dawnDeep : (c >= 5 ? Theme.dawn : Theme.jacketOrange))
                        .frame(width: 22, height: CGFloat(Rules.step(forCombo: c)) * 46)
                    Text(verbatim: "\(c)")
                        .font(Theme.label(12, weight: .heavy))
                        .foregroundStyle(Theme.ink)
                }
            }
            Climber(color: Theme.jacketOrange)
                .scaleEffect(1.8)
                .padding(.leading, 10)
                .padding(.bottom, 40)
        }
    }

    private var weatherPicture: some View {
        HStack(spacing: 14) {
            ForEach([Weather.clear, Weather(kind: .fogLeft, row: -1), Weather(kind: .blizzard, row: 1)], id: \.kind.rawValue) { w in
                VStack(spacing: 8) {
                    WeatherIcon(weather: w, size: 34)
                    Text(w.title)
                        .font(Theme.label(13, weight: .heavy))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .frame(width: 100, height: 120)
                .woodSlab()
            }
        }
    }
}
