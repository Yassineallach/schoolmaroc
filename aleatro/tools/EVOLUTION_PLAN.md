# Aleatro evolution: audit and plan

The goal is to make the game more polished, deeper and more replayable
**without changing any existing rule**. Everything below adds to the game or
changes only its presentation; the scoring numbers, the content and the
progression stay exactly as they are.

---

## 1. Audit: what exists today

### Architecture (Godot 4.7, GDScript, about 14,700 lines)

| Layer | Files | Role |
|---|---|---|
| Rules | `game_state.gd` (1,689 lines) | The run: deck, hand, blinds, money, shop rolls, packs, tags, vouchers, spells, end of round. `to_dict()` / `from_dict()` save and restore a run. |
| Scoring | `scoring.gd` (456), `poker.gd` (160) | `Poker.evaluate` names the hand; `Scoring.compute` returns an ordered list of scoring **events** (base, per-card chips/mult/xmult/money, retriggers, held-card effects, charm effects, "balance"). |
| Content | `data.gd` (755) | 150 charms, 32 vouchers, 24 tags, 28 boss blinds, 15 decks, 8 stakes, 30 challenges, spells, omens, runes, 15 packs, 8 enhancements, 4 editions, 4 seals, stickers. |
| Progression | `unlocks.gd`, `achievements.gd`, `save_manager.gd` | 40 charm and 16 voucher unlock goals, career stats, 30 Play Games achievements and 4 leaderboards, 3 profiles, versioned run saves. |
| Presentation | `main.gd` (4,190), `card_view.gd`, `charm_view.gd`, `spell_view.gd`, `pile_view.gd`, `glide.gd`, `motes.gd`, `fx.gd`, `mascot.gd` | Every screen, animation, popup, particle and sound cue. |
| Look | `palette.gd`, 10 shaders | Velvet Lounge colours; table swirl, editions, flames, burn, CRT, splash. |
| Services | `ads.gd`, `play_games.gd`, `net_gate.gd`, `loc.gd` | AdMob, Play Games, internet check, 10 languages. |

### How a played hand is shown now (`main.play_selected`)

1. The selected cards glide to the play row; face-down cards flip.
2. `Poker.evaluate` names the hand; boss blocks and charm "pre-score"
   notes are shown.
3. `Scoring.compute` builds the event list.
4. Each event is shown in turn, **0.3 s apiece, whatever it is**: a bump on
   the card or charm, a "+30" / "+4 Mult" / "x1.5 Mult" popup, motes, and a
   sound whose pitch rises with each step.
5. The total (`floor(chips × mult)`) appears on the hand label and counts up
   into the round score; flames burn once the target is reached.
6. Glass cards shatter, destroyed cards dissolve, played cards go to the
   discard pile.

Speed comes from one setting (1×, 1.5×, 2×, 3×) that scales the whole game
clock. There is no way to skip a long chain.

### Findings

- **Rules and presentation are mostly separate**, which makes safe extensions
  possible. The one exception: the animation loop in `main.gd` adds up the
  final total itself (chips, mult, the *Rich get Richer* cap) and applies
  money from scoring. A presentation change there could change a result by
  accident, so this calculation should move into `Scoring`, unchanged, and be
  verified against the current numbers before any animation work.
- **No automated tests in the repository.** The regression suite I used
  before lived only on the cloud machine and was lost when it was reset.
  Every change in this plan needs a committed safety net first.
- **Pacing:** a big hand with 20+ events takes 6 s or more at 1×, and every
  event gets the same weight, so the important moments (a xMult, a retrigger,
  crossing the target) don't stand out.
- **Feel gaps:** no tap-to-speed-up during scoring; Chips and Mult never
  visibly "combine"; the round score has no progress meter toward the
  target; the cash-out, shop and run-end screens appear at once rather than
  building up; haptics are used in only a few places.
- **Identity gaps:** the content, names and challenge list are a direct port
  of Balatro (the code comments say so). Charm cards are printed "JOKER";
  stakes and seals use Balatro's colour coding. New content should be
  original, not more of the same.
- **Saves:** run saves carry a version number. Any new run field must default
  safely when an older save is loaded.
- **Play Games:** the 30 achievements already use the 1,000-point maximum,
  so new achievements in Play Games can't add points. New milestones should
  live in the game's own Collection.

---

## 2. Plan

Each phase ships separately, is tested before moving on, and never changes a
rule.

### Phase 0. Safety net (first, before anything else)

- `tools/tests/`, committed and run with one command:
  - **Scoring golden master:** thousands of seeded random hands, with random
    charms, editions, enhancements, seals, bosses and hand levels, recorded
    through `Scoring.compute` and the final total. Any later change must
    reproduce every number exactly.
  - **Save compatibility:** load runs and profiles saved by the current
    version (stored as fixtures) and check them field by field.
  - **Automated play:** full runs driven through the real UI, as before
    (blind select, play, discard, shop, packs, game over), in English and
    Arabic.
- Move the total calculation out of the animation loop into `Scoring`,
  unchanged, proven identical by the golden master.

### Phase 1. Scoring presentation and game feel

All timing goes through one tempo setting. Reduced motion and speed settings
keep working.

1. **Scoring sequence in clear beats:** cards land → hand name and level
   stamp → each scoring card in turn (lift, tick, chips) → held cards →
   charms → Chips and Mult **slam together** into the total → the total
   counts into the round score.
2. **Pacing by importance:** small "+chips" ticks speed up as a chain grows;
   xMult, retriggers, money and boss effects get their own weight (pause,
   pitch, flash, haptic).
3. **Tap to hurry:** a tap during scoring plays the remaining events at high
   speed. The result is already decided before the animation starts, so it
   never changes.
4. **Target meter:** the round score gets a progress bar toward the blind's
   target that fills with each hand, with a distinct "cleared" moment.
5. **Card handling:** selection lifts and tilts toward the finger, cards
   settle on release, the hand re-fans smoothly, and played cards leave with
   a stagger.
6. **Screens that build:** the cash-out tallies line by line with coins; the
   shop slides in its shelves; packs fan open; blind select deals its three
   blinds. Victory and game-over screens get their own staging, with run
   stats counting up.
7. **Haptics:** one consistent vocabulary (light tick, medium thud, heavy
   slam), used sparingly and off when vibration is off.

### Phase 2. Visual identity

1. **Card categories:** distinct frames and textures for charms by rarity,
   spells, runes, omens and vouchers (felt, foil leaf, wax, brass plate),
   all in the Velvet Lounge palette.
2. **Number typography:** one numeric style for the whole game, with
   tabular digits, size by magnitude and colour by kind.
3. **Living table:** the swirl's speed and brightness follow the moment
   (calm in the shop, tense in a boss blind, brighter as the target nears).
   Subtle dust motes; no clutter.
4. **Charm cards without the "JOKER" print:** a new frame treatment that
   covers the printed side text with the charm's own name band. Ideally the
   art itself is redrawn; that is an art job for you or an artist.

### Phase 3. Depth and replayability: new, original, all optional

These add choices; none changes an existing rule.

1. **Side bets (optional, per blind):** before a blind, the player may take
   one of two offered bets, for example "Win with 2 hands or fewer: +$6" or
   "Play no Pairs: a free Rune". Winning pays in existing currencies (money,
   tags, spells); losing a bet only forfeits its reward. A new decision every
   blind, with no change to the blind itself.
2. **New original charms (about 20):** built on the existing event system
   (`Scoring`), designed around under-used combinations (seals, held cards,
   omens, discards), with original names and art. Added to the shop pool
   and the Collection, each with an unlock goal.
3. **Daily deal:** one seeded run per day, the same for every player (the
   seed comes from the date, so no server is needed), with a best-score
   history in the Collection.
4. **New challenges (about 8):** original rule sets built from the existing
   challenge engine (`apply_challenge`).
5. **Milestones and cosmetics:** new in-game milestones (not Play Games
   achievements) that unlock card backs and table themes. They change looks
   only.

### Phase 4. Performance and final QA

- Profile on a mid-range Android device (the game already has `Prof`
  timers): shader cost per card, particle counts, redraws during scoring.
- The full test suite, the golden master and save compatibility on every
  change.

---

## 3. What stays exactly as it is

The rules of every hand, chip, mult and money value; all 150 charms and their
effects; spells, runes, omens, vouchers, tags, bosses, decks, stakes and
challenges; blind targets; shop prices and odds; unlock goals; Play Games
achievements and leaderboards; save files and profiles.
