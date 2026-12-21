# Leadlight

A calm stained-glass logic puzzle game for Android, made in Godot 4.7. Lay lead to cut each
pane into pieces that obey its rules, and restore the windows of six floating islands.

- 68 panes: 60 on the paths and 8 hidden. Each has exactly one solution.
- 19 rules, each taught by a card with one example that obeys it and one that breaks it.
- A workshop to draw, test, play and share your own panes as text codes.
- No accounts, ads or network access. Progress stays on the phone.

`DESIGN.md` records the look, the layout and where the game differs from the analysis document.

## Run it

Open this folder in Godot 4.7, or run `godot --path .`. The game is landscape, 1280 x 720 units
at its smallest.

## Rules, exactly

"Same shape" always includes turned and flipped copies.

| Rule | Meaning |
|---|---|
| Precision | Every piece has exactly this many cells. |
| Range | Every piece has a number of cells inside the range, ends included. |
| Boxy | Every piece is a filled rectangle. Squares count. |
| Shape Bank | Every piece has one of the shapes shown. A shape may be used many times or never. |
| Mingle | Every piece is exactly two bank shapes joined along an edge. They may be the same shape. |
| Rose Window | Every piece holds exactly one of each symbol used in the pane. |
| Solitude | A piece holds one symbol at most. None is allowed. |
| Match | All pieces have the same shape. |
| Mismatch | No two pieces have the same shape. |
| Size Separation | Pieces that share an edge have different sizes. |
| Bricky | Four leads never meet at one corner. |
| Area Number | The number is the size of its piece. |
| Polyomino | The small shape is the shape of its piece. |
| Palisade | The mark shows which sides of its cell are closed, up to a turn. The frame counts as closed. |
| Watchtower | The number of different pieces that meet at that corner. |
| Gemini | The pieces on both sides of the sign have the same shape. |
| Delta | The pieces on both sides of the sign have different shapes. |
| Inequality | The wide end faces the piece with more cells. |
| Difference | How many cells the two pieces differ by. Zero means equal. |

Signs on an edge (the last four) sit on fixed lead. Lead that does not separate two pieces is
always a mistake. The document's "Order / Between / Min-Max" rule is left out because its
description was too unclear to give it one meaning.

## Build the Android app

1. Install the Godot 4.7 Android export templates, a JDK 17 or later and the Android SDK.
2. Set their paths and a debug keystore in Editor Settings, under Export > Android.
3. `mkdir -p build && godot --headless --export-debug Android build/leadlight.apk`

Before a store release, choose the final package name in `export_presets.cfg` (it is
`org.leadlight.game` for now, and cannot change after publishing), create a release keystore
and keep it out of this repository, and export an AAB with a Gradle build.

## Tests

- `tests/run_all.sh`: rules, solver, saving, share codes, and proof that every pane has one solution.
- `tests/import_check.sh`: script and shader errors. It prints nothing when all is well.
- `tests/drive.sh steps.jsonl 1560x720`: plays the real game with scripted touches and saves
  screenshots. Needs `xvfb-run`. `tests/driver.gd` lists the steps.

## Remake the content

- Panes: `tools/puzzlegen/build.sh 60 1` builds the C++ generator and rewrites
  `data/levels.json` from `specs.txt`. Add ids to remake only those panes.
- Sound and music: `python3 tools/audio/synth.py assets/audio` (needs numpy and ffmpeg).
- Icon: `python3 tools/icon/draw.py` (needs Pillow).

Fonts are Alegreya Sans and Grenze Gotisch, under the SIL Open Font License in `assets/fonts`.
