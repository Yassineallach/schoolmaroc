# Puzzle design: what the original does, and how Tuckbox follows it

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

| | Original | Tuckbox 0.8.0 | Tuckbox 0.9.0 | Tuckbox 0.10.0 | Tuckbox 0.11.0 | Tuckbox 0.12.0 |
|---|---|---|---|---|---|---|
| Levels | 364 | 364 | 364 | 364 | 377 | 390 |
| Worlds | 24 places, one of them without levels. The other 23 hold 3 to 38 | 24, holding 13 to 19 | 24, holding 13 to 19 | 24, holding 13 to 19 | 25, holding 13 to 19 | 26, holding 13 to 19 |
| Optional levels | 154 (42%) | 97 (27%) | 156 (43%) | 156 (43%) | 162 (43%) | 168 (43%) |
| Typical main level | 39 moves as typed, not counting the Challenge world | 17 moves at best | 19 moves at best, 28 after the first four of each world | 22 moves at best, 29 after the first four of each world | 22 moves at best, 29 after the first four of each world | 22 moves at best, 29 after the first four of each world |
| Corners in the biggest room | about 4 to 8, judged by eye from the slides | 14.7 | 9.0 | 9.0 | 9.0 | 9.0 |
| Loose wall blocks per level | almost none, judged by eye | 0.9 | 0.1 | 0.1 | 0.1 | 0.1 |
| Mirrored room outline | most, judged by eye | 28% | 82% | 82% | 82% | 82% |
| First four main levels of a world | 35 moves as typed | not counted | 9 moves at best | 14 moves at best | 14 moves at best | 14 moves at best |
| Main levels of 10 moves or fewer | none | not counted | 31% | 12% | 12% | 12% |
| Longest solution | 233 moves as typed | not counted | 62 moves at best | 86 moves at best | 86 moves at best | 86 moves at best |
| Typical optional level | 57 moves as typed, not counting the Challenge world | 28 moves at best | 39 moves at best | 39 moves at best | 39 moves at best | 39 moves at best |
| Main room is a bare rectangle | not counted | not counted | 82 levels (23%) | not counted | not counted | not counted |

The openers are the biggest gap left. Since 0.10.0 only 12% of the main levels are over in ten moves, down from 31%, and the
first four of a world take about 14 moves instead of 9. The original's take 35. Its long levels are longer too.

The two lists of worlds do not match one to one, but every idea we know a world of the original is built on now has a place here.
Three were missing until late:

- **Boxes with no walls**, its Empty world. A [player's guide][hint] calls them "borderless" and says a later level has "only
  one side walled off". Trays is our version. Before 0.12.0 only four tiny inner boxes came close.
- **Swapping a loop** from one box to another. Swap shop is our version. Before 0.11.0 no level did it.
- **Coming in at the centre of a side.** Side doors is our version, since 0.10.0.

Trays has 13 levels, about as many as Empty. Swap shop has 13 where the original has 5. The total is now 390, not 364.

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
6. **Order.** Most worlds open with about four short levels, each from a different recipe where there is one, then climb.
   No outline may dominate a world. The hardest six of each world are extras. Hard nuts and the appendix start hard.

## What a script cannot do

The original was shaped by a person who noticed surprises, and by about 15 people who were watched while playing. Tuckbox has had
neither. The levels are proven solvable and each one forces its rule. Whether they are fun is still unknown.

[gdc]: https://media.gdcvault.com/gdc2024/Slides/GDC+slide+presentations/Traynor_Patrick_SystemCentricPuzzle.pdf
[ideas]: https://cwpat.me/misc/puzzle-level-idea-strategies/
[steamah]: https://steamah.com/patricks-parabox-direction-input-walkthrough-for-all-levels/
[gamepretty]: https://gamepretty.com/patricks-parabox-walkthrough-all-achievements-levels-guide/
[study]: https://www.fi.muni.cz/~xpelanek/publications/stairs2010-final.pdf
[hint]: https://steamcommunity.com/sharedfiles/filedetails/?id=2799535865
