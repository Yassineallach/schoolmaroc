#!/usr/bin/env python3
"""Puts what design.py made into data. Usage: arrange.py <gen> <out dir> [drop]

Every pane gets its effort as score, and the panes of an island follow the climb of design.py.
Panes that repeat another one, are crowded or take no thought are reported. With "drop" they leave the folder too, so that the next
run of design.py replaces them. Panes of islands 1 to 6 are read from <out dir>/first.json, by id.
"""
import collections, json, os, sys

import collect, design, judge, walk


def save(path, panes):
    with open(path, "w") as f:
        f.write("[\n" + ",\n".join(json.dumps(p, separators=(",", ":")) for p in panes) + "\n]\n")


def main():
    gen, folder, drop = sys.argv[1], sys.argv[2], len(sys.argv) > 3
    first = os.path.join(folder, "first.json")
    new = {p["id"]: p for p in map(json.loads, open(first))} if os.path.exists(first) else {}
    game = [new.get(p["id"], p) for i in range(1, 7) for p in walk.panes(i)]
    full = True
    for island in range(7, 41):
        path = os.path.join(folder, "%d.json" % island)
        made = {p["slot"]: p for p in map(json.loads, open(path))} if os.path.exists(path) else {}
        lost = [k for k in range(len(design.slots(island))) if k not in made]
        if lost: full = False; print("island %d lacks %s" % (island, lost))
        for k in sorted(made):
            hidden = k >= len(design.CLIMB)
            game.append({**made[k], "hidden": hidden, "id": "%d-%s%d" % (island, "h" if hidden else "", k + 1 - (len(design.CLIMB) if hidden else 0))})
    numbers, answers, names, bad = {}, {}, collections.Counter(), set()
    for p in game:
        for book, key in ((numbers, collect.number(p)), (answers, collect.answer(p))):
            if key in book: print("%s repeats %s" % (p["id"], book[key])); bad.add(p["id"])
            book.setdefault(key, p["id"])
        if p.get("name"): names[p["island"], p["name"]] += 1
    print("names used more than twice on an island:", [k for k, n in names.items() if n > 2])
    weak = [p["id"] for p in game if int(p["island"]) > 6 and (judge.crowded(p) or (p["load"] < 1 and p["slot"] > 1))]
    print("crowded or empty:", weak)
    bad.update(weak)
    if drop:
        for island in range(7, 41):
            path = os.path.join(folder, "%d.json" % island)
            keep = [p for p in map(json.loads, open(path)) if "%d-%s%d" % (island, "h" if p["slot"] >= 26 else "", p["slot"] % 26 + 1) not in bad]
            with open(path, "w") as f: f.write("".join(json.dumps(p, separators=(",", ":")) + "\n" for p in keep))
        return
    found = walk.walk(gen, game)
    print("unfair:", [p["id"] for p in game if not judge.fair(found[p["id"]])])
    if not full or bad: return
    out = []
    for p in game:
        q = {k: v for k, v in p.items() if k not in ("spec", "slot", "was", "load")}
        out.append({**q, "score": round(found[p["id"]]["load"], 1)})
    save(os.path.join(walk.DATA, "levels.json"), [p for p in out if int(p["island"]) < 7])
    for i in range(7, 41): save(os.path.join(walk.DATA, "isles/%d.json" % i), [p for p in out if p["island"] == str(i)])
    print("%d panes written" % len(out))


if __name__ == "__main__":
    main()
