# Phase 2: Game Design Document: OPERAND

## 1. Pitch

OPERAND is a mathematical roguelike played directly on a Kakuro-style grid. **There are no cards.** You tap a cell and write digits with the keypad; the game finds the operators between them that hit the line's target, picking the highest-scoring combination. Any correct expression clears the line; **how** you solve it decides the score. Repeated digits, distinct digits, sequences, primes, pure multiplication or a line using all four operators each form a different scoring combination. Between Challenges you buy Relics, Upgrades, Tools and Theorems that make particular kinds of solution worth far more.

> **Interaction model (current).** The first prototype drew number tiles from a bag into a hand. That model was removed: no hand, no bag, no drawing, no discarding, no card-based number selection. The strategic layer of the reference is kept, re-expressed through the grid:
> Jokers → **Relics**, Planets → **Upgrades** (Planets level a Pattern, Moons a Form), Vouchers → **Theorems**, Tarot → **Tools**, Spectral → **Anomalies**, Decks → **Rule Variants**, Blinds → **Challenges** (Minor, Major), Boss Blinds → **Bosses**. Discards become **Rewrites** (give an unplayed line a new target) and held cards become **pending digits** (written but not yet submitted). Internal ids keep their old names (`modifiers`, `bags`, `blind`) so saves and tests stay stable.

**Pillars**

1. **Every point comes from real maths.** A line scores only if its expression evaluates exactly to the target.
2. **Solving is easy; solving well is the game.** Every target is built from a hidden fill of allowed digits, so a solution always exists. The decision is which digits to write: the game picks the operators, so the digits decide which combinations are possible and how strong the best one is.
3. **The grid remembers.** Crossing lines share cells, and one grid lasts the whole Ante, so every line you play constrains the lines that cross it, in this Challenge and the next ones, and can also feed them.
4. **Data-driven content.** Every hand, modifier, boss and item is a data entry with hook handlers.

## 2. Vocabulary

| OPERAND | Role | Reference equivalent |
|---|---|---|
| Cell / digit | A grid square and the number 1–9 written in it | Playing card |
| Allowed digits | Digits the keypad can write (1–9 by default; Rule Variants and Bosses restrict them) | Deck contents |
| Grid | The Challenge's puzzle board | — |
| Line | A horizontal or vertical run of 2–5 cells with a target | — |
| Play | Submit a completed, on-target line for scoring | Hand played |
| Rewrite | Give an unplayed line a new, still reachable target | Discard |
| Pending digit | Written but not yet submitted; feeds "held" effects | Card held in hand |
| Junction | A cell locked by a crossing line submitted earlier | — |
| Special cell | A cell with a Coating, Finish or Mark; the digit written there takes it on | Enhanced / edition / sealed card |
| Pattern / Form | Two axes of a line's scoring combination | Poker hand |
| Relic | Passive scoring piece, 5 slots, order matters | Joker |
| Upgrade (Planet / Moon) | Level up a Pattern / Form | Planet |
| Tool | Consumable acting on cells, digits or the run | Tarot |
| Anomaly | Powerful consumable | Spectral |
| Theorem | Permanent run upgrade | Voucher |
| Rule Variant | Starting rules for a run | Deck |
| Challenge (Minor, Major) / Boss | One grid with a score requirement | Small / Big / Boss Blind |
| Lemma | Skip-Challenge reward | Tag |
| Rigor | Difficulty level | Stake |
| Prime digit | 2, 3, 5, 7: the special digit group | Face card |

## 3. Run structure

- A run is **8 Antes**. Each Ante has a **Minor Challenge**, a **Major Challenge** and a **Boss**. Winning Ante 8 wins the run; **Endless** continues afterwards.
- **One grid per Ante.** The Ante's three Challenges play on the same grid in turn. Each Challenge has a **score requirement** and 4 Plays, and ends the moment the score is reached. The lines you leave, and the digits you locked in, carry over to the next Challenge, so ending early never wastes the grid: every line you spend, and every crossing you fix, shapes the Challenges still to come, Boss included. Running out of Plays, or out of grid lines, before the score is a loss.
- Minor and Major Challenges may be **skipped** for a Lemma. Bosses cannot be skipped.
- After each Challenge: **cash out**, then the **shop**.
- At Challenge start the grid is generated from the round's allowed digits and operators, so every target is reachable; 1 special cell on Ante 1, one more every 2 Antes (max 4).

**Requirement curve** (base, Rigor 1): Ante 1–8 = 600, 3,000, 7,000, 12,000, 18,000, 25,000, 34,000, 45,000. Tuned with `tests/balance_sim.gd`: with hand-making clues, a line from the hidden answers scores about 250 at Ante 1 and the best possible line about 1,400, so Ante 1 passes with four ordinary lines or one strong one, and from Ante 2 a strong player needs about 1–3 lines per Challenge and 3–4 for Bosses. Small ×1, Big ×1.5, Boss ×2 (some bosses override this). Endless uses ×1.6 per Ante after 8. These numbers are starting values for the balance pass (§15).

**Defaults per round:** 4 Plays, 3 Rewrites (both reset each Challenge), 5 Relic slots, 2 consumable slots, starting money $4. Unused Plays pay $1 each at cash out.

## 4. The grid

- **One grid per Ante, revealed area by area.** An Ante's grid is a 9×9 layout with 23–31 lines of 3 or 4 cells, so every line can make a hand (Patterns need 3+ cells). Only part of it is in play: the rest stays in fog, so the player never sees the grid's size or edge.
- **The area.** Each Challenge starts with 8 open lines (measured with the balance bot: 6 made runs about one Ante harder than the old whole grid, 8 matches it, 10 is easier): the lines carried over unplayed from the last Challenge, plus new ones (at least 2). Every new line crosses a line already revealed, preferring lines that cross a played line, so its junction digit is the player's own earlier answer. Junction choices made early shape the lines that come later.
- **Growing.** Whenever the open lines fall below the Plays left (extra Plays from Theorems or Relics), more lines grow from the edge of the area, so a Challenge never runs out of lines. If an Ante uses up a whole grid, it continues in a fresh one.
- **Clearing the area** (every open line played) is what "completing the grid" means for Completionist and the Completed Proof achievement. It needs more Plays than the 8 open lines, so it stays rare.
- **On screen** the grid sits in a fixed frame filled with fog. A camera eases to frame the revealed area whenever it grows: it pans to keep the area centred and zooms out as it gets bigger, never framing fewer than 7 cells across, so it doesn't zoom with every line. New lines draw in out of the fog one after another, each growing outward from the cell where it joins the area, and its clue fades in with it. At the start of an Ante the whole first area unfolds this way. With Reduced motion on, the camera jumps and lines appear at once. The camera keeps its place across screen rebuilds (`ui/main.gd`, `_grid_view`); `tests/anim_shots.tscn` saves frames of the motion.
- **A revealed line is always playable.** When a line is revealed, if its hidden fill no longer fits the digits locked around it (or no longer reaches its target), it gets new digits and a new target exactly as a Rewrite would, for free.
- **Layouts** come from `data/layouts.json`. The 9×9 layouts are found by a seeded random search with local repair (`tools/big-layouts.mjs`). They follow the same rules as the small library: 180° symmetry, runs of 3–4 cells only, white cells connected and each in a line. The 6×6 and 7×7 libraries (every such layout with 12–14 lines, `tools/enumerate-layouts.mjs`) remain for tests and tools. If the allowed digits are too few for 4-cell lines, a random layout with shorter lines is used.
- A **line** is a maximal horizontal (left→right) or vertical (top→bottom) run of white cells.
- Each line shows its **target** in its clue cell, Kakuro-style: across clues on the left, down clues on top.
- **Generation.** Fill every white cell with a hidden digit, never repeating a digit in a line, so that every line of the hidden fill makes a digit Pattern (the fill checks each partly filled line against every start of a Pattern-making tuple, so it takes milliseconds). For each line, pick random operators until the result is a positive integer ≤ 999 with exact division, and use that result as the target. Every line therefore has a solution consistent with every crossing line, and a hand-making one. Operator mix is weighted so roughly a third of targets favour × or ÷ solutions.
- **Hand variety check.** Fills and targets are rerolled (over the whole 9×9 grid: about 40 ms on average) (up to 30 times; rarely more than once) until every line of the hidden fill makes a digit Pattern, the fill shows at least 3 different Patterns (or as many as the allowed digits can make), and some line's digits reach its target with a single operator type (`core/grid.gd` `quality()`). Because the hidden fill is one consistent solution, all of these hands can really be made, together.
- **New rules mid-Ante.** A Challenge's own rules (a Boss that bans an operator or a digit, a Rule Variant that changes digits) can leave a clue impossible. Such clues are rewritten for free when the Challenge starts.
- Players are **not** expected to find the hidden solution. Any expression that hits the target is valid.

### Junctions (shared cells)

When a line is submitted, its tiles stay on the grid. Any crossing line now has those cells **pre-filled** and locked:

- You must build the crossing line around the junction digit in that exact position.
- Junction tiles **count and score again** in the crossing line, including their coatings. Planning crossings is therefore a source of points, not only a constraint.
- A placement can make a crossing line unsolvable. Its clue then shows ✕ and only a **Rewrite** (or a Tool) can rescue it. A Rewrite picks new digits for the line that fit the locked digits and keep every crossing open line playable (preferring digits that make a Pattern), then builds the new target from them.

## 5. Expression rules

1. A line reads in cell order: left→right for across lines, top→bottom for down lines. Between each pair of adjacent cells sits one **operator slot** (+, −, × or ÷). The player never fills these: once the line is full, the game fills them automatically (§6.3).
2. **Precedence:** × and ÷ before + and −; equal precedence evaluates left to right. `2 + 3 × 4 = 14`. `8 ÷ 4 × 2 = 4`.
3. **Exact division:** every ÷ must divide exactly at the moment it is evaluated. `7 ÷ 2` makes the expression invalid. The Floor Function modifier changes this.
4. **Intermediate values** may be negative or zero. The **final result must equal the target** exactly; targets are always positive.
5. **Division by zero** is invalid. Zero tiles exist only through the Zero coating.
6. **Parentheses** are not available by default. The Brackets Theorem allows one pair per line, Nested Brackets any number, and the Parenthesis Tool one pair for one line. Parentheses do not change the Form.
7. **Each digit once per line** (the Kakuro rule). A digit can appear only once in any line, so a cell where two lines cross must avoid the digits of both. Lines are never longer than the number of allowed digits, and the hidden fill obeys the same rule, so every grid stays solvable.
8. **Near-miss (Estimation Theorem):** within ±1 is accepted at ×0.75 score.
9. **Only hits can be submitted.** A line whose digits no operator combination can bring to the target must be changed or Rewritten. A round cannot soft-lock: it is lost when no open line can still be submitted (around the locked digits and under the Boss rule) and no Rewrites are left.

## 6. Turn flow

1. **Select a cell.** Tapping a cell selects it and its line; tapping the selected cell again switches between its across and down line. Tapping a clue selects that clue's line.
2. **Write a digit** with the keypad (1–9, ⌫). The cursor moves on to the next empty cell. Any written digit can be changed or erased until its line is submitted. Disallowed digits, and digits already in a line through the selected cell, are greyed out.
3. **Operators are detected automatically**, the way a poker hand is recognised from the cards a player picks. When a line is full the game tries every sequence of allowed operators (forbidden ones are skipped). Among the sequences that hit the target and satisfy the Boss rule, it keeps the one with the highest estimated score with the current Relics and levels; ties go to the earlier sequence in + − × ÷ order. The sidebar shows the chosen operators and how many sequences hit ("best of N ways"). If none hits, it says so and Submit stays disabled.
4. **Live validation.** Every line is checked as you write: the clue and the selected line turn green when full and some operator combination hits the target, red when none does.
5. **Potential score.** The sidebar shows the expression's value, the Pattern + Form it forms with their levels, base Chips × Mult, and the score it would make with your current Relics (a dry run on copies; nothing changes).
6. **Submit** a line that is on target. Its digits lock into the grid (junctions for crossing lines) and scoring animates.
7. **Rewrite** (limited per round) gives the selected unplayed line a new target, built from locked junction digits plus the hidden fill, so it is always reachable.
8. The round is **won** the moment the score reaches the requirement. It is **lost** when Plays run out, when the grid has no lines left, or when no open line can still be submitted and no Rewrites are left. Unplayed lines and locked digits carry over to the next Challenge of the Ante. Hardware keys work too: digits, Backspace, arrows, Enter.

## 7. Mathematical hands (automatic detection)

**The player never chooses a hand or an operator.** As with poker hands in the reference, the hand is recognised from what is on the table: the digits written in the line, plus the operators the game found for them (§6.3). There is no hand-selection control anywhere in the game. The same detector runs live while a line is being written (sidebar readout) and on submit (scoring).

**Detection process** (`core/hands.gd` `analyze()`, called by `core/scoring.gd`):

1. Read the line's digits in cell order (Zero cells are left out of Patterns).
2. Read its operators.
3. Evaluate the expression with normal precedence (× and ÷ before + and −, left to right; ÷ must be exact). Only an on-target line can be submitted.
4. Operation analysis: the operator types used, pure (one type) or mixed, and whether precedence applies.
5. Number analysis: how many digits, which repeat and how often, all unique, all even / odd / prime, consecutive, constant step, constant ratio.
6. Test every Pattern rule against the digits.
7. The **highest-ranked** matching Pattern becomes the line's Pattern. Every other match is recorded as **contained**.
8. Exactly one Form applies, from the operators.
9. Base Chips and Mult = levelled Pattern base + levelled Form base.
10. The scoring pipeline (§8) adds the digits, special cells, pending digits and Relics in order, then Boss and Rule Variant adjustments.
11. The result is shown in the sidebar (hand name, Chips × Mult counting up to the score) while each scoring cell and Relic triggers in turn.

**Patterns** (digits), ranked lowest to highest. Six hands, easy to remember; a Pattern needs 3 or more cells.

| Rank | Pattern | Rule | Base |
|---|---|---|---|
| 0 | Scatter | no Pattern applies | 5 × 1 |
| 1 | Evens or Odds | every digit even, or every digit odd (2-8-4, 9-1-5) | 20 × 2 |
| 2 | Run | consecutive values in any order (3-5-4) | 30 × 3 |
| 3 | Step | in cell order, the same gap of 2 or more (1-3-5, 9-6-3) | 40 × 4 |
| 4 | Primes | every digit prime: 2, 3, 5, 7 | 50 × 5 |
| 5 | Ratio | in cell order, each digit the last one times the same number (1-2-4, 9-3-1) | 70 × 7 |

**Why this order.** Ranks follow how hard each Pattern is to reach on a real target with no repeated digits, measured by `tools/reach-patterns.mjs` over every digit tuple and operator sequence for real generated targets. Evens or Odds and Run are reachable on most lines; Step gets harder as lines grow; Primes has only four digits, so no 5-cell line can be all prime; Ratio is the rarest (1-2-4-8 is the only 4-cell one, and no 5-cell line exists).

**Forms** (operators, never overlapping): Simple (plus and minus only, both used), Mixed (any other mix of operator types), and the four pure Forms for 3+ cells: All Plus, All Times, All Minus, All Divide. Mixed lines are the easy default (over 90% of targets can be reached with some mix), so Mixed adds little. Pure Forms are rare and pay more, in order of rarity: All Plus (about half of 3- and 4-cell targets), All Times, All Minus, All Divide (2–12%).

**Resolving overlaps.** One line can satisfy several Patterns. 3 + 5 + 7 is all odd, a Step of 2 and all prime. The rules:

- **One Pattern scores its base**: the highest-ranked match. For 3 + 5 + 7 that is Primes.
- **Contained Patterns still count for bonuses.** "Contains X" is true for every matching Pattern, so a Relic that rewards a Step fires on 3 + 5 + 7 too. This mirrors how a Full House "contains" a Pair in the reference.
- The rank order is fixed and data-driven (`catalog/hands.mjs`). Base Chips and Mult never fall as rank rises (tested), so at level 1 the highest match is also the best base. Levels can make a lower Pattern worth more, but rank still decides, as in the reference.
- Forms do not overlap, so no tie-break is needed on that axis.

**Examples**

| Expression | Recognised | Hand |
|---|---|---|
| 2 × 3 × 4 | consecutive, pure multiplication | Run + All Times |
| 2 × 3 + 4 | consecutive, multiplication and addition, precedence | Run + Mixed |
| 3 + 5 + 7 | all odd, gap of 2, all prime, pure addition | Primes + All Plus (contains Step, Evens or Odds) |
| 8 ÷ 4 ÷ 2 | all even, ratio ÷2, pure division | Ratio + All Divide (contains Evens or Odds) |
| 2 − 9 + 5 | no Pattern, mixed | Scatter + Mixed |

**Why two axes.** The digits and the operators the game finds for them give separate scoring identities: "pure multiplication of consecutive digits" is Run + All Times. Each axis levels separately (Planets for Patterns, Moons for Forms), so a build can specialise in one or both.

**Visual feedback.** There is no hand card. The sidebar names the detected hand and shows its expression and base Chips × Mult; on submit, scoring plays back on the grid cells and Relics while Chips and Mult count up in the sidebar, ending on the score. Strong hands (high rank or rare Form) shake the table; powerful ones also flash and throw sparks from the grid.

## 8. Scoring pipeline

```
before_line hooks for each Modifier left to right        (level-ups, self-scaling: Square Root …)
chips = Pattern.chips + Form.chips          (levelled values)
mult  = Pattern.mult  + Form.mult
apply Boss modify_line                                (Halving …)
for each tile in reading order (junction tiles included):
    repeat for 1 + retriggers (Marks first, then Modifiers):
        collect effects: the tile's own (value, coating), then each Modifier's onTileScored
        apply each effect in that order: +Chips, +Mult, $, extras, ×Mult, then tile Finish
for each tile held in hand (with retriggers): onHeld     (Iron ×1.5, Nine Held …)
for each Modifier left to right:
    its Finish +Chips/+Mult → onLineScored → other Modifiers' onOtherModifier → its Finish ×Mult
Bag final step                                         (Equilibrium averages Chips and Mult)
line score = floor(chips × mult)
after_line hooks
```

This order is confirmed against the reference play evaluation (`tools/verify-reference.mjs`, system `s_score`).

Additive effects (+Chips, +Mult) and multiplicative effects (×Mult) apply in the order they fire, as in the reference. Ordering Modifiers so ×Mult comes last is therefore a real decision.

**Worked example.** Line `3 × 4 + 5 = 17`, all from hand. Modifiers: Fibonacci, Successor, Factor.

| Step | Chips | Mult |
|---|---|---|
| Run L1 (30 × 3) + Mixed L1 (5 × 1) | 35 | 4 |
| Tile 3: +3 chips, Fibonacci +5 | 38 | 9 |
| Tile 4: +4 chips | 42 | 9 |
| Tile 5: +5 chips, Fibonacci +5 | 47 | 14 |
| Successor (Run): +20 | 47 | 34 |
| Factor: one ×, +5 | 47 | 39 |
| **Score** | | **1,833** |

The same tiles as `3 + 4 + 5 = 12` would score Run + All Plus, with no Factor bonus. The same target 17 reached as `9 + 1 + 7` would be Evens or Odds + All Plus; as `9 + 7 − 1 + 2` on a 4-cell line it would be Scatter + Simple. The grid offers the target; the player decides what kind of answer to give.

## 9. Economy and shop

- **Blind reward:** Small $3, Big $4, Boss $5. +$1 per unused Play. **Interest** $1 per $5 held, capped at $5 (Theorems raise the cap).
- **Shop:** 2 item slots (Modifiers, Planets, Moons, Tools; Anomalies with the right Bag or Theorem), 2 pack slots, 1 Theorem slot. Reroll starts at $5, +$1 per reroll, and resets each shop.
- **Shop screen** (as built), laid out like the reference's (`G.UIDEF.shop`, `create_shop_card_ui`): the sidebar shows a swinging SHOP plaque over a floating "Improve your run!". Top row: Next Round (red, works once) and Reroll with its cost (green, greyed when it cannot be paid) beside the items for sale. Every shop item is a card of one size (Packs 1.27× as wide), with its price above it. As in the reference, the buttons show only on the selected item: a gold Buy under it (greyed when it cannot work: money, or no free slot; the reason shows on hover), and for an Upgrade or a Tool that needs no grid a red Buy & Use beside it that needs no slot; Redeem under the Theorem, Open under a Pack. Lower row: **this Ante's Theorem**, labelled sideways "Ante N Theorem" (one per Ante, it stays until redeemed, $10 before discounts) and **two Packs**. Buttons pop in 0.43 s after their item when the shop opens. A shop item's tip opens to its left, level with it (to its right only when there is no room).
- **Screens checked against the reference's UI definitions** (as built): *Challenge choice* (`create_UIBox_blind_choice`): Select / state button, name, coin, Boss rule, "Score at least" with the requirement and "Reward: $$$+", then "or", the Lemma and a grey Skip under the Minor and Major Challenge, and an "Up the Ante / Raise all Challenges / Refresh Challenges" box under the Boss; Reroll Boss sits under the "Choose your next Challenge" prompt in the sidebar. *Cash out* (`add_round_eval_row`): the score row, a dotted divider, then rows worded and coloured as the reference's: Plays left in blue and Rewrites left in red with "($N each)", the interest in gold with "interest per $5 ($N max)", a Relic's name in orange, a Lemma with its picture; Cash Out at the top. *Packs* (`create_UIBox_*_pack`): the choices in a row, the Pack's name and "Choose N" under them with a grey Skip beside; tapping a choice shows what it does and its button (Select for a Relic or cell, Use for an item used at once, Keep for a grid Tool). *Tips* (`card_h_popup`): a light frame, the name, the effect on a white box, one badge per property, and an info box beside for a finish or sticker. *Sidebar* (`create_UIBox_HUD`): Ante and Round. *Run Info* (`G.UIDEF.run_info`): Combinations, Challenges (each with its state: Defeated, Skipped, Current, Upcoming), Theorems, and Rigor above level 1. *Options* (`create_UIBox_options`): Settings, the seed with Copy only when the player chose it, Start new run, Main menu, Stats, Collection, all red with an orange Back. *End screen* (`create_UIBox_game_over` / `win`): adds New discoveries; Endless Mode blue, Start New Run and Main Menu red. *Main menu*: Play, Options, Quit, Collection; Trials are a tab of Play beside New Run and Continue (the reference's Challenges). *Collection* (`create_UIBox_your_collection`): a menu with each kind's discovered count, consumables grouped; Relics 3 rows of 5 per page.
- **Theorems** (vouchers): all 36 work: Pigeonhole and Generalized Pigeonhole (+1 shop slot each, filled at once), Discount Rule / Halving Lemma (25% / 50% off everything in the shop), Base Case / Inductive Reroll (rerolls −$2 each), Extra Memory (+1 consumable slot), Induction Step / Strong Induction (+1 Play each), Scrap Paper / Recycling Lemma (+1 Rewrite each), Star Catalog / Sky Survey (Upgrades 2× / 4× as common in the shop), Interest Bound / Unbounded Growth (interest up to $10 / $20), Empty Set (nothing) / Power Set (+1 Relic slot), Regression (−1 Ante, −1 Play) / Deep Regression (−1 Ante, −1 Rewrite), Counterproof / Reformulation (reroll the Boss for $10: once per Ante / any number of times; button on the Boss panel), Working / Extended Memory (+1 special cell in every grid each), Parallax (Orbit Packs always offer the most played Pattern's Planet), Tool Supply / Tool Monopoly (Tools 2× / 4× as common). An upgraded Theorem appears only after its base one. Refinement / Fine Structure (shop Relic finishes 2× / 4× as common), Anomaly Detector (1 in 5 Toolkit Pack choices is an Anomaly), Celestial Mechanics (each Upgrade kept gives ×1.5 Mult to lines of its Pattern or Form), Tile Market / Coated Market (special cells for your collection in the shop, with a coating; then also a finish and a mark), Brackets / Nested Brackets and Estimation / Error Bound (see Reading a line).
- **Packs** (boosters): two per shop (rerolls keep them). Orbit Packs (Upgrades, used at once when chosen) and Relic Packs (Relics, need a free slot), each Normal / Jumbo / Mega: Orbit 3/5/5 shown with 1/1/2 picks, Relic 2/4/4 with 1/1/2, for $4/$6/$8 before discounts. Opening one shows its choices, each with Take, and Skip; the shop waits until the Pack is done. Toolkit Packs hold Tools (see Tools), Anomaly Packs hold Anomalies (see Anomalies). Cell Packs (the reference's Standard Packs; 3/5/5 shown, 1/1/2 picks, shop weight 4) offer special cells: each has a coating 40% of the time, a finish at twice the shop rate (never Inverse) and a mark 20% of the time, and never comes plain. A taken cell joins your collection: it goes on a random empty cell of the current grid at once and on every new Ante's grid after, on top of the grid's own specials. Run Info lists the collection. No Relic Packs when Relics are out of reach (0 slots, Pure Mathematics).
- **Rule Variants built on Theorems and Boss rules:** Orbital Rules start with Parallax and one consumable slot fewer. Chaos Rules give every Minor and Major Challenge one random working Boss rule (never this Ante's Boss), rolled when that Challenge comes up and shown on its panel and in the sidebar; the Boss itself has only its own rule. Equilibrium Rules now show the balancing: a gong, "Balanced!", and the Chips and Mult boxes turn purple for about four seconds. Boss and Chaos rules in the sidebar keep to two lines, the font shrinking for long ones.
- **Tools** (the reference's Tarot cards): all 27 work (`core/tools.gd`). Parenthesis and Rounding change only your next line (one pair of brackets; ±2 with no penalty); Variable makes a cell Variable. They come from the shop (weight 4, $3; Tool Supply / Tool Monopoly make them 2× / 4× as common) and from Toolkit Packs (3/5/5 shown, 1/1/2 picks). Tools with no target (Recall, Star Chart, Toolbox, Doubling Time, Coin Flip, Liquidate, Construct) act at once, from the shop (Buy & Use), a Pack or the Tools slot. Tools that change the grid are kept in a slot and used during a Challenge: Use starts a choosing mode where a banner over the Relic row names the Tool, says what to tap and counts the picks; valid cells (or every cell of an open line, for Retarget / Transpose) get a thin purple edge, chosen ones a thick one; the keypad waits; Apply uses the Tool (refused with the reason when the choice is not allowed, and the Tool stays), Cancel or Back leaves it. Coatings: Probability (Probable: 1 in 5 for +20 Mult, 1 in 15 for $20), Charge, Weight, Iron, Crystal, Gild (Gilded: $3 at cash out per gilded cell holding a written digit), Nullify. Digit Tools change written digits and refuse a result that is not a digit, is banned, or repeats in a line: Increment / Decrement (wrapping 9↔1), Double (1–4), Halve (even), Complement (10 − d). Erase removes locked digits; Lift unlocks one back to written. Copy gives the first cell the second's special property. Retarget draws a new target for a line; Transpose swaps two same-length lines' targets if both stay solvable.
- **Anomalies** (the reference's Spectral cards; `core/anomalies.gd`): all 19 work. Genius and Singularity are hidden (the reference's The Soul and Black Hole): never in the shop or an Anomaly Pack's normal pool, but each Pack choice has a 0.3% chance to be Genius (Toolkit and Anomaly Packs) or Singularity (Orbit and Anomaly Packs), used at once when taken from a Toolkit or Orbit Pack. Negation puts Inverse on a random plain Relic and costs Rewrites for the rest of the run, one more each use (−1, then −2 …); Genius creates a Legendary Relic. They appear in the shop only with Anomalous Rules (weight 2 against Relics 20, Upgrades 4, Tools 4; $4; that Rule Variant also starts with Fractalize), in Anomaly Packs (2/4/4 shown, 1/1/2 picks, $4/$6/$8, shop weight 1) and from the Anomaly Lemma (a free Normal Anomaly Pack when the Challenges are shown, from Ante 2). They share the Tools' slots and targeting screen: Gold, Echo, Orbit and Insight Mark and Finish take 1 cell; Duplicate takes 1 cell that has a special property and copies it onto 2 random empty cells. Prime Spawn, Unity, Composites (erase a random written digit; 3 / 2 / 4 random empty cells gain a random working Coating, Unity's also an Echo Mark), Mirror Field (every written digit becomes 10 − n; refused if a result is banned), Monad (every written digit becomes one random allowed digit, a repeat in a line is cleared; −1 Rewrite for the rest of the run), Annihilate (written digits erased, −1 Play, +$20; never the last Play) and Divide by Zero (a new grid for the Ante, +1 Play, −$5) act at once but only during a Challenge. Ruin (a Rare Relic; money to $0), Clone (copy a random Relic, destroy the others), Fractalize (a plain Relic turns Fractal, the others are destroyed; Constant Relics always survive) and Singularity (every Pattern and Form +1 level) work anywhere, including Buy & Use. Recall never repeats an Anomaly. New cell marks: Orbit Mark (a written digit there when a Challenge is won creates the Upgrade for the last Pattern played, room permitting) and Insight Mark (Rewriting its line creates a random Tool). A cell can carry a coating, a mark and a finish at once; its badge shows coating and mark, and the sidebar lists each.
- **Lemmas** (the reference's Tags; `core/lemmas.gd`): all 24 work. The Cell Lemma (from Ante 2) opens a free Mega Cell Pack. The Inverse Lemma (from Ante 2) turns the next plain shop Relic Inverse and free. The Anomaly Lemma opens a free Normal Anomaly Pack. Each Ante rolls one Lemma for the Minor and one for the Major Challenge when it starts (Ante-2 Lemmas only from Ante 2: Orbit, Relic, Diligence, Thrift, Supply, Orbital). The Challenge choice shows each under the reward with its name and effect (tap for the tip) and a Skip button on the current one; skipping takes the Lemma, marks the Challenge Skipped and brings up the next one. Bosses cannot be skipped. Held Lemmas sit beside the Relics caption and act once at the reference's moments: at once (Speed $5 per skip, Thrift $1 per Rewrite left at the end of Challenges, Diligence $1 per line played, Economy money ×2 up to +$40, Orbital +3 levels to the Pattern shown, Supply up to 2 Common Relics); when the Challenges are shown, one per showing (Counterexample: a new Boss, free; Toolkit / Orbit / Relic: a free Mega Pack opens and the Challenge waits for it); when the next Challenge starts (Juggle +3 Rewrites); at the cash out after a Boss (Investment +$25 row); in the next shop (Reroll: rerolls from $0; Uncommon / Rare: a free Relic of that rarity in a stock slot, Nope when none is left; Etched / Prismatic / Fractal: the next plain stocked Relic gets that finish and is free, also on rerolls; Theorem: a second, different Theorem; Coupon: the first stock and Packs free). A Double Lemma copies the next Lemma taken (not another Double). What a Lemma did shows as one toast with a coin or a dull "Nope" sound. Stereo Rules give a Double Lemma after each Boss; the Doubling Relic gives one when sold; Retrospect gives ×(1 + 0.25 per skip) Mult.
- **Inverse finish** (the reference's Negative edition): an Inverse item takes no slot (Relic, Upgrade, Tool or Anomaly), so slot counts and every room check skip it; it adds nothing to scoring and draws as a violet negative (ink inverted to stay readable). Shop Relics roll a finish as in the reference: Inverse 0.3%, Fractal 0.3%, Prismatic 1.4%, Etched 2%, each adding to the price (Etched +$2, Prismatic +$3, Fractal and Inverse +$5) and to the sell value (half of price).
- **Legendary Relics** (5; only from Genius): Gauss (scored 8s and 9s ×2 Mult), Hilbert (every Boss and Chaos ability is off while held; the Boss requirement stays, and the Challenge choice and sidebar say so), Eratosthenes (+×1 Mult for each prime digit an item erases: Erase, Prime Spawn, Unity, Composites, Annihilate, Monad), Euler (+×1 Mult every 23 digits erased by items or left written but unsubmitted when the next Challenge starts), Cantor (leaving the shop, an Inverse copy of a random held Tool, Upgrade or Anomaly). The player's own ⌫ never counts as erasing.
- **Relics** (the reference's Jokers): all 168 work (`content/modifiers/`, one script each; texts in `docs/03-catalog.md`). Scoring hooks see the line (Pattern, contains, Form, digits, operators, cells, pending digits outside it) and the run (money, Rewrites and Plays left, Relics owned and slots, Patterns played, empty and coated cells, forbidden digits, the line's target and junction cells, Tools and Planets used). Run-level events reach them too: Challenge start, line played, Rewrite (with the digits written in that line; Rewrite payouts are added at once), Pack opened or skipped, Relic sold, Crystal shattered, grid completed, digits erased, special cells added by items, shop left, round end. Relics that grow keep their state with the run and their tip shows where they stand ("now ×2.5"); some pick a target each Challenge (digit, Pattern, operator, residue) and name it in their tip. A Relic can be used up (Decay, Depreciation, Shrinking Bound, Fizz, Diminishing Returns, Half-Life, Isotope); Constant Relics never are. Half-Life decaying (1 in 6 each round) removes it from every pool and lets Isotope appear. Relics that bend rules: Negative Balance (debt to −$20 everywhere money is checked), Entropy (one free reroll per shop, the price stays), Duplicate (owned Relics can be offered again), Loaded Die (every listed chance doubled, stacking: Probable, Crystal, Coin Flip, Relic chances), Pseudoprime (every digit counts as prime for effects, not for the Primes Pattern), Smear (+ with × and − with ÷ for Forms and operator effects), Tolerance (one off-type operator still makes a pure Form; a Run may have one cell out of it), Step Skip (a Run may skip single values), Floor Function (inexact ÷ rounds down and is allowed; such a line scores ×0.8; the clue solver that marks a line ✕ does not know this yet, so it can call a line stuck that Floor Function could still finish), Hilbert and Counterexample (Boss ability off), Approximation (a loss at 25%+ of the requirement becomes a win once), Adjacency (locked neighbours of the line score with it without changing its Pattern). Composition and Recursion copy the scoring hooks of the Relic to the right / the leftmost one, never another copier and never the part that grows, so nothing upgrades twice.
- **Reading a line** (`Expr.solve`): by default the digits and operators read left to right with × and ÷ first, ÷ exact. Brackets allow one pair of parentheses, Nested Brackets any bracketing (every way of grouping is tried); Estimation accepts a line within ±1 of its target at ×0.75, Error Bound ±2 with no penalty. An exact hit always wins over a near one, a plain reading over a bracketed one, and the sidebar shows the reading used ("(2 + 3) × 4 = 20", "within 1 of 21 · ×0.75 score"). The stuck-line check (✕ on a clue, and the end-of-Challenge loss check) uses the same tolerance and, with brackets or Floor Function, does not trust the exact search, so it never ends a Challenge that the looser rules could still finish.
- **Variable coating**: the digit counts as any digit when the Pattern is chosen (each Variable cell tries 1–9, up to two per line); its real value still adds up and still counts for Relics that read digits.
- **Rigor** (the reference's Stakes; cumulative, chosen at run setup, the next level unlocks by winning at your highest): 1 base; 2 the Minor Challenge pays nothing; 3 requirements grow faster (about ×2 by Ante 8); 4 shop Relics may be Constant (30%); 5 −1 Rewrite per round; 6 faster again (about ×3 by Ante 8); 7 shop Relics may be Transient instead (switched off after 5 rounds; it stays but no longer acts in any way); 8 a separate 30% for Leased ($1 to buy, −$3 every round). Relics that use themselves up or work by being sold never get Constant or Transient. Badges on Relics: C, T and rounds left (OFF when spent), L.
- **Achievements** (`core/achievements.gd`, 24): checked on every save and at the end of a run; lifetime records (Theorems ever redeemed, Upgrades ever used, wins by Rule Variant, a win at Rigor 8, a win with no Rewrite) live in the profile. Earned ones toast and show ticked in Stats → Achievements.
- **Prices (initial):** each Modifier has its own base cost ($1–$20, taken from its reference counterpart); Planet/Moon/Tool $3; Anomaly $4; Theorem $10; packs $4/$6/$8. Finishes add $2–$5.
- **Selling:** half cost, rounded down, minimum $1.
- **Pool weights:** Modifier 20, Tool 4, Planet/Moon 4 (Moons half as often as Planets). Rarity: Common 70, Uncommon 25, Rare 5. Legendary only through Genius.
- **Finish chance** on shop Modifiers: Inverse 0.3%, Fractal 0.3%, Prismatic 1.4%, Etched 2% (thresholds 0.3 / 0.6 / 2 / 4%, the last three scaled by finish-rate Theorems).
- **Boss choice:** among Bosses whose minimum Ante is reached, pick at random from those used least often this run; Ante 8 (and every 8th) draws only from showdown Bosses.
- **No duplicates** of owned Modifiers in the pool unless Duplicate is owned.

Every rule above is confirmed against the reference source (systems `s_economy`, `s_shop`, `s_rarity`, `s_sell`). The **requirement curve** is the one deliberate departure: the reference uses 300, 800, 2000, 5000, 11000, 20000, 35000, 50000 for card-chip values; OPERAND keeps its own curve (§3) because tile chips (1–9) are lower than card chips (2–11), and retunes it in the balance pass.

## 10. Bosses, Rule Variants, Rigor

- Bosses are drawn from a pool by minimum Ante (stronger ones from Ante 2+). Showdown bosses appear on Antes 8, 16, … Each boss has a name, a rule, a difficulty of 1–5 and a visual identity (its own colour and glyph on its Challenge coin). Bosses that worked on the hand now work on the grid: The Eraser rewrites 2 random targets after each Play, The Shackle removes one allowed digit, The Toll charges $1 per digit written, The Long Line needs 3 newly written digits, The Drought allows no Rewrites.
- All 36 Bosses work. The last 14: The Tax (playing your most-played Pattern sets money to $0), The Fog (a target shows once a digit is written in its line), The Veil (1 in 7 targets hidden until the line is full), The Murk (after each line, crossing lines' targets hide until full), The Sieve (prime cells score nothing), The Recurrence (after each line, pending digits are erased), The Memory (junction cells score nothing), The Mask (locked primes show as "?", and the keypad does not give them away), The Inverter (Form bonuses swap Sum↔Quotient, Product↔Difference); Showdown: The Permutation (Relics shuffled and face down for the Challenge), The Sacrifice (no cell scores until you sell a Relic), The Infinity (×6 requirement), The Null Function (one random Relic switched off, a new one after each Play), The Fixed Point (a pinned cell, marked PIN, must be in every line; it moves after each). A cell that "scores nothing" gives no Chips, coating, finish or Relic effect. Showdown Bosses are drawn at Ante 8, 16 … whatever their minimum Ante (as in the reference). Every new Boss rule also works as a Chaos rule.
- Operator-ban bosses (The Abstainer, Absolute, Prohibition, Integer) replace the reference's suit debuffs. A banned operator is unavailable, which is the brief's "multiplication is forbidden" example.
- Rule Variants change the starting rules (catalog §Rule Variants): allowed digits (Binary 1, 2, 4, 8; Composite 1, 4, 6, 8, 9; Odd Rules odd digits; Random 6 digits per Challenge), Plays, Rewrites, slots, money and starting levels. Rigor levels stack: Rigor 5 includes Rigor 2–4.

## 11. Content mapping conventions

Used throughout the catalog so translations are consistent:

| Reference concept | OPERAND concept |
|---|---|
| Suit ♥ ♦ ♠ ♣ | Operator + × − ÷ |
| "Red suits" / "black suits" | Growth operators (+ ×) / reduction operators (− ÷) |
| Flush | Pure Form |
| Straight | Run |
| Face card | Prime tile |
| Ace / Jack / Queen / King | 1 / 7 / 8 / 9 |
| Rank change | Arithmetic edit (+1, −1, ×2, ÷2, 10 − n) |
| Card count thresholds (52-card deck) | Scaled to a 36-tile bag (×0.7) |

## 12. Progression and meta

- **Unlocks.** Start with about 60 Modifiers, 3 Bags and all Planets unlocked. The rest unlock through conditions such as "Play a Ratio line" or "Win with the Binary Bag".
- **Collection.** Every category is shown, with undiscovered items as silhouettes.
- **Challenges.** Unlock after winning a run.
- **Rigor.** Winning on a Bag unlocks the next Rigor level for that Bag.
- **Stats.** Most-played hands, best line, highest Ante, wins per Bag.
- **Modes:** standard run, seeded run (enter a seed), Endless, Challenges.

## 13. UI and UX (Android, landscape, touch)

- **Target:** Android, landscape, base resolution 1600 × 720 (20:9 phone; stretch `canvas_items`, aspect `expand`, so other screen shapes gain space instead of shrinking the UI).
- **Layout:** left sidebar (Challenge coin and requirement, round score, the selected line's combination with Chips × Mult, then the selected line's target, the expression with the operators the game found, how many combinations hit and the estimated score; Run Info / Options, Plays, Rewrites, lines left in the grid, money, Ante, Round); the **grid** in the centre as the main focus, with the full height of the screen; then a **Relics column** (top to bottom in scoring order; the tokens shrink to fit, and from about 80 px they split into two columns; held Lemmas under them; dragging reorders); then a right column with the **Upgrades & Tools** orbs on top and, in a Challenge, the controls under them (3×3 digit keypad, then ⌫ and Rewrite, then Submit). Relics in the column show only their card (a tap shows the name). The whole interface keeps clear of a camera cutout (`_fit_notch`, from the phone's safe area). Ending a run early, or replacing a saved one, asks first. Both columns stay in place on every screen (Challenge choice, shop, cash out). A Relic's or Tool's tip opens to the left of its column, toward the grid, with Sell / Use between. There is no separate builder panel and no hand card.
- **No cards anywhere.** Relics are hexagonal medallions with a rarity rim, Upgrades are orbs (ringed planet for Patterns, crescent for Forms), Rule Variants are mini-grid emblems, Challenges are coins. Tap one for its description and Sell / Use / Buy; drag Relics to reorder.
- **Grid:** clue cells show targets with an arrow; solved lines show ✓; live colours show hit / miss. Special cells carry a coloured corner badge (+C, +M, ×, ×2, $, ↻) and an explanation in the sidebar when selected.
- **Scoring animation:** cells pulse in reading order, pending special cells and Relics pulse when they trigger, Chips and Mult tick up (about 0.75 s per Chips step, 0.81 s per other step at 1×), the total shows after 0.4 s and runs into the round score 0.8 s later over 0.5 s. Until then the round score and money stay at their values from before the Play (the run has already counted them; the screen holds them back), and the check in `tests/ui_shots.gd` fails if either runs ahead of the count.
- **Cash out:** rows land one at a time (each a step higher in pitch); a row's dollars tick in one by one with a coin each (faster above 9 and 20, a single clink above 60); then the Cash Out button arrives. Speed 0.5×–4×; reduced-motion setting respected.
- **Typography:** Pixelify Sans (SIL OFL). **Art:** all drawn in code for this game; nothing from the reference is used.
- **Sound** (`autoload/sound.gd`, sounds in `godot/sounds/`, all synthesized for this game by `tools/make-sounds.py`; no outside audio):
  - *Effects* play through a small pool of players per sound. A free player is reused, a busy pool grows up to 6 voices and then steals its oldest, and spare idle players are released every 4 s. Every button presses with one of three click variants picked at random (numbered files such as sfx_button1–3 form a group that play("button") picks from); digits knock (pitched by digit). Each Chips step is a plastic chip clack over a quiet ping that carries the pitch (two takes, picked at random), and money rings with one of four single coins (two dropped ones bounce). Big money gets a handful instead: a $60+ cash-out row, a cash-out total of $20 or more, and any gain of $10+ at once play one of two coin showers (a separate group, so a single tick never sounds like a pile). Scoring sounds play at pitch 0.8 + 0.2 × p, with p starting at 0.3 and rising 0.08 a step, so long chains climb gently. Tapping a Relic, Tool or tile plays one of three paper snaps; the three Challenges and the shop are dealt in with a riffle, and panels or a moved Relic slide in with one of three swishes. Selling a Relic scrunches paper with the coin, and a lost run balls up its sheet in a 4 s crumple under the losing sting (two takes of each, crackles swelling with each squeeze of the hand). Cell and Relic finishes ring their own sound over the Chips / Mult one (Etched a bright metallic swell, Prismatic a climbing chorus, Fractal a rising sparkle of bells); Mult hits pick one of two tonal knocks. A Crystal cell that shatters after scoring breaks like glass (three takes) with a burst of shards and a "Shattered!" badge. A line that alone beats the whole requirement lands with a burst; a beaten Boss Challenge rings a gong; a Boss rewriting targets slices; a Pattern losing a level sinks. Using a Tool chimes (two takes) and the Tool dissolves with a glittering crumple (three takes). Refused taps give a short wooden thunk (two pitches, picked at random); totals, money, buying, rerolling, rewriting, winning and losing each have their own sound.
  - *Music*: five stereo tracks, picked as the reference picks its tracks (round: menu, Challenge choice, Challenges and cash out; shop; Boss Challenge, also after losing to one; an open Pack, with no drums; an open Orbit Pack, airy with a high shimmer) share one tempo (80 BPM, laid back), chord sequence and 96 s length: two 16-bar sections of eight chords, the second leaning toward C major before turning back to A minor. A drawbar-style organ with a rotating-speaker swirl carries the chords, a deep overdriven sub sits under the bass, and every track goes through a worn-tape finish (slow pitch drift, fine wobble, soft saturation, rolled-off top). Pads spread their detuned voices left and right, arpeggios alternate sides, and bass and kick stay centred; on a mono phone speaker the mix loses under 1 dB. All five play at once in sync and only the chosen one is audible, so a change of screen crossfades on the beat (about 2 s). A lost run slows the music to 0.5× over a couple of seconds (pitch moves more slowly than volume). There is no tension drone under Boss Challenges or the last Play: the reference has none; the fire layers and organ swell under big lines stay.
  - *Ambient* (swells and settles at rate 1/s): a low drone during a Boss Challenge, louder on the last Play; and a score swell under scoring once one line's Chips × Mult beats the requirement, at 0.1 × log₅(score ÷ (requirement + 1)), capped at 0.4. Over the same intensity three fire loops layer in (smoulder from just above 0, crackle from 0.12, blaze from 0.25) with an upper organ choir from 0.2; all fade out when the line is scored. Every loop joins without a click: tonal loops are generated a quarter second long and the overflow is crossfaded into the start.
  - *Counters*: when Plays, Rewrites, money or the Ante change, a +N / −N badge pops over the number with a sound (chips click, coin, drum for the Ante).
  - *Robustness*: every effect is played once at silence while loading, so a first tap never stalls; music that stops on its own (the system took the audio away) is restarted on the next update, all tracks together and in sync (but not while the app is paused); muting effects also stops any effect still playing.
  - *Volumes*: main, music and effects as drag sliders (0–100) under Settings → Audio; the sound follows the finger and the value saves on release. Settings → Game has a speed selector (‹ 1× ›), a screen-shake slider and a reduced-motion check box. Audio pauses while the app is in the background.
- **Buttons** (`ui/kit_button.gd`): taps closer than 0.1 s count once; Submit, Cash Out and Next Round work once per screen; the end-of-run buttons fill up over 1.2 s before they accept a tap. A pressed button keeps its pressed look for 0.1 s after the tap, so even a tap shorter than one frame is seen going down. Every press clicks quietly and gives the table a small jiggle (scaled by Screen shake, off with reduced motion).
- **Lift and tilt.** Every token has a height: 0 resting, 0.35 while hovered (mouse) or held (finger), 1 selected, 1.3 dragged, eased toward its target. A higher token is drawn 9 px per unit higher while its shadow stays on the table, falls further to the lower right and shrinks a little (1 − 0.1 × height; more would hide a hexagon's shadow behind it). While hovered or held, a token leans toward the pointer: the side under it narrows by up to 6 % and the face shears slightly. On touchscreens only a finger that is down counts (a tapped token does not stay tilted). Reduced motion turns the tilt off.
- **Shaders** (`ui/fx/`, written for OPERAND): *finish* recolours a cell or Relic that has a finish, leaving dark ink alone so digits stay readable: Etched a steel-blue sheen sweeping across over engraved rings, Prismatic rainbow interference bands over a fine lattice, Fractal a full colour cycle along an evolving pattern. *Dissolve* burns a used Tool or a sold Relic away from its rim inward, with a bright rim and a scorch behind it (Tools burn blue, Relics gold); run backwards it materializes x. *Flame* sends pixel flames up behind Chips × Mult while one line beats the requirement, taller as it pulls further ahead (hidden otherwise, and with reduced motion). *Screen* adds faint scanlines (one row in three), darker edges and a slight colour fringe over everything, set by Settings → Game → Screen effect (0–100, default 30; 0 removes the pass). It never warps the picture, so taps land where they look.
- **Animation clock:** drawn tokens step their frame animations on one shared real-time clock at 10 frames a second, counted from when each token appeared, so they stay in step at any frame rate. The Challenge coin's rim turns one dot spacing in 24 frames, and every 40 frames a glint crosses its face in 8 frames. Coins, Relics, Upgrades and x **float**: a slow sway (±0.02 rad) and a drifting shadow, with phases taken from their place on screen so neighbours don't move in step. Reduced motion stops all of it.
- **Mascot** (`ui/character.gd`): x, a digit tile with eyes and a blue "x" (the unknown). It grows in with a blue-white-red flash and trails coloured squares. It talks in a cream speech bubble placed on any side of it, with eleven synthesized babble syllables (no words; never the same one twice running, pitch 1.0–1.2, one every 0.13 s, the tile bouncing on each). The text appears along with the syllables, and an optional button under it stays hidden until x finishes. A tap on the screen skips to the whole line. x walks a new player through the basics on the first round of their first run (four pages: Next, then Let's go), and comments on the run beside the Game Over and Q.E.D. screens.
- **Text that fits:** sidebar numbers, the hand name and the Challenge name shrink their font to stay inside their box rather than widen the layout (`K.fit`); `tests/layout_check.gd` reports anything off screen, overflowing its container or cut.
- **Android lifecycle:** autosave on every action (written digits included); the back button opens Options, never quits a run silently.

## 14. Architecture (Godot 4.7, GDScript)

Godot 4.7.2 with the **Compatibility** renderer (OpenGL ES 3), the widest-supported option on Android. GDScript only, no C#, so Android export needs no .NET runtime.

**Window and builds.** The design size is 1600 × 720 (landscape), stretched with `canvas_items` / `expand`, so any screen shape keeps the layout. Phones and tablets run full screen. On desktop the window opens maximized and cannot be made smaller than 960 × 540 (`autoload/game.gd`, MIN_WINDOW); the layout check passes from 960 × 540 up to a 7 : 1 strip. Release builds show no console window (Windows preset: console wrapper for debug exports only) and ignore developer messages (`dev_print`).

```
operand/
  catalog/            content definitions (names, text, numbers): source of truth for docs and game data
  tools/              Node dev tools: catalog/checklist builder, reference verifier, solvability simulator
  godot/              the game (open this folder in the Godot editor)
    project.godot
    data/catalog.json generated from catalog/ by tools/build-catalog.mjs (reference names stripped)
    core/             pure logic, no nodes: expr, hands, grid, scoring, rng, run state, shop, economy, save
    content/          one script per item with hook methods: modifiers/, tools/, anomalies/, bosses/, bags/, theorems/
    autoload/         Game (run state, catalog, saving), Sound (effects, music, ambient)
    sounds/           synthesized effects (.wav) and music loops (.ogg) from tools/make-sounds.py
    ui/               scenes and scripts: Grid, Tile, Rack, CardRow, Shop, menus; read state, emit actions
    tests/            headless runner; writes tests/tested.json for the checklist
```

- **Hook API**, mirroring the reference's context events (confirmed in its card logic: `setting_blind`, `before`, `individual`, `repetition`, `joker_main`, `after`, `discard`, `end_of_round`, `selling_card`, `reroll_shop`, `open_booster`, …). An item script extends a base `Effect` class and overrides only what it needs: `on_blind_start`, `before_line`, `on_tile_scored`, `on_tile_repeat`, `on_held`, `on_line_scored`, `after_line`, `on_discard`, `on_round_end`, `on_shop_enter`, `on_reroll`, `on_pack_open`, `on_buy`, `on_sell`, `on_use`, `modify_rules`. Each receives a `ScoreContext` (chips, mult, line, tile, run state, RNG) and returns effects. `modify_rules` lets bosses, bags and Theorems change rules (banned operators, hand size, tolerance) without touching core code. This replaces the reference's long name-check chains with one script per item.
- **Logic/UI split.** `core/` scripts extend `RefCounted` and never touch nodes, so they run in headless tests. UI scenes listen to `Game` signals and play animations from a returned event list (the reference queues events in the same way).
- **State.** One run-state object made of plain Dictionaries/Arrays, serialisable with `JSON.stringify`.
- **RNG.** One run seed, with named `RandomNumberGenerator` streams (`grid`, `draw`, `shop`, `pack`, `mod:<id>`) derived by hashing seed + name, so changing shop logic does not shift grid generation. Seeds are shareable.
- **Save.** Four files in `user://`: `run.json` (the run in progress; removed when it ends), `profile.json` (stats, Trial results; schema version 2), `settings.json` (options, kept apart from the profile so they survive a profile reset; version-1 profiles have their settings moved here on first start) and `meta.json` (what has been discovered; entries are only ever added). `core/save_store.gd` writes them on a worker thread: the state is turned into JSON on the spot, then compressed (zstd) and written to a temp file that is renamed over the old one, so a tap never waits for the disk and a killed app keeps its last good save. Saves queued for one file collapse into the newest; each save is numbered and an older write never lands after a newer one; ending a run cancels any run save still queued, so a finished run cannot come back. Going to the background (Android) or closing writes everything at once. Older plain-JSON saves still load. Each file begins with an MD5 of its file name and contents: a damaged compressed file can decode into another file's data instead of failing (seen in tests), so a file whose check does not match is treated as unreadable; saves from before the check have none and still load. The previous version of each file is kept as `.bak`: a file that cannot be read (damaged storage, a bad copy, or an app killed between the two renames) falls back to it, so one bad file costs one save instead of the whole profile. Saves are plain data (JSON), never code, so a tampered save file cannot run anything.
- **Seeds.** The New Run screen has a Seed box (type, Paste, or Random); a seed is cleaned to capital letters and digits (at most 16) and replays the same run: grids, Bosses, shops and Packs. Run Info and the end screen have Copy seed.
- **Records.** A line above the best ever scored shows "New best line!", and reaching an Ante further than ever shows "Furthest Ante yet" (neither on a brand-new profile's first record); both are saved at once.
- **Transitions.** Starting or continuing a run, starting a Trial, and going back to the main menu sweep a panel across the screen (0.25 s in, 0.25 s out); taps wait while it runs. Reduced motion skips it.
- **Full screen** (PC): Settings → Game → Full screen; off means a maximized window.
- **Collection** tabs: Relics, Upgrades, Theorems, Packs, Bosses, Rule Variants.
- **Discovery.** A Relic, Upgrade, Boss or Rule Variant is discovered once it has been met in a run (owned, on sale, faced), and a Pattern or Form once played. The Collection shows undiscovered items as a plain "?" ("Not discovered yet: meet it in a run") and items not in the game yet as a dark "?", and counts both.
- **Unlocks.** Data-driven like the reference: each locked item carries `unlock: {type, amount}` checked against profile counters.
- **Tests.** `godot --headless --path godot --script res://tests/run_tests.gd`. Exit code 1 on failure, usable in CI. `tests/ui_shots.tscn` screenshots every screen; run it at both 1920×1080 and 2400×1080 (phones: only 720 units high); `tests/ui_checks.tscn` checks interface behaviour (wins counted once, Back while scoring); `tests/monkey.tscn -- <seed> <seconds>` taps at random and reports faults; `tests/stress.tscn` plays a line through `main.do_action` (scripted taps) and times a 50 × 50 node stress grid (both under xvfb-run).
- **Random play on the rules.** `godot --headless --path godot --script res://tests/fuzz.gd -- <seed> <seconds>` plays random runs with every Trial, Rule Variant, Boss, Relic, Tool and Anomaly. It reports refused actions that changed the run, saves that load differently, Challenges that cannot go on, and any action that takes over a second.
- **Dev helpers** in `ui/main.gd`: `do_action({type: …})` runs any player action by name; `dev_print(text)` shows a red on-screen message in debug builds only.
- **Android export.** Godot Android export template (Gradle build), min SDK 24, target the current Play requirement, arm64-v8a + armeabi-v7a. Building the APK needs the Android SDK and a debug keystore on the build machine, which is not set up in this container (see milestone M1).

## 14b. Trials (fixed-rule runs)

A Trial is a normal run (Standard Rules) with fixed changes applied at the start (`content/trials.gd`, `Run.apply_trial`). The main menu's **Trials** button lists all 22 (docs/03-catalog.md, "Trials"); all 22 are ready and each has a Play button. The 13 that waited on Relics: The Accumulator (five Accrual, no rewards or interest, money items banned), Short Walk (Constant Composite Streak and Step Skip, no 1–3, 7/8/9 score twice), Bounded Above ($100 and both interest Theorems; a line's Chips never exceed your money), Knife's Edge (a Constant Absorption fixed in the leftmost slot), The Mad Proof (Inverse Constant Pseudoprime, Constant Dividend, no 1, no Play money or interest, no Sieve), Gorgon (Constant Zero Generator; a written 7, 8 or 9 turns its cell to Zero), Inflation (every price +$1 per purchase, Negative Balance, no discount Theorems), Bram (no shop Relics; Constant Absorb Coating, Charge, Toolbox, Tile and Coated Market), Fragile (every special cell Crystal, two Inverse Constant Loaded Dice, no Cell Packs, Cell Lemma or coating Tools), Monolith (Constant Variance, Inverse Constant Zero Generator), Blast Off (2 Plays, 2 Rewrites, 4 slots, Constant Astrolabe and Escape Velocity, Star Catalog and Sky Survey), Six Rewrites (6 Rewrites, 7 slots, Recurrence Relation and Unit Vector), The Needle (1 Play, 6 Rewrites, $10, each Rewrite $1, Negative Balance). They are tested in `test_trials_2`. Beating Ante 8 marks a Trial complete (✓, saved in the profile). A Trial run saves and reloads like any run; Run Info shows its name and rules.

The first nine (rules, and how each is tested in `tests/run_tests.gd`):

| Trial | Rules as built |
|---|---|
| Blindfold | 1 in 4 line targets (rolled per grid) show "?" until every cell of the line holds a digit. |
| Wealth Tax | 6 Rewrites; −1 Rewrite per $5 held, counted when each Challenge starts. |
| Echo Chamber | Every cell has an Echo Mark; a digit that scores cannot be written again **this Challenge** (designed as "this Ante": bot runs never passed Ante 1 that way, so spent digits come back with each Challenge). |
| Cruelty | Minor and Major Challenges pay no reward (no reward row at cash out); 3 Relic slots. |
| Pure Mathematics | 0 Relic slots; the shop offers no Relics. |
| Sink or Swim | Start at Ante 4 with $20 (no Theorems exist yet, so "no Theorems" changes nothing today). |
| Classic Kakuro | Only + allowed all run; the Boss that bans + never appears; repeated digits are already forbidden in every line. |
| Constants Only | Every Relic gained is **Constant** (cannot be sold or destroyed; tip shows "Constant", no Sell button); Relics that destroy themselves never appear. |
| Typecast | After the Ante 4 Boss, owned Relics become Constant and Relic slots shrink to the number owned. |

The other 13 wait on Relics, Theorems, editions, packs or fixed slots that are not built yet. Every ready Trial is played to its end by the test bot (two seeds each) to prove no round can get stuck.

## 15. Balance approach

- A **balance bot** plays full runs headless: it searches valid expressions per line and greedily picks the best scoring one with simple shop heuristics. It reports win rate per Ante, per Bag and per Modifier pick rate.
- **Target:** about 50% win rate for the bot at Rigor 1 with no Modifiers through Ante 2. No single Pattern or Form should exceed about 25% of total score across bot runs.
- "Balanced" in the checklist means an item has been through at least one bot pass with its numbers recorded.

## 16. Contradictions, gaps and assumptions

| # | Issue in the brief | Resolution (assumption, open to change) |
|---|---|---|
| 1 | Kakuro forbids repeated digits; the brief wanted repetition rewarded | Repeats made scoring too easy in play, so the Kakuro rule applies: each digit once per line. Hands reward digit properties (parity, runs, steps, primes, ratios) instead. |
| 2 | "Choose any operation freely" vs bosses that forbid operations | Freedom is the default; bosses restrict it temporarily, which is the challenge the brief asked for. |
| 3 | Order of evaluation was unspecified | Standard precedence, left to right; parentheses only through Theorems/Tools (§5). |
| 4 | Division results | Must be exact at each step (Floor Function modifier relaxes this). |
| 5 | What a "hand" is when operators and numbers both matter | Two axes, Pattern × Form, summed into one Chips × Mult (§7). |
| 6 | Reference has suits and face cards; tiles have digits only | Suits → operators; face cards → primes (§11). |
| 7 | "Every Joker equivalent" vs "do not merely rename" | Mechanics kept; triggers rebuilt on maths concepts where possible; 18 math-only originals added. Hand-type Jokers remain structurally close (noted in 01-analysis). |
| 8 | Fixed targets with random tiles could soft-lock | Hidden-solution generation, discards, Miss submissions and grid Tools (§4, §5). |
| 9 | Brief's example "4 × 3 ÷ 2 = 6" relies on left-to-right order | Consistent with §5: × and ÷ share precedence and evaluate left to right. |
| 10 | Source code supplied in parts | Item prototypes verified by `tools/verify-reference.mjs`; challenges, scoring order and shop rules await the remaining files (01-analysis). |
| 11 | A secret hand per axis | Dropped: six Patterns and six Forms, all visible, so the hand list stays short and easy to remember. |

## 17. Milestones

| Milestone | Scope | Done when |
|---|---|---|
| M1 Core | Evaluator ✓, Pattern/Form detection ✓, grid generator, junctions, scoring pipeline, run loop (8 Antes), touch UI, main menu, game over, victory, save/load, debug APK | A full run is playable on an Android phone with no content items; core logic covered by headless tests |
| M2 Systems | Hook registry, shop, economy, packs, Planets/Moons, Theorems, Tools, Anomalies, Bags, Bosses, Lemmas, Rigor, tile mods | Each system works with at least 3 items |
| M3 Content A | All 22 hands and celestials, 36 Theorems, 27 Tools, 19 Anomalies, 20 Bags, 36 Bosses, 24 Lemmas, 19 tile mods | Checklist "implemented" and "tested" counts match catalog for these categories |
| M4 Content B | All 168 Modifiers | Same, for Modifiers |
| M5 Meta | Unlocks, Collection, Challenges, Achievements, stats, Endless, seeded runs | Same |
| M6 Polish | Animations, audio, mobile layout, accessibility, balance bot passes, bug fixing | Bot targets met; edge-case test list passes |
