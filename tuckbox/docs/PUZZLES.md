# Puzzle design: what the original does, and how Boxwards follows it

Research done 23 December 2026. *Read* means the source itself was opened. *Counted* means it was measured by script.
Nothing here copies a level: only lengths and counts were taken from the published solutions.

## What the designer says

From Patrick Traynor's own talk slides, GDC 2024 ([slides][gdc], read) and their page of level ideas
([ideas][ideas], read). The spoken talk itself could not be opened, only its slides and two summaries.

| What they do | In their words |
|---|---|
| Puzzles show off the rules, they do not try to beat the player | "To showcase/communicate, not challenge/stump" |
| One forced idea per level | "Find an interaction and force it" |
| As easy as it can be while the idea still shows | "Removed some solution steps", "Trimmed possibility space", "Kept things bite sized" |
| Some levels only show something | "Show" levels |
| The same idea comes back with a twist | "Investigate variations", four rooms that differ by a few boxes |
| Simple, striking layouts | "Try interesting or extreme geometry" |
| Ideas meet in pairs | "Enumerate mechanic pairs" |
| Most drafts are thrown away | "364 shipping puzzles, over 600 unused drafts" |
| Watching people play fixed the rest | About 15 full-game playtests on video, with new players each time |

The rooms shown on the slides are mostly plain rectangles with zero to two alcoves. Boxes stand in rows, corners or mirrored
pairs, and goals sit side by side. Loose wall blocks are rare.

## The original in numbers

Counted from two published lists of solutions ([one][steamah], [two][gamepretty]). They cover all 364 levels.
The solutions were typed in by players, so they are not always the shortest.

| | Original | Boxwards 0.8.0 | Boxwards 0.9.0 | Boxwards 0.10.0 | Boxwards 0.11.0 | Boxwards 0.12.0 | Boxwards 0.13.0 | Boxwards 0.15.0 |
|---|---|---|---|---|---|---|---|---|
| Levels | 364 | 364 | 364 | 364 | 377 | 390 | 414 | 423 |
| Worlds | 24 places, one of them without levels. The other 23 hold 3 to 38 | 24, holding 13 to 19 | 24, holding 13 to 19 | 24, holding 13 to 19 | 25, holding 13 to 19 | 26, holding 13 to 19 | 26, holding 13 to 19, and 43 in Hard nuts | 27, as before, and 9 in the Gallery |
| Optional levels | 154 (42%) | 97 (27%) | 156 (43%) | 156 (43%) | 162 (43%) | 168 (43%) | 168 (41%) | 177 (42%) |
| Typical main level | 39 moves as typed, not counting the Challenge world | 17 moves at best | 19 moves at best, 28 after the first four of each world | 22 moves at best, 29 after the first four of each world | 22 moves at best, 29 after the first four of each world | 22 moves at best, 29 after the first four of each world | 29.5 moves at best, 34 after the first four of each world | as in 0.13.0 |
| Corners in the biggest room | about 4 to 8, judged by eye from the slides | 14.7 | 9.0 | 9.0 | 9.0 | 9.0 | 9.3 | 8.8 |
| Loose wall blocks per level | almost none, judged by eye | 0.9 | 0.1 | 0.1 | 0.1 | 0.1 | 0.1 | 0.1 |
| Mirrored room outline | most, judged by eye | 28% | 82% | 82% | 82% | 82% | 83% | 81% |
| First four main levels of a world | 35 moves as typed | not counted | 9 moves at best | 14 moves at best | 14 moves at best | 14 moves at best | 24 moves at best | as in 0.13.0 |
| Main levels of 10 moves or fewer | none | not counted | 31% | 12% | 12% | 12% | 9% | as in 0.13.0 |
| Longest solution | 233 moves as typed | not counted | 62 moves at best | 86 moves at best | 86 moves at best | 86 moves at best | 163 moves at best | 163 moves at best |
| Typical optional level | 57 moves as typed, not counting the Challenge world | 28 moves at best | 39 moves at best | 39 moves at best | 39 moves at best | 39 moves at best | 39 moves at best | 47 moves at best |
| Main room is a bare rectangle | not counted | not counted | 82 levels (23%) | not counted | not counted | not counted | not counted | not counted |
| Final challenge | 37 main levels, 96 moves as typed | none | not counted | not counted | not counted | 13 main levels, 39 moves at best | 37 main levels, 80 moves at best | as in 0.13.0 |

*As typed* and *at best* are not the same measure. For 17 levels of the original both are known, and the shortest solutions
come to 82% of the typed ones. By that yardstick the original's first four levels take about 29 moves, its typical main level
about 32, and its Challenge world about 79.

Up to 0.12.0 our worlds started too gently and the last one was no challenge. In 0.13.0, 72 short main levels were replaced by
ones of 24 to 36 moves, and Hard nuts grew by 24 levels of 60 to 163 moves. Optional levels were the
gap that was left, at 39.5 moves against about 47. In 0.15.0, 68 of them were replaced by longer ones, of 42 to 72 moves. The
search found no better ones for Swap shop, Lost and found and Deep sky, so their optional levels are as short as before.

The two lists of worlds do not match one to one, but every idea we know a world of the original is built on now has a place here.
Three were missing until late:

- **Boxes with no walls**, its Empty world. A [player's guide][hint] calls them "borderless" and says a later level has "only
  one side walled off". Trays is our version. Before 0.12.0 only four tiny inner boxes came close.
- **Swapping a loop** from one box to another. Swap shop is our version. Before 0.11.0 no level did it.
- **Coming in at the centre of a side.** Side doors is our version, since 0.10.0.

Trays has 13 levels, about as many as Empty. Swap shop has 13 where the original has 5. With the longer final challenge the total was 414, not 364, and the Gallery makes it 423.

## Same ruler on both games

Measured 29 December 2026 on 0.14.0, and 2 January 2027 on 0.22.0. The original's side is 13 of its boards, rebuilt privately from pictures its developer
published, whose every position could be searched. They are mostly from its early worlds, so this is a small sample.
All figures are medians along a shortest solution.

| | 13 original boards | 0.14.0, all 414 | 0.22.0, all 423 |
|---|---|---|---|
| Moves | 35 | 33 | 37 |
| Share of moves that push something | 35% | 38% | not measured again |
| Switches from one box to another | 3 | 3 | not measured again |
| Times the player goes into or out of a box | 2 | 3 | not measured again |
| Different rules met | 5 | 6 | not measured again |
| Boxes, the player included, and goals | 6 and 3 | 6 and 3 | the same pieces |
| Positions that can be reached | 6,900 | 6,300 | 10,900 |
| Positions from which the level is lost | 58% | 68% | 54% |
| Floor of the biggest room | 29 squares | 22 squares | 30 squares |

Until 0.19.0 ours were tighter, and a wrong move cost more often. In 0.20.0 most levels were loosened, and in 0.21.0 Round trip and
Swap shop again, see "Loosening" below. In 0.22.0 the six strictest of those two worlds were replaced. Steps of the solution beside which a wrong one loses the level went from 1,283 in all to 710,
and 167 levels now have none, where 69 had. Still harsher than the rest: Hard nuts (76% lost) and Together (70%).

17 levels, 8 of them in Swap shop, have too many positions to see them all. Up to 0.20.0 whatever lay beyond the edge of the search was
counted as lost, which made Swap shop look far worse than it is: 78%, where 50% was true. For these the figure now comes from a sample of
positions no further from the start than the solution is long, each of which was tried. Round trip went from 77% to 53%, and its strictest
level from 97% to 72%. Swap shop went from 50% to 41%, and its strictest from 80% to 60%. Before 0.20.0, half of our
levels shared the outline of their biggest room with another level in the same world, because each find is also made into a twist.

Since 0.15.0 there is also an ending that opens the last three worlds, a speed setting, nine levels in three other drawing
styles and a way to make and send puzzles. What the original has and we still do not, apart from languages: cloud saves, and worlds
of very different sizes, from 5 to 29 levels, where ours nearly all hold 13 to 19
with exactly six extras.

What it lacks: hints. Its [Nintendo Life review][nl] names that as its one drawback. Ours has had them since 0.15.0.

## What predicts difficulty

One study timed people on classic box-pushing puzzles ([Jarušek and Pelánek 2010][study], read). Rank correlation with
the median solving time:

| Measure | Rank correlation |
|---|---|
| Number of positions | -0.07 |
| Length of the shortest solution | 0.47 |
| Moves that seem to go the wrong way | 0.69 |
| How often you must switch between boxes | 0.74 |
| How hard it is to split into two separate jobs | 0.82 |

So a long solution is a weak sign of difficulty. Having to go back and forth between boxes is a strong one, and `make` rewards it.

## How levels are made now

1. **A deliberate room first.** Each try starts from one of ten outlines: plain, slim, plus, L, T, U, H, ring, two rooms
   with a gap, or slim with alcoves. The main room keeps it to the end, so nothing smooths every level into a rectangle.
   Corners, loose blocks and scattered doorways in the other rooms cost points. Mirrored outlines earn them.
2. **One idea, unavoidable.** Each recipe names a rule. Switch that rule off and the level must have no solution.
3. **Nothing idle.** A piece that is never moved, entered or left is removed, or the level is dropped.
4. **Polish.** Pieces are lined up or mirrored across the room, and wrong turns closed off, for as long as the idea stays
   unavoidable. Pieces piled into a corner cost points.
5. **Twist.** The same rooms are tried again with one piece moved, to ask for more. The two are played back to back.
6. **Order.** Worlds open with one easy level and a step up to about 20 moves. From the third level on they take 24 or more.
   Lost and found is gentler: 4, 18, 20, then 24.
   No outline may dominate a world. The hardest six of each world are extras. Hard nuts and the appendix start hard,
   and the extras of Hard nuts are the shorter ones.

## Loosening

`levelsmith loosen` takes a finished level and moves walls, pieces and goals a little, thousands of times, towards more floor
and fewer positions that are lost. It keeps only what still

- cannot be solved without the same rules as before, and meets no rule it did not meet before,
- is about as long, switches between boxes about as often, and pushes about as much, so the extra room is no extra walking,
- leaves no piece idle and no floor walled off where nobody can get to.

Each level was tried two to four times and the best kept, or the old one where nothing was better. Versions whose solution came
close to another level's in the same world were passed over: 7 pairs are alike now, where 25 were. First levels of up to
10 moves were left as they were, and the order of the levels is the same, but for Round trip.

Six levels that would not loosen without losing their idea made way for new ones in 0.22.0: round-7, 8, 12 and 19, swap-7 and 11.
They were chosen from about 1,400 finds by length, share lost, room, and then by eye. A new level has a new id, since saves go by id. Who had solved
a replaced main level still has the next world open (`REPLACED` in `src/core/catalog.gd`).

## What a script cannot do

The original was shaped by a person who noticed surprises, and by about 15 people who were watched while playing. Boxwards has had
neither. The levels are proven solvable and each one forces its rule. Whether they are fun is still unknown.

[gdc]: https://media.gdcvault.com/gdc2024/Slides/GDC+slide+presentations/Traynor_Patrick_SystemCentricPuzzle.pdf
[ideas]: https://cwpat.me/misc/puzzle-level-idea-strategies/
[steamah]: https://steamah.com/patricks-parabox-direction-input-walkthrough-for-all-levels/
[gamepretty]: https://gamepretty.com/patricks-parabox-walkthrough-all-achievements-levels-guide/
[study]: https://www.fi.muni.cz/~xpelanek/publications/stairs2010-final.pdf
[nl]: https://www.nintendolife.com/reviews/switch-eshop/patricks-parabox
[hint]: https://steamcommunity.com/sharedfiles/filedetails/?id=2799535865
