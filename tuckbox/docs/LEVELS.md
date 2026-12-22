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
- `#` wall, `.` floor, `p` player, `y` yellow crate, `g` green eater, `A` to `D` room boxes.
- Goals: `@` player, `*` crate, `%` green, `a` to `d` that room box.
- `over ROOM X Y GOAL` puts a goal under something that starts on it.
- `twin T A` makes `T` a second door into room A. `inf I A` makes `I` the infinity box of A.
  `eps E A` makes `E` the epsilon box of A, with its own `room E`.
- Rooms inside boxes have odd sizes and open only in the middle of a side.
- `heavy A` makes room box `A` impossible to push while anything is in it.
- `side` marks an extra: optional, numbered apart, and listed after the main levels of its file.
- `solution` is a shortest solution in `u r d l`. Never type it: `levelsmith stamp FILE` writes it.
- Level ids are save keys. Reorder freely, but do not rename a published level.

## levelsmith

    g++ -O2 -std=c++20 -pthread -o levelsmith tools/levelsmith/main.cpp
    ./levelsmith check levels/*.txt          # length, and which rules each level cannot do without
    ./levelsmith make tools/levelsmith/recipes.txt eat-b 10 60 1 > candidates.txt

`make` evolves random layouts for the given seconds and keeps those where the rules named under
`need` are unavoidable. It finds candidates. A person still picks.
