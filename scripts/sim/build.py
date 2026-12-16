"""30 山＋日替わりの 60 配りを選び、App/Sources/StageData.swift を書く。
- どれも解き手で星 3 の手順がある（休まず・体力を半分残して頂上）
- 天気を読まずに左から取る人（naive）が頂上に着かない山は約 4 割、次の天気を読む人（reader）は約 1 割
- 第 1 山は晴れだけで、左から取るだけでも頂上に着く
python3 scripts/sim/build.py [--write]
"""
import sys, pathlib
from rules import *
from gen import deal, evaluate, encode_path

root = pathlib.Path(__file__).resolve().parents[2]

NAMES = [
    ("こけもも岳", "Lingonberry Peak"), ("ゆきうさぎ山", "Snow Hare Hill"), ("しらかば峰", "Birch Ridge"),
    ("あさぎり岳", "Morning Mist Peak"), ("つらら山", "Icicle Mountain"), ("ほしぞら峰", "Starfield Ridge"),
    ("こがらし岳", "North Wind Peak"), ("かもしか山", "Serow Mountain"), ("みずならの頭", "Oak Crown"),
    ("ゆきまくら岳", "Snowpillow Peak"), ("あかね峰", "Madder Ridge"), ("ひょうが岳", "Glacier Peak"),
    ("くもとり山", "Cloudcatch Mountain"), ("らいちょう峰", "Ptarmigan Ridge"), ("しろがね岳", "Silverhorn"),
    ("ふぶき山", "Whiteout Mountain"), ("つきみ峰", "Moonview Ridge"), ("いわかがみ岳", "Rockmirror Peak"),
    ("おおかみ尾根", "Wolf Ridge"), ("あまつ岳", "Skyward Peak"), ("こおりばし峰", "Icebridge Ridge"),
    ("ほたか見山", "Highwatch Mountain"), ("さぎり岳", "Thin Fog Peak"), ("とうげの頭", "Pass Crown"),
    ("ゆきくら岳", "Snowvault Peak"), ("あかつき峰", "Daybreak Ridge"), ("かざはな山", "Windflower Mountain"),
    ("ぎんれい岳", "Silver Crest"), ("あまぐも峰", "Raincloud Ridge"), ("てっぺん岳", "The Summit"),
]

# 30 山の型：n = 左から取る人が着かない、r = 天気を読む人も着かない、o = どちらも着く
PATTERN = "oooonoonoo" + "onoonrnono" + "oonrnooorn"
# 日替わり 60：同じ割合
DAILY_PATTERN = PATTERN * 2


def plan(i):
    stamina = 16 if i < 10 else 14
    summit_steps = 14 + (i * 4) // 29         # 1,400 m 〜 1,800 m（1 段 = 100 m）
    return stamina, summit_steps


def fits(kind, e):
    naive_ok = e["naive"] > 0
    reader_ok = e["reader"] > 0
    if kind == "o":
        return naive_ok and reader_ok
    if kind == "n":
        return not naive_ok and reader_ok
    return not naive_ok and not reader_ok


def pick(kind, seed, stamina, summit_steps, weather=True):
    while True:
        seed += 1
        st = deal(seed, stamina, summit_steps, weather)
        e = evaluate(st)
        if e and fits(kind, e):
            return seed, st, e


def swift_stage(st, e, seed):
    w = ", ".join(f"[{k}, {r}]" for k, r in st.weather)
    return (f"        StageSeed(layout: {list(st.layout)}, stock: {list(st.stock)}, waste: {st.waste},\n"
            f"                  weather: [{w}],\n"
            f"                  stamina: {st.stamina}, summit: {st.summit}, hut: {st.hut},\n"
            f"                  solution: {encode_path(e['path'])}, naiveStars: {e['naive']}, readerStars: {e['reader']}),")


def main():
    stages = []
    for i in range(30):
        stamina, summit_steps = plan(i)
        seed, st, e = pick(PATTERN[i], 1000 * (i + 1), stamina, summit_steps, weather=(i != 0))
        stages.append((seed, st, e))
        print(i + 1, seed, PATTERN[i], "naive", e["naive"], "reader", e["reader"], "moves", len(e["path"]), file=sys.stderr)
    daily = []
    for i in range(60):
        seed, st, e = pick(DAILY_PATTERN[i], 500_000 + 1000 * i, 15, 16)
        daily.append((seed, st, e))
    nf = sum(e["naive"] == 0 for _, _, e in stages) / 30
    rf = sum(e["reader"] == 0 for _, _, e in stages) / 30
    print("naive fail", nf, "reader fail", rf, file=sys.stderr)
    out = ["// scripts/sim/build.py が作る。手で書き換えない。",
           "// どの山も、解き手（scripts/sim/solve.py）で星 3 の手順（solution）があると確かめてある。",
           "// solution：0 以上は取る札の番号、-1 はめくる、-2 は山小屋を通りすぎる、-3 は休む。",
           "",
           "enum StageData {",
           "    static let names: [(ja: String, en: String)] = ["]
    out += [f'        ("{a}", "{b}"),' for a, b in NAMES]
    out += ["    ]", "", "    static let stages: [StageSeed] = ["]
    out += [swift_stage(st, e, seed) for seed, st, e in stages]
    out += ["    ]", "", "    static let daily: [StageSeed] = ["]
    out += [swift_stage(st, e, seed) for seed, st, e in daily]
    out += ["    ]", "}", ""]
    text = "\n".join(out)
    if "--write" in sys.argv:
        (root / "App/Sources/StageData.swift").write_text(text)
        print("wrote", file=sys.stderr)


if __name__ == "__main__":
    main()
