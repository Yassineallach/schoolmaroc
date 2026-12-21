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
| Mistakes wait 0.45 s and leave with the next touch | A half-done stroke is never scolded. Only work that no further lead can repair is marked. |
| Check answers in steps | First yes or no, then the earliest wrong step, then an offer to go back to before it. The player chooses how much help to take. |
| Glass lights up when a piece fits | Feedback without a scolding red mark. Dull glass also carries a scratch texture, so it never relies on colour. |
| Motion 0.1 to 0.3 s | Each one shows the result of a touch. "Reduce motion" turns them off. |

## Layout

The game is landscape only and turns with the phone either way up. A pane has three columns:
tools under the left thumb, the pane in the middle at full height, and the rules with Undo,
Redo and Check under the right thumb. The right column takes the width the pane cannot use.
If a small screen cannot fit every rule, the rule list scrolls. Lists stop growing at 1240
units and stay centred. Every page keeps clear of the camera cutout.
From 150% text, everything in the right column except Undo, Redo and Check scrolls as one, and
settings and rule cards use one column. Left-handed swaps the sides of every screen with thumb controls.

## States without colour

| What | How it differs |
|---|---|
| Rule | Plain, a tick when the board obeys it, a frame and an exclamation mark when broken |
| Difficulty | Clear is a disc, amber a diamond, ruby a hexagon, each with its number |
| Pane in the journal | Blank when open, half filled when started, full glass when restored |
| Mistake on the pane | Hatching and a ring |

## Touch rules

- Buttons are at least 48 dp (96 units). Three things are smaller so that they fit without
  scrolling: note keys (about 52 x 36 dp), glass swatches (at least 28 dp high) and rule rows on
  panes with many rules (at least 29 dp high).
- Both, the first tool, decides by where the touch starts. The middle half of a cell paints.
  Beside a line, a drag along it lays lead and a drag across it paints.
- Cells painted in one stroke become one piece and lose the dashes between them. Painting over
  a cell of another piece takes that cell. Lead appears where two painted pieces meet, and
  lifting it makes them one.
- A tap paints or clears one cell. Two quick taps fill whatever the lead encloses.
- The number above the finger is the size of the piece being painted.
- Two fingers move and zoom. A second finger that lands early takes the stroke back. One that
  lands 0.3 s into a stroke is a resting palm and is ignored.
- One stroke is one undo step.
- A drag that starts on a button still scrolls the list it sits in.

## Where this differs from the analysis document

- The tools, pane and rules sit where the document puts them. Undo and Redo moved to the
  right, so each thumb has its own set.
- Boards hold at most 10 x 10 cells, and the island panes at most 64. The document suggests
  going beyond, but also notes that late panes have around 60 cells.
- Rules the document marks as unclear were given one exact meaning, listed in `README.md`.
- Sharing uses a text code in place of Steam Workshop, which does not exist on Android.
- Palettes and glass patterns wait for the final glass. There is no language setting while English
  is the only language.
- A journal lists every pane found so far. The document names missing navigation as a weakness.
