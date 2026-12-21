# Leadlight: design direction

Reading this as: a landscape phone puzzle game for people who like calm logic, in the
visual language of a leaded-glass workshop, dial ENERGY 2 / RHYTHM 2 / MOTION 2.

The mood and rules come from the design analysis supplied for the project. Names, panes,
art, sound and wording here are original.

| Decision | Reason |
|---|---|
| Dark stone wall behind the pane | Glass only looks lit when what surrounds it is darker. |
| Ivory panels with dark ink | The rules are the thing you reread most, so they get the strongest contrast. |
| One accent, amber | It marks the active tool, the main action and the next pane. Nothing else. |
| Eight jewel colours | They are content: the player's glass. The interface never uses them. |
| Grenze Gotisch for titles | A blackletter hybrid, the lettering of old window inscriptions. |
| Alegreya Sans for text | Drawn for long reading, warm, and clear at small sizes. |
| Lead line as the motif | Dark came with a thin highlight frames the board, panels and window art. |
| 6 px corners | Cut material, not plastic. Clue tokens are round because they are enamel studs. |
| Check separates a mistake from unfinished work | A mistake is hatched strongly and named. An unfinished piece is hatched faintly, with "No mistakes so far". |
| Glass lights up when a piece fits | Feedback without a scolding red mark. Dull glass also carries a scratch texture, so it never relies on colour. |
| Motion 0.1 to 0.3 s | Each one shows the result of a touch. "Reduce motion" turns them off. |

## Layout

The game is landscape only and turns with the phone either way up. A pane has three columns:
tools under the left thumb, the pane in the middle at full height, and the rules with Undo,
Redo and Check under the right thumb. The right column takes the width the pane cannot use.
If a small screen cannot fit every rule, the rule list scrolls. Lists stop growing at 1240
units and stay centred. Every page keeps clear of the camera cutout.

## Touch rules

- Buttons are at least 48 dp (96 units). The note keys are smaller, about 52 x 36 dp, so
  that all ten fit without scrolling.
- Board edges snap to the nearest line, so the target is about half a cell, not the line itself.
- Join marks lines as joined: the dashes go and a small link crosses the gap. Tap frees a line.
- One stroke is one undo step.
- A drag that starts on a button still scrolls the list it sits in.

## Where this differs from the analysis document

- The tools, pane and rules sit where the document puts them. Undo and Redo moved to the
  right, so each thumb has its own set.
- Boards hold at most 64 cells. The document suggests up to 10 x 10 and beyond, but also
  notes that late panes have around 60 cells. The cap keeps cells finger-sized. The solver
  handles 128 cells, so the cap can rise once the board zooms.
- Rules the document marks as unclear were given one exact meaning, listed in `README.md`.
- Sharing uses a text code in place of Steam Workshop, which does not exist on Android.
- A journal lists every pane found so far. The document names missing navigation as a weakness.
