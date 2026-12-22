# Rules

The rules come from the design analysis document. This page says exactly how they are resolved,
and records the choices made where that document was silent or disagreed with itself.

## A step

1. Find the cell in that direction. Off the edge of a room means out of its box, into the cell
   beside the box, and again if that is also off an edge.
2. A wall blocks. An empty cell is taken.
3. If a box is there, try in this order:
   1. **Push** it, with the same rules, so whole lines move together. A full heavy box never moves.
   2. **Enter** it, if it would not budge and it is a room with a doorway on this side. You arrive
      in the middle of that side.
4. If nothing worked, nothing moves.

The player and boxes follow the same rules, so boxes can be pushed into rooms and out of them.

## Eating

When a green box or a room box is pushed through a doorway and lands on another box there, one of
the two is removed. Green beats every colour. Otherwise the arriving box wins. Yellow crates and
the player never eat. The infinity and epsilon boxes cannot be eaten, and neither can a box that
has the player somewhere inside it.

## Heavy boxes

A box with iron corners cannot be pushed while anything is in it. Since you enter a box that will not
budge, a full one is walked into even on open floor, from any side with a doorway. Empty it and it
moves again.

- Anything counts as contents: a crate, a green, another box. The player does not.
- Things pushed against a full heavy box go inside it, if the doorway cell is free or can be pushed clear.
- A heavy box that contains itself is never empty, so it never moves.
- While the box is full, its iron corners reach all the way to the doorways.

This rule is Tuckbox's own and is not in the design document.

## Endless loops

- **Endless way out.** If leaving a room leads back out of the same room for ever, the mover comes
  out beside that room's infinity box. If the level has none, one appears in a starry void.
  Entering the infinity box leads into the room itself, so there is a way back.
- **Endless way in.** If a doorway leads to a box that leads to the same doorway for ever, the
  mover lands inside that room's epsilon box. If the level has none, one appears in the void.

A second endless loop inside the same step is blocked.

## Winning

Every goal holds its matching box and the player stands on the face goal. Room goals want one
particular box. There is no way to lose: undo is unlimited, and restart can itself be undone.

## Choices made

| The document says | Tuckbox does | Why |
|---|---|---|
| The pseudocode enters an open box before trying to push it; the "push blue to goal, then walk through it" example needs the reverse | Push first, enter when stuck | With enter-first an open box could never be pushed from its open side |
| Boxes enter "if the container has an opening on the side" | Only through the middle of a side, exits too | The document's own section 3 settles on centre-only |
| Green and blue eat, green first | Every room colour eats like blue | Levels need more than one room colour, and one rule for all rooms is easier to learn |
| Eating depends on context, listed as a frustration | Eating always happens on landing | Same trigger every time |
| A box "entering itself infinitely" gives epsilon, effect unclear | You land in a visible epsilon room | Something you can see and plan with |
| Not mentioned | Twin boxes: a paler second door into the same room | With one door per room, nothing can ever reach the endless way in |
| Colour alone marks boxes, listed as a weakness | Crates have planks, greens have teeth, goals repeat the mark | Readable without colour. "Marks on boxes" turns it off |
| Levels unlock one by one, but players can also "switch between puzzles" | Two unsolved main levels are open at a time. The next world opens with one main level left. Extras never hold anything up | One hard puzzle never stops play |
