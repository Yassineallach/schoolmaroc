# OPERAND: Balance

How OPERAND's balance is measured, the criteria an item must meet to count as **balanced** in
`docs/04-checklist.md`, and what was changed because of the measurements.

**Limits.** Every number here comes from a scripted player (the smart bot, `godot/tests/smart_bot.gd`),
not from people playing. The bot sees every hidden digit, never forgets, and plays greedily, so it
cannot feel information, memory or planning effects. Items whose effect it cannot feel are marked
*unmeasured*, not balanced. Sample sizes are small (4–10 seeds per one-Challenge measurement, 6–16
runs per whole-run measurement), so differences of under about half an Ante are noise. Human playtesting is
still needed. This pass only shows that nothing is wildly off for a consistent player.

## Tools

| Script | Measures | Output (`balance/`) |
|---|---|---|
| `tests/balance_relics.gd` | One Minor Challenge at Ante 3 with and without an item, every Play used; `SCENARIO=rich` adds coatings, marks and pending digits for situational Relics; `KIND=tool\|anomaly\|cell` measures those items | `relics_*.json`, `tools.json`, `anomalies.json`, `cells.json` |
| `tests/balance_runs.gd` | Whole runs with the smart bot, with and without an item (`MODE=relics`, `theorem:`/`lemma:` ids), per Rule Variant (`MODE=bags`) or per Rigor level (`MODE=rigor`) | `relics_fullrun_*.json`, `theorems.json`, `lemmas.json`, `bags.json`, `rigor.json` |
| `tests/balance_bosses.gd` | The Boss Challenge with the Boss rule on and off on the same grid (bans, Plays, Rewrites and digits undone for "off"), Hands at level 2–3 | `bosses.json` |
| `tests/balance_hands.gd` | Over 60 grids, how often each Pattern and Form can be scored by some correct fill of a line | `hands.json` |
| `tests/_curve.gd`, `tests/_pot.gd` | Requirement curves and what the bot can score per Ante | `curve.json` |
| `tools/balance-report.mjs` | Applies the criteria below to `balance/*.json` and writes `catalog/balance.json` | |

Copy the `user://` outputs into `balance/` and run `node tools/balance-report.mjs`, then `node tools/build-catalog.mjs`.

## Criteria

| Category | Balanced when |
|---|---|
| Relics, one Challenge | V = (score lift − 1) + 0.09 × extra $ per Challenge. V ÷ cost is within ×3 of the median for its rarity (medians over Relics with a measurable effect). |
| Relics that grow, expire, pay later or change rules | Whole runs: mean Ante reached with the Relic minus without is inside [−1, +1.5] and not exactly 0. |
| Patterns and Forms | No hand that is clearly rarer (reach lower by over 0.05) is worth less, and the hand is reachable at all. |
| Upgrades (Planets, Moons) | Their hand is balanced and no clearly more reachable hand gains more per level. |
| Theorems, Lemmas | Whole runs, as for growing Relics. |
| Tools, special cells | One Challenge: 0.02 ≤ V ≤ 1. |
| Anomalies | One Challenge: −0.5 ≤ V ≤ 1 and \|V\| ≥ 0.02 (they are trades). |
| Rule Variants | Whole runs: mean Ante within ±1.5 of the standard Bag. |
| Bosses | effective = requirement factor ÷ score kept + 0.02 × $ lost. It does not help the player (≥ 0.99), is at most 3.5, has a measurable effect (≥ 1.02), and the catalog difficulty equals its measured tier (1: < 1.2, 2: < 1.5, 3: < 2.2, 4: < 3, 5: ≥ 3). |
| Rigor | Each level is at least as hard as the one before (mean Ante not higher by more than 0.3). |
| Requirement curve | The bot wins some runs and its losses spread over the Antes instead of piling up early. |
| Packs | Whole runs with one free Pack of that kind (through the Lemma that opens it): as for Lemmas. |
| Trials | Whole runs: mean Ante at least 2 (not hopeless) and at most 1.5 above a standard run (not a shortcut). Harder Trials are by design. |
| Achievements, most Systems | Not a balance question (n/a). |
| Stickers, economy, shop and rarity systems | Not measured on their own yet (unmeasured). |

## Results and changes

RESULTS_PLACEHOLDER
