# OPERAND

A mathematical roguelike played on a Kakuro-style grid: fill lines with number tiles, pick the operators, hit the target, and score by *how* you solved it.

Platform: **Godot 4.7, Android** (portrait, touch). Current phase: **M1 core started**: expression evaluator and hand detection implemented and tested headless.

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
node tools/verify-reference.mjs <path/to/reference/game.lua>   # check catalog against the reference (file stays outside the repo)
godot --headless --path godot --script res://tests/run_tests.gd   # core logic tests
```

Run order after changing content: `verify-reference` (if the reference is available) → `build-catalog` → Godot tests → `build-catalog` again to pick up test coverage.
