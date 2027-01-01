#!/usr/bin/env python3
"""Plans and makes the panes of islands 7 to 40.

Usage: plan.py <gen> <out dir> <island> [seed]
Writes <out dir>/<island>.json, one pane per line. Every pane is asked for as an outline, a
set of rules and a difficulty. When the generator finds nothing good enough, another
outline or other rules are tried, never a lower standard.
"""
import json, os, random, re, subprocess, sys, time

HERE = os.path.dirname(os.path.abspath(__file__))

# Island: the rule it is about ("" for a mix), the rules it is combined with, how far its scores are raised.
ISLANDS = {
    7: ("minimum", "boxy solitude area compass watch palisade mismatch ineq", 0),
    8: ("maximum", "rose palisade watch bricky mingle area gemini nonboxy compass", 0),
    9: ("nonboxy", "range precision palisade area rose delta watch maximum mismatch", 0),
    10: ("compass", "range boxy precision palisade maximum nonboxy mingle solitude", 0),
    11: ("loopy", "area palisade compass rose watch solitude poly diff ineq minimum", 0),
    12: ("area", "boxy range nonboxy sizesep palisade watch maximum compass bricky", 0),
    13: ("rose", "range boxy precision nonboxy palisade mingle bricky compass maximum", 0),
    14: ("boxy", "area watch ineq diff mismatch palisade compass minimum sizesep rose", 1),
    15: ("bank", "palisade compass rose gemini delta watch mingle poly diff solitude", 1),
    16: ("poly", "range maximum palisade compass nonboxy mingle watch solitude bricky", 1),
    17: ("bricky", "range precision palisade boxy area compass gemini rose match", 1),
    18: ("solitude", "area palisade compass poly range boxy precision mingle nonboxy", 1),
    19: ("match", "precision palisade compass rose nonboxy bricky watch solitude range", 1),
    20: ("mismatch", "range boxy palisade area ineq compass diff watch maximum rose", 1),
    21: ("gemini", "precision range palisade delta compass bricky rose nonboxy watch", 1.5),
    22: ("delta", "precision range boxy palisade compass rose gemini watch nonboxy", 1.5),
    23: ("watch", "boxy precision range area palisade mingle nonboxy sizesep compass", 1.5),
    24: ("palisade", "range boxy precision nonboxy mismatch rose maximum match watch", 1.5),
    25: ("ineq", "range boxy sizesep palisade compass maximum nonboxy rose mingle", 1.5),
    26: ("diff", "boxy range area palisade mismatch maximum compass bank watch", 1.5),
    27: ("sizesep", "range boxy area palisade watch compass nonboxy diff bricky", 1.5),
    28: ("mingle", "precision range palisade compass bricky rose maximum watch boxy", 2),
    29: ("precision", "palisade compass gemini delta mingle rose nonboxy bricky watch match", 2),
    30: ("range", "palisade compass sizesep nonboxy ineq diff rose mismatch poly", 2),
    31: ("", "solitude watch mingle nonboxy maximum palisade compass area rose", 4),
    32: ("", "compass loopy ineq sizesep boxy minimum area watch range", 4),
    33: ("", "match mismatch bank gemini delta precision palisade rose watch", 4),
    34: ("", "area diff ineq sizesep range boxy maximum minimum compass", 5),
    35: ("", "nonboxy rose mingle range palisade gemini compass maximum poly", 5),
    36: ("", "bricky loopy palisade watch boxy precision mingle compass area", 5),
    37: ("", "bank poly gemini delta palisade compass mingle solitude watch", 6),
    38: ("", "mismatch boxy ineq diff rose watch area range palisade", 6),
    39: ("", "range palisade boxy sizesep mingle bricky gemini compass solitude", 7),
    40: ("", "rose compass palisade boxy mismatch mingle precision nonboxy watch gemini delta bank sizesep area", 8),
}
SCORES = [4, 5, 6, 7.5, 8.5, 9.5, 10.5, 11.5, 12.5, 13, 13.5, 14.5, 15, 15.5, 16, 17, 17.5, 18, 18.5, 19.5, 20, 20.5, 21.5, 22.5, 23.5, 24.5]
HIDDEN = [21, 25]

CLUES = {"area", "poly", "palisade", "compass", "watch", "gemini", "delta", "ineq", "diff"}
BOUNDS = {"precision", "range", "maximum", "boxy", "bank", "loopy"}
# Pairs that contradict each other, or where one leaves nothing for the other to say.
CLASH = {
    "precision": "area ineq diff sizesep range minimum maximum loopy bank",
    "range": "minimum maximum loopy bank", "minimum": "maximum bank", "maximum": "bank loopy",
    "boxy": "nonboxy loopy bank poly match", "nonboxy": "bank", "bank": "loopy mismatch match nonboxy",
    "match": "mismatch mingle sizesep gemini delta ineq diff area poly loopy", "mismatch": "mingle gemini delta loopy",
    "mingle": "gemini delta loopy", "sizesep": "gemini delta mingle loopy match", "rose": "solitude", "poly": "area",
    "loopy": "gemini delta bricky",
}
SHAPES = {3: ["XXX", "XX/X."], 4: ["XXXX", "XX/XX", "XXX/X..", "XXX/.X.", "XX./.XX"],
    5: ["XXX/X.X", "XXX/XX.", "XXX/X../X..", "XXXX/X...", "XXXX/.X..", "XXX/.X./.X.", "XX./.XX/..X", "XX./.X./.XX", ".X./XXX/.X.", "XXX./..XX"]}


def clash(a, b):
    return b in CLASH.get(a, "").split() or a in CLASH.get(b, "").split()


def outlines():
    out, cur = {}, None
    for line in open(os.path.join(HERE, "outlines.txt")):
        line = line.rstrip("\n")
        if line.startswith("# "):
            cur = int(line[2:]) if line[2:].isdigit() else None
        elif line and cur:
            name, text = line.split(": ", 1)
            rows = [r.strip() for r in text.split("/") if r.strip()]
            wide = max(map(len, rows))
            rows = [r.ljust(wide, "x") for r in rows]
            while set(rows[-1]) == {"x"}: rows.pop()
            while all(r[-1] == "x" for r in rows): rows = [r[:-1] for r in rows]
            while all(r[0] == "x" for r in rows): rows = [r[1:] for r in rows]
            out.setdefault(cur, []).append((name, "/".join(rows).replace("x", "#")))
    return out


def room(score):
    """Fewest and most cells for a score."""
    for top, lo, hi in [(6.2, 12, 19), (9, 16, 27), (12, 20, 32), (15.5, 25, 42), (18.5, 33, 50), (21.5, 40, 64), (99, 48, 90)]:
        if score < top:
            return lo, hi


def inner(mask):
    """Cells that no straight piece of the frame ties together, which is what Loopy has to try out."""
    rows = mask.split("/")
    at = lambda x, y: 0 <= y < len(rows) and 0 <= x < len(rows[0]) and rows[y][x] == "."
    return sum(all(at(x + i, y + j) for i in (-1, 0, 1) for j in (-1, 0, 1)) for y in range(len(rows)) for x in range(len(rows[0])) if at(x, y))


def frame(rng, score, motifs, used, rules):
    """An outline as spec options, its cells, and its name."""
    lo, hi = room(score)
    if "loopy" in rules:
        lo, hi = max(12, lo // 2 + 4), min(hi, 36)
    fits = [(n, m) for n, m in motifs if lo <= m.count(".") <= hi and used.get(n, 0) < 2 and ("loopy" not in rules or 2 <= inner(m) <= 16)]
    if "precision" in rules:
        fits = [(n, m) for n, m in fits if any(m.count(".") % k == 0 for k in (3, 4, 5, 6))]
    if fits and rng.random() < 0.75:
        least = min(used.get(n, 0) for n, _ in fits)
        name, mask = rng.choice([f for f in fits if used.get(f[0], 0) == least])
        return ["mask=" + mask, "name=" + name.replace(" ", "_")], mask.count("."), name
    for _ in range(300):
        w, h = rng.randint(4, 10), rng.randint(4, 9)
        if w < h - 1 or w > h + 3:
            continue
        holes = rng.choice([0, 0, 2, 4, 4, 6, 8, 12]) if w * h > 16 else rng.choice([0, 2, 3])
        if holes % 2 and w % 2 == 0: continue
        n = w * h - holes
        if not lo <= n <= hi or holes > w * h * 0.22 or ("loopy" in rules and (w - 2) * (h - 2) > 16):
            continue
        out = ["size=%dx%d" % (w, h)] + (["holes=%d" % holes] if holes else [])
        if holes:
            turn = rng.choice(["", "", "turn", "four"])
            if turn == "four" and holes % 4 or turn == "turn" and holes % 2:
                turn = ""
            if turn: out.append(turn)
        return out, n, ""
    raise RuntimeError("no room")


def pick_rules(rng, main, mates, score, slot):
    """The main rule and enough partners for the score, all of which work together."""
    # A greatest size alone leaves too many answers, however small the pane.
    want = int(main == "maximum") if score < 6.2 else 1 if score < 11 else rng.choice([1, 2]) if score < 15.5 else 2 if score < 20 else rng.choice([2, 3])
    rules = [main] if main else []
    pool = mates[:]
    rng.shuffle(pool)
    # The first partners listed are the plainest, so they come first on easy panes.
    if score < 9:
        pool = sorted(pool, key=lambda r: mates.index(r) + rng.random() * 3)
    if not main:
        want += 1
    for r in pool:
        if want > 0 and r not in rules and not any(clash(r, q) for q in rules):
            rules.append(r)
            want -= 1
    if "minimum" in rules and not {"boxy", "loopy"} & set(rules) and score > 9:
        rules = [r for r in rules if r not in ("rose",)]
        if "solitude" not in rules: rules.append("solitude")
        if "area" not in rules: rules.append("area")
    if not BOUNDS & set(rules) and not ("minimum" in rules):
        for r in rng.sample(["range", "precision", "maximum", "range"], 4):
            if not any(clash(r, q) for q in rules):
                rules.append(r)
                break
        else:
            return None
    if not CLUES & set(rules) and not {"rose", "solitude"} & set(rules):
        for r in rng.sample(["palisade", "compass", "watch", "area"], 4):
            if not any(clash(r, q) for q in rules):
                rules.append(r)
                break
    if "solitude" in rules and not {"area", "palisade", "compass", "poly"} & set(rules):
        r = rng.choice(["palisade", "compass"])
        rules.append(r)
    return rules


def options(rng, rules, n, score):
    """Numbers for each rule, or None when the outline cannot take them."""
    out = []
    size = (3, 6)
    if "precision" in rules:
        fits = [k for k in (3, 4, 5, 6) if n % k == 0 and (k > 3 or n < 26) and (k < 6 or n > 20)]
        if not fits: return None
        k = rng.choice(fits)
        out.append("precision=%d" % k); size = (k, k)
    if "range" in rules:
        size = rng.choice([(2, 4), (3, 4), (2, 5), (3, 5), (3, 6), (4, 6)] if n > 24 else [(2, 4), (3, 4), (3, 5), (2, 5)])
        out.append("range=%d-%d" % size)
    if "maximum" in rules:
        k = rng.choice([3, 4]) if n < 20 else rng.choice([4, 5, 6])
        if "boxy" in rules: k = rng.choice([4, 6, 8, 9])
        size = (2, k)
        out += ["maximum=%d" % k, "sample=2-%d" % k]
    if "minimum" in rules:
        k = rng.choice([3, 4, 4, 5]) if n > 18 else rng.choice([3, 4])
        size = (k, 12 if "boxy" in rules else k + 4)
        out += ["minimum=%d" % k] + ([] if "loopy" in rules else ["sample=%d-%d" % size])
    if "bank" in rules:
        k = rng.choice([4, 4, 5, 3]) if n > 16 else 4
        shapes = rng.sample(SHAPES[k], min(len(SHAPES[k]), 2 if n < 24 else rng.choice([3, 4])))
        if rng.random() < 0.5: shapes.append(rng.choice(SHAPES[3 if k > 3 else 4]))
        size = (min(3, k), max(k, 4) if k == 3 else k)
        out += ["bank=" + ",".join(shapes)]
    if "boxy" in rules:
        out.append("boxy")
        if not {"precision", "range", "maximum", "minimum"} & set(rules):
            size = (2, rng.choice([6, 8, 9, 12] if n > 24 else [4, 6]))
            out.append("sample=%d-%d" % size)
    for r in ("nonboxy", "bricky", "loopy", "match", "mismatch", "sizesep", "mingle"):
        if r in rules: out.append(r)
    if "nonboxy" in rules and size[1] < 3: return None
    if "rose" in rules:
        k = 1 if "loopy" in rules else rng.randint(1, min(3, size[0]) if size[0] > 1 else 1)
        out.append("rose=%d" % k)
    if "solitude" in rules: out.append("solitude=%d" % rng.choice([0, 20, 40] if "area" in rules else [30, 50, 70]))
    per = {"area": (16, 5), "poly": (18, 6), "palisade": (12, 4), "compass": (16, 7), "watch": (14, 6),
        "gemini": (14, 7), "delta": (14, 7), "ineq": (14, 7), "diff": (14, 7)}
    for r in rules:
        if r in per:
            least, most = max(1, n // per[r][0]), max(2, -(-n // per[r][1]))
            if "solitude" in rules and r in ("area", "poly", "palisade", "compass"): least, most = 1, 40
            out.append("%s=%d-%d" % (r, least, most))
    if rng.random() < 0.35 and {"palisade", "compass", "area"} & set(rules): out.append("even")
    return out


def main():
    gen, folder, island = sys.argv[1], sys.argv[2], int(sys.argv[3])
    seed = int(sys.argv[4]) if len(sys.argv) > 4 else 1
    rng = random.Random(island * 1000 + seed)
    motifs = outlines()[island]
    main_rule, mates, lift = ISLANDS[island]
    mates = mates.split()
    top = len(SCORES) - 1
    slots = [(s + lift * (1 - k / top * 0.55), False) for k, s in enumerate(SCORES)] + [(s + lift * 0.45, True) for s in HIDDEN]
    used, sets, made = {}, {}, []
    spec = os.path.join(folder, "%d.spec" % island)
    done = os.path.join(folder, "%d.json" % island)
    # What an earlier run made is kept, and only the missing slots are filled.
    if os.path.exists(done):
        for line in open(done):
            pane = json.loads(line)
            made.append(pane)
            used[pane.get("name", "")] = used.get(pane.get("name", ""), 0) + 1
    have = {int(p["id"].split("-")[1]) for p in made}
    for slot, (score, hidden) in enumerate(slots):
        if slot in have: continue
        best, start = None, time.time()
        for tries in range(60):
            rules = pick_rules(rng, main_rule, mates, score, slot)
            if not rules: continue
            key = " ".join(sorted(rules))
            if sets.get(key, 0) > (3 if score < 7 else 1) and tries < 25: continue
            frame_, n, name = frame(rng, score, motifs, used, rules)
            opts = options(rng, rules, n, score)
            if not opts: continue
            line = "%d-%d %d %s tier=2 target=%.1f %s" % (island, slot, island, " ".join(frame_ + opts), score, "hidden" if hidden else "")
            open(spec, "w").write(line + "\n")
            secs = 4 if n < 28 else 8 if n < 48 else 13
            run = subprocess.run([gen, spec, "%d-%d" % (island, slot), str(secs), str(seed * 100 + tries)], capture_output=True, text=True)
            found = re.search(r"cost=([\d.]+) score=([\d.]+)", run.stderr)
            if not run.stdout or not found: continue
            off = abs(float(found[2]) - score)
            dull = float(found[1]) - off
            pane = json.loads(run.stdout)
            rank = dull + max(0, off - 1.5) * 0.6
            if best is None or rank < best[0]:
                best = (rank, pane, name, key, line)
            spent = time.time() - start
            if rank < 1.6 or (spent > 90 and best[0] < 2.6) or spent > 240: break
        if best is None or best[0] > 3.2:
            print("island %d slot %d: nothing good (%s)" % (island, slot, best and round(best[0], 1)), flush=True)
            continue
        _, pane, name, key, line = best
        used[name] = used.get(name, 0) + 1
        sets[key] = sets.get(key, 0) + 1
        pane["spec"] = line.split(" ", 2)[2].strip()
        made.append(pane)
        print("%d-%d %s score %.1f of %.1f, rank %.2f, %d cells" % (island, slot, key, pane["score"], score, best[0], sum(r.count(".") for r in pane["rows"])), flush=True)
        with open(done + ".new", "w") as f:
            f.write("\n".join(json.dumps(p, separators=(",", ":")) for p in made) + "\n")
    if os.path.exists(done + ".new"): os.replace(done + ".new", done)


if __name__ == "__main__":
    main()
