# Phase 1: Reference Analysis

## Status of the source material

**The reference game's source code has not been supplied yet.** The repository contains no Lua files or game archive. This inventory is therefore built from the reference game's publicly documented behaviour: its item lists, effects and rules as players see them. Every catalog row has a "Verified vs source" column that stays at 0 until the code is supplied and each item is checked against it.

When the code arrives:

1. Put it **outside** this repository (for example `../reference/`). It is proprietary and must not be committed or redistributed.
2. It should come from a copy you legally own.
3. It is used only to confirm mechanics: numbers, trigger order and edge cases. No code, text, art, sound or names are copied into OPERAND.

## Expected architecture of the reference (to confirm against the code)

The reference is a LÖVE2D (Lua) game. Its well-known layout:

| Area | Expected location | What to confirm |
|---|---|---|
| Item prototypes (Jokers, Tarots, Planets, Spectrals, Vouchers, Decks, Enhancements, Editions, Seals) | `game.lua`, item prototype init (`P_CENTERS`, `P_BLINDS`, `P_TAGS`, `P_SEALS`, `P_STAKES`) | full item counts, costs, rarities, unlock conditions |
| Run state machine | `globals.lua` / `game.lua` (`G.STATES`) | states: blind select, selecting hand, hand played, draw, round eval, shop, pack opening, game over |
| Hand evaluation | `functions/misc_functions.lua` (poker-hand evaluation: flush, straight, N-of-a-kind helpers) | hand priority, "contains" semantics, Four Fingers / Shortcut hooks |
| Scoring | `functions/state_events.lua` (play evaluation) | phase order: base → scored cards (with retriggers) → held cards → Jokers → editions |
| Joker behaviour | `card.lua` (Joker calculation, keyed by context flags) | context names and every Joker's numbers |
| Blinds / Bosses | `blind.lua` | boss debuff rules, showdown pool, requirement multipliers |
| Decks, Tags, Stakes | `back.lua`, `tag.lua` | start modifiers, tag triggers, stake stacking |
| Shop, packs, rerolls | `functions/common_events.lua`, `functions/button_callbacks.lua` | slot counts, pack sizes, pool weights, reroll pricing |
| Randomness | seeded pseudorandom by named key | stream separation per purpose |
| Save / profile | `engine/save_manager.lua`, `engine/string_packer.lua` | what is persisted and when |
| UI / animation | `functions/UI_definitions.lua`, `engine/*` (event queue, moveable, sprite) | event-queue animation timing used for score "count-up" feedback |

**Architectural lesson for OPERAND.** The reference resolves Jokers in a long chain of name checks inside one function. OPERAND uses a **hook registry** instead: each modifier declares handlers for named events (`onTileScored`, `onLineScored`, `onHeld`, `onRoundEnd`, `onShopEnter`, …). Adding content then means adding one data entry plus its handlers, with no core edits (see [02-design.md §14](02-design.md#14-architecture)).

## System inventory

Every system found, and whether it carries over.

| # | Reference system | Carries over? | OPERAND equivalent |
|---|---|---|---|
| 1 | Run loop: blind → play → cash out → shop | Yes | Same loop; a blind is a grid |
| 2 | 52-card deck, 8-card hand, select up to 5 | Translated | 36-tile bag (1–9 ×4), 8-tile hand, fill one grid line per Play |
| 3 | Hands (plays) and discards per round | Yes | Plays (submit a line) and discards |
| 4 | Poker-hand detection (12 hands, 3 secret) | Translated | Two axes: **Pattern** (14, from digits) × **Form** (8, from operators) |
| 5 | Chips × Mult scoring with ordered phases and retriggers | Yes | Same structure; tiles score in reading order; junction tiles score again in every line they sit in |
| 6 | Hand levels via Planet cards | Yes | Planets level Patterns, Moons level Forms |
| 7 | Jokers: 150, four rarities, 5 slots, ordering matters | Yes | 150 Modifiers mapped one-to-one, plus 18 math-native originals |
| 8 | Tarot cards (22) | Yes | Tools: tile edits use arithmetic (double, halve, complement), plus grid tools |
| 9 | Spectral cards (18) | Yes | Anomalies |
| 10 | Vouchers (16 base/upgrade pairs) | Yes | Theorems with the same dependency pairs, plus 2 math pairs (Brackets, Estimation) |
| 11 | Decks (15) | Yes | Bags (15 mapped, 5 from the brief) |
| 12 | Small / Big / Boss blinds, 8 Antes, Endless | Yes | Same |
| 13 | Boss Blinds (23 regular, 5 showdown) | Yes | 28 mapped + 8 originals |
| 14 | Skip-blind Tags (24) | Yes | Lemmas |
| 15 | Stakes (8, cumulative) | Yes | Rigor levels |
| 16 | Enhancements (8), Editions (4), Seals (4), Stickers (3) | Yes | Coatings, Finishes, Marks, Stickers |
| 17 | Booster packs (5 kinds × Normal/Jumbo/Mega) | Yes | Same structure |
| 18 | Shop: slots, reroll pricing, sell value | Yes | Same rules |
| 19 | Economy: blind reward, per-hand bonus, interest | Yes | Same, retuned |
| 20 | Seeded RNG per purpose, shareable seeds | Yes | Named RNG streams |
| 21 | Unlocks, discovery, Collection | Yes | Same |
| 22 | Challenges (around 20, fixed rule sets) | Yes | Mapped; less-certain reference effects marked *(approx.)* |
| 23 | Achievements | Replaced | 24 original math-themed achievements |
| 24 | Profiles, stats, run history | Yes | Single profile first, stats and history |
| 25 | Save / continue | Yes | Autosave after each action |
| 26 | Face-down cards | Yes | Face-down tiles |
| 27 | Suits | **Translated** | Tiles have no suit. Suit-keyed effects move to the four operators: ♥ → +, ♦ → ×, ♠ → −, ♣ → ÷. "Flush" becomes a pure Form. |
| 28 | Face cards (J, Q, K) | **Translated** | Prime tiles (2, 3, 5, 7) are the special group. Rank-specific effects use Ace → 1, Jack → 7, Queen → 8, King → 9. |
| 29 | Art, shaders, music, sound | **Not adapted** | Proprietary. OPERAND uses its own CSS/SVG visuals and synthesized audio. |
| 30 | Steam/console layer, localization | **Not adapted** | Out of scope for a browser game |

## Content counts

From [04-checklist.md](04-checklist.md), which is generated from the catalog data:

| Category | Reference items | Mapped | OPERAND originals |
|---|---|---|---|
| Jokers → Modifiers | 150 (61 C / 64 U / 20 R / 5 L) | 150 | 18 |
| Poker hands → Patterns + Forms | 12 | 12 | 10 |
| Planets → Planets + Moons | 12 | 12 | 10 |
| Vouchers → Theorems | 32 | 32 | 4 |
| Tarot → Tools | 22 | 22 | 5 |
| Spectral → Anomalies | 18 | 18 | 1 |
| Decks → Bags | 15 | 15 | 5 |
| Boss Blinds → Bosses | 28 | 28 | 8 |
| Tags → Lemmas | 24 | 24 | 0 |
| Stakes → Rigor | 8 | 8 | 0 |
| Enhancements / Editions / Seals / Stickers | 19 | 19 | 0 |
| Booster packs | 5 kinds | 5 | 0 |
| Challenges | 21 listed (count to confirm) | 21 | 1 |

## Items that translate imperfectly

These are recorded so the decisions are visible:

- **Hand-type Jokers.** For example, "+8 Mult if Pair" becomes Doublet. The Pair concept carries over unchanged, so these equivalents are structurally close. Their identity comes from the new triggers around them (Forms, junctions, targets) and from 18 originals that only make sense in a maths game (Cross Product, Floor Function, Factorial, …).
- **Suit converters (Star, Moon, Sun, World).** Without suits, these four became arithmetic tile edits: Double, Halve, Complement and Decrement.
- **Sigil (all cards one suit).** Became Mirror Field (every tile in hand becomes 10 − n), which is the closest whole-hand transformation.
- **Splash (non-scoring cards score).** Every tile in a line already scores in OPERAND, so the equivalent scores tiles *adjacent* to the line instead.
- **Flush House and Flush Five.** These do not exist as separate hands, because "flush" is now the Form axis. Their top-tier slot goes to the Triad and Spectrum Forms.
