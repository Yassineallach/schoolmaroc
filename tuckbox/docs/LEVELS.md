# Level files

Each file in `levels/` is one world, in play order. Blank lines and lines starting with `;` are
ignored.

    level enter-2
    room O
    #######
    #@py.A#
    ...
    room A
    #####
    #...#
    ..*.#
    ...
    over A 0 2 *
    solution rrr

- `room X` starts a square grid. The room named `O` is the outside. A room `A` to `D` is the
  inside of the box drawn as `A`. If there is no `O`, the first room must contain itself.
- `=` is padding around a room that is not square, such as 7 by 3. The room starts inside it, and its
  doorways are in the middle of its own sides. Both sides of the room are odd, and at least 3: a room one cell
  wide is open all along, so its box looks like a hole.
- `#` wall, `.` floor, `p` player, `y` yellow crate, `A` to `D` room boxes.
- Goals: `@` takes the player, `*` takes any other box.
- `over ROOM X Y GOAL` puts a goal under something that starts on it.
- `twin T A` makes `T` a second door into room A. `inf I A` makes `I` the infinity box of A.
  `eps E A` makes `E` the epsilon box of A, with its own `room E`.
  A `2` at the end of `inf` or `eps` makes the double one.
- `flip A` mirrors box A (a room box or a twin). `player A` puts the player in charge of box A.
  `eyes A` lets the player take it over. `z` is a crate with empty eyes and `w` a wall with them.
- Two `p` cells, or two `player` lines, make two players. Each needs a face goal.
- `rule enterfirst`, `rule extrude` and `rule innerpush` bend the rules for one level.
- Rooms inside boxes have odd sizes and open in the middle of a side. Only the levels of Trays, Side doors,
  Next door, Open plan, Long boxes, Mirror, Deep sky, Odds and ends, Hard nuts (`tray-`, `door-`, `next-`, `open-`, `long-`, `mirror-`, `deep-`,
  `app-`, `nuts-`) and the Gallery (`gallery-`) may open elsewhere, or use even sizes.
- A room can be a single cell, `.`, which is entered and left through any side.
- The map has room for 13 main levels and 6 extras in each world. A world with more gets a bigger room, for up to
  40 and 6. Only Hard nuts does.
- `side` marks an extra: optional, numbered apart, and listed after the main levels of its file.
  `side tough` is the harder half of them: a red edge and horns on the map instead of a pale blue edge.
- `solution` is a shortest solution in `u r d l`. Never type it: `levelsmith stamp FILE` writes it.
- `style letters`, `style pencil` or `style plain` draws a level that way. Only the Gallery uses it.
- `title WORDS` names a level. Only puzzles made by players have one.
- Level ids are save keys. Reorder freely, but do not rename a published level.

## levelsmith

    g++ -O2 -std=c++20 -pthread -o levelsmith tools/levelsmith/main.cpp
    ./levelsmith check levels/*.txt          # length, and which rules each level cannot do without
    ./levelsmith loosen levels/06_eat.txt 20 1   # rewrite the file with roomier, kinder levels, 20 seconds each; see PUZZLES.md
    ./levelsmith make tools/levelsmith/recipes.txt eat-b 10 60 1 > candidates.txt

One name under `need` is an idea and not a rule: `swap` means that a room holding itself stops doing so and
another room starts. Nothing in the game knows the word. The script uses it to refuse levels that can avoid it.

Given a MIN of 50 or more, `make` looks for long puzzles: later turns and ideas count for as much as early ones, and
a good puzzle is changed again and again for as long as it gets longer.

`make` evolves random layouts for the given seconds and keeps those where the rules named under
`need` are unavoidable. `truly` also asks that the level plays differently without its mirrors, because
one mirrored box alone is the same as a box with its contents swapped. It finds candidates. Someone
still has to pick.

Each try starts from one room outline and keeps it. `PUZZLES.md` says why, and how a world is put in order.

Nearly all of the 423 levels were chosen by script from what `make` found. About 20 are older ones that were kept.
The script wants one easy level to open each world, a step up, then nothing under 24 moves, a mix of outlines, no rule used before the world
that teaches it, and no two in a world whose solutions are nearly the same when turned or mirrored. They are proven solvable. Nobody has playtested them yet.
