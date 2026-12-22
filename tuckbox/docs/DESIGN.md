# Design direction

Reading this as: a phone puzzle game for people who like to think slowly, in a painted wooden toy
style. Dial: ENERGY 2 / RHYTHM 2 / MOTION 2.

| Decision | Reason |
|---|---|
| Warm paper background | Boards read as toys on a table, and it is easier on the eyes than white in long sessions |
| Flat paint with a darker front edge on every block and button | Says "solid, pushable" with one trick, used for boxes, walls and buttons alike |
| Red player, yellow crate, blue first room | Primary colours, spaced far apart in hue and lightness. Colour never changes what a box can do |
| Plum, teal and rust for further rooms | Only used when a level has more than one room |
| Night purple only for the infinite | The one dark surface in the game, so the void feels like somewhere else |
| Planks, eyes and doorways on boxes and goals | Shape carries the meaning, colour repeats it |
| Iron corners on heavy boxes, reaching the doorways while full | Metal reads as weight on a wooden toy, and the shape shows full or empty without colour |
| Two arrowheads, back to back, on a mirrored box | The usual sign for "flipped sideways". The room inside is also drawn mirrored |
| Round empty eyes on anything the player can take over, a face on whoever they are now | Awake or waiting can be told apart by shape, without colour |
| A wall with eyes looks like any other wall | It is one, until someone is in it |
| The bent rule written beside the board in House rules | Those levels contradict something learned earlier. Players of similar games ask for this |
| Bars for main levels, dots for extras under each world | The path and the optional part can be told apart at a glance |
| World names from the toy shelf | They describe the toy, not the rule, so each rule is still found by playing |
| Bagel Fat One for titles | Heavy rounded letters that look cut from the same wood |
| Gabarito for everything else | Drawn for a maths learning platform: plain, friendly, clear at small sizes |
| Worlds and levels are boxes with the real puzzle visible inside | The menu teaches the idea of the game: places are inside boxes |
| Screens zoom into the box you tap and shrink back out | Same movement as entering and leaving a box in play |
| The surroundings stay visible, dimmed, around the current room | You always know where each doorway leads |
| No motion that loops, apart from an occasional blink | Nothing competes with thinking. "Less movement" removes zooms and flashes too, and starts out as the phone's own setting |

Text sits on paper or bone in ink, or on a paint colour in whichever of ink and bone has more
contrast (`Palette.text_on`). Touch targets are at least 48 dp.

The game is landscape only, either way up. The board sits in the middle, the arrows under the right
thumb, and undo, redo and restart under the left. Menus are built to fit without scrolling down;
the shelf of worlds slides sideways.
