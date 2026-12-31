# Glazaria

A calm stained-glass logic puzzle game for Android, made in Godot 4.7. Lay lead to cut each
pane into pieces that obey its rules, and restore the windows of forty floating islands.

- 1,020 panes: 944 on the paths and 76 hidden. Each has exactly one solution.
- Six chapters with a sky of their own. The first teaches the rules, the next four go deep into
  one rule on each island, and the last mixes them.
- 24 rules, each taught by a card with one example that obeys it and one that breaks it.
- A workshop to draw, test, play and share your own panes as text codes.
- Every pane has a difficulty from 1 to 7, measured by the steps a person needs, and a five-digit number. The number comes from the
  pane's outline, rules and clues, so two phones showing the same number have the same pane.
- Each great window opens full screen, from the island or the journal.
- Four palettes of glass, one of them made for colour-blind eyes, and a pattern for each colour.
- A solved pane glows along its seams, then flies to its great window. A finished window lights
  its island, and mist lifts from the next one. Any touch cuts these short and still counts.
- A small story: a letter at the start, a note from the islanders for each great window, a name in
  the lead of each hidden pane, and an ending. The journal keeps all of it. It is in English only so far.
- Text up to 200%, a left-handed layout, high contrast, and a voice that reads the screen aloud.
- 19 languages. The game starts in the phone's own and can be changed under Settings.
- No accounts. Progress stays on the phone, and can be copied out and restored as text.
- The game needs no network. Only its ads use one, and without them everything still works.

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
| Minimum, Maximum | Range with one end. The number itself is allowed. |
| Boxy | Every piece is a filled rectangle. Squares count. |
| Non-Boxy | No piece is a filled rectangle. One cell and a straight bar are rectangles. |
| Shape Bank | Every piece has one of the shapes shown. A shape may be used many times or never. |
| Rose Window | Every piece holds exactly one of each symbol used in the pane. |
| Solitude | Every piece holds exactly one clue inside its cells: a symbol, a number, a small shape, a compass or a palisade mark. Signs on lead and at corners do not count. |
| Match | All pieces have the same shape. |
| Mismatch | No two pieces have the same shape. |
| Mingle | Pieces that share an edge have different shapes. Others may repeat. |
| Size Separation | Pieces that share an edge have different sizes. |
| Bricky | Four leads never meet at one point. The frame counts, so at an inner corner of the window only one more lead can arrive. |
| Loopy | Two or four leads meet at a point, never three. The frame counts, so lead never stops against it. On a plain rectangle the cells along the frame are therefore all one piece. |
| Area Number | The number is the size of its piece. |
| Polyomino | The small shape is the shape of its piece. |
| Compass | Each number counts the cells of its piece in columns further right or left, or in rows further down or up. A side with no number can hold any count. |
| Palisade | The mark shows which sides of its cell are closed, up to a turn. The frame counts as closed. |
| Watchtower | The number of different pieces that meet at that corner. |
| Gemini | The pieces on both sides of the sign have the same shape. |
| Delta | The pieces on both sides of the sign have different shapes. |
| Inequality | The wide end faces the piece with more cells. |
| Difference | How many cells the two pieces differ by. Zero means equal. |

A line between two cells is undecided, lead or joined. Cells painted in one stroke are joined,
which is the player's own mark that they belong together. It never changes what counts as
solved. The game uses it, with the size rules, to tell a mistake (no further lead can repair it)
from a piece that is only unfinished. Mistakes show 0.45 s after the last touch. Check compares
the board with the pane's one answer and finds the earliest step that disagrees with it.

Signs on an edge (the last four) sit on fixed lead. Lead that does not separate two pieces is
always a mistake. The document's "Order / Between / Min-Max" rule is left out because its
description was too unclear to give it one meaning.

## Read aloud

Godot 4.7 leaves its screen reader support out of Android builds, so TalkBack finds nothing in
the game. Read aloud (Settings, Comfort) replaces it with the phone's own text to speech. It is
meant to turn itself on the first time the game starts with TalkBack running.

| Touch | Result |
|---|---|
| Hold or slide one finger | Reads what is under it: a button, or a cell with its place, colour, piece size, lead, clues and mistakes |
| Two quick taps anywhere | Uses the last thing read |
| Flick right or left | Goes to the next or previous thing |
| Two fingers up or down | Scroll |

With Both or the Brush, two taps paint the cell. The next cell beside it joins the same piece, and two
taps on the piece itself finish it. With Lead, the finger reads lines and two taps lay or lift one.

## Ads

- `src/ads/ad_config.gd` holds all AdMob IDs and the switch for Google's test ads, which are on.
- `src/ads/ad_limits.gd` holds every time and count.

| Ad unit | Kind | Where |
|---|---|---|
| `hint_piece` | Rewarded | On a pane: sets one correct piece, twice for each pane and never the last two |
| `find_hidden` | Rewarded | In the journal: shows one hidden pane, once for each island |
| `after_pane` | Interstitial | Leaving the results of a pane restored just now |
| `island_done` | Interstitial | The same, when that pane restored the island's window or was its last in sight |

`Ads` (`src/ads/ads.gd`) decides when to load and show, and always lets the game go on. It talks to an
`AdProvider`: none on desktop, `addons/ads` on Android, `tests/fake_ads.gd` in the tests. What it
counts lies in `user://ads.json`, apart from the saved game.

The Android part is `addons/ads/plugin_src`. After a change there, run its `build.sh`.

## Build the Android app

1. Install the Godot 4.7 Android export templates, a JDK 17 or later and the Android SDK.
2. Set their paths and a debug keystore in Editor Settings, under Export > Android.
3. `mkdir -p build && godot --headless --install-android-build-template --export-debug Android build/glazaria.apk`

The build uses Gradle, which downloads its parts the first time. Godot's ready-made package cannot
be used, because `addons/read_aloud` adds a manifest entry without which Android 11 and later hide
the speech engine from the game.

`store/privacy-policy.html` is the privacy policy for the website. Edit `tools/privacy/page.html` and run
`python3 tools/privacy/build.py`, which puts the fonts and the window into it. Keep it true, and change its
date, when the game starts to handle data differently.

Before a store release, fill in the IDs in `src/ads/ad_config.gd` and set `TEST_ADS` to false, create a
release keystore and keep it out of this repository, and set the export format to AAB. The package name
is `com.mardev.glazaria`. It cannot change after publishing.

## Tests

- `tests/run_all.sh`: rules, solver, saving, share codes, and proof that every pane has one solution.
  Small panes are also tried with every possible set of leads. `tests/panes.json` holds panes up
  to 10 x 10 from the C++ generator, made from `tests/panes.txt`.
  Only some of the panes on islands 7 to 40 are proven there. `tests/check_panes.gd` proves all of them.
- `tests/world.gd`: walks to every altar and over every bridge, and lets the world build and drop
  islands. `run_all.sh` includes it.
- `tests/import_check.sh`: script and shader errors. It prints nothing when all is well.
- `tests/touch.gd`: strokes, taps, pinches and keys on the board. `run_all.sh` includes it.
- `tests/layout.gd`: opens every screen at four text sizes, for both hands and in four screen
  shapes, and looks for anything cut off, overlapping or too small. `run_all.sh` includes it.
  It then opens them in every language at the smallest and largest text, and finds English that was left over.
- `tests/words.gd`: the forms for one and many, and that the fonts hold every letter of every language.
- `tests/play.gd`: plays the real game by touch with Read aloud, changes settings in the middle of a
  pane, checks the palettes and what lies on the bench, touches
  the game in the middle of its animations, and tries good and damaged backups. `run_all.sh` includes it.
- `tests/ads.gd`: requests, waits, limits and rewards with a made-up ad network and clock, and that the
  real game goes on after every way an ad can end. `run_all.sh` includes it.
- `tests/drive.sh steps.jsonl 1560x720`: plays the real game with scripted touches and saves
  screenshots. Needs `xvfb-run`. `tests/driver.gd` lists the steps.

## Remake the content

- What makes a pane good is written down in `tools/puzzlegen/judge.py`: a person can get through it without
  guessing much, and it has an idea that shows. `g++ -O2 -std=c++17 -o gen tools/puzzlegen/gen.cpp` builds
  the generator, and `tools/puzzlegen/walk.py gen 12` prints how a person gets through each pane of island 12.
- Panes of islands 7 to 40: `tools/puzzlegen/design.py gen out 12` keeps the good panes of island 12, puts each
  where its effort fits, and makes the rest from the rules in `plan.py` and the outlines in `outlines.txt`. Run it
  again with another seed to fill places where nothing was good enough. An island takes about 10 minutes.
  `arrange.py gen out` then writes all of them into `data`, and says which are missing or alike.
- Panes of the first six islands are listed in `specs.txt`, because their order teaches the rules. Run
  `gen specs.txt 3-14 10 1` to print the best few for a line with `fold=` and pick one. `build.sh 60 1 2-1` remakes
  the others.
- Languages: `tools/words/en.txt` lists every text and `tools/words/de.txt` and the others hold the same lines in their
  language. Forms for one and many stand side by side with `|`. `python3 tools/words/build.py` checks them and writes
  `data/words`. Then `python3 tools/words/fonts.py DIR` cuts the Asian fonts down to the letters in use (needs fonttools).
- When a pane changes, raise `VERSION` in `src/core/save.gd` and add its id to `REMADE`, or raise `REDESIGNED`.
- Islands: names, looks, scenery and landmarks are listed in `src/core/isles.gd`.
- Sounds, and the music of the first chapter: `python3 tools/audio/synth.py assets/audio` (needs numpy and ffmpeg).
- Music of the later chapters: `python3 tools/audio/music.py assets/audio`, or with the numbers of a few. Every track
  keeps to the notes of D major, because the bells and chords of the game have to fit all of them.
- Icon, splash and `store/icon-512.png` for Google Play: `python3 tools/icon/draw.py` (needs Pillow, numpy, shapely and Chromium).
- Glass texture, wood and the props on the bench: `python3 tools/bench/draw.py`, or with the
  names of a few (needs numpy and Pillow).
- Palettes: `python3 tools/bench/palettes.py` measures how far apart the colours stay for people with
  and without colour blindness.

- Island models: `python3 -I tools/models/pack.py out.glb folder Name ...` packs chosen glTF models into
  one file, with fewer and larger leaves and the smooth normals that the ink lines need. `Name:0.4` keeps 40% of a
  model's triangles.
  `tools/models/cobble.py` makes the paving of the squares.
- Rocks, trees and bushes: `tools/models/rocks.py assets/models/rocks.glb` and `tools/models/story.py assets/models/story.glb` (Blender's
  Python module). `tools/models/story_paint.py assets/models granite heights` paints the stone.
- Sky: `python3 tools/sky/paint.py assets/models/heaven.png` (needs numpy, scipy and Pillow) paints the sky as numbers, and
  `heaven.gdshaderinc` gives them the colours of the weather. The clouds over closed islands come from
  `tools/models/clouds.py assets/models/clouds.glb` (Blender's Python module) and `tools/models/story_paint.py assets/models heaps`.
- The hero is the Glazier of `art/glazier`, made by the scripts in `tools/characters`.
  `python3 tools/models/hero.py glazier assets/models Idle Run Sprint Jump Land Reach` packs the figure for the game. `src/world/loose.gd` puts
  hair and clothes on springs and lays the tunic over the legs. `art/adventurer` and `art/wayfinder` hold two earlier characters.
- Islands: `src/world/atlas.gd` lays them out from a seed. An island with a drawing in `src/world/drawings.gd`
  (all forty) gets terraces, water, houses and gardens where the drawing puts them. `plot.gd` says where one
  can walk on it and `mason.gd` builds it. Parts that turn, rock or travel are kept apart by `apart` and moved by
  `moving.gd`; steam, flames and flags move in `sway.gdshaderinc`. `tests/world.gd` finds things that overlap or hang over the edge.

The island models are CC0 kits by Quaternius, listed in `assets/models/CREDITS.md`.
Fonts are Alegreya Sans and Grenze Gotisch, under the SIL Open Font License in `assets/fonts`.
The fonts for other scripts are in `assets/fonts/words`, each under the same licence.
