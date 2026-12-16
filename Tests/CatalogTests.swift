import Foundation
import Testing
@testable import SummitSolitaire

/// 30 山と日替わりの 60 配り：どれも星 3 で登れること、うれしさと怖さの数字
struct CatalogTests {
    @Test func thereAreThirtyPeaksAndSixtyDailyDeals() {
        #expect(Catalog.stages.count == 30)
        #expect(StageData.daily.count == 60)
        #expect(StageData.names.count == 30)
        for s in Catalog.stages + (0..<60).map({ Catalog.daily(day: $0) }) {
            #expect(s.layout.count == 25)
            #expect(s.layout.count + s.stock.count + 1 == 52)
            // 1〜13 が 4 枚ずつ
            let all = s.layout + s.stock + [s.waste]
            for v in 1...13 { #expect(all.filter { $0 == v }.count == 4) }
        }
    }

    @Test(arguments: 1...30)
    func everyPeakHasAThreeStarRoute(id: Int) {
        let stage = Catalog.stage(id)
        var c = Climb(stage: stage)
        for m in stage.solution {
            let ok1 = c.apply(m)
            #expect(ok1, "第 \(id) 山の手順 \(m) が通らない")
        }
        #expect(c.reachedSummit)
        #expect(c.stars == 3)
    }

    @Test func everyDailyDealHasAThreeStarRoute() {
        for day in 0..<60 {
            let stage = Catalog.daily(day: day)
            var c = Climb(stage: stage)
            for m in stage.solution { c.apply(m) }
            #expect(c.stars == 3, "日替わり \(day)")
        }
    }

    @Test func theFirstPeakIsClearSkiesAndForgivingEvenWithoutThinking() {
        let first = Catalog.stage(1)
        #expect(first.weather.allSatisfy { $0 == .clear })
        #expect(Players.naive(first).reachedSummit)
    }

    @Test func playersInSwiftMatchTheGeneratorInPython() {
        for stage in Catalog.stages {
            #expect(Players.naive(stage).stars == stage.naiveStars, "第 \(stage.id) 山（左から取る人）")
            #expect(Players.reader(stage).stars == stage.readerStars, "第 \(stage.id) 山（天気を読む人）")
        }
    }

    /// 天気を読まずに左から取るだけの人は 3〜5 割が頂上に届かない。次の天気を読む人は 1 割前後
    @Test func readingTheWeatherMatters() {
        let stages = Catalog.stages
        let naiveFail = Double(stages.filter { !Players.naive($0).reachedSummit }.count) / Double(stages.count)
        let readerFail = Double(stages.filter { !Players.reader($0).reachedSummit }.count) / Double(stages.count)
        #expect((0.3...0.5).contains(naiveFail), "左から取る人 \(naiveFail)")
        #expect((0.05...0.15).contains(readerFail), "天気を読む人 \(readerFail)")
        #expect(naiveFail - readerFail >= 0.2)
        let daily = (0..<60).map { Catalog.daily(day: $0) }
        let dn = Double(daily.filter { !Players.naive($0).reachedSummit }.count) / 60
        let dr = Double(daily.filter { !Players.reader($0).reachedSummit }.count) / 60
        #expect((0.3...0.5).contains(dn), "日替わり：左から取る人 \(dn)")
        #expect(dr <= 0.15, "日替わり：天気を読む人 \(dr)")
    }

    @Test func laterPeaksAreHigherWithLessStamina() {
        let first = Catalog.stage(1), last = Catalog.stage(30)
        #expect(last.summit > first.summit)
        #expect(last.stamina < first.stamina)
    }

    @Test func theSameDayGivesTheSameDeal() {
        let cal = Calendar(identifier: .gregorian)
        let morning = cal.date(from: DateComponents(year: 2026, month: 12, day: 16, hour: 7))!
        let night = cal.date(from: DateComponents(year: 2026, month: 12, day: 16, hour: 23))!
        let next = cal.date(from: DateComponents(year: 2026, month: 12, day: 17, hour: 7))!
        let a = Catalog.dayNumber(for: morning, calendar: cal), b = Catalog.dayNumber(for: night, calendar: cal)
        #expect(a == b)
        #expect(Catalog.daily(day: a).layout == Catalog.daily(day: b).layout)
        #expect(Catalog.dayNumber(for: next, calendar: cal) == a + 1)
        #expect(Catalog.daily(day: a).layout != Catalog.daily(day: a + 1).layout)
    }

    @Test func proPeaksAreElevenToThirty() {
        #expect(!Catalog.isPro(Catalog.stage(10)))
        #expect(Catalog.isPro(Catalog.stage(11)))
        #expect(!Catalog.isPro(Catalog.daily(day: 5)))
    }
}

struct ProgressTests {
    @Test func recordingKeepsTheBestStarsAndAddsAltitude() {
        var p = Progress()
        let first = p.record(stageID: 1, isDaily: false, stars: 2, climbedSteps: 14, combo: 6, day: 10)
        let worse = p.record(stageID: 1, isDaily: false, stars: 1, climbedSteps: 14, combo: 3, day: 10)
        #expect(first)
        #expect(!worse)
        #expect(p.best[1] == 2)
        #expect(p.climbedMeters == 2_800)
        #expect(p.bestCombo == 6)
        #expect(p.summits == 2)
        // 力尽きても登った分は数える
        p.record(stageID: 2, isDaily: false, stars: 0, climbedSteps: 5, combo: 2, day: 10)
        #expect(p.climbedMeters == 3_300)
        #expect(p.best[2] == nil)
    }

    @Test func peaksUnlockInOrder() {
        var p = Progress()
        #expect(p.isUnlocked(1))
        #expect(!p.isUnlocked(2))
        p.record(stageID: 1, isDaily: false, stars: 1, climbedSteps: 14, combo: 1, day: 0)
        #expect(p.isUnlocked(2))
        #expect(p.nextStage(count: 30) == 2)
    }

    @Test func dailyStreakCountsBackFromTodayOrYesterday() {
        var p = Progress()
        for d in [7, 8, 9] { p.record(stageID: 1000, isDaily: true, stars: 1, climbedSteps: 1, combo: 1, day: d) }
        #expect(p.streak(today: 10) == 3)   // 今日はまだ
        #expect(p.streak(today: 9) == 3)
        #expect(p.streak(today: 12) == 0)
    }

    @Test func savedProgressRoundTrips() throws {
        var p = Progress(onboarded: true)
        p.record(stageID: 3, isDaily: false, stars: 3, climbedSteps: 15, combo: 9, day: 2)
        p.jacket = .teal
        let data = try JSONEncoder().encode(p)
        #expect(try JSONDecoder().decode(Progress.self, from: data) == p)
    }
}
