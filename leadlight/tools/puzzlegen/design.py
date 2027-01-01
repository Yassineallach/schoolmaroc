#!/usr/bin/env python3
"""Designs an island: keeps its good panes, puts each where its effort fits, and makes the rest.

Usage: design.py <gen> <out dir> <island> [seed]
Writes <out dir>/<island>.json, one pane per line with its "slot". Run it again to fill what is missing.
judge.py says what a good pane is, and arrange.py puts the result into data.
"""
import json, math, os, random, re, subprocess, sys, time

import judge, plan, walk

# The effort wanted of the open panes in turn: it climbs, with a breather after every second step.
CLIMB = [2, 3, 5, 7, 5, 9, 11, 8, 13, 16, 11, 18, 21, 14, 24, 28, 18, 32, 36, 24, 40, 45, 30, 50, 56, 64]
HIDDEN = [45, 75]
LIFT = [(13, .75), (20, .85), (27, .95), (33, 1.05), (40, 1.15)]
ALIKE = {"area", "palisade", "compass", "watch", "poly"}


def slots(island):
    lift = next(k for top, k in LIFT if island <= top)
    return [max(1.5, t * lift) for t in CLIMB] + [t * lift for t in HIDDEN]


def ways(mask):
    """How an outline repeats."""
    r = mask.split("/")
    flip, half = r[::-1], [x[::-1] for x in r[::-1]]
    out = [n for n, m in (("mirror", [x[::-1] for x in r]), ("flip", flip), ("half", half)) if m == r]
    if len(r) == len(r[0]) and ["".join(c) for c in zip(*r[::-1])] == r: out.append("turn")
    return out


def seat(kept, wants):
    """Which kept pane takes which place, so that the efforts fit best."""
    order = sorted(range(len(wants)), key=lambda k: wants[k])
    kept = sorted(kept, key=lambda p: p["load"])
    n, m, far = len(kept), len(order), 1e9
    miss = lambda p, k: abs(scale(p["load"]) - scale(wants[k]))
    best = [[0] * (m + 1)] + [[far] * (m + 1) for _ in range(n)]
    for i in range(1, n + 1):
        for j in range(i, m + 1):
            best[i][j] = min(best[i][j - 1], best[i - 1][j - 1] + miss(kept[i - 1], order[j - 1]))
    out, i, j = {}, n, m
    while i:
        if j > i and best[i][j] == best[i][j - 1]: j -= 1; continue
        out[order[j - 1]] = kept[i - 1]; i -= 1; j -= 1
    return out


def scale(x):
    return math.log(x + 4)


def pick(rng, main, mates, load, used):
    """The rule of the island with few partners: something that bounds the pieces and something to read."""
    for _ in range(200):
        rules = [main] if main else []
        pool = mates[:]
        rng.shuffle(pool)
        if load < 12: pool.sort(key=lambda r: mates.index(r) + rng.random() * 4)
        want = 1 if load < 8 else rng.choice([1, 2])
        for r in pool:
            if want and r not in rules and not any(plan.clash(r, q) for q in rules): rules.append(r); want -= 1
        if not plan.BOUNDS & set(rules):
            fits = [r for r in ("range", "precision", "maximum") if not any(plan.clash(r, q) for q in rules)]
            if not fits: continue
            rules.append(rng.choice(fits))
        if not plan.CLUES & set(rules):
            fits = [r for r in ("palisade", "compass", "watch", "area") if not any(plan.clash(r, q) for q in rules)]
            if not fits: continue
            rules.append(rng.choice(fits))
        if "solitude" in rules and not {"area", "palisade", "compass", "poly"} & set(rules): continue
        if len(rules) <= 3 and used.get(" ".join(sorted(rules)), 0) <= rng.choice([0, 1, 2, 3]): return rules
    return None


def rating(load):
    """The old scale of plan.py, which chooses the size of the outline."""
    for top, score in ((4, 6), (8, 8), (14, 11), (24, 14), (40, 17), (99, 20)):
        if load < top: return score
    return 20


def outline(rng, load, motifs, used, rules):
    opts, n, name = plan.frame(rng, rating(load), motifs, used, rules)
    if name:
        how = ways(opts[0].split("=")[1])
        return opts, n, name, how
    how = ["mirror", "flip", "half"]
    if any(o.startswith("holes") for o in opts): how = ["half"] if "turn" in opts else ["mirror", "half", "flip"] if "four" in opts else ["mirror"]
    else:
        w, h = map(int, opts[0].split("=")[1].split("x"))
        if w == h: how += ["turn", "turn"]
        if w > 5: how += ["four"]
    return opts, n, "", how


def main():
    gen, folder, island = sys.argv[1], sys.argv[2], int(sys.argv[3])
    seed = int(sys.argv[4]) if len(sys.argv) > 4 else 1
    rng = random.Random(island * 1000 + seed)
    motifs, (first, mates, _) = plan.outlines()[island], plan.ISLANDS[island]
    mates, wants = mates.split(), slots(island)
    done = os.path.join(folder, "%d.json" % island)
    if os.path.exists(done):
        made = {p["slot"]: p for p in map(json.loads, open(done))}
    else:
        old = walk.panes(island)
        found = walk.walk(gen, old, 1)
        for p in old: p["load"] = found[p["id"]]["load"]
        good = [p for p in old if judge.fair(found[p["id"]]) and not judge.crowded(p) and (judge.ideas(p) or (p.get("name") and judge.kinds(p) <= 3))]
        made = seat(good, wants)
        # A pane that would sit far from its effort is worth less than the climb.
        made = {k: {**p, "slot": k, "was": p["id"]} for k, p in made.items() if abs(scale(p["load"]) - scale(wants[k])) < .45}
    used, sets = {}, {}
    for p in made.values():
        used[p.get("name", "")] = used.get(p.get("name", ""), 0) + 1
        key = " ".join(sorted({r["t"] for r in p["rules"]} | {c["t"] for c in p["clues"]} - {"symbol"}))
        sets[key] = sets.get(key, 0) + 1
    print("island %d keeps %d" % (island, len(made)), flush=True)
    spec = os.path.join(folder, "%d.spec" % island)
    for slot, load in enumerate(wants):
        if slot in made: continue
        best = None
        for tries in range(9):
            rules = pick(rng, first, mates, load, sets)
            if not rules: continue
            try: frame, n, name, how = outline(rng, load, motifs, used, rules)
            except RuntimeError: continue
            opts = plan.options(rng, rules, n, 10)
            if not opts: continue
            opts = [re.sub(r"=.*", "=0-99", o) if o.split("=")[0] in plan.CLUES else o for o in opts if o != "even"]
            if how: opts.append("lay=" + rng.choice(how))
            if ALIKE & set(rules) and rng.random() < (.3 if how else .7): opts.append("alike")
            line = "%d-%d %d %s fold=once load=%.1f ifs=%d wide=%d" % (island, slot, island, " ".join(frame + opts), load, max(1, min(5, load * .8 / 14)), 24 if load < 45 else 32)
            open(spec, "w").write(line + "\n")
            secs = 4 if n < 20 else 8 if n < 32 else 13
            if {"mingle", "sizesep", "match", "mismatch"} & set(rules): secs *= 2  # few answers obey these
            try: run = subprocess.run([gen, spec, "%d-%d" % (island, slot), str(secs), str(seed * 100 + tries)], capture_output=True, text=True, timeout=secs * 3)
            except subprocess.TimeoutExpired: continue
            cost = re.search(r"best=([\d.]+)", run.stderr)
            if not run.stdout or not cost:
                key = " ".join(sorted(rules))
                sets[key] = sets.get(key, 0) + 1  # less likely to be tried again
                continue
            for text in run.stdout.splitlines()[:4]:
                p = json.loads(text)
                w = walk.walk(gen, [p], 1)[p["id"]]
                if not judge.fair(w) or not (judge.ideas(p) or name) or judge.crowded(p) or (slot > 1 and w["load"] < 1): continue
                p.update(load=w["load"], slot=slot, name=name, hidden=slot >= len(CLIMB), spec=line.split(" ", 2)[2])
                if not name: del p["name"]
                rank = float(cost[1]) + (0 if judge.ideas(p) else 1)
                if best is None or rank < best[0]: best = (rank, p, name, " ".join(sorted(rules)))
                break
            if best and best[0] < (3 if tries < 3 else 4) + (1 if n < 26 else 0): break
        if best is None or best[0] > 6:
            print("island %d slot %d: nothing good (%s)" % (island, slot, best and best[0]), flush=True)
            continue
        rank, p, name, key = best
        used[name] = used.get(name, 0) + 1
        sets[key] = sets.get(key, 0) + 1
        made[slot] = p
        print("%d-%d %s effort %.1f of %.1f, rank %.2f, %d cells, %d clues, %s" % (island, slot, key, p["load"], load, rank, judge.glass(p), len(p["clues"]), judge.ideas(p)), flush=True)
        with open(done + ".new", "w") as f:
            f.write("".join(json.dumps(made[k], separators=(",", ":")) + "\n" for k in sorted(made)))
        os.replace(done + ".new", done)


if __name__ == "__main__":
    main()
