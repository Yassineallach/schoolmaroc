"""Turns what plan.py made into data/isles/<island>.json: sorted by score and numbered.

Usage: collect.py <folder with <island>.json> [drop]
Panes that repeat another one, or share its five-digit number, are reported. With "drop"
they are also taken out of the folder, so that the next run of plan.py replaces them.
"""
import hashlib, json, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
DATA = os.path.join(HERE, "../../data")
VISIBLE, HIDDEN = 26, 2
CELL = ("symbol", "area", "poly", "palisade", "compass")


def plain(v):
    if isinstance(v, list): return "[%s]" % ",".join(sorted(map(plain, v)))
    if isinstance(v, dict): return "{%s}" % ",".join(k + ":" + plain(v[k]) for k in sorted(v))
    if isinstance(v, bool): return str(v).lower()
    return str(int(v)) if isinstance(v, (int, float)) else str(v)


def number(p):
    """The same as Pane.number in the game."""
    text = "/".join(p["rows"]) + plain(p["rules"]) + plain(p["clues"])
    return 10000 + int(hashlib.md5(text.encode()).hexdigest()[:8], 16) % 90000


def answer(p):
    """The answer in whichever turn or mirror image reads first, whatever its letters."""
    best = None
    grid = [list(r) for r in p["solution"]]
    for _ in range(2):
        for _ in range(4):
            names = {"#": "#"}
            text = "/".join("".join(names.setdefault(c, chr(64 + len(names))) for c in row) for row in grid)
            best = text if best is None or text < best else best
            grid = [list(r) for r in zip(*grid[::-1])]
        grid = [r[::-1] for r in grid]
    return best


def main():
    folder, drop = sys.argv[1], len(sys.argv) > 2
    numbers, answers, total = {}, {}, 0
    for p in json.load(open(os.path.join(DATA, "levels.json"))):
        numbers[number(p)] = answers[answer(p)] = p["id"]
    os.makedirs(os.path.join(DATA, "isles"), exist_ok=True)
    for island in range(7, 41):
        path = os.path.join(folder, "%d.json" % island)
        if not os.path.exists(path):
            print("island %d is missing" % island)
            continue
        kept = []
        for p in map(json.loads, open(path)):
            spots = [(c["x"], c["y"]) for c in p["clues"] if c["t"] in CELL]
            if len(set(spots)) < len(spots):
                print("%s has two clues in one cell" % p["id"])
                continue
            twin = numbers.get(number(p)) or answers.get(answer(p))
            if twin:
                print("%s is too much like %s" % (p["id"], twin))
                continue
            numbers[number(p)] = answers[answer(p)] = p["id"]
            kept.append(p)
        if drop:
            with open(path, "w") as f: f.write("".join(json.dumps(p, separators=(",", ":")) + "\n" for p in kept))
        out = []
        for hidden, most in ((False, VISIBLE), (True, HIDDEN)):
            group = sorted((p for p in kept if p["hidden"] == hidden), key=lambda p: p["score"])
            if len(group) != most: print("island %d has %d of %d %s panes" % (island, len(group), most, "hidden" if hidden else "visible"))
            for k, p in enumerate(group):
                q = {k2: v for k2, v in p.items() if k2 != "spec"}
                out.append({**q, "id": "%d-%s%d" % (island, "h" if hidden else "", k + 1)})
        total += len(out)
        with open(os.path.join(DATA, "isles/%d.json" % island), "w") as f:
            f.write("[\n" + ",\n".join(json.dumps(p, separators=(",", ":")) for p in out) + "\n]\n")
    print("%d panes on the new islands" % total)


if __name__ == "__main__":
    main()
