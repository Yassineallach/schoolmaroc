# Design direction

Reading this as: a phone puzzle game for people who like to think slowly, in a painted wooden toy
style. Dial: ENERGY 2 / RHYTHM 2 / MOTION 2.

| Decision | Reason |
|---|---|
| Bright paint on walls and boxes, deep shadow of the same colour on floors | What can move or block stands out at once, as in the game the owner asked to match |
| Twelve coats of paint, a different one for each level in a row (`Palette.SCHEMES`) | Every puzzle feels new, and it is easy to remember which one you were on. Colour never changes what a box can do |
| Flat paint with a darker front edge on every block and button | Says "solid, pushable" with one trick, used for boxes, walls and buttons alike |
| The player is always red, pink or purple and always has a face | Found at a glance in any coat of paint |
| A bright edge round a box with no walls | Its floor is as dark as the one it stands on, so nothing else would show it |
| Night, with stars, only for the infinite | Other outsides are a dark table with offcuts on it, so the void still feels like somewhere else |
| A box with one cell inside shows only its corners, and a long box has thick sides with a passage to each doorway | The outside of a box is always one square, so its real shape has to be read from what is drawn inside |
| Planks, eyes and doorways on boxes, a face on player goals | Shape carries the meaning, colour repeats it |
| Two arrowheads, back to back, on a mirrored box | The usual sign for "flipped sideways". The room inside is also drawn mirrored |
| Round empty eyes on anything the player can take over, a face on whoever they are now | Awake or waiting can be told apart by shape, without colour |
| A wall with eyes looks like any other wall | It is one, until someone is in it |
| The bent rule written beside the board in House rules | Those levels contradict something learned earlier. Players of similar games ask for this |
| A thick path for main levels, a thin one for extras, faint where the way is still shut | The path, the optional part and how far it is open can be told apart at a glance |
| World names from the toy shelf | They describe the toy, not the rule, so each rule is still found by playing |
| Bagel Fat One for titles | Heavy rounded letters that look cut from the same wood |
| Gabarito for everything else | Drawn for a maths learning platform: plain, friendly, clear at small sizes |
| Levels stand about in their world, joined by paths, with extras on red side branches | Order, choice and what is optional can be read without words |
| Each world has its own piece of music, built on the idea it teaches (`tools/audio/score.py`) | Mirror answers itself upside down, Company is a round, Trays lets its tune run over every bar line, Side doors slips its tune out at one side, the two voices of Swap shop change places, Nesting doll plays at three speeds at once, Lost and found loses its tune a note at a time |
| Choosing a level is a map you walk, made of boxes with the real puzzles inside | The menu teaches the idea of the game: places are inside boxes, and you get in by pushing |
| Boxes on the map can also be tapped, and Play goes straight to the next puzzle | Walking is for looking around. Nobody has to walk to carry on |
| Holding an arrow never starts a level | A long walk would otherwise end in a puzzle by accident |
| Screens zoom into the level you choose and shrink back out | Same movement as entering and leaving a box in play |
| The surroundings fill the screen behind the buttons, slightly dimmed | You always know where each doorway leads, and the current room stays the focal point |
| Words beside the board sit on a paper plate | They stay readable whatever is drawn behind them |
| Paint chips stay behind a moving box for most of a second | Shows what moved and from where when several boxes move at once. Off with "Less movement" |
| While nobody moves there is almost no motion: a blink, now and then a breath of the player and the empty goals, and a few breaths of the one button that leads on | Nothing competes with thinking, and the phone can sleep between pictures. "Less movement" removes zooms, flashes, chips and everything in "Answers to the player", and starts out as the phone's own setting |

Tests hold every box, wall and player to a contrast of at least 3 to 1 on every floor.

Text sits on paper or bone in ink, or on a paint colour in whichever of ink and bone has more
contrast (`Palette.text_on`). Touch targets are at least 48 dp.

The game is landscape only, either way up. The board fills the screen and the current room sits in the
middle of it at full height. A swipe anywhere moves, and a finger left down keeps moving. Undo, redo and
restart are under the left thumb. The map uses the same layout, and its view walks along with the player.
Hard nuts holds 43 levels, so its room is 15 cells wide and not 9. The view shows it a part at a time, at the size of
every other world, because smaller boxes would be hard to tap.

Music and sounds each have a volume bar, painted like the switches, where nothing is off. Both ends are easy to
hit with a thumb, and the sound changes while the finger moves. A game controller reaches everything. The words on
the board and in the settings name its buttons once one is used, since nothing else would give them away.

There are 27 achievements (`src/core/achievements.gd`): 12 surprises to come across and 15 things to do. The original has
about 20, mostly surprises too. The names, the pictures and most of the ideas are ours.

- A surprise not found yet shows only the world to look in. Finding out what a box can do is the game, so the list must not tell.
- One is never needed for a puzzle: pushing a box while the other you is inside. It rewards trying things.
- An earned one is a small toy. One still to come is the empty frame that marks a goal in the puzzles.
- The notice comes up in the column beside the board, a moment after the step, and never over the puzzle or under a finger.
- Undo never takes one away. Forgetting all progress does.
- Saves from before 0.14.0 are credited for surprises only where a solved level cannot be solved without one. A test tries every way.
- They live on the phone only. Google Play Games would need a developer account.

## Added in 0.15.0

| Decision | Reason |
|---|---|
| A hint says one thing to do next and rings the box it is about. "Show me" is a second tap | Most people want a nudge. Seeing the moves is a choice of its own |
| Hints are worked out from where the player is, not read from a stored solution | A stored solution is no help after a wrong turn. When the puzzle is lost, the hint says so and offers the last good place |
| A solve that used "Show me" does not count as a shortest solution | That achievement is about finding it yourself. Nothing else is held back |
| The ending is a walk out of boxes inside boxes, starting in the last puzzle | It is the idea of the game, told once more by walking. Nothing moves until the player does |
| The numbers in the ending are the player's own | The only ones that are true for everybody |
| Hard nuts, Odds and ends and the Gallery open with the ending | An ending should open something. Lessons come before it, extra challenges after |
| Three other drawing styles, in the Gallery only: letters, pencil, plain blocks | A treat for those who finish. Each still passes the contrast rule, and boxes keep their paint |
| Speed is a bar with five places, from 0.6 to 3.5 times | Slower helps those who lose track. Faster is for replaying |
| A puzzle can be tried at any time, and is sent as text | No account, no server and no rules for strangers' content. A pasted puzzle is checked before it is kept |
| The maker sits on bare paper, not on a dark board | It is a workbench. One can always tell making from playing |

The ending names the typefaces and the engine. It has no names of people, since the owner has not said how to be credited.

Arrow buttons are a switch in the settings, off to begin with: they cover the board, and the owner found
they made the game look worse. They stay available for anyone who cannot or would rather not swipe. When
on they are 48 dp each, in the bottom right corner, and on a wide phone the room keeps its size.

## Added in 0.16.0

Ads. The owner set the limits, and `docs/ADS.md` has all of it.

| Decision | Reason |
|---|---|
| An ad comes after the tap that leaves the solved panel, never before the panel | Solving is the reward of the game. Nobody should have it cut short |
| "Show me" stays free, and stays first in the hint box | What was free before is not sold now. The ad saves taps, not the way out |
| Buttons for ads look like any other button and say "Watch an ad" first | The player should know the price before the prize. The one red action on a screen is never an ad |
| No ad before the ending, and none in the player's own puzzles | The ending is one walk from the last puzzle on. The maker is a workbench |
| An hour without ads is offered only after the first one was seen | Before that it would sell the cure for something the player has not met |

## Added in 0.17.0

The game is called Boxwards. Other games and apps were already called Tuckbox.

The first icon was a 3D render. It did not fit a game drawn flat, and 0.17.1 replaced it.

## Added in 0.17.1

The icon is drawn in the game's own flat look. The owner chose it out of several, and asked for the
effect of escaping that the original game has in its store pictures:

| Decision | Reason |
|---|---|
| A blue box holds the whole picture again, six boxes deep | It is the one idea of the game, and it takes a second look to see that it does not end |
| The hero is bent and swollen on its way out, and every smaller one the same | It looks pulled through, so the picture moves while nothing in it does |
| Pieces break off behind it and glow. Nothing else glows but the loose chips | They show where it came from, and that it came out with force |
| Red hero, blue box, dark floor, sparks in gold and orange | Warm jumps out of cold, and the face still reads at 48 pixels |
| The face is the one from the game: tall eyes, small flat mouth | It stays calm while everything around it breaks. The same hero is there on the first screen |
| Own hero, own box, own colours. Not the magenta square with two dots of the original | That one is the original's logo |

## Answers to the player, added in 0.18.0

Everything here answers something the player did or earned, and the size of the answer fits the size of the deed.
Nothing makes the player wait: the next move starts while the last one is still settling.

| Decision | Reason |
|---|---|
| A box stretches as it runs, braces as it pushes, and squashes a little as it lands | Weight. Painted wood stays hard, so never more than a fifth |
| Walking into something that holds: a squash against it, a few chips, a dull knock. Held down, it answers once | "No" should be felt and not punished |
| A goal clamps shut, and every further one sounds a note higher, throws a few more chips and says "3 of 4" | The only thing that builds up inside a puzzle is the number of goals, so that is what the excitement follows |
| Solving: a short crouch, a hop, goals answering one after another. Finishing a world: three hops, falling chips and a longer tune | Three sizes of reward for three sizes of deed |
| The panel counts the moves up, fills the strip of the world, and praises only what is true: "It cannot be done in fewer", "3 fewer than before" | The player's own numbers are the reward. There is no score to invent |
| The view itself moves only for a swallow and for infinity, by less than a tenth of a cell | Shaking is tiring. It is for what is rare |
| On the map a padlock rattles and gives way, where the player can see it. A locked box rattles and stays shut | Opening something is the reward for the puzzle before |
| A lost puzzle: the player shakes their head, two low notes | Gentle, since it was asked for, and the way back is on the same plate |
| Buttons sink under the finger and spring back. Only the picture moves, never the place that counts | It feels like the blocks in the game, and no tap misses |
| The way on breathes six times, with long rests, and then stops | It helps whoever looks for it, and leaves alone whoever is thinking |
| More than one take of step, push and bump, never the same twice running, and a long row of them gets quieter | Heard thousands of times |
| Goal notes use only steps that fit every tune, and the ringing sounds follow the key of the music | They join in with the music instead of fighting it |
| At most 140 pieces in the air, made once and used again | No stutter on a weak phone |

Health, lives, enemies, pickups, a score and "game over" are left out: the game has none, and adding them would change what it is.

## The last gaps to the original, closed in 0.19.0

Found by comparing once more with what is published about the original: its store page, its update notes, an
accessibility report, its achievements and what players ask about it. Nobody here has played it.

| Decision | Reason |
|---|---|
| A page "More settings" behind the first one | Most players never need these, so the first page stays short |
| "Boxes side by side": every box is laid out by itself and nothing zooms | The original added such a view for players who get sick from the endless nesting. It also helps to see all boxes at once |
| "Drawn as": any puzzle as painted wood, letters, pencil or plain blocks | The original shows any puzzle as letters. Levels of the Gallery keep their own style, since that is what they are about |
| "Zoom" from none to fast, and "Holding" from slow to fast | Speed of the view and of walking on are two things, and apart from the speed of a step |
| "Lines between cells", "Flying chips", "Moving eyes" | Each can disturb or help, so each has its own switch. "Less movement" still turns everything down at once |
| "Open every puzzle" for everybody | Somebody who is stuck for good can go on. Results are kept as usual |
| "Keys and buttons" | For hands and keyboards that differ. A key that is already taken changes places. Stick, cross, Start and Escape stay, so nobody gets locked out of the menu |
| The harder three of the six extras in a world are "tough", with a red edge and horns. The others have a pale blue edge | The original has two kinds as well. Picked by the length of the shortest solution and by how often it goes from one box to another. The horns are there for whoever does not see red |
| "All worlds", a list on the map | From one end of the map to the other is a long walk |
| "Copy my progress" and "Paste progress" | In place of saves in a cloud, which would need a developer account. Of two results the better one stays, so pasting can never lose anything |

Still different on purpose or for later: the worlds are more equal in size, the rooms smaller, there is only English, and nobody has play-tested it.
