#!/usr/bin/env python3
"""How a person gets through each pane. Usage: walk.py <gen> [island ...]   prints a table.

done    solved by looking at one piece at a time
first   options to look through before the first certain line
wide    the most options at any step, where a guess ahead counts four times
ifs     guesses ahead
load    all of it together
"""
import json, os, subprocess, sys, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
DATA = os.path.join(HERE, "../../data")
FIELDS = "done first wide widest looks ifs easy leap load options".split()


def line(p):
    """A finished pane as one line for gen."""
    rows = p["rows"]
    w = max(map(len, rows))
    at, n = {}, 0
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if c == ".": at[x, y] = n; n += 1
    out = [p["id"], "0", "mask=" + "/".join(r.ljust(w, "#") for r in rows)]
    for r in p["rules"]:
        t = r["t"]
        if t == "range": out.append("range=%d-%d" % (r["lo"], r["hi"]))
        elif t == "bank": out.append("bank=" + ",".join(r["shapes"]))
        elif t == "rose": out.append("rose=1")
        elif t == "solitude": out.append("solitude=0")
        elif "n" in r: out.append("%s=%d" % (t, r["n"]))
        else: out.append(t)
    corner = [(x, y) for y in range(1, len(rows)) for x in range(1, w) if all((x - i, y - j) in at for i in (0, 1) for j in (0, 1))]
    given = []
    for c in p["clues"]:
        t, x, y = c["t"], c["x"], c["y"]
        a, b, v = at.get((x, y), 0), 0, c.get("n", 0)
        if t == "watch": a = corner.index((x, y))
        elif t == "poly": v = c["shape"]
        elif t == "compass": v = sum((255 if k < 0 else k) << 8 * d for d, k in enumerate(c["reach"]))
        if t == "compass" and v >= 1 << 31: v -= 1 << 32
        elif "d" in c:
            b = at[x + (c["d"] == 0), y + (c["d"] == 1)]
            if t == "ineq" and v < 0: a, b = b, a
            if t == "ineq": v = 0
        given.append("%s:%d:%d:%s" % (t, a, b, v))
    return " ".join(out) + " given=" + ",".join(given)


def walk(gen, panes, jobs=4):
    """The figures for each pane, by id."""
    lines = [line(p) for p in panes]
    runs, out = [], {}
    for k in range(jobs):
        f = tempfile.NamedTemporaryFile("w", suffix=".txt", delete=False)
        f.write("\n".join(lines[k::jobs]) + "\n"); f.close()
        runs.append((f.name, subprocess.Popen([gen, "walk", f.name], stdout=subprocess.PIPE, text=True)))
    for name, run in runs:
        for row in run.communicate()[0].splitlines():
            v = row.split()
            out[v[0]] = dict(zip(FIELDS, map(float, v[1:])))
        os.remove(name)
    return out


def panes(island):
    path = "isles/%d.json" % island if island > 6 else "levels.json"
    return [p for p in json.load(open(os.path.join(DATA, path))) if p["island"] == str(island)]


if __name__ == "__main__":
    chosen = [int(a) for a in sys.argv[2:]] or range(1, 41)
    all_ = [p for i in chosen for p in panes(i)]
    found = walk(sys.argv[1], all_)
    print("pane    score", *("%7s" % f for f in FIELDS))
    for p in all_:
        print("%-7s %5.1f" % (p["id"], p["score"]), *("%7g" % found[p["id"]][f] for f in FIELDS) if p["id"] in found else ("-",))
