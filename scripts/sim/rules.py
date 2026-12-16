"""雪山のぼりソリティアの決まり（Swift の App/Sources/Rules.swift と同じ）。
解き手・配りの生成・ふつうの人のまね（左から取る人・天気を読む人）が使う。
"""
from dataclasses import dataclass, field

WIDTHS = [7, 6, 5, 4, 3]         # 崖の段の札の数（下が 0）
ROWS = len(WIDTHS)
LAYOUT = [(r, i) for r in range(ROWS) for i in range(WIDTHS[r])]   # 25 枚
CENTER = (WIDTHS[0] - 1) / 2.0
INDEX = {p: k for k, p in enumerate(LAYOUT)}
WEATHER_EVERY = 4             # 4 手ごとに空の札が 1 枚めくれ、4 手続く
REST_LOSS = 3                 # 山小屋で休むと山札が 3 枚減る

CLEAR, FOG_LEFT, FOG_RIGHT, BLIZZARD = 0, 1, 2, 3   # 吹雪は段の番号と組（3, row）


def x_of(k):
    r, i = LAYOUT[k]
    return i + r / 2.0        # 0..6。3 がまん中


def covers(k):
    """k を覆っている（k より下の段の）2 枚"""
    r, i = LAYOUT[k]
    if r == 0:
        return []
    return [INDEX[(r - 1, i)], INDEX[(r - 1, i + 1)]]


COVERS = [covers(k) for k in range(len(LAYOUT))]


def links(a, b):
    d = abs(a - b)
    return d == 1 or d == 12


def step_for(combo):
    """連続 combo 枚目（1 始まり）で登る段"""
    if combo >= 10:
        return 3
    if combo >= 5:
        return 2
    return 1


@dataclass(frozen=True)
class Stage:
    layout: tuple          # 28 枚の数（1..13）
    stock: tuple           # 山札（先頭から順にめくれる）
    waste: int             # 最初の手元の札
    weather: tuple         # 空の札の並び（(kind, row)）。1 枚目は 4 手目に出る
    stamina: int
    summit: int            # 頂上までの段
    hut: int               # 山小屋の段


@dataclass
class State:
    removed: int = 0       # 取った札（ビット）
    stock_pos: int = 0
    waste: int = 0
    stamina: int = 0
    combo: int = 0
    height: int = 0
    moves: int = 0
    rested: bool = False
    hut_decided: bool = False
    best_combo: int = 0

    def key(self):
        return (self.removed, self.stock_pos, self.waste, self.stamina, self.combo, self.height,
                self.moves, self.rested, self.hut_decided)


def start(stage):
    return State(waste=stage.waste, stamina=stage.stamina)


def current_weather(stage, moves):
    """いまの天気（moves 手目のあと）"""
    n = moves // WEATHER_EVERY
    if n == 0 or n - 1 >= len(stage.weather):
        return (CLEAR, -1)
    return stage.weather[n - 1]


def blocked(k, weather):
    kind, row = weather
    if kind == FOG_LEFT:
        return x_of(k) < CENTER
    if kind == FOG_RIGHT:
        return x_of(k) > CENTER
    if kind == BLIZZARD:
        return LAYOUT[k][0] == row
    return False


def face_up(s, k):
    return not (s.removed >> k) & 1 and all((s.removed >> c) & 1 for c in COVERS[k])


def open_cards(stage, s):
    w = current_weather(stage, s.moves)
    return [k for k in range(len(LAYOUT)) if face_up(s, k) and not blocked(k, w)]


def playable(stage, s):
    return [k for k in open_cards(stage, s) if links(stage.layout[k], s.waste)]


def at_hut(stage, s):
    return not s.hut_decided and s.height >= stage.hut


def summit(stage, s):
    return s.height >= stage.summit


def can_flip(stage, s):
    return s.stamina > 0 and s.stock_pos < len(stage.stock)


def stuck(stage, s):
    return not summit(stage, s) and not at_hut(stage, s) and not playable(stage, s) and not can_flip(stage, s)


def take(stage, s, k):
    n = State(**s.__dict__)
    n.removed |= 1 << k
    n.waste = stage.layout[k]
    n.combo += 1
    n.best_combo = max(n.best_combo, n.combo)
    n.height = min(stage.summit, n.height + step_for(n.combo))
    n.moves += 1
    return n


def flip(stage, s):
    n = State(**s.__dict__)
    n.waste = stage.stock[n.stock_pos]
    n.stock_pos += 1
    n.stamina -= 1
    n.combo = 0
    n.moves += 1
    return n


def hut(stage, s, rest):
    n = State(**s.__dict__)
    n.hut_decided = True
    if rest:
        n.rested = True
        n.stamina = stage.stamina
        n.stock_pos = min(len(stage.stock), n.stock_pos + REST_LOSS)
    return n


def stars(stage, s):
    if not summit(stage, s):
        return 0
    return 1 + (1 if s.stamina * 2 >= stage.stamina else 0) + (0 if s.rested else 1)
