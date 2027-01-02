# Delivery gate, version 0.22.0

Checked on 2 January 2027, on the desktop build at 1784x824, 1280x720 and 1366x1024, and on an Android 10
emulator (2280x1080, drawn in software, so slow). Not checked on a physical phone.

## Hard gate

| Rule | Result | Evidence |
|---|---|---|
| R-02 copy | PASS | Search for the long dash in source, docs and levels finds none |
| R-03 mobile layout | PASS | No clipped text at the sizes above. Touch targets 48 dp or more |
| R-17, R-18, R-36, R-38 honesty | PASS | The only numbers shown are the player's own, in the ending too. The ending credits the fonts and the engine, and names no people |
| R-23 assets | PASS | Name and look were chosen by the owner. The icon was made to the owner's written brief |
| R-24, R-26 no dead controls | PASS | `tests/clicks.gd` presses every control |
| R-25 contrast | PASS | Lowest measured pair is 4.3:1, on large titles. Names of locked worlds are 5.1:1. Boxes and walls are at least 3:1 on every floor, held by a test, in the plain and pencil styles too, words on plates 10.4:1 |
| R-27 states | PASS | Locked, open and solved are drawn differently, and so are achievements earned and not. The only things fetched are ads. A button for one is not there until its ad is loaded, and nothing waits for one, so there is no loading state to show. A failed save is only written to the log. My puzzles says what to do when it is empty, and a pasted text that is no puzzle is refused with a reason |
| R-28, R-34, R-40 | n/a | No FAQ, one theme, not a web page |
| R-32 keyboard | PASS | Level opened, solved and continued with keys only. Focus ring is visible |
| R-33 no patch scripts | PASS | All behaviour is in `src/` |
| R-35 run and clicked | PASS | List below |
| R-37 direction | PASS | `docs/DESIGN.md`, look chosen by the owner |
| R-39 semantics | PASS | Every icon button has a spoken name. Not tried with TalkBack. "Less movement" follows the phone's "remove animations" setting until the player changes it. Seen working on the emulator, both ways |

## Purpose gate

| Rule | Result | Evidence |
|---|---|---|
| R-01, R-07, R-10, R-13 | PASS | No gradients, background patterns or glass. A box lights up for a third of a second when something was done to it, and nothing glows at rest |
| R-04, R-08 icons and arrows | PASS | Arrows only on the direction keys and Back, where they mean direction. Each achievement has its own small picture of what it is for |
| R-06 type | PASS | Reasons in `docs/DESIGN.md` |
| R-09, R-22 | PASS | No badges on headings, no stock illustration. Menu pictures are the real puzzles |
| R-12 shadow | PASS | The dark front edge marks things that can be pushed or pressed |
| R-14 cards | PASS | Worlds are places on a map. The next one is ringed in pale paint, shut ones are faded |
| R-19 motion | PASS | Every motion answers a move, a touch or something earned, with reasons in `docs/DESIGN.md`. At rest there is a blink, a rare breath, and six breaths of the button that leads on. Off with "Less movement" |

## Liveliness and craft

| Item | Result | Evidence |
|---|---|---|
| Design read and dials | PASS | ENERGY 2, RHYTHM 2, MOTION 2, declared before building |
| Focal point and accent | PASS | One red action per screen, matching the red player |
| Identity motif | PASS | Boxes with the real inside visible, in play and in every menu |
| R-05, R-20, R-30, R-31 | PASS | The menu is a map in the game's own rules, drawn in its own wooden style. Reasons are written down |
| R-11 radius | PASS | One block radius, scaled with size. No pills |
| R-15, R-16 wording | PASS | "Play Blocks 2", "Next puzzle", "Keep my progress" |
| R-21 theme | PASS | One light theme, reason in `docs/DESIGN.md` |
| R-29 palette | PASS | More than four colours, by system: each one names a kind of box or a world |

## Click-through

Automated, with real touch and key events (507 checks, 0 failed): achievements earned by a step, by solving and by an
old save, their notice, their list by finger and by controller, locked world, settings, the six
switches on and off, forget progress (keep, and forget), close by button, by
tapping outside and by Escape. On the map: tap a world, tap a locked level, Back, walk into a world and
out of it, Escape, swipe from on top of a box, bump into walls and shut boxes, push into a level, tap a
level, hold an arrow against a level, and every level of all 27 worlds has free floor in front of it. In the
big room of Hard nuts: the view follows the player, and a level opens with a tap. In a
level: one swipe is one step, a finger left down keeps going and stops when lifted, the arrow buttons
switched on in the middle of a level, four arrows, undo, redo,
restart, undo of a restart, swipe, keyboard, menu in a level, back to the puzzle, choose another
level, half-played level kept, solved panel, next puzzle, choose a level, solved mark, Android back,
Play button, keys-only run, extras locked and open, end of a world with the next world and the extras
on offer, a level with a side doorway solved, the first level of each new rule solved, and the bent rule
shown beside the board in House rules and nowhere else. With a controller: walking the map, choosing,
playing, undo, redo, restart, the settings and back. The volume sliders by tap and by drag.

New in 0.15.0. Hints: ask, Show me, make a move of your own, follow hints to the end of a level, be told that a puzzle is lost,
go back to where it was not. Speed: slowest, fastest, usual. The ending: opened from the last lesson, walked to the last room,
opened again from the settings, left half way. The Gallery: all nine levels opened, one of each style solved. The maker: draw,
drag, rub out, undo, every kind of tile, grow, shrink, by keys, name, house rule, try, solve, change, copy, delete (keep, and
throw away), paste, play a pasted one. 1500 damaged puzzle texts were put through the check that pasted ones go through: those that were let in could be played.

New in 0.15.1, a hunt for glitches:

- `tests/smooth.gd` compared the picture just before and after the start and the end of every move and undo along the solution of
  every level: about 39,000 pairs, no jumps. Before the repair about one move in ten jumped, nearly all of them between rooms.
  Two cuts are meant: the way through a paradox, behind its flash, and an undo out of a room that was inside itself.
- `tests/monkey.gd` pressed, swiped and typed at random, more than 40,000 actions in the last seven runs. What it found is repaired.
- All 423 levels were looked at as they are drawn at the start.
- On the emulator, by touch: Play, swipe, hint, the first puzzle solved, Back from everywhere, settings, Home and return,
  the app killed in the middle of a puzzle and opened at the same place, a puzzle drawn, named with the on-screen keyboard, solved, copied,
  thrown away and pasted back. No script error or crash in the log.

New in 0.16.0, ads, all with a made-up ad network:

- `tests/ads.gd`: 93 checks, 0 failed. Every limit just before and just after it ends, loading, waiting, expiry, and every way an ad can go wrong.
- With no ad ever arriving, two runs of 20 real minutes, at normal speed and at a hundred times the speed: 6 requests for each ad unit in both,
  at minutes 0, 0.5, 1.5, 3.5, 7.5 and 15.5.
- `tests/clicks.gd ads`: the buttons for ads, taps outside, Back, closing early, and the game going on after each.
- `tests/monkey.gd` with ads that end in six ways at random. It found that one tap could arrive twice. Repaired.

On Android 10 and 11 emulators, with Google's real SDK and test IDs: Google's consent service answered that no form is needed here, the ad SDK
started and sent its requests. No test ad ever loaded: the SDK reported "Internal error", most likely because the emulators are so slow and their web views old.
So the waiting was seen for real: 6 tries for each ad unit after 30 seconds, 1, 2, 4 and 8 minutes, and then none. Meanwhile a puzzle was solved, "Next puzzle"
went straight on, and the hint offered only "Show me".

Not checked: a real ad on the screen, and so opening, closing, earning a reward and the return of the sound around a real one, the consent form itself, and "Privacy choices".

New in 0.17.0, the name Boxwards, the package name `com.mardev.boxwards`, the rebuilt ad library and the icon:

- All the parts of `tests/clicks.gd`: 452 checks, 0 failed. `tests/ads.gd`: 93. `SEED=51 tests/run.sh`: 73,867 and 6,251. `tests/monkey.gd` once: nothing wrong.
- The old name is nowhere in the exported app, neither in its code nor in its files.
- On the Android 10 emulator it installed beside the old app, opened on the map, and the ad library started under its new name. Google's consent
  request failed there this time, so no ad was asked for. No puzzle was played on it in this version.
- The icon was looked at from 1024 down to 32 pixels, in a round and a rounded launcher shape, and in one colour. Not seen on a real home screen.

New in 0.17.1, only the icon, drawn flat instead of rendered. No game code changed since 0.17.0:

- `tests/run.sh`: 73,867 and 6,251 checks, 0 failed. `tests/ads.gd`: 93, 0 failed. The click-through and the emulator were not repeated.
- Looked at from 1024 down to 32 pixels, in a round and a rounded launcher shape, and in one colour. The whole hero stays inside the circle.
- The icon files inside the built app were taken out again and looked at. Not seen on a real home screen.

Not checked: a physical phone, how smooth it runs there, vibration, and how the music sounds to an ear.

The longest title and Play button also stay on the screen at 1280x720, 1366x1024 and 1784x824, with the
arrows on and off.

By hand on the emulator, version 0.2.0: settings, "Open all", the Full box world (since replaced by Side doors), and Full box 2 solved
with the arrows. Version 0.1.0: back twice, slide the shelf, close the app in the middle of a level and
reopen it at the same position.

New in 0.18.0, answers to the player. The rules of the game, the levels and the saves were not touched:

- All the parts of `tests/clicks.gd`: 452 checks, 0 failed. `tests/ads.gd`: 93. `SEED=52 tests/run.sh`: 73,867 and 6,251. `tests/monkey.gd` six times: nothing wrong.
- `tests/juice.gd`, new: 49 checks, 0 failed. Effects show, end, and never hold up the next move. Flying pieces are used again. "Less movement" leaves them all out.
- `tests/smooth.gd`: 32,013 pairs of pictures, no jumps, over half of the levels on an earlier state of this version and a third on the last.
- `tests/speed.gd`, new, in a small window drawn in software: five levels take as long per picture as in 0.17.1 (usually 5 to 9 ms), and no objects pile up.
- Left alone for 12 seconds, a level drew 5 pictures and the map 276, which is the button that breathes. It stops after six breaths.
- Filmed picture by picture: moves, bumps, goals, swallowing, infinity, hints, the map, a finished world, and the three styles of the Gallery. This found rings that flew across the screen, and words that stayed in front of the face. Repaired.
- Not checked: how the new sounds sound to an ear, how the vibration feels, and the speed on a real phone. The emulator was not used for this version.

New in 0.22.0, six puzzles replaced, four in Round trip and two in Swap shop:

- The new ones are in the same places, proven solvable, and bring no rule that is new at that point. They have new ids: round-21 to round-24, swap-17 and swap-18.
- A world that was open thanks to a replaced puzzle stays open. The new puzzle counts as not solved. `tests/clicks.gd awards` checks both.
- Nobody has played them yet.

New in 0.21.0, Round trip and Swap shop loosened again. Nothing else in the game is different:

- 8 levels of Round trip and 3 of Swap shop were rebuilt with the same idea, proven solvable, and force the same rules as before.
- Round trip has a new order for its third to sixth level, because one of them became longer.
- The measure of lost positions was wrong for the 16 biggest levels and is corrected, see `docs/PUZZLES.md`.

New in 0.20.0, roomier and kinder puzzles. The rules, the names, the order and the saves are the same:

- 340 of the 423 levels were rebuilt with the same idea. All are proven solvable, every stored solution is a shortest one, and no level lost a rule it forces.
- A level solved before stays solved. A best that the new rooms do not allow is forgotten, and a half-played level whose rooms have changed starts afresh.
- Taking back a step into a mirrored twin made the view cut. It now goes back out the way it came in. `tests/smooth.gd` found it on the new levels.
- All suites pass: rules, clicks, effects, ads, pictures of every solution, and random play. Nobody has played the new versions yet.

New in 0.19.0, the last gaps to the original. The rules and the puzzles are the same, extras only changed their order. Saves are kept:

- All the parts of `tests/clicks.gd`: 507 checks, 0 failed, with two new parts. `more`: every new setting switched, kept, and seen to work in a level. One level from each of ten worlds is solved with its boxes side by side. `lists`: the list of worlds, tough extras, keys and controller buttons changed, swapped and put back, progress copied and pasted, damaged and made-up progress refused.
- `SEED=53 tests/run.sh`: 73,867 and 6,251, 0 failed. `tests/ads.gd`: 93. `tests/juice.gd`: 49. `tests/smooth.gd` over all levels: 39,111 pairs of pictures, no jumps.
- `tests/monkey.gd` ten times: nothing wrong. Without a window it cannot reach a clipboard or a keyboard layout. The second message is repaired, since a phone has no such layout either.
- Looked at in pictures at 892x412 and 1280x960: the new pages, side by side with one, two and three boxes, the three other styles in ordinary levels, and the new edges on the map. This found boxes side by side that used only the middle of the screen. Repaired.
- On a 892x412 screen the smallest cell side by side is 21 wide, in puzzles with three boxes.
- Not checked: a phone or the emulator with this version, a real controller, and whether the extras called tough feel tough to a person.
