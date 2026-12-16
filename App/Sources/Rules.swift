import Foundation

// 雪山のぼりソリティアの決まり（scripts/sim/rules.py と同じ）。画面から切り離してテストする。
// 崖の段：下から 7・6・5・4・3 枚（25 枚）。段 r の i 番目の札は、下の段の i と i+1 の 2 枚に覆われている。
// 手元の札より 1 つ上か下の数（K と A もつながる）の札を取ると登る。連続 1〜4 枚目は 1 段、5〜9 枚目は 2 段、10 枚目からは 3 段。

enum Layout {
    static let widths = [7, 6, 5, 4, 3]
    static var rows: Int { widths.count }
    /// 札の番号 → (段, 段の中の位置)
    static let cells: [(row: Int, col: Int)] = {
        var out: [(Int, Int)] = []
        for r in widths.indices { for i in 0..<widths[r] { out.append((r, i)) } }
        return out
    }()
    static var count: Int { cells.count }
    static let center = Double(widths[0] - 1) / 2

    static func index(row: Int, col: Int) -> Int {
        widths.prefix(row).reduce(0, +) + col
    }

    /// 横の位置（0〜6。3 がまん中）
    static func x(_ k: Int) -> Double {
        let c = cells[k]
        return Double(c.col) + Double(c.row) / 2
    }

    /// k を覆っている下の段の 2 枚
    static let covers: [[Int]] = (0..<count).map { k in
        let c = cells[k]
        guard c.row > 0 else { return [] }
        return [index(row: c.row - 1, col: c.col), index(row: c.row - 1, col: c.col + 1)]
    }
}

enum Rules {
    static let weatherEvery = 4
    static let restLoss = 3

    static func links(_ a: Int, _ b: Int) -> Bool {
        let d = abs(a - b)
        return d == 1 || d == 12
    }

    /// 連続 combo 枚目（1 始まり）で登る段
    static func step(forCombo combo: Int) -> Int {
        if combo >= 10 { return 3 }
        if combo >= 5 { return 2 }
        return 1
    }
}

enum WeatherKind: Int, Codable, Sendable {
    case clear = 0, fogLeft = 1, fogRight = 2, blizzard = 3
}

struct Weather: Equatable, Sendable {
    var kind: WeatherKind
    /// 吹雪で凍る段（ほかは -1）
    var row: Int

    static let clear = Weather(kind: .clear, row: -1)

    func blocks(_ k: Int) -> Bool {
        switch kind {
        case .clear: false
        case .fogLeft: Layout.x(k) < Layout.center
        case .fogRight: Layout.x(k) > Layout.center
        case .blizzard: Layout.cells[k].row == row
        }
    }
}

/// StageData.swift の 1 山（生成した数をそのまま持つ）
struct StageSeed: Sendable {
    let layout: [Int]
    let stock: [Int]
    let waste: Int
    let weather: [[Int]]
    let stamina: Int
    let summit: Int
    let hut: Int
    let solution: [Int]
    let naiveStars: Int
    let readerStars: Int
}

/// 1 手
enum Move: Equatable, Sendable {
    case take(Int)
    case flip
    case hut(rest: Bool)

    init(code: Int) {
        switch code {
        case -1: self = .flip
        case -2: self = .hut(rest: false)
        case -3: self = .hut(rest: true)
        default: self = .take(code)
        }
    }
}

struct Stage: Identifiable, Sendable {
    /// 1〜30。日替わりは 1000 + 配りの番号
    let id: Int
    let name: String
    let nameEN: String
    let layout: [Int]
    let stock: [Int]
    let waste: Int
    let weather: [Weather]
    let stamina: Int
    let summit: Int
    let hut: Int
    let solution: [Move]
    let naiveStars: Int
    let readerStars: Int
    var isDaily: Bool { id >= 1000 }

    init(id: Int, name: String, nameEN: String, seed: StageSeed) {
        self.id = id
        self.name = name
        self.nameEN = nameEN
        layout = seed.layout
        stock = seed.stock
        waste = seed.waste
        weather = seed.weather.map { Weather(kind: WeatherKind(rawValue: $0[0]) ?? .clear, row: $0[1]) }
        stamina = seed.stamina
        summit = seed.summit
        hut = seed.hut
        solution = seed.solution.map(Move.init(code:))
        naiveStars = seed.naiveStars
        readerStars = seed.readerStars
    }

    /// 標高（m）。ふもと 1,500 m・1 段 100 m
    static func altitude(steps: Int) -> Int { 1_500 + steps * 100 }
    var summitAltitude: Int { Stage.altitude(steps: summit) }
    var hutAltitude: Int { Stage.altitude(steps: hut) }

    /// moves 手目のあとの天気
    func weather(atMove moves: Int) -> Weather {
        let n = moves / Rules.weatherEvery
        guard n > 0, n - 1 < weather.count else { return .clear }
        return weather[n - 1]
    }
}

struct ClimbState: Equatable, Sendable {
    var removed: UInt32 = 0
    var stockPos = 0
    var waste: Int
    var stamina: Int
    var combo = 0
    var height = 0
    var moves = 0
    var rested = false
    var hutDecided = false
    var bestCombo = 0
    /// 取った札の数（記録用）
    var taken = 0

    init(stage: Stage) {
        waste = stage.waste
        stamina = stage.stamina
    }

    func isRemoved(_ k: Int) -> Bool { removed >> UInt32(k) & 1 == 1 }

    func isFaceUp(_ k: Int) -> Bool {
        !isRemoved(k) && Layout.covers[k].allSatisfy(isRemoved)
    }
}

/// 決まりの計算（Python と同じ順で数える：札の番号の小さい順）
struct Climb: Sendable {
    let stage: Stage
    private(set) var state: ClimbState

    init(stage: Stage) {
        self.stage = stage
        state = ClimbState(stage: stage)
    }

    init(stage: Stage, state: ClimbState) {
        self.stage = stage
        self.state = state
    }

    var weather: Weather { stage.weather(atMove: state.moves) }
    /// 次にめくれる空の札
    var nextWeather: Weather { stage.weather(atMove: (state.moves / Rules.weatherEvery + 1) * Rules.weatherEvery) }
    /// 次の空の札まであと何手
    var movesUntilWeather: Int { Rules.weatherEvery - state.moves % Rules.weatherEvery }

    var stockLeft: Int { stage.stock.count - state.stockPos }

    func isOpen(_ k: Int) -> Bool { state.isFaceUp(k) && !weather.blocks(k) }

    var openCards: [Int] { (0..<Layout.count).filter(isOpen) }

    var playable: [Int] { openCards.filter { Rules.links(stage.layout[$0], state.waste) } }

    func canTake(_ k: Int) -> Bool { !atHut && !reachedSummit && isOpen(k) && Rules.links(stage.layout[k], state.waste) }

    var atHut: Bool { !state.hutDecided && state.height >= stage.hut }
    var reachedSummit: Bool { state.height >= stage.summit }
    var canFlip: Bool { !atHut && !reachedSummit && state.stamina > 0 && state.stockPos < stage.stock.count }
    /// 力尽きた・行き止まり
    var isStuck: Bool { !reachedSummit && !atHut && playable.isEmpty && !canFlip }
    var isOver: Bool { reachedSummit || isStuck }

    var stars: Int {
        guard reachedSummit else { return 0 }
        return 1 + (state.stamina * 2 >= stage.stamina ? 1 : 0) + (state.rested ? 0 : 1)
    }

    /// 札を取る（山小屋・頂上の確かめなし。先読みで使う）
    mutating func takeUnchecked(_ k: Int) {
        state.removed |= 1 << UInt32(k)
        state.waste = stage.layout[k]
        state.combo += 1
        state.bestCombo = max(state.bestCombo, state.combo)
        state.height = min(stage.summit, state.height + Rules.step(forCombo: state.combo))
        state.moves += 1
        state.taken += 1
    }

    /// 1 手進める。できない手なら false
    @discardableResult
    mutating func apply(_ move: Move) -> Bool {
        switch move {
        case .take(let k):
            guard k >= 0, k < Layout.count, canTake(k) else { return false }
            takeUnchecked(k)
        case .flip:
            guard canFlip else { return false }
            state.waste = stage.stock[state.stockPos]
            state.stockPos += 1
            state.stamina -= 1
            state.combo = 0
            state.moves += 1
        case .hut(let rest):
            guard atHut else { return false }
            state.hutDecided = true
            if rest {
                state.rested = true
                state.stamina = stage.stamina
                state.stockPos = min(stage.stock.count, state.stockPos + Rules.restLoss)
            }
        }
        return true
    }
}

/// ふつうの人のまね（数字のテスト用。scripts/sim/solve.py と同じ）
enum Players {
    /// 天気を読まず、つながる札を左から取る。無ければめくる。山小屋は体力が半分より少なければ休む
    static func naive(_ stage: Stage) -> Climb {
        play(stage) { climb in
            climb.playable.min { a, b in
                let ka = (Layout.x(a), Layout.cells[a].row), kb = (Layout.x(b), Layout.cells[b].row)
                return ka < kb
            }
        }
    }

    /// 次の天気を読み、めくらずに続く長さがいちばん長い札を取る
    static func reader(_ stage: Stage) -> Climb {
        play(stage) { climb in
            var best: Int?
            var bestScore = Int.min
            for k in climb.playable {
                var next = climb
                next.takeUnchecked(k)
                let score = chain(next, depth: 8) * 10 + Layout.cells[k].row
                if score > bestScore {
                    bestScore = score
                    best = k
                }
            }
            return best
        }
    }

    static func chain(_ climb: Climb, depth: Int) -> Int {
        guard depth > 0 else { return 0 }
        var best = 0
        for k in climb.playable {
            var next = climb
            next.takeUnchecked(k)
            best = max(best, 1 + chain(next, depth: depth - 1))
            if best >= depth { break }
        }
        return best
    }

    private static func play(_ stage: Stage, choose: (Climb) -> Int?) -> Climb {
        var climb = Climb(stage: stage)
        while !climb.reachedSummit {
            if climb.atHut {
                climb.apply(.hut(rest: climb.state.stamina * 2 < stage.stamina))
                continue
            }
            if let k = choose(climb) {
                climb.apply(.take(k))
            } else if climb.canFlip {
                climb.apply(.flip)
            } else {
                break
            }
        }
        return climb
    }
}
