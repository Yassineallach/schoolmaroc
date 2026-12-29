# Rules

The rules follow Patrick's Parabox and add none of our own. This page says exactly how they are
resolved. "Where each rule comes from" at the end says how sure each one is. The design analysis
document this project began with describes eating differently, and was wrong about it.

## A step

1. Find the cell in that direction. Off the edge of a room means out of its box, into the cell
   beside the box, and again if that is also off an edge.
2. A wall blocks. An empty cell is taken.
3. If a box is there, try in this order, and stop at the first that works:
   1. **Push** it, with these same rules, so whole lines move together.
   2. **Enter** it, if it has a doorway on this side. From open floor you arrive in the middle of
      that side. If something is standing there, these tries start again with that.
   3. **Swallow** it, if the mover is a box with a room inside and a doorway on the side that touches.
   4. **Take it over**, if the mover is the player and it has empty eyes.
4. If nothing worked, nothing moves.

The player and boxes follow the same rules, so boxes can be pushed into rooms and out of them.
Because pushing comes first, the box furthest from the player gets its chance to enter or swallow
before the ones behind it.

## Swallowing

A room box pushed against something stuck, which it cannot enter, takes that thing in. The thing goes
in through the side that touches it, moving the opposite way to the push, and the box takes its cell.
Anything already in the doorway has to make room by the same tries.

- Nothing is ever destroyed. What went in can be brought out again if there is a way.
- Any box with a room inside can swallow, whatever its colour: room boxes, twins and epsilon boxes.
- Crates, the player and the infinity box have no room inside, so they never swallow.
- Colour means nothing. It only tells rooms apart.

## Side doors

You always come in at the middle of a side. So a doorway anywhere else along a side only lets things out:
from open floor that side is shut, and pushing against it pushes the box. A box can have both kinds.
A box can also have no walls at all, or walls on one side only. The same holds: you leave from any cell along
the edge, and come in at the middle of a side.
The one way in through such a doorway is crossing straight from another box, described next.

## Crossing from box to box

Leaving a box into a cell that holds another box can take you straight in, if that box cannot be
pushed. You keep your place along the side: out at the top quarter of one side means in at the top
quarter of the next. This is the only way in through a doorway that is not in the middle. The same goes
for boxes inside boxes, since the place along the side is kept exactly.

A side with an even number of cells has no middle cell. Coming in there from open floor would land just
past the middle. No level lets it happen: the two cells beside the middle are always wall.

## Long and tiny boxes

- A room can be longer than it is wide. Its box is still one square outside, so the short sides are padded
  with solid wood, and each doorway runs through the padding to the edge.
- The place along a side is measured on the room itself, without the padding.
- A room with one cell can be entered and left through any side.

## Mirrored boxes

A box marked with two arrowheads holds its room the wrong way round, left for right. Whatever goes
through its side is mirrored too, and mirrored back on the way out. The view turns with the player, so
right is always right on the screen. A twin has a mirror of its own, so one room can have a plain door
and a mirrored one.

## Players

- A player can be a box with a room inside. It can then swallow things, and be entered.
- Two players move on the same press, one after the other. If the first carries the second along, the
  second does not move again. The step counts if either of them can move.
- The view follows the first player.

## Empty eyes

When the player is stuck against something with empty eyes, they take it over. Nothing moves. The old
body stays where it was with empty eyes of its own, so there is always a way back.

- Only the player does this, never a box the player pushes.
- A wall with eyes cannot be pushed, entered or swallowed. Once taken over it moves like any player.
- A box the player is in charge of does not count for a plain goal. A wall never counts for any goal.

## Endless loops

- **Endless way out.** If leaving a room leads back out of the same room for ever, the mover comes
  out beside that room's infinity box. If the level has none, one appears in a starry void, and undo
  is the only way back. The infinity box can be pushed and swallowed, but not entered.
- **Endless way in.** If a doorway leads to a box that leads to the same doorway for ever, the
  mover lands inside that room's epsilon box. If the level has none, one appears in the void.

A loop belongs to the room that the mover comes back to first, not to a room it only passed through on
the way. If one step comes back to the same room again, it goes to that room's double infinity box, and
so on up to three. Epsilon boxes work the same way. The room inside an epsilon box can loop like any
other room, and then has an epsilon box of its own.

## House rules

Three rules hold only in the levels that say so beside the board.

- **Going in comes first.** The order becomes enter, swallow, push, take over.
- **Stepping out against a wall.** If there is no room outside the doorway, the box moves back one cell
  and the mover ends up in the cell the box left. This is swallowing in reverse.
- **Pushing from inside.** Pushing a wall from inside a box moves the box, also through a crate. The
  player keeps their place in the room.

## Winning

Every plain goal has a box on it and every player stands on a face goal. A plain goal takes any box:
crate, room, twin, infinity or epsilon, full or empty. There is no way to lose: undo is unlimited, and
restart can itself be undone.

## How the rules were checked

We typed levels of the original game into our own level format from pictures its developer has made
public: his [conference slides][slides], the trailers and the press kit. Then we played the published
solution of every level on them, move by move. If our rules differed anywhere along the way, the
solution would stop working. On 25 levels from nine of its worlds the published solution wins on exactly
its last move, with no wasted move before it. Together they are 1,329 moves long.

Those levels cover pushing, entering, leaving, swallowing, rooms inside themselves, twins, crossing
from box to box and plain goals. For mirrors, several players, empty eyes, the endless loops and the
house rules there was no public picture we could match to a solution, so those rest on the sources
below. The levels themselves are not in this repository, because they are not ours.

## Where each rule comes from

| Rule | Source | How sure |
|---|---|---|
| Order: push, enter, swallow ("eat") | [Official level format][fmt], `attempt_order push,enter,eat,possess` | Sure of the order. The page does not define the words |
| Enter only at the middle of a side | [The developer, interviewed][gd], and the levels | Sure |
| Swallowing puts the blocked thing inside the pushed box | [Player thread][eat], [player guide][guide], fan wiki, and the levels | Sure |
| The tries are finished for one cell before looking deeper inside | The levels, some of them over 100 moves long | Sure |
| Colour has no effect | The official format has only colour palettes | Sure enough |
| A plain goal takes any box | The official format has one box goal and one player goal. Several of the solutions only win this way | Sure |
| Endless way out and in, and the void | [Player thread][inf], fan wiki | Likely |
| A loop belongs to the room it comes back to first | One player's account of an original level where this decides the outcome | One player's word |
| The infinity box cannot be entered | The same player thread and a second one | Likely |
| Twin boxes lead into the same room, and leaving comes out of the real box | `exitblock` in the official format, and the levels | Sure |
| Crossing keeps the place along the side, and only happens when the next box cannot be pushed | Two fan wikis, and the levels | Sure |
| Exact places along the side, also through boxes inside boxes | The levels | Sure for one box to the next, likely for deeper ones |
| Even sides: where you land from open floor | Nobody says | No level depends on it |
| What passes through a mirrored box is mirrored | Fan wiki | Likely |
| The view turns with the player | Our choice | It changes what the buttons mean, not which moves exist |
| A player can be a box, there can be several, and they move in a set order | [Official level format][fmt] (`player`, `playerorder`, `fillwithwalls`) | Sure |
| A player carried along by another does not move twice | Our choice | Nobody says |
| Taking over comes last, and leaves the old body with empty eyes | Official order, fan wiki | Likely. [One player][poss] says the old body moves back a cell, which nothing else supports |
| A taken-over wall can move, and cannot win | Fan wiki | One source |
| Double infinity and double epsilon | Fan wiki, and `infexitnum` in the official format | Likely |
| Going in first | Official format: `enter,eat,push,possess` in the Priority area | Sure |
| Stepping out against a wall, and pushing from inside | Official format names them (`shed`, `inner_push`), [a player][app] and a fan wiki explain them | Likely |
| Three endless loops in one step at most | Our choice | A limit, not a rule anyone will meet |

## Other choices

| Choice | Why |
|---|---|
| Crates have planks, player goals have a face and plain goals are empty frames | Readable without colour. "Marks on boxes" turns the planks off |
| Two unsolved main levels are open at a time. The next world opens once two thirds of the main levels are solved. Extras never hold anything up | One hard puzzle never stops play |
| Hard nuts, Odds and ends and the Gallery open together, with the ending, when the last lesson is solved. Nothing waits for them. The extras of Hard nuts are shorter than its main levels, and open from the start | They are for afterwards. Being stuck in one should leave something else to do |
| A hint looks for a way from where the player stands. If there is none, it looks for the last position that had one | The same rules as play, so a hint is never wrong about what is possible. It gives up on a position after a set number of steps, and says that it does not know |

[slides]: https://media.gdcvault.com/gdc2024/Slides/GDC+slide+presentations/Traynor_Patrick_SystemCentricPuzzle.pdf
[fmt]: https://www.patricksparabox.com/custom-levels/
[gd]: https://www.gamedeveloper.com/design/patrick-s-parabox-
[eat]: https://steamcommunity.com/app/1260520/discussions/0/3789254716319374596/
[guide]: https://steamcommunity.com/sharedfiles/filedetails/?id=2799535865
[poss]: https://steamcommunity.com/app/1260520/discussions/5/3267931984813600809/
[app]: https://steamcommunity.com/app/1260520/discussions/0/3267931984805385737/
[inf]: https://steamcommunity.com/app/1260520/discussions/0/595134572710075033/
