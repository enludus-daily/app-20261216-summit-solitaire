import Testing
@testable import SummitSolitaire

/// 決まりのテスト（画面なし）
struct RulesTests {
    /// 下の段に 2・3・4・5・6・7・8、手元が A の山
    func sample(stamina: Int = 6, summit: Int = 30, hut: Int = 20,
                stock: [Int] = [9, 10, 11, 12, 1, 2, 3, 4, 5, 6],
                weather: [[Int]] = [[0, -1], [3, 0], [1, -1], [2, -1]]) -> Stage {
        let layout = [2, 3, 4, 5, 6, 7, 8] + Array(repeating: 13, count: 18)
        let seed = StageSeed(layout: layout, stock: stock, waste: 1, weather: weather,
                             stamina: stamina, summit: summit, hut: hut, solution: [], naiveStars: 0, readerStars: 0)
        return Stage(id: 99, name: "見本", nameEN: "Sample", seed: seed)
    }

    @Test func oneAboveOrBelowLinksAndKingWrapsToAce() {
        #expect(Rules.links(7, 8))
        #expect(Rules.links(7, 6))
        #expect(Rules.links(13, 1))
        #expect(Rules.links(1, 13))
        #expect(!Rules.links(7, 7))
        #expect(!Rules.links(7, 9))
    }

    @Test func longerChainsClimbFaster() {
        #expect(Rules.step(forCombo: 1) == 1)
        #expect(Rules.step(forCombo: 4) == 1)
        #expect(Rules.step(forCombo: 5) == 2)
        #expect(Rules.step(forCombo: 9) == 2)
        #expect(Rules.step(forCombo: 10) == 3)
        var c = Climb(stage: sample(weather: []))
        var heights: [Int] = []
        for k in 0..<7 {
            let ok1 = c.apply(.take(k))
            #expect(ok1))
            heights.append(c.state.height)
        }
        // 1・1・1・1・2・2・2 段
        #expect(heights == [1, 2, 3, 4, 6, 8, 10])
        #expect(c.state.bestCombo == 7)
    }

    @Test func cliffHas25CardsAndUpperCardsAreCovered() {
        #expect(Layout.count == 25)
        #expect(Layout.covers[0].isEmpty)
        #expect(Layout.covers[7] == [0, 1])
        let c = Climb(stage: sample())
        #expect((0..<7).allSatisfy { c.state.isFaceUp($0) })
        #expect(!(7..<25).contains { c.state.isFaceUp($0) })
    }

    @Test func uncoveringOpensTheCardAbove() {
        var c = Climb(stage: sample())
        c.apply(.take(0))
        #expect(!c.state.isFaceUp(7))
        c.apply(.take(1))
        #expect(c.state.isFaceUp(7))
    }

    @Test func aCardThatDoesNotLinkCannotBeTaken() {
        var c = Climb(stage: sample())
        let refused = c.apply(.take(3))   // 5 は A とつながらない
        #expect(!refused)
        #expect(c.state.moves == 0)
    }

    @Test func flippingCostsStaminaAndBreaksTheChain() {
        var c = Climb(stage: sample(stamina: 2))
        c.apply(.take(0))
        #expect(c.state.combo == 1)
        let ok2 = c.apply(.flip)
        #expect(ok2))
        #expect(c.state.stamina == 1)
        #expect(c.state.combo == 0)
        #expect(c.state.waste == 9)
        let ok3 = c.apply(.flip)
        #expect(ok3))
        #expect(c.state.stamina == 0)
        #expect(!c.canFlip)
        let ok4 = c.apply(.flip)
        #expect(!ok4))
    }

    @Test func outOfStaminaWithNoLinkIsExhausted() {
        var c = Climb(stage: sample(stamina: 1, weather: []))
        c.apply(.flip)   // 手元 9：8 とつながる
        #expect(!c.isStuck)
        for k in stride(from: 6, through: 0, by: -1) {
            let ok = c.apply(.take(k))
            #expect(ok)
        }
        // 上の段は K だけ。手元 2・体力 0
        #expect(c.isStuck)
        #expect(c.isOver)
        #expect(c.stars == 0)
    }

    @Test func weatherCardsTurnEveryFourMoves() {
        var c = Climb(stage: sample())
        #expect(c.weather == .clear)
        #expect(c.movesUntilWeather == 4)
        for k in 0..<4 { c.apply(.take(k)) }
        // 1 枚目は晴れ。次（8 手目から）は 1 段目の吹雪
        #expect(c.weather == .clear)
        #expect(c.nextWeather == Weather(kind: .blizzard, row: 0))
        #expect(c.movesUntilWeather == 4)
    }

    @Test func blizzardFreezesOneLedgeAndFogHidesHalf() {
        let blizzard = Weather(kind: .blizzard, row: 0)
        #expect(blizzard.blocks(0))
        #expect(!blizzard.blocks(7))
        let left = Weather(kind: .fogLeft, row: -1)
        #expect(left.blocks(0))
        #expect(!left.blocks(3))   // まん中の列は隠れない
        #expect(!left.blocks(6))
        let right = Weather(kind: .fogRight, row: -1)
        #expect(right.blocks(6))
        #expect(!right.blocks(0))
    }

    @Test func frozenCardsCannotBeTaken() {
        var c = Climb(stage: sample(weather: [[3, 0]]))
        for k in 0..<4 { c.apply(.take(k)) }   // 4 手：吹雪が来た
        #expect(c.weather.kind == .blizzard)
        #expect(!c.canTake(4))
        #expect(c.playable.isEmpty)
    }

    @Test func restingAtTheHutRefillsStaminaButCostsStock() {
        var d = Climb(stage: sample(stamina: 4, summit: 12, hut: 3))
        d.apply(.flip)   // 体力 3、手元 9
        d.apply(.take(6))
        d.apply(.take(5))
        d.apply(.take(4))
        #expect(d.atHut)
        #expect(!d.canFlip)
        let blocked = d.apply(.take(3))   // 決めるまで取れない
        #expect(!blocked)
        var rested = d
        rested.apply(.hut(rest: true))
        #expect(rested.state.stamina == 4)
        #expect(rested.state.stockPos == 4)
        #expect(rested.state.rested)
        var went = d
        went.apply(.hut(rest: false))
        #expect(went.state.stockPos == 1)
        #expect(went.state.stamina == 3)
        #expect(!went.atHut)
        let ok5 = went.apply(.take(3))
        #expect(ok5))
    }

    @Test func starsCountSummitHalfStaminaAndNoRest() {
        var best = Climb(stage: sample(stamina: 4, summit: 4, hut: 99))
        for k in 0..<4 { best.apply(.take(k)) }
        #expect(best.reachedSummit)
        #expect(best.stars == 3)
        #expect(!best.canFlip)
        // めくって体力が半分より少ない：星 2
        var tired = Climb(stage: sample(stamina: 4, summit: 4, hut: 99, stock: [12, 12, 9, 1]))
        tired.apply(.flip)
        tired.apply(.flip)
        tired.apply(.flip)   // 体力 1、手元 9
        for k in stride(from: 6, through: 3, by: -1) { tired.apply(.take(k)) }
        #expect(tired.reachedSummit)
        #expect(tired.stars == 2)
        // 休んだ：星 2（体力は満タン）
        var rested = Climb(stage: sample(stamina: 4, summit: 6, hut: 2))
        rested.apply(.take(0))
        rested.apply(.take(1))
        rested.apply(.hut(rest: true))
        for k in 2..<6 { rested.apply(.take(k)) }
        #expect(rested.reachedSummit)
        #expect(rested.stars == 2)
    }

    @Test func altitudeStartsAt1500MetersAndEachStepIs100() {
        #expect(Stage.altitude(steps: 0) == 1_500)
        #expect(Stage.altitude(steps: 14) == 2_900)
    }
}
