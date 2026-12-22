# Rules

The rules follow Patrick's Parabox, plus one rule of our own, heavy boxes. This page says exactly how
they are resolved. "Where each rule comes from" at the end says how sure each one is. The design
analysis document this project began with describes eating differently, and was wrong about it.

## A step

1. Find the cell in that direction. Off the edge of a room means out of its box, into the cell
   beside the box, and again if that is also off an edge.
2. A wall blocks. An empty cell is taken.
3. If a box is there, try in this order, and stop at the first that works:
   1. **Push** it, with these same rules, so whole lines move together. A full heavy box never moves.
   2. **Enter** it, if it has a doorway on this side. You arrive in the middle of that side. If
      something is standing there, these three tries start again with that.
   3. **Swallow** it, if the mover is a box with a room inside and a doorway on the side that touches.
4. If nothing worked, nothing moves.

The player and boxes follow the same rules, so boxes can be pushed into rooms and out of them.
Because pushing comes first, the box furthest from the player gets its chance to enter or swallow
before the ones behind it.

## Swallowing

A room box pushed against something stuck, which it cannot enter, takes that thing in. The thing goes
in through the side that touches it, moving the opposite way to the push, and the box takes its cell.
Anything already in the doorway has to make room by the same three tries.

- Nothing is ever destroyed. What went in can be brought out again if there is a way.
- Any box with a room inside can swallow, whatever its colour: room boxes, twins and epsilon boxes.
- Crates, the player and the infinity box have no room inside, so they never swallow.
- Colour means nothing. It only tells rooms apart.

## Heavy boxes

A box with iron corners cannot be pushed while anything is in it. Since you enter a box that will not
budge, a full one is walked into even on open floor, from any side with a doorway. Empty it and it
moves again.

- Anything counts as contents: a crate, another box. The player does not.
- Things pushed against a full heavy box go inside it, if the doorway cell is free or can be pushed clear.
- A heavy box that contains itself is never empty, so it never moves.
- While the box is full, its iron corners reach all the way to the doorways.

- Swallowing something makes a heavy box full. A full one can itself be swallowed, since it is not pushed.

This rule is Tuckbox's own.

## Endless loops

- **Endless way out.** If leaving a room leads back out of the same room for ever, the mover comes
  out beside that room's infinity box. If the level has none, one appears in a starry void, and undo
  is the only way back. The infinity box can be pushed and swallowed, but not entered.
- **Endless way in.** If a doorway leads to a box that leads to the same doorway for ever, the
  mover lands inside that room's epsilon box. If the level has none, one appears in the void.

A second endless loop inside the same step is blocked.

## Winning

Every goal holds its matching box and the player stands on the face goal. Room goals want one
particular box. There is no way to lose: undo is unlimited, and restart can itself be undone.

## Where each rule comes from

| Rule | Source | How sure |
|---|---|---|
| Order: push, enter, swallow ("eat") | [Official level format][fmt], `attempt_order push,enter,eat,possess` | Sure of the order. The page does not define the words |
| Enter only at the middle of a side | [The developer, interviewed][gd] | Sure |
| Swallowing puts the blocked thing inside the pushed box | [Player thread][eat], [player guide][guide], fan wiki | Several players agree |
| The three tries are finished for one cell before looking deeper inside | Our reading of the guide and of the order above | Likely. The guide's wording can be read another way |
| Colour has no effect | The official format has only colour palettes | Sure enough |
| Endless way out and in, and the void | [Player thread][inf], fan wiki | Likely |
| The infinity box cannot be entered | The same player thread | One player's word |
| Twin boxes lead into the same room, and leaving comes out of the real box | Fan wiki on clones | Entering is likely. Leaving is our choice |
| Two things of ours: a second endless loop in one step is blocked, and endless loops land beside or inside one box only | Our choice | The real game goes further, in its Multi Infinite world |

Not in Tuckbox: flipped boxes, several players, possessing, and crossing from box to box without
snapping to the middle of the side.

## Other choices

| Choice | Why |
|---|---|
| Crates have planks and goals repeat the mark | Readable without colour. "Marks on boxes" turns it off |
| Two unsolved main levels are open at a time. The next world opens with one main level left. Extras never hold anything up | One hard puzzle never stops play |

[fmt]: https://www.patricksparabox.com/custom-levels/
[gd]: https://www.gamedeveloper.com/design/patrick-s-parabox-
[eat]: https://steamcommunity.com/app/1260520/discussions/0/3789254716319374596/
[guide]: https://steamcommunity.com/sharedfiles/filedetails/?id=2799535865
[inf]: https://steamcommunity.com/app/1260520/discussions/0/595134572710075033/
