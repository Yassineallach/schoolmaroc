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
| A thick path for main levels, a thin one for extras, faint where the way is still shut | The path, the optional part and how far it is open can be told apart at a glance |
| World names from the toy shelf | They describe the toy, not the rule, so each rule is still found by playing |
| Bagel Fat One for titles | Heavy rounded letters that look cut from the same wood |
| Gabarito for everything else | Drawn for a maths learning platform: plain, friendly, clear at small sizes |
| Choosing a level is a map you walk, made of boxes with the real puzzles inside | The menu teaches the idea of the game: places are inside boxes, and you get in by pushing |
| Boxes on the map can also be tapped, and Play goes straight to the next puzzle | Walking is for looking around. Nobody has to walk to carry on |
| Holding an arrow never starts a level | A long walk would otherwise end in a puzzle by accident |
| Screens zoom into the level you choose and shrink back out | Same movement as entering and leaving a box in play |
| The surroundings fill the screen behind the buttons, slightly dimmed | You always know where each doorway leads, and the current room stays the focal point |
| Words beside the board sit on a paper plate | They stay readable whatever is drawn behind them |
| A few paint chips stay behind a moving box for half a second | Shows what moved and from where when several boxes move at once. Off with "Less movement" |
| No motion that loops, apart from an occasional blink | Nothing competes with thinking. "Less movement" removes zooms, flashes and chips too, and starts out as the phone's own setting |

Text sits on paper or bone in ink, or on a paint colour in whichever of ink and bone has more
contrast (`Palette.text_on`). Touch targets are at least 48 dp.

The game is landscape only, either way up. The board fills the screen and the current room sits in the
middle of it at full height. A swipe anywhere moves, and a finger left down keeps moving. Undo, redo and
restart are under the left thumb. The map uses the same layout, and its view walks along with the player.

Arrow buttons are a switch in the settings, off to begin with: they cover the board, and the owner found
they made the game look worse. They stay available for anyone who cannot or would rather not swipe. When
on they are 48 dp each, in the bottom right corner, and on a wide phone the room keeps its size.
