# Phase 2: Game Design Document: OPERAND

## 1. Pitch

OPERAND is a roguelike deck-builder played on a Kakuro-style grid. You draw number tiles, fill a grid line, choose the operators between them and hit the line's target. Any correct solution clears the line; **how** you solve it decides the score. Repeated digits, distinct digits, sequences, primes, pure multiplication or a line using all four operators each form a different hand. Between blinds you buy Modifiers, Planets, Tools and Theorems that make particular kinds of solution worth far more.

**Pillars**

1. **Every point comes from real maths.** A line scores only if its expression evaluates exactly to the target.
2. **Solving is easy; solving well is the game.** Simulation shows lines of 3+ cells can be solved from a random 8-tile hand 91–100% of the time (`tools/solvability.mjs`). The decision is which solution to play.
3. **The grid remembers.** Crossing lines share cells, so every Play constrains future Plays and can also feed them.
4. **Data-driven content.** Every hand, modifier, boss and item is a data entry with hook handlers.

## 2. Vocabulary

| OPERAND | Role | Reference equivalent |
|---|---|---|
| Tile | A number 1–9 (or 0 via Zero coating) | Playing card |
| Bag | Your tile collection (36 to start: 1–9 ×4) | Deck |
| Hand | Tiles you hold (8) | Hand |
| Grid | The blind's puzzle board | — |
| Line | A horizontal or vertical run of 2–5 cells with a target | — |
| Play | Submit a completed line for scoring | Hand played |
| Discard | Return selected tiles, draw replacements | Discard |
| Junction | A cell already filled by a crossing line submitted earlier | — |
| Pattern / Form | Two axes of hand classification | Poker hand |
| Modifier | Passive scoring piece, 5 slots, order matters | Joker |
| Planet / Moon | Level up a Pattern / Form | Planet |
| Tool | Consumable | Tarot |
| Anomaly | Powerful consumable | Spectral |
| Theorem | Permanent run upgrade | Voucher |
| Lemma | Skip-blind reward | Tag |
| Rigor | Difficulty level | Stake |
| Coating / Finish / Mark | Tile and modifier upgrades | Enhancement / Edition / Seal |
| Prime tile | 2, 3, 5, 7: the special tile group | Face card |

## 3. Run structure

- A run is **8 Antes**. Each Ante has a **Small Blind**, a **Big Blind** and a **Boss Blind**. Winning Ante 8 wins the run; **Endless** continues afterwards.
- Each blind is a fresh **grid** with a **score requirement**. Reach the requirement before running out of Plays.
- Small and Big blinds may be **skipped** for a Lemma. Bosses cannot be skipped.
- After each blind: **cash out**, then the **shop**.
- At blind start the whole bag is shuffled and 8 tiles are drawn. Tiles placed on the grid return to the bag at the end of the blind.

**Requirement curve** (base, Rigor 1): Ante 1–8 = 300, 700, 1,600, 4,000, 9,000, 18,000, 32,000, 50,000. Small ×1, Big ×1.5, Boss ×2 (some bosses override this). Endless uses ×1.6 per Ante after 8. These numbers are starting values for the balance pass (§15).

**Defaults per round:** 4 Plays, 3 discards, hand size 8, 5 Modifier slots, 2 consumable slots, starting money $4.

## 4. The grid

- A grid is 5×5 to 7×7 playable cells, with black blocks shaping the lines. Grid size grows with the Ante.
- A **line** is a maximal horizontal (left→right) or vertical (top→bottom) run of 2–5 white cells. A run of 1 is not a line.
- Each line shows its **target** in its clue cell, Kakuro-style: across clues on the left, down clues on top.
- **Generation.** Lay out blocks, then fill every white cell with a hidden random digit. For each line, pick random operators until the result is a positive integer ≤ 999 with exact division, and use that result as the target. This guarantees every line has at least one solution consistent with every crossing line. Operator mix is weighted so roughly a third of targets favour × or ÷ solutions.
- Players are **not** expected to find the hidden solution. Any expression that hits the target is valid.
- A grid has more lines (8–14) than a round has Plays, so you choose which lines to take.
- If you fill the whole grid you earn a **Completion bonus**: +$3 and an extra Play this round.

### Junctions (shared cells)

When a line is submitted, its tiles stay on the grid. Any crossing line now has those cells **pre-filled** and locked:

- You must build the crossing line around the junction digit in that exact position.
- Junction tiles **count and score again** in the crossing line, including their coatings. Planning crossings is therefore a source of points, not only a constraint.
- A placement can make a crossing line unsolvable. That line is then **dead** for this grid unless a Tool (Lift, Retarget) fixes it.

## 5. Expression rules

1. A line reads in cell order: left→right for across lines, top→bottom for down lines. Between each pair of adjacent cells sits one **operator slot**, which the player sets to +, −, × or ÷.
2. **Precedence:** × and ÷ before + and −; equal precedence evaluates left to right. `2 + 3 × 4 = 14`. `8 ÷ 4 × 2 = 4`.
3. **Exact division:** every ÷ must divide exactly at the moment it is evaluated. `7 ÷ 2` makes the expression invalid. The Floor Function modifier changes this.
4. **Intermediate values** may be negative or zero. The **final result must equal the target** exactly; targets are always positive.
5. **Division by zero** is invalid. Zero tiles exist only through the Zero coating.
6. **Parentheses** are not available by default. The Brackets Theorem allows one pair per line, Nested Brackets any number, and the Parenthesis Tool one pair for one line. Parentheses do not change the Form.
7. **Digits may repeat** in a line by default. Repetition and distinctness are hand features, not rule violations. The Purist boss and the Classic Kakuro challenge restore Kakuro's no-repeat rule.
8. **Near-miss (Estimation Theorem):** within ±1 is accepted at ×0.75 score.
9. **Miss submission:** you may submit a full line that does not hit its target. It scores only its tile chips ×1, uses a Play, and its tiles are discarded rather than placed. This means a round can never soft-lock.

## 6. Turn flow

1. Drag a tile from hand to an empty cell of any line. Placement is provisional until submitted, and you may work on one line at a time.
2. Click an operator slot to cycle + − × ÷. Forbidden operators (boss rules) are greyed out.
3. A **live readout** shows the expression, its current value against the target, and a preview of the Pattern, Form and base score.
4. **Play** submits the line. Tiles lock in, scoring animates, then you draw back to hand size.
5. **Discard** sends selected hand tiles away and draws replacements (costs a discard).
6. The round ends when the requirement is met (**win**) or when Plays run out without meeting it (**loss**, unless saved by Approximation).

## 7. Mathematical hands

Two axes are detected on every scored line. Full values are in [03-catalog.md](03-catalog.md).

**Patterns** (digits; highest rank wins): Scatter, Pair, Two Pair, Distinct, Parity, Triple, Sequence, Prime Set, Full House, Progression, Palindrome, Quad, Geometric, Quint (secret).

**Forms** (operators): Simple (2-cell line), Sum, Difference, Product, Quotient (pure, 3+ cells), Blend (2 types), Triad (3 types), Spectrum (all 4).

**Why two axes.** Number choice and operator choice are separate decisions with separate scoring identities. The brief asked for both: a "mixed operations with unique numbers" hand is Distinct + Triad. Each axis levels separately, so a build can specialise in one or both. No single strategy dominates, because each axis has its own Planets, Modifiers and boss counters.

**Detection rules**

- Patterns look at the multiset of digits. Progression, Palindrome and Geometric also look at **cell order**. Zero tiles and face-down tiles are ignored.
- Variable tiles use the digit chosen when placed.
- "Contains X" (used by many Modifiers) is true if X's rule matches any sub-multiset of the line. A Full House contains a Pair and a Triple.
- Detection is a priority-ordered list of rule functions, so adding a hand means adding one entry.

**Ranking rationale.** Base values grow with how hard a hand is to assemble from 8 random tiles **and** hit a fixed target with. Pure ÷ is the hardest Form, so it starts strongest. Blend is easy, so it is weak but common.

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
| Sequence L1 (30 × 4) + Blend L1 (5 × 1) | 35 | 5 |
| Tile 3: +3 chips, Fibonacci +8 | 38 | 13 |
| Tile 4: +4 chips | 42 | 13 |
| Tile 5: +5 chips, Fibonacci +8 | 47 | 21 |
| Successor (Sequence): +12 | 47 | 33 |
| Factor: one ×, +3 | 47 | 36 |
| **Score** | | **1,692** |

The same tiles as `3 + 4 + 5 = 12` would score Sequence + Sum, with no Factor bonus. The same target 17 reached as `8 + 9` would be Scatter + Simple. The grid offers the target; the player decides what kind of answer to give.

## 9. Economy and shop

- **Blind reward:** Small $3, Big $4, Boss $5. +$1 per unused Play. **Interest** $1 per $5 held, capped at $5 (Theorems raise the cap).
- **Shop:** 2 item slots (Modifiers, Planets, Moons, Tools; Anomalies with the right Bag or Theorem), 2 pack slots, 1 Theorem slot. Reroll starts at $5, +$1 per reroll, and resets each shop.
- **Prices (initial):** each Modifier has its own base cost ($1–$20, taken from its reference counterpart); Planet/Moon/Tool $3; Anomaly $4; Theorem $10; packs $4/$6/$8. Finishes add $2–$5.
- **Selling:** half cost, rounded down, minimum $1.
- **Pool weights:** Modifier 20, Tool 4, Planet/Moon 4 (Moons half as often as Planets). Rarity: Common 70, Uncommon 25, Rare 5. Legendary only through Genius.
- **Finish chance** on shop Modifiers: Inverse 0.3%, Fractal 0.3%, Prismatic 1.4%, Etched 2% (thresholds 0.3 / 0.6 / 2 / 4%, the last three scaled by finish-rate Theorems).
- **Boss choice:** among Bosses whose minimum Ante is reached, pick at random from those used least often this run; Ante 8 (and every 8th) draws only from showdown Bosses.
- **No duplicates** of owned Modifiers in the pool unless Duplicate is owned.

Every rule above is confirmed against the reference source (systems `s_economy`, `s_shop`, `s_rarity`, `s_sell`). The **requirement curve** is the one deliberate departure: the reference uses 300, 800, 2000, 5000, 11000, 20000, 35000, 50000 for card-chip values; OPERAND keeps its own curve (§3) because tile chips (1–9) are lower than card chips (2–11), and retunes it in the balance pass.

## 10. Bosses, Bags, Rigor

- Bosses are drawn from a pool by minimum Ante (stronger ones from Ante 2+). Showdown bosses appear on Antes 8, 16, … Each boss has a name, a rule, a difficulty of 1–5 and a visual identity (its own colour and glyph on the blind card).
- Operator-ban bosses (The Abstainer, Absolute, Prohibition, Integer) replace the reference's suit debuffs. A banned operator is unavailable, which is the brief's "multiplication is forbidden" example.
- Bags change the starting rules (catalog §Bags). Rigor levels stack: Rigor 5 includes Rigor 2–4.

## 11. Content mapping conventions

Used throughout the catalog so translations are consistent:

| Reference concept | OPERAND concept |
|---|---|
| Suit ♥ ♦ ♠ ♣ | Operator + × − ÷ |
| "Red suits" / "black suits" | Growth operators (+ ×) / reduction operators (− ÷) |
| Flush | Pure Form |
| Straight | Sequence |
| Face card | Prime tile |
| Ace / Jack / Queen / King | 1 / 7 / 8 / 9 |
| Rank change | Arithmetic edit (+1, −1, ×2, ÷2, 10 − n) |
| Card count thresholds (52-card deck) | Scaled to a 36-tile bag (×0.7) |

## 12. Progression and meta

- **Unlocks.** Start with about 60 Modifiers, 3 Bags and all Planets unlocked. The rest unlock through conditions such as "Play a Geometric line" or "Win with the Binary Bag".
- **Collection.** Every category is shown, with undiscovered items as silhouettes.
- **Challenges.** Unlock after winning a run.
- **Rigor.** Winning on a Bag unlocks the next Rigor level for that Bag.
- **Stats.** Most-played hands, best line, highest Ante, wins per Bag.
- **Modes:** standard run, seeded run (enter a seed), Endless, Challenges.

## 13. UI and UX (Android, portrait, touch)

- **Target:** Android phones first, portrait, design resolution 1080 × 1920, stretch mode `canvas_items` / aspect `expand` so tall phones (20:9) get extra vertical room instead of letterboxing. Tablets get the same layout, scaled.
- **Layout, top to bottom:** status bar (blind name, requirement, round score, money); Modifier row (5 cards, long-press to read, drag to reorder); the grid, which takes the most space; the live readout; the hand rack (8 tiles, horizontally scrollable when hand size grows); action bar (Discard, Play, consumables button). The thumb zone at the bottom of the screen holds every frequent action.
- **Touch input:** drag a tile from the rack onto a cell, or tap a tile then tap a cell. Tap an operator chip to cycle + − × ÷; long-press it for a radial picker. Tap a placed tile to return it. Long-press any card for its full description, since there is no hover on Android. Every touch target is at least 48 dp.
- **Operator colours:** + teal, − coral, × amber, ÷ violet. Used on operator chips, Form badges and related cards. Symbols always accompany colour, so colour is never the only cue.
- **Grid:** clue cells show targets. Operator chips sit in the gaps between cells (horizontal gaps for across lines, vertical gaps for down lines). Junction cells get a crosshair marker. Dead lines are struck through. The grid pinch-zooms on small screens for 7 × 7 boards.
- **Live readout:** `3 × 4 + 5 = 17 ✓ target 17`, plus a hand preview `Sequence · Blend` and base `47 × 36`.
- **Scoring animation:** tiles pulse in reading order. Chip and Mult counters tick up, triggering Modifiers shake, and the line total flies into the round score. Haptic tick per trigger (toggleable). Speed 1×/2×/4×; reduced-motion setting respected.
- **Typography:** a geometric sans for UI and a tabular monospace for numbers, both open-licence fonts bundled with the game.
- **Theme:** dark background with high-contrast tiles. All art is made for this game (vector shapes and shaders in Godot); nothing from the reference is used.
- **Android lifecycle:** autosave on every action and on `NOTIFICATION_APPLICATION_PAUSED`; the back button opens the pause menu, never quits a run silently.

## 14. Architecture (Godot 4.7, GDScript)

Godot 4.7.2 with the **Compatibility** renderer (OpenGL ES 3), the widest-supported option on Android. GDScript only, no C#, so Android export needs no .NET runtime.

```
operand/
  catalog/            content definitions (names, text, numbers): source of truth for docs and game data
  tools/              Node dev tools: catalog/checklist builder, reference verifier, solvability simulator
  godot/              the game (open this folder in the Godot editor)
    project.godot
    data/catalog.json generated from catalog/ by tools/build-catalog.mjs (reference names stripped)
    core/             pure logic, no nodes: expr, hands, grid, scoring, rng, run state, shop, economy, save
    content/          one script per item with hook methods: modifiers/, tools/, anomalies/, bosses/, bags/, theorems/
    autoload/         Game (run state + signals), Content (loads catalog.json, registers handlers), Save, Settings
    ui/               scenes and scripts: Grid, Tile, Rack, CardRow, Shop, menus; read state, emit actions
    tests/            headless runner; writes tests/tested.json for the checklist
```

- **Hook API**, mirroring the reference's context events (confirmed in its card logic: `setting_blind`, `before`, `individual`, `repetition`, `joker_main`, `after`, `discard`, `end_of_round`, `selling_card`, `reroll_shop`, `open_booster`, …). An item script extends a base `Effect` class and overrides only what it needs: `on_blind_start`, `before_line`, `on_tile_scored`, `on_tile_repeat`, `on_held`, `on_line_scored`, `after_line`, `on_discard`, `on_round_end`, `on_shop_enter`, `on_reroll`, `on_pack_open`, `on_buy`, `on_sell`, `on_use`, `modify_rules`. Each receives a `ScoreContext` (chips, mult, line, tile, run state, RNG) and returns effects. `modify_rules` lets bosses, bags and Theorems change rules (banned operators, hand size, tolerance) without touching core code. This replaces the reference's long name-check chains with one script per item.
- **Logic/UI split.** `core/` scripts extend `RefCounted` and never touch nodes, so they run in headless tests. UI scenes listen to `Game` signals and play animations from a returned event list (the reference queues events in the same way).
- **State.** One run-state object made of plain Dictionaries/Arrays, serialisable with `JSON.stringify`.
- **RNG.** One run seed, with named `RandomNumberGenerator` streams (`grid`, `draw`, `shop`, `pack`, `mod:<id>`) derived by hashing seed + name, so changing shop logic does not shift grid generation. Seeds are shareable.
- **Save.** `user://run.json` (current run) and `user://profile.json` (unlocks, stats, collection), each with a schema version and migrations. Written via a temp file then renamed, so a killed app never leaves a half-written save.
- **Unlocks.** Data-driven like the reference: each locked item carries `unlock: {type, amount}` checked against profile counters.
- **Tests.** `godot --headless --path godot --script res://tests/run_tests.gd`. Exit code 1 on failure, usable in CI.
- **Android export.** Godot Android export template (Gradle build), min SDK 24, target the current Play requirement, arm64-v8a + armeabi-v7a. Building the APK needs the Android SDK and a debug keystore on the build machine, which is not set up in this container (see milestone M1).

## 15. Balance approach

- A **balance bot** plays full runs headless: it searches valid expressions per line and greedily picks the best scoring one with simple shop heuristics. It reports win rate per Ante, per Bag and per Modifier pick rate.
- **Target:** about 50% win rate for the bot at Rigor 1 with no Modifiers through Ante 2. No single Pattern or Form should exceed about 25% of total score across bot runs.
- "Balanced" in the checklist means an item has been through at least one bot pass with its numbers recorded.

## 16. Contradictions, gaps and assumptions

| # | Issue in the brief | Resolution (assumption, open to change) |
|---|---|---|
| 1 | Kakuro forbids repeated digits; the brief wants repetition rewarded | Repeats allowed by default. The Purist boss and Classic Kakuro challenge restore the rule. |
| 2 | "Choose any operation freely" vs bosses that forbid operations | Freedom is the default; bosses restrict it temporarily, which is the challenge the brief asked for. |
| 3 | Order of evaluation was unspecified | Standard precedence, left to right; parentheses only through Theorems/Tools (§5). |
| 4 | Division results | Must be exact at each step (Floor Function modifier relaxes this). |
| 5 | What a "hand" is when operators and numbers both matter | Two axes, Pattern × Form, summed into one Chips × Mult (§7). |
| 6 | Reference has suits and face cards; tiles have digits only | Suits → operators; face cards → primes (§11). |
| 7 | "Every Joker equivalent" vs "do not merely rename" | Mechanics kept; triggers rebuilt on maths concepts where possible; 18 math-only originals added. Hand-type Jokers remain structurally close (noted in 01-analysis). |
| 8 | Fixed targets with random tiles could soft-lock | Hidden-solution generation, discards, Miss submissions and grid Tools (§4, §5). |
| 9 | Brief's example "4 × 3 ÷ 2 = 6" relies on left-to-right order | Consistent with §5: × and ÷ share precedence and evaluate left to right. |
| 10 | Source code supplied in parts | Item prototypes verified by `tools/verify-reference.mjs`; challenges, scoring order and shop rules await the remaining files (01-analysis). |
| 11 | A secret top hand per axis | Quint (Pattern) is secret until played; Spectrum (Form) is visible but rare. |

## 17. Milestones

| Milestone | Scope | Done when |
|---|---|---|
| M1 Core | Evaluator ✓, Pattern/Form detection ✓, grid generator, junctions, scoring pipeline, run loop (8 Antes), touch UI, main menu, game over, victory, save/load, debug APK | A full run is playable on an Android phone with no content items; core logic covered by headless tests |
| M2 Systems | Hook registry, shop, economy, packs, Planets/Moons, Theorems, Tools, Anomalies, Bags, Bosses, Lemmas, Rigor, tile mods | Each system works with at least 3 items |
| M3 Content A | All 22 hands and celestials, 36 Theorems, 27 Tools, 19 Anomalies, 20 Bags, 36 Bosses, 24 Lemmas, 19 tile mods | Checklist "implemented" and "tested" counts match catalog for these categories |
| M4 Content B | All 168 Modifiers | Same, for Modifiers |
| M5 Meta | Unlocks, Collection, Challenges, Achievements, stats, Endless, seeded runs | Same |
| M6 Polish | Animations, audio, mobile layout, accessibility, balance bot passes, bug fixing | Bot targets met; edge-case test list passes |
