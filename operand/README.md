# OPERAND

A mathematical roguelike played on a Kakuro-style grid: write digits into the lines; the game finds the operators that hit each target and picks the best-scoring way, then scores the hand your digits made.

Platform: **Godot 4.7, Android** (landscape, touch). No cards: players write digits straight into the grid. Current phase: **M1 core started**: expression evaluator and hand detection implemented and tested headless.

| Document | Contents |
|---|---|
| [docs/01-analysis.md](docs/01-analysis.md) | Reference system inventory, what carries over, what doesn't and why |
| [docs/02-design.md](docs/02-design.md) | Game design: grid, expression rules, hands, scoring, economy, architecture, open issues, milestones |
| [docs/03-catalog.md](docs/03-catalog.md) | Master adaptation catalog: every item, reference vs OPERAND (generated) |
| [docs/04-checklist.md](docs/04-checklist.md) | Progress by category (generated, never hand-edited) |
| [docs/11-ads.md](docs/11-ads.md) | Ads: IDs, limits, Android build steps, AdMob and Play checklists |

Commands:

```sh
node tools/build-catalog.mjs   # regenerate catalog and checklist from catalog/*.mjs
node tools/verify-reference.mjs <reference folder>   # check catalog against the reference .lua files (kept outside the repo)
godot --headless --path godot --script res://tests/run_tests.gd   # core logic tests
```

Run order after changing content: `verify-reference` (if the reference is available) → `build-catalog` → Godot tests → `build-catalog` again to pick up test coverage.

## UI

`godot/ui/` builds the whole interface in code: `kit.gd` (palette, theme, widgets), `token_view.gd`
(drawn grid cells, Relic medallions, Upgrade orbs, Rule Variant emblems and Challenge coins, with
bob, scoring pulse and drag), `background.gdshader` (animated background) and `main.gd` (grid,
keypad, sidebar line readout, screens, overlays and step-by-step scoring playback).
Screenshots of every screen: `xvfb-run godot --path godot res://tests/ui_shots.tscn -- <out dir>`.
The font is Pixelify Sans, SIL Open Font License 1.1 (`godot/fonts/OFL.txt`).
