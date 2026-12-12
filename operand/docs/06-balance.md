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

### 0.37.0: re-measured on the area grid

In 0.37.0 each Ante's grid is a 9×9 grid revealed area by area (docs/02-design.md §4). That
changes what the bot can choose from, so most measurements were taken again:

- **Area size.** With 6 open lines per Challenge the bot's runs were about one Ante harder than
  on the old whole grid (mean Ante 5.81, 1 win in 16). 8 open lines match the old difficulty
  (6.56, 3 wins in 16), and 10 is easier (7.25, 5 wins). The area is 8 lines, and the
  requirement curve is unchanged.
- **Measured again on the new grid:**
  - every Relic in one Challenge (and the rich scenario for situational ones)
  - Bosses, Rigor, Rule Variants, Theorems, Trials, and Pattern/Form reach
- **Still from 0.36.0 (old grid):** Lemmas, Packs (through Lemmas), Tools, Anomalies, special
  cells, and the whole-run Relic re-checks. The area size was chosen so whole runs match the old
  difficulty, but these numbers are older.
- **Rigor** now gets harder at every level (mean Ante 6.13 at Rigor 1 down to 3.75 at Rigor 7–8),
  without the old floor effect.
- **Hands:** the ordering still holds, now with a clearer gap between Primes (52%) and Step (43%).
- **Retuned:**
  - Leverage: +150 → +120 Chips
  - Subtrahend: +4 → +6 Mult per −
  - Prime Echo: now retriggers prime digits twice
  - Purist Rules: ×2 → ×1.5 (+1.63 Antes over 16 runs)
  - Monolith: its Zero Generator no longer has the Inverse finish, so it takes a slot (+1.69 → +1.32)
  - Bosses re-rated to their measured tier: Purist and Repeater 1, Obelus 3, Ordinal 2
- **Fixed:** runs with fewer than 6 allowed digits (Binary Rules) hung while generating a 9×9 grid.
  They now use the small layouts, and when one runs out the Ante continues in a fresh grid.
- **Re-checked with 16 runs** because their 6-run baseline (5.33) was low:
  - in range: Addition, Merchant, Non-Perishable, Medusa, Fragile, Deep Regression
  - inside the noise: Eight Pending and Alloy (12 seeds)
- Measurements from 0.36.0 are kept in `balance/v036/` for comparison.

**Summary (0.37.0):** 341 of 414 applicable items meet their criterion, and 3 are measured out of
band (Isotope, Echo, Negative Balance, unchanged from 0.36.0). 70 are unmeasured because the bot
cannot feel them, and 39 are not balance questions.

**Summary (0.36.0):** 340 of 414 applicable items meet their criterion, 3 are measured out of band
(Isotope, Echo, Negative Balance), and 71 are unmeasured because the bot cannot feel them. 39
(Achievements and most Systems) are not balance questions.

Per-item verdicts and numbers are in `catalog/balance.json`; the counts per category are in
`docs/04-checklist.md` (Balanced column). The raw measurements are in `balance/`.

### Requirement curve

The old curve (600 → 45,000) gave the bot 1 win in 16 runs, with most runs over by Ante 2–3.
Five curves were tried at 16 runs each. The adopted one, `[300, 800, 1800, 3500, 6000, 9000, 12500, 17000]`,
gives 4 wins in 16 with a median Ante of 7 and losses spread over Antes 4–8.

### Hands

- **Simple** could never be scored: no grid layout has a 2-cell line. It now means "plus and
  minus only, both used" (10 × 1, +10/+1 per level), reachable on about 59% of lines, between
  Mixed (96%) and All Plus (48%).
- **Step** was rarer than **Primes** but worth less. Their values and ranks swapped (Step 50 × 5,
  Primes 40 × 4). They are now within sampling error of each other (50% vs 49%).

### Relics

The one-Challenge medians of V per $ are about 0.09 (common), 0.035 (uncommon) and 0.10 (rare).
Uncommon Relics are weaker per $ than commons, mostly because many are conditional.

Changes, all re-measured afterwards:

| Relic | Before | After |
|---|---|---|
| Factor, Summand | +3 Mult per × / + | +5 |
| Runner | +12 Mult, contains a Run | +16 |
| Successor | +12 Mult (same rule as Runner) | +20, only when the line scores as a Run |
| Gilt Edge | $4 per Gilded cell | $6 |
| Nine Pending | ×1.5 per pending 9 | ×2.25 |
| Prime Hunter | ×1.5 | ×2.5 |
| Plus Stone | 1 in 2: ×1.75 | 1 in 2: ×2.5 |
| Cross Product | ×1.25 per junction | ×2 |
| Exact Change | $1 per junction | $2 |
| Qualification | ×3 with 4+ special cells (+2.5 Antes) | needs 6+ (+0.31) |
| Absorb Coating | ×0.1 per coated cell (+2.0 Antes) | ×0.05 (−0.57) |
| Absorption | Mult = 2× sell value (+3.2 Antes) | 1× (+0.62) |
| Replication | ×0.25 per special cell (+2.2 Antes) | ×0.1 (+0.25) |
| Null Set | ×1 per empty slot (−1.75 Antes: the bot fills its slots) | at least ×1.5 (−0.06) |
| Zero Generator | Zero cell each Challenge (−1.75 Antes; the cells break Patterns) | also +3 Mult per Zero cell on the grid (−0.18) |
| Breadth | +2 Rewrites, −1 Play (−2.3 Antes) | also $1 per unused Rewrite (−0.31) |
| Scratchpad | +1 Rewrite (−1.44 Antes: the bot rarely needs Rewrites) | also $1 per unused Rewrite (−0.37) |
| Perfect Square | +4 Chips per 4-cell line (−1.07 Antes) | +10 (−0.19) |

Still out of band: **Isotope** (×3 for $4) is kept as it is. It only appears after Half-Life
decays, and that gate is what balances it; the per-$ measure cannot see the gate. **Echo** (−1.19 Antes) retriggers
pending-digit effects, which the bot rarely sets up. **Negative Balance** (−1.44 Antes over 16 runs) lets
the bot spend into debt, which costs it interest. A player who doesn't overspend would not pay that, so it is left unchanged for playtesting. A Relic the
bot gets nothing from costs it about 1.2–1.4 Antes, because it takes a slot the bot would fill with another Relic.

### Bosses

The first comparison was wrong. "Boss off" was set after the Challenge had started, so set-up
rules (operator bans, 1 Play, no Rewrites, a banned digit) applied in both runs. Then the grid
differed between the two runs. The final measurement uses the same grid, 10 seeds and Hands at
level 2–3.

- Most Bosses are mild for the bot: 26 of 36 measure an effective difficulty under 1.2. The
  catalog difficulty (documentation only; the game never reads it) was set to the measured tier
  for every measured Boss.
- **The Eraser** helped the player (0.95): its new targets gave the bot fresh options. The new
  targets now stay hidden until their line is full (1.09).
- **The Inverter** helped the player (0.98): All Plus got All Divide's bonus. Each pure Form now
  scores as the next more common one (1.03).
- 12 Bosses have no measurable effect on the bot and stay *unmeasured*: information (Fog, Mask,
  Permutation), operator and digit bans the bot routes around (Integer, Absolute, Abstainer,
  Shackle), line rules it always meets (Purist, Prime Master, Repeater), and Rewrite/pending-digit
  rules it never relies on (Drought, Recurrence). For a player who plans ahead they may matter more;
  operator bans in particular look too weak and need human playtesting.

### Theorems, Lemmas, Packs

- **Tool Monopoly** (Tools 4× as common) crowded Relics out of the shop: −1.75 Antes over 16 runs.
  It now keeps Tool Supply's 2× rate and makes Tools $1 cheaper (−1.0).
- **Regression** was measured unfairly at the start of a run, where −1 Ante does nothing. It is
  now redeemed when Ante 3 begins in the measurement (−0.38). Sky Survey and Power Set were
  within the band at 16 runs.
- Theorems and Lemmas with exactly no effect on the bot's runs stay *unmeasured*.
- A free Pack of each kind changed the bot's runs by −0.83 to +0.5 Antes. The bot takes the first
  choice, so this only shows that no Pack is broken.

### Tools, Anomalies, special cells

- **Doubling Time** (max +$20) and **Annihilate** (+$20) were worth more than a doubled Challenge.
  They now pay at most $8 and $10.
- The bot first used Tools on the first valid target. It now tries up to 12 targets on a copy of
  the run and keeps the best. A held-digit scenario covers Iron, Gilded and the Tools that make them.
- Tools that edit written digits (Double, Halve, Complement, Increment, Decrement), copy or recall
  items, and marks that create items when held stay *unmeasured*. Stickers are not measured on
  their own.

### Rule Variants, Rigor, Trials

- **Composite Rules** (only 1, 4, 6, 8, 9) cost 2.8 Antes. It now keeps 2 (no odd primes)
  and costs 1.2. Every other Bag is within ±1.5 Antes of the standard Bag.
- Rigor gets harder level by level up to Rigor 3. From Rigor 3 to 8 the bot reaches Ante 3.5–3.75
  at every level, a floor effect: its runs already end before the later Rigor rules matter.
- Trials: **Six Rewrites**, **Absorption Edge** and **Monolith** were 2.2–3.2 Antes easier than a
  standard run. Six Rewrites had nothing standing in for the reference's smaller hand. Each now
  has 3 Plays per round, and all three are within 1.5 Antes of a standard run. The hardest Trials
  (Needle 2.5, Omelette 2.7) still clear Ante 2 on average.

### What is left

Everything marked *unmeasured* or *out* in `catalog/balance.json`. The main gaps are effects
the bot cannot feel (information, planning, pending digits) and the systems not measured on their
own (economy, shop, rarity, endless). Human playtesting is the next step.
