# OPERAND

A mathematical roguelike played on a Kakuro-style grid: fill lines with number tiles, pick the operators, hit the target, and score by *how* you solved it.

Current phase: **design complete (Phases 1–2); engine not started.**

| Document | Contents |
|---|---|
| [docs/01-analysis.md](docs/01-analysis.md) | Reference system inventory, what carries over, what doesn't and why |
| [docs/02-design.md](docs/02-design.md) | Game design: grid, expression rules, hands, scoring, economy, architecture, open issues, milestones |
| [docs/03-catalog.md](docs/03-catalog.md) | Master adaptation catalog: every item, reference vs OPERAND (generated) |
| [docs/04-checklist.md](docs/04-checklist.md) | Progress by category (generated, never hand-edited) |

Commands:

```sh
node tools/build-catalog.mjs   # regenerate catalog and checklist from catalog/*.mjs
node tools/solvability.mjs     # how often a random 8-tile hand can solve a line
```
