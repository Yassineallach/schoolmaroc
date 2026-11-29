# How Aleatro can be better than Balatro: research and suggestions

**Method:**
- What players criticise in Balatro (Steam reviews and forum threads, review
  sites, mobile reviews).
- What its most popular mods add.
- What other roguelike deckbuilders do that it doesn't (Slay the Spire, and
  the 2025–26 "Balatro-likes" such as CloverPit, Gambonanza, Dungeons &
  Degenerate Gamblers, Beyond Words and Ballardo).

Each suggestion below is checked against Aleatro's code: it **adds** to the
game and changes no existing rule, score or odds.

## What the research found

| What players say about Balatro | How often | Evidence |
|---|---|---|
| The shop's luck decides too much: the build you want never shows up | The most common complaint | Steam negative reviews, review sites |
| The late game narrows: "at ante 5 it's already too late for most scaling jokers" | Common | Steam threads |
| Runs feel the same once you've seen the cards; one looping music track | Common | Review aggregators |
| Run history: see past runs, their decks, jokers and how far you got | **The most requested feature** | Steam feature-request threads |
| Seeds: replay or share a good run | Often requested | Steam threads |
| An undo after a mis-tap (contested: others call it save-scumming) | Mixed | Steam threads |
| On phones: text and tooltips are cramped; Play and Discard sit close together; a mis-tap ends a run | Mobile reviews | Yahoo Tech, review sites |
| A live readout of what each joker is doing (the *JokerDisplay* mod) | One of the best-loved mods | Mod lists |
| No route or event layer between fights: Slay the Spire's map, events and relics create decisions Balatro doesn't have | Design comparisons | Overbaked, TheGamer, others |
| The new Balatro-likes mostly copy the structure with a new theme; the ones praised added a layer (story, opponents, routes) | Reviews | Nintendo Life, OpenCritic, Pocket Tactics |

**Aleatro today:**
- Has: a deck viewer (cards left), hand level shown before playing, 3 music
  tracks, Rank/Suit buttons between Play and Discard (which already separates
  them).
- Doesn't have: run history, custom seeds, a text-size option, a charm
  readout, a score preview, events between blinds, or any way to soften shop
  luck.

---

## Suggestions, ranked by impact

### A. Answer Balatro's biggest complaints

**1. Reserve (shop luck).** *High impact, low effort.*
For $2, the player can reserve one shop item. It stays in that slot through
rerolls and into the next shop, until bought or released.
- **Why:** "the shop never gives me what I need" is the top complaint, and
  this gives players control without changing any odds.
- **How it fits:** the shop already stores its items; a reserved one is kept
  instead of re-rolled. Saved with the run.

**2. The Dealer's Table: events between blinds.** *Very high impact, medium effort.*
After some cash-outs (about 1 in 3), before the shop, a short encounter with
a croupier character offers one choice, for example:
- "Double or nothing: flip for your interest this round."
- "Trade 3 cards from your deck for 1 random enhanced card."
- "Leave a charm with me for one ante; get it back with a random edition."
- "A stranger's offer: a free Omen, but the next blind's target is 10% higher."

Always with a "walk away" option.
- **Why:** this is the layer Slay the Spire players miss in Balatro. It makes
  runs differ and adds story and character. The casino theme suits it.
- **How it fits:** a new screen between cash-out and shop. Rewards and costs
  use only things that already exist (money, cards, charms, tags, spells,
  targets).

**3. Late bloomer charms.** *High impact; part of the "20 new charms" you chose.*
About a third of the new charms are designed for antes 5–8: they grow with
the ante, with money held, or with charms sold, so late picks still matter.
- **Why:** "too late for scaling jokers" is a known complaint.

**4. Run history and run recap.** *High impact, low effort.*
The last 50 runs, each with deck, stake, ante reached, best hand, final
charms, cause of loss and date. After a run, a recap card you can save or
share.
- **Why:** it's the most requested feature in Balatro's own forums, and
  sharing it brings players in.
- **How it fits:** written at game over or victory; stored in the profile.
  Older saves just start with an empty history.

### B. Make it better on phones

**5. Live charm readout.** *High impact, low effort.*
Under each charm, its current value ("+12 Mult", "x2.5", "$4 at end"), as
the JokerDisplay mod does.
- **Why:** it removes most of the tooltip tapping that mobile reviews
  complain about.
- **How it fits:** display only; reads values the game already tracks.

**6. Score preview.** *High impact, medium effort.*
While cards are selected, the hand label shows the likely score
("≈ 1,240"), or a range when chance effects are involved.
- **How it fits:** a dry run of the existing scoring code on a copy of the
  run, never on the real state. It needs care so nothing in the real run
  changes; the golden-master tests guard that.

**7. Text size and a safety on the last hand.** *Medium impact, low effort.*
A text-size option (100 / 115 / 130%), and an optional "hold to play your
last hand" setting.
- **Why:** answers the cramped-text and run-ending mis-tap complaints,
  without the save-scumming problem of an undo.

### C. Replayability

**8. Side bets** (you chose this). Before a blind, take one of two optional
bets, for example:
- "Win in 2 hands or fewer: +$6"
- "No Pairs this blind: a free Rune"

**9. Seeds and Duel codes.** *Medium impact, low effort.*
Type a seed to start a run, or share a 6-letter code from your recap. A
friend plays the same run and you compare scores. That gives head-to-head
play with no server: Balatro's Multiplayer mod is one of its most popular,
and the base game has nothing like it.
- **How it fits:** runs already use a seeded random generator. Seeded runs
  count for nothing on the leaderboards, so they can't be farmed.

**10. New challenges and cosmetics** (you chose this). About 8 original
challenges built on the existing challenge engine. In-game milestones unlock
card backs and table themes (looks only).

**11. Dynamic music.** *Medium impact, medium effort.*
Layered versions of the 3 existing tracks that build as the round score
nears the target, and calmer ones in the shop.
- **Why:** "one looping track" is a common Balatro complaint.

### D. Ideas I'd hold back

- **Undo:** players are split, and it invites save-scumming. The last-hand
  safety (7) covers the real problem.
- **Combo or momentum multipliers in normal runs:** they would change every
  run's scoring, which breaks the "no rule changes" principle. If wanted,
  they belong only in a new deck or challenge.
- **Charm fusion or extra slots:** too large a balance change to the core.

---

## Suggested order

| Order | What | Why first |
|---|---|---|
| 1 | Phase 0 safety net (tests, golden master) | Everything else depends on it |
| 2 | Charm readout, run history, text size, last-hand safety | Cheap, visible and loved; no balance risk |
| 3 | Phase 1 scoring presentation and feel | The "premium" feel you asked for |
| 4 | Reserve, Side bets | New decisions every shop and every blind |
| 5 | The Dealer's Table events | The biggest step beyond Balatro |
| 6 | 20 new charms (a third of them late bloomers), 8 challenges, cosmetics | Content on top of a stable base |
| 7 | Seeds and Duel codes, score preview, dynamic music | Polish and social play |

## Sources

- [Steam: Balatro negative reviews](https://steamcommunity.com/app/2379780/negativereviews/?browsefilter=toprated&snr=1_5_100010_)
- [Steam: Feature request: Run history](https://steamcommunity.com/app/2379780/discussions/0/4357869219921885359/)
- [Steam discussions (seeds, undo)](https://steamcommunity.com/app/2379780/discussions/0/4408543518583045930)
- [Rated.club: Balatro reviews](https://rated.club/gaming/balatro/)
- [Yahoo Tech: Balatro on Android](https://www.yahoo.com/tech/ive-played-most-addictive-mobile-120010462.html)
- [Nexreview: Balatro review](https://nexreview.com/balatro-review/)
- [Switchblade Gaming: best Balatro mods 2026](https://www.switchbladegaming.com/strategy-games/balatro-best-mods-2026/)
- [CC Magazine: Balatro mods worth trying](https://ccmagazine.com/balatro-mods-worth-trying-guide-en/)
- [Overbaked: best roguelike deckbuilders](https://overbaked.studio/blog/best-roguelike-deckbuilders-to-wishlist/)
- [TheGamer: deckbuilders if you love Balatro](https://www.thegamer.com/these-great-deckbuilder-games-will-have-you-asking-balatro-who/)
- [Pocket Tactics: best roguelikes 2026](https://www.pockettactics.com/best-roguelike-games)
- [No Small Games: Balatro-likes at Steam Next Fest](https://nosmallgames.com/2025/03/i-tried-every-balatro-like-game-i-could-find-in-steam-next-fest-2/)
