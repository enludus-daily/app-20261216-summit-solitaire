"""解き手と、ふつうの人のまね。
- solve3：星 3（休まない・体力を半分残す）で頂上に着く手順を探す（深さ優先＋見た状態の記憶）
- solve1：休んでもよいので頂上に着く手順を探す
- naive：天気を読まず、つながる札を左から取る（無ければめくる。山小屋は体力が半分より少なければ休む）
- reader：次の天気を読み、凍る・隠れる札を先に取る。取ったあとにつながる札が多いものを選ぶ
"""
import sys
from rules import *

sys.setrecursionlimit(10000)


def solve(stage, three_star=True, limit=400_000):
    seen = set()
    nodes = [0]
    min_stamina = (stage.stamina + 1) // 2 if three_star else 0

    def dfs(s, path):
        nodes[0] += 1
        if nodes[0] > limit:
            return None
        if summit(stage, s):
            return path
        if at_hut(stage, s):
            options = [False] if three_star else [False, True]
            for rest in options:
                r = dfs(hut(stage, s, rest), path + [("hut", rest)])
                if r is not None:
                    return r
            return None
        key = s.key()
        if key in seen:
            return None
        seen.add(key)
        # 取る札：あとにつながる札が多い順
        cands = playable(stage, s)
        cands.sort(key=lambda k: -LAYOUT[k][0])
        for k in cands:
            r = dfs(take(stage, s, k), path + [("take", k)])
            if r is not None:
                return r
        if can_flip(stage, s) and s.stamina - 1 >= min_stamina:
            r = dfs(flip(stage, s), path + [("flip",)])
            if r is not None:
                return r
        return None

    return dfs(start(stage), []), nodes[0]


def play(stage, chooser, rest_rule):
    s = start(stage)
    while True:
        if summit(stage, s):
            return s
        if at_hut(stage, s):
            s = hut(stage, s, rest_rule(stage, s))
            continue
        cands = playable(stage, s)
        if cands:
            s = take(stage, s, chooser(stage, s, cands))
        elif can_flip(stage, s):
            s = flip(stage, s)
        else:
            return s


def naive_choose(stage, s, cands):
    return min(cands, key=lambda k: (x_of(k), LAYOUT[k][0]))


def naive_rest(stage, s):
    return s.stamina * 2 < stage.stamina


def chain(stage, s, depth):
    """めくらずに続けて取れる札の数（天気の移り変わりも数える）"""
    if depth == 0:
        return 0
    best = 0
    for k in playable(stage, s):
        best = max(best, 1 + chain(stage, take(stage, s, k), depth - 1))
        if best >= depth:
            break
    return best


def reader_choose(stage, s, cands):
    """次の天気を読み、めくらずに続く長さがいちばん長い札を取る"""
    def score(k):
        n = take(stage, s, k)
        return chain(stage, n, 8) * 10 + LAYOUT[k][0]
    return max(cands, key=score)


def reader_rest(stage, s):
    return s.stamina * 2 < stage.stamina


if __name__ == "__main__":
    import json
    print("use gen.py")
