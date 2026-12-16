import Foundation
import Observation
import SwiftUI

/// 1 山の進み（画面の状態）。決まりは Climb が持つ
@MainActor
@Observable
final class ClimbModel {
    let stage: Stage
    private(set) var climb: Climb
    /// もどす用の前の状態
    private var history: [ClimbState] = []
    /// この山で「もどす」を使ったか（1 山に 1 回）
    private(set) var undoUsed = false
    /// 揺らす札（つながらない札を押した）
    var shaking: Int?
    /// 最後に取った札（手元へ飛ぶ動き）
    private(set) var lastTaken: Int?
    /// 連続の数字が跳ねる合図
    private(set) var comboPulse = 0
    /// 天気が変わった合図
    private(set) var weatherPulse = 0
    /// 撮影・UI テスト：動き・音なし
    var calm = false
    /// 終わったことを記録したか
    var recorded = false

    init(stage: Stage) {
        self.stage = stage
        climb = Climb(stage: stage)
    }

    var state: ClimbState { climb.state }
    var canUndo: Bool { !history.isEmpty && !undoUsed && !climb.isOver }

    func tap(_ k: Int) {
        guard !climb.isOver, !climb.atHut else { return }
        guard climb.state.isFaceUp(k) else { return }
        guard climb.canTake(k) else {
            shaking = k
            Feel.shared.play(.miss, volume: 0.45)
            Feel.shared.impact(.rigid, intensity: 0.4)
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(360))
                if shaking == k { shaking = nil }
            }
            return
        }
        let before = climb.weather
        history.append(climb.state)
        perform { $0.apply(.take(k)) }
        lastTaken = k
        let combo = climb.state.combo
        Feel.shared.play(.knock, volume: 0.5, pitch: 1 + Float(min(combo, 12)) * 0.04)
        Feel.shared.play(.crunch, volume: 0.45)
        if combo == 5 || combo == 10 {
            comboPulse += 1
            Feel.shared.impact(.medium)
        } else {
            Feel.shared.impact(.light, intensity: 0.7)
        }
        afterMove(weatherBefore: before)
    }

    func flip() {
        guard climb.canFlip else { return }
        let before = climb.weather
        history.append(climb.state)
        perform { $0.apply(.flip) }
        lastTaken = nil
        Feel.shared.play(.flip, volume: 0.4)
        Feel.shared.impact(.soft, intensity: 0.6)
        afterMove(weatherBefore: before)
    }

    func hut(rest: Bool) {
        guard climb.atHut else { return }
        history.append(climb.state)
        perform { $0.apply(.hut(rest: rest)) }
        if rest {
            Feel.shared.play(.crackle, volume: 0.55)
            Feel.shared.impact(.soft)
        } else {
            Feel.shared.play(.crunch, volume: 0.45)
            Feel.shared.select()
        }
    }

    /// 1 手もどす（1 山に 1 回）
    func undo() {
        guard canUndo, let last = history.popLast() else { return }
        undoUsed = true
        perform { $0 = Climb(stage: stage, state: last) }
        lastTaken = nil
        Feel.shared.play(.flip, volume: 0.35, pitch: 0.8)
        Feel.shared.select()
    }

    /// 同じ配りで最初から（減点なし）
    func restart() {
        history.removeAll()
        undoUsed = false
        recorded = false
        lastTaken = nil
        perform { $0 = Climb(stage: stage) }
    }

    /// 撮影・デモ：手順を流す
    func replay(_ moves: [Move]) {
        for m in moves {
            history.append(climb.state)
            climb.apply(m)
        }
    }

    /// 撮影：決まった局面から始める
    func load(_ c: Climb) {
        climb = c
    }

    private func afterMove(weatherBefore: Weather) {
        if climb.weather != weatherBefore && climb.weather.kind != .clear {
            weatherPulse += 1
            Feel.shared.play(.wind, volume: 0.5)
            Feel.shared.notify(.warning)
        }
        if climb.reachedSummit {
            Feel.shared.play(.summit, volume: 0.8)
            Feel.shared.notify(.success)
        } else if climb.isStuck {
            Feel.shared.play(.tired, volume: 0.5)
            Feel.shared.notify(.error)
        } else if climb.atHut {
            Feel.shared.play(.crackle, volume: 0.4)
        }
    }

    private func perform(_ change: (inout Climb) -> Void) {
        if calm {
            change(&climb)
        } else {
            withAnimation(.spring(response: 0.32, dampingFraction: 0.72)) { change(&climb) }
        }
    }
}
