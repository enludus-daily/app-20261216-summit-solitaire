import Foundation

/// 30 山と日替わりの山
enum Catalog {
    static let freeCount = 10

    static let stages: [Stage] = StageData.stages.enumerated().map { i, seed in
        let n = StageData.names[i]
        return Stage(id: i + 1, name: n.ja, nameEN: n.en, seed: seed)
    }

    static func stage(_ id: Int) -> Stage { stages[max(0, min(stages.count - 1, id - 1))] }

    static func isPro(_ stage: Stage) -> Bool { !stage.isDaily && stage.id > freeCount }

    /// 日替わり：60 の配りから日の番号で選ぶ（同じ日は同じ配り）
    static func daily(day: Int) -> Stage {
        let i = ((day % StageData.daily.count) + StageData.daily.count) % StageData.daily.count
        return Stage(id: 1000 + i, name: "今日の山", nameEN: "Today's Peak", seed: StageData.daily[i])
    }

    /// 2026-01-01 からの日数（端末の暦）
    static func dayNumber(for date: Date, calendar: Calendar = .current) -> Int {
        var c = DateComponents()
        c.year = 2026
        c.month = 1
        c.day = 1
        let origin = calendar.date(from: c) ?? Date(timeIntervalSince1970: 1_767_225_600)
        return calendar.dateComponents([.day], from: calendar.startOfDay(for: origin), to: calendar.startOfDay(for: date)).day ?? 0
    }
}

extension Stage {
    /// 言語に合わせた名前
    func displayName(_ locale: Locale) -> String {
        (locale.language.languageCode?.identifier ?? "en") == "ja" ? name : nameEN
    }
}
