"""What makes a pane worth keeping: a path a person can follow, and an idea they can see."""

CELL = ("symbol", "area", "poly", "palisade", "compass")
EDGE = ("gemini", "delta", "ineq", "diff")
TURNS = {
    "half": lambda x, y, w, h: (w - x, h - y), "mirror": lambda x, y, w, h: (w - x, y),
    "flip": lambda x, y, w, h: (x, h - y), "turn": lambda x, y, w, h: (h - y, x), "corner": lambda x, y, w, h: (y, x),
}


def spots(p):
    """The middle of every clue, in half cells."""
    out = set()
    for c in p["clues"]:
        x, y = 2 * c["x"], 2 * c["y"]
        if c["t"] in CELL: x, y = x + 1, y + 1
        elif c["t"] in EDGE: x, y = (x + 2, y + 1) if c["d"] == 0 else (x + 1, y + 2)
        out.add((x, y))
    return out


def pattern(p):
    """How the places of the clues repeat, or None."""
    s = spots(p)
    w, h = 2 * len(p["rows"][0]), 2 * len(p["rows"])
    for name, f in TURNS.items():
        if name in ("turn", "corner") and w != h: continue
        if len(s) > 1 and all(f(x, y, w, h) in s for x, y in s): return name
    return None


def glass(p):
    return sum(r.count(".") for r in p["rows"])


def kinds(p):
    """Rules and kinds of clue to keep in mind. Symbols belong to their rule."""
    return len({r["t"] for r in p["rules"]} | {c["t"] for c in p["clues"]} - {"symbol"})


def alike(p):
    said = {(c["t"], str(c.get("n")), c.get("shape"), str(sorted(c.get("reach", [])))) for c in p["clues"] if c["t"] not in ("symbol", "gemini", "delta", "ineq")}
    return len(p["clues"]) > 2 and len(said) == 1


def sparse(p):
    return len(p["clues"]) <= max(2, glass(p) / 9)


def ideas(p):
    out = [pattern(p)] if pattern(p) else []
    if alike(p): out.append("alike")
    if sparse(p): out.append("few")
    return out


def crowded(p):
    return sum(c["t"] != "symbol" for c in p["clues"]) > .38 * glass(p)


def fair(w):
    """Whether a person can get through, by what walk.py found."""
    return w["done"] == 1 and w["ifs"] <= max(1, min(5, w["load"] / 14)) and w["wide"] <= 32
