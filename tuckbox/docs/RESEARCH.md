# What to learn from Patrick's Parabox and its relatives

Research done 22 December 2026, before any of it was built. It ends with a ranked list to choose from.
Since then numbers 2 (as a six-level world), 5, 7 and 8 of that list have been built. The world names and
measurements below are from before.

**How to read the claims.** *Verified* means I read the page or ran the measurement. *Summary only*
means it came from a search result or an automatic review digest, and I did not open the source.
*Hypothesis* is my own reasoning. Short quotes were read through a page reader that can shift a word,
so check the link before reusing one. I did not play any of these games for this report.

## The short version

1. **Boxwards has no rule of its own yet.** Pushing, entering, leaving, eating, boxes inside
   themselves and both endless loops all have a counterpart in Patrick's Parabox. The wooden look is ours, the
   puzzles are not yet distinct. This matters most.
2. **The best candidate is "a full box is heavy".** Tuck something into the box and it can no
   longer be pushed, so you go inside it instead. It fits the name and grows out of a rule we have.
3. **Being stuck is the weak spot of the genre, and of Boxwards.** Can of Wormholes answers it with
   small playable hint levels. Players love that, and Parabox players complain that they have none.
4. **Nobody outside this project has played Boxwards.** A session with about five new players should
   come before any large level work.

## 1. What Patrick's Parabox does

### Facts

| Topic | Finding | Status |
|---|---|---|
| Maker, dates | Patrick Traynor. PC on 29 March 2022, Switch and PS5 on 26 July 2023, music by Priscilla Snow ([Wikipedia][wp]) | Verified |
| Size | 364 levels ([Wikipedia][wp]). "Over 350" on [Steam][steam] | Verified |
| Price and score | $19.99. 99% positive across 2,301 English reviews on the day I looked ([Steam][steam]). Metacritic 84 ([Wikipedia][wp]) | Verified |
| Phones | No official Android or iPhone version found. Download sites offering one are not the developer's | Verified as "none found" |
| Worlds, in order | Intro, Enter, Empty, Eat, Reference, Swap, Center, Clone, Transfer, Open, Flip, Cycle, Player, Possess, Wall, Infinite Exit, Infinite Enter, Multi Infinite, then Challenge, Gallery and three appendices: Priority, Extrude, Inner Push ([player guide][guide]) | Verified list. I could not open a page that defines every rule |

### How the rules were chosen

- Entering only through the middle of a side was a decision. An early version tried the other tiles
  too, and Traynor dropped it as "inelegant" ([design article][ga]). *Verified.* Boxwards made the same choice.
- His stated principle: "Prioritize natural/organic behavior of the system" and avoid arbitrary
  choices ([design article][ga]). *Verified.*
- Rules that did not fit the main game went into the appendices, each marked with a symbol in the
  corner. A player still asked whether the rules had changed, because nothing says so
  ([discussion][appx]). *Verified.*

### How the levels were made

- Explore the system, find something surprising, then build a puzzle around that discovery
  ([IGF interview][igf]). *Verified.*
- "Make the easiest possible version of a puzzle, that still features the interesting idea or point"
  ([design article][ga]). *Verified.*
- Early playtests showed too few introductory puzzles and a curve that was "way too steep". The fix was
  more levels that look at the same idea another way, with some made optional or removed
  ([IGF interview][igf]). *Verified.*
- He cut a lot: "I was pretty ruthless when it came to iterating on puzzles" ([design article][ga]). *Verified.*
- Optional levels are marked. Challenge levels have red borders and side levels blue ones
  ([player guide][guide]). *Verified.*

### Teaching, as seen in the first world

One [level-by-level analysis][sub] describes it (*verified* that it says this): move and place one
block; undo and push two in a line; a block stuck against a wall. Then boxes you can enter: push a
block in against a wall, walk through a box you just placed, use the box to reach the far side of a
block four times over, push out from inside, and finally combine all of it. One new idea per level, then repeat it.

### What people praise and complain about

| Praise | Complaint |
|---|---|
| New ideas one at a time, "elegant and satisfying" curve ([Room Escape Artist][rea]) | "More than half was spent in very easy tutorial-esque levels" ([Steam review][aosih]) |
| About half the levels are optional, "a great design choice" ([Room Escape Artist][rea]) | Too many similar puzzles, then sudden spikes ([Vaporlens][vapor], automatic digest) |
| Soundtrack "ended up being worth the price of entry" ([PC Gamer][pcg]) | "A bit cold", sparse, no story ([Room Escape Artist][rea]) |
| Surroundings stay visible when you enter a box ([design article][ga]) | Endless zooming causes motion sickness, and the setting that stops it is hard to find ([thread 1][ms1], [thread 2][ms2]) |
| | No hints. The digest counts 25 mentions ([Vaporlens][vapor]), and players wrote a three-step nudge guide themselves ([Parahint][hint]) |

## 2. What the relatives do better

| Game | Worth learning | Source |
|---|---|---|
| **Can of Wormholes** | Every stage has "an optional alternative mini-stage designed to tease out the key insight". 98% positive of 573 reviews. A reviewer says the hints avoid "the feeling of frustration", a player says they remove the guilt, and the same player still got stuck on some of them | [Steam][cow], [LadiesGamers][lg], [player blog][cowblog] (translated). Verified |
| **A Monster's Expedition** | If you are stuck there is usually another puzzle to try. The music "quiets down as you pause to think". Designed for short sessions | [Game Developer][ame]. Verified |
| **Cocoon** | Also has worlds inside worlds. Each world keeps the colour of its orb "so that you don't get too confused". Starts with world-jumping and no puzzles. Each puzzle is only slightly harder than the last. A distracting feature was cut | [Game Developer][cocoon]. Verified |
| **Baba Is You on phones** | Drag moves one tile, two fingers undo. The reviewer wanted a choice of controls | [TapSmart][baba]. Verified. $6.99 on Google Play: summary only |
| **Recursed** | Rooms inside chests, but as a platform game. Leaving a room resets it | [Game Wisdom][rec]. Summary only |

## 3. Boxwards measured

I searched every position the player can reach in each of the 78 levels with the project's own rules
engine. Four of them (out-9, tog-3, tog-7, tog-8) have over 1.5 million positions, so their figures are partial.

| Measurement | Result | What it suggests |
|---|---|---|
| Positions from which the level can no longer be won | Median 74% per level. At least half in 56 of 78 levels | Players will often be stuck without knowing it |
| Moves along the stored solution where another legal move loses the level | At least one in 44 of 78 levels | Undo has to be the obvious reflex |
| Shortest solution, by world | Endless in jumps from 12 moves to 26. Eat goes 3, 14, 12, 22 | Two likely spikes. Solution length is only a rough stand-in for difficulty |
| Levels that random moves solve at least half the time, in 200 moves | 12 of 78 | Fine as openers, as long as each one shows something |
| Lost positions that can be spotted because a crate stands where no crate can ever be saved | Median 74%, across the 61 fully searched levels that have lost positions | A reliable "you are stuck" signal is possible. It misses the rest, including nearly everything in 7 levels |

## 4. Side by side

| | Patrick's Parabox | Boxwards today | Gap |
|---|---|---|---|
| Rules | About 18 worlds of variations, plus appendices | Same core, fewer variations | **No rule of its own** |
| Level origin | Found by hand, cut hard after playtests | 15 hand-made, the rest generated and then picked. All proven solvable, none playtested | **Solvable is not the same as interesting** |
| Order | Eat comes early, the infinite worlds last | Eat is world 7, after both endless worlds | Eating is easier to grasp than infinity. Consider swapping |
| Being stuck | Optional levels, no hints | Two levels open at a time, no hints | **Add hints** |
| Optional levels | Marked by colour | None. The next world needs all but one level solved | Mark a main path |
| Look | Flat, abstract, "a bit cold" | Painted wood, warm | Ours is stronger. Keep it |
| Motion | Zoom setting hard to find | "Less movement" switch in the menu, off by default | Follow the phone's own setting |
| Shape and colour | One reviewer struggled with slightly different shades | Every kind has its own mark | Already solved |
| Undo | Yes | Unlimited, and restart can be undone | Already good |
| World names | Enter, Eat, Infinite Exit, Infinite Enter, Appendix | Enter, Eat, Endless out, Endless in, Appendix | **Too close. Rename** |

**Copyright and store rules.** The US Copyright Office says the idea for a game, its name and the methods
for playing it are not protected, while its art and text can be ([Copyright Office][cr]). Google Play
bans titles or icons so similar that users may be misled ([policy][gp]). So similar rules are not
forbidden, but level layouts, art, names and store text should be clearly ours. Do not copy any Parabox
level, and do not use its name in the store listing. This is not legal advice.

## 5. The rule that could make Boxwards its own game

### First choice: a full box is heavy

**Tried and taken out.** It was in versions 0.2.0 to 0.9.0. The owner then asked for the rules of the original
and nothing else, so 0.10.0 removes it.

> A box with a thick base can be pushed only while it is empty.

- **It uses what we have.** In Boxwards you push first and enter only if the box will not budge. A full
  heavy box never budges, so you walk into it even on open floor. Tucking a crate inside turns a thing you
  push into a place you enter. Today you need a wall behind the box for that.
- **You can see it.** The contents are already drawn inside every box, so there is no hidden counter.
- **It gives a reason to pack and unpack**, which is what the old name, Tuckbox, promised.
- **It meets the strange rules well.** A heavy box that contains itself is never empty, so it can never be
  pushed. Eating the last crate inside makes the box light again.
- **Old levels stay valid**, because only boxes with the thick base follow the rule.

Three levels it suggests: put a crate in the box to anchor it, then use it as a doorway; bring the crate out
so the box can reach its goal; and fill the box from the wrong side, so you must go in and push the crate out.

*Hypothesis.* One search found no game with this rule, only fixed box weights. That is weak evidence, and I
could not read the definition of every Parabox world. Whether it gives good puzzles is unknown until tried.
One choice is open: whether the player inside counts as contents. I would say no.

### Second choice: a box with a lid

> The lid shuts after the first thing goes in, and opens again when it is pushed from inside.

Easy to read as a toy, but it adds a state to remember and more ways to get stuck. Keep it in reserve.

## 6. Recommendations, in order

| # | Do this | Why | Size | Risk |
|---|---|---|---|---|
| 1 | **Watch about five new players** for 30 minutes each, silently. Note where they stop and what they think each rule is | Parabox's curve was fixed this way. We have no player evidence | Small, needs people | None |
| 2 | **Prototype "a full box is heavy"**: the rule, six rough levels, then decide | The only change that makes the game distinct | Medium | It may be dull. Six levels will show it cheaply |
| 3 | **Playable hints**: a button opens a tiny level that shows the one idea you are missing | Best-loved feature in the closest relative, and missing from Parabox | Large. Start with the last three levels of each world | A bad hint level is another place to get stuck |
| 4 | **Rework the levels by hand**: write each level's idea in one sentence, and replace any level without one. Smooth the two spikes | A generator proves a level works, not that it teaches something | Large | Takes several playtest rounds |
| 5 | **Main path and side levels**: around five needed per world, the rest visibly optional | Praised in Parabox. Lets us keep hard levels without blocking anyone | Small | None |
| 6 | **Quiet "stuck" signal**: the undo button nudges once when a crate can no longer be saved | Lost positions are common and invisible today | Medium | Some players want to find out for themselves, so make it a setting. It must never claim to catch everything |
| 7 | **Follow the phone's "remove animations" setting** on first launch | Zoom sickness is a repeated Parabox complaint. Godot 4.7 has a call for it, but on the emulator it never reported the setting, so the game reads Android's own value | Small | Needs checking on a real phone |
| 8 | **Rename the worlds** in toy language, and move Eat before the endless worlds | Removes the closest resemblance to Parabox | Small. Save data uses level ids, so progress is safe | None |
| 9 | **Music thins out while you think** | Works well in A Monster's Expedition | Small | None |

**Leave out:** limited undo, move counters and stars (they punish experimenting), more copied Parabox
variations such as cloning or possession, and more levels before the present ones are proven.

**Order of work:** 1 and 2 together, with 5, 7 and 8 alongside because they are small. Then decide on the heavy
box. After that 4 and 3, since hint levels should be written for final levels. 6 and 9 come last.

## 7. Before a Google Play release

- *Verified on our test build:* it targets Android 16 (API 36), and its native libraries are aligned for
  16 KB memory pages.
- *Summary only, from third-party guides:* new apps must target Android 16 (API 36), and personal developer
  accounts created after 13 November 2023 need 12 testers for 14 days. Check both in Play Console.
- The name Boxwards still needs a trademark check.

## 8. What I could not confirm

- The Parabox wiki, the PSU, Thinky Games and TouchArcade interviews, and the Eurogamer and Rock Paper Shotgun
  reviews refused automated reading. The slides of Traynor's design talk
  were read later, and the level design was reworked from them. See `PUZZLES.md`.
- How many levels each Parabox world has, and how many unlock the next.
- The exact Parabox rule order for push, enter and eat. Found since, on the official level format page. See `RULES.md`.
- Whether the measured "lost" positions match where people really get stuck. Only playtests can tell.

[wp]: https://en.wikipedia.org/wiki/Patrick%27s_Parabox
[steam]: https://store.steampowered.com/app/1260520/Patricks_Parabox/
[guide]: https://steamcommunity.com/sharedfiles/filedetails/?id=2791010213
[ga]: https://www.gamedeveloper.com/design/patrick-s-parabox-
[igf]: https://www.gamedeveloper.com/business/road-to-the-igf-patrick-traynor-s-i-patrick-s-parabox-i-
[appx]: https://steamcommunity.com/app/1260520/discussions/0/3267931984805385737/
[sub]: https://siddarthrg.substack.com/p/tutorial-design-of-patricks-parabox
[rea]: https://roomescapeartist.com/2023/03/13/patricks-parabox-hivemind-review/
[aosih]: https://steamcommunity.com/id/Aosih/recommended/1260520
[vapor]: https://vaporlens.app/app/1260520/patricks_parabox
[pcg]: https://www.pcgamer.com/patricks-parabox-is-your-new-indie-puzzle-darling/
[ms1]: https://steamcommunity.com/app/1260520/discussions/0/4338725867371105858/
[ms2]: https://steamcommunity.com/app/1260520/discussions/0/3267931984797027216/
[hint]: https://steamcommunity.com/sharedfiles/filedetails/?id=2799535865
[cow]: https://store.steampowered.com/app/1295320/
[lg]: https://ladiesgamers.com/can-of-wormholes-review/
[cowblog]: https://note.com/noted_godwit7849/n/n199efadf4001?hl=en
[ame]: https://www.gamedeveloper.com/game-platforms/the-relaxing-open-world-puzzle-design-of-i-a-monster-s-expedition-i-
[cocoon]: https://www.gamedeveloper.com/design/the-challenges-of-laying-worlds-upon-worlds-in-puzzle-game-cocoon
[baba]: https://www.tapsmart.com/games/baba-is-you-review/
[rec]: https://game-wisdom.com/analysis/recursed
[cr]: https://www.copyright.gov/register/tx-games.html
[gp]: https://support.google.com/googleplay/android-developer/answer/9888374
