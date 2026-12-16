"""配りを作り、解き手で星 3 の手順があるものだけを選んで App/Sources/StageData.swift に書く。
python3 scripts/sim/gen.py [--write] [--try N]
"""
import random, sys, json, pathlib
from rules import *
from solve import solve, play, naive_choose, naive_rest, reader_choose, reader_rest

root = pathlib.Path(__file__).resolve().parents[2]


def deal(seed, stamina, summit_steps, weather_kinds=True):
    rnd = random.Random(seed)
    deck = [v for v in range(1, 14) for _ in range(4)]
    rnd.shuffle(deck)
    n = len(LAYOUT)
    layout = tuple(deck[:n])
    waste = deck[n]
    stock = tuple(deck[n + 1:])
    weather = []
    for _ in range(30):
        if not weather_kinds:
            weather.append((CLEAR, -1))
            continue
        x = rnd.random()
        if x < 0.30:
            weather.append((CLEAR, -1))
        elif x < 0.62:
            weather.append((rnd.choice([FOG_LEFT, FOG_RIGHT]), -1))
        else:
            weather.append((BLIZZARD, rnd.randint(0, ROWS - 1)))
    return Stage(layout, stock, waste, tuple(weather), stamina, summit_steps, int(summit_steps * 0.55))


def evaluate(stage):
    path, nodes = solve(stage, True)
    if path is None:
        return None
    n = play(stage, naive_choose, naive_rest)
    r = play(stage, reader_choose, reader_rest)
    return dict(path=path, nodes=nodes, naive=stars(stage, n), reader=stars(stage, r))


def encode_path(path):
    out = []
    for p in path:
        if p[0] == "take":
            out.append(p[1])
        elif p[0] == "flip":
            out.append(-1)
        else:
            out.append(-3 if p[1] else -2)   # -2 進む・-3 休む
    return out


def search(count, seed0, stamina, summit_steps, weather=True, want=None, max_try=4000):
    """want(e) が True の配りを count 個集める"""
    found = []
    seed = seed0
    tries = 0
    while len(found) < count and tries < max_try:
        tries += 1
        seed += 1
        st = deal(seed, stamina, summit_steps, weather)
        e = evaluate(st)
        if e is None:
            continue
        if want and not want(e):
            continue
        found.append((seed, st, e))
    return found, tries


def stage_plan():
    """30 山の体力と頂上の段（あとほど高く・体力は少なく）"""
    plan = []
    for i in range(30):
        stamina = [12, 11, 11, 10, 10, 10, 9, 9, 9, 9][min(9, i // 3)]
        summit_steps = 18 + i // 2          # 1,800 m 〜 3,200 m
        plan.append((stamina, summit_steps))
    return plan


if __name__ == "__main__":
    print("see build.py")
