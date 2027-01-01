# Boxwards

A puzzle game about boxes that are also rooms, for Android. Godot 4.7 and GDScript, with one small
Android library of its own for the ads. It was called Tuckbox up to version 0.16.0, and its folder here still is.

| Where | What |
|---|---|
| `src/core/` | Rules (`puzzle.gd`), level reader, world list, saving, sound, achievements, hints, player-made puzzles |
| `src/game/` | Board drawing and colours |
| `src/ui/` | Screens, menu, buttons, the ending, the puzzle maker |
| `src/ads/`, `addons/boxwards_ads/` | Ads, on Android only. **Your AdMob IDs go into `src/ads/ad_config.gd`**, see `docs/ADS.md` |
| `levels/` | The puzzles, as text. Format in `docs/LEVELS.md` |
| `tools/levelsmith/` | C++ solver and level search |
| `tools/audio/make_audio.py` | Synthesises the sound effects |
| `tools/audio/score.py`, `music.py` | The tunes, and the instruments that play them into loops |
| `tests/` | Rules tests, click-through of every control, screenshot driver |
| `tools/icon/`, `docs/store/` | The icon: the script that draws it, and the files for the stores |
| `docs/` | `RULES.md`, `DESIGN.md`, `LEVELS.md`, `ADS.md`, `GATE.md` (what was checked) |

## Run it

Open the folder in Godot 4.7 and press Play. Keys: arrows or WASD to move, Z undo, Y redo,
R restart, H hint, Esc menu. With a mouse, drag anywhere on the board. Controller: stick or cross to move, A choose,
B undo or back, RB redo, Y restart, X hint, Start for the settings, Back for the map.
All of them can be changed in the settings, under More settings, Keys and buttons.

## Test it

    tests/run.sh

Needs `g++`, `python3` and `godot` on the path (or `GODOT=/path/to/godot`). It proves every stored solution
solves its level, checks undo, resuming and a hand-worked case for every rule, and replays random play
through both the C++ and the GDScript rules, comparing every position. The random play covers the
game's levels and 250 made-up ones that mix every rule. `SEED=2 tests/run.sh` makes up others.

    xvfb-run godot --path . --script tests/clicks.gd -- menus
    xvfb-run godot --path . --script tests/clicks.gd -- map
    xvfb-run godot --path . --script tests/clicks.gd -- play
    xvfb-run godot --path . --script tests/clicks.gd -- pad
    xvfb-run godot --path . --script tests/clicks.gd -- rules
    xvfb-run godot --path . --script tests/clicks.gd -- rules2
    xvfb-run godot --path . --script tests/clicks.gd -- sound
    xvfb-run godot --path . --script tests/clicks.gd -- awards
    xvfb-run godot --path . --script tests/clicks.gd -- proofs
    xvfb-run godot --path . --script tests/clicks.gd -- hints
    xvfb-run godot --path . --script tests/clicks.gd -- ending
    xvfb-run godot --path . --script tests/clicks.gd -- maker
    xvfb-run godot --path . --script tests/clicks.gd -- gallery
    xvfb-run godot --path . --script tests/clicks.gd -- glitches
    xvfb-run godot --path . --script tests/clicks.gd -- ads
    xvfb-run godot --path . --script tests/clicks.gd -- more
    xvfb-run godot --path . --script tests/clicks.gd -- lists

These press every control with real touch and key events and check what happened. `proofs` tries every
way through a few levels, to show that solving them earns an achievement. They keep their own save
files, so your progress is safe.

    godot --headless --path . --script tests/ads.gd
    godot --headless --path . --script tests/ads.gd -- real 100

The rules for ads, with a fake ad network. The first moves its own clock and takes seconds. The second takes 20
real minutes without a single ad, at a game speed of 100, and counts the requests.

    godot --headless --fixed-fps 60 --path . --script tests/monkey.gd -- 7 60 all
    xvfb-run godot --path . --script tests/smooth.gd -- 0 9
    xvfb-run godot --path . --script tests/juice.gd
    xvfb-run godot --path . --script tests/speed.gd -- push-1 nuts-20

The first presses, swipes and types at random for 60 seconds, always the same way for the same number (7), and says what went wrong
and what led to it. `fresh`, `ending` and `maker` start it elsewhere, `ads` adds made-up ads that end in every way there is. The second plays every solution forwards and back
and compares the pictures at both ends of every move, to catch jumps. It does part 0 of 9.
The third checks the squashing, flying and sounding: that it shows, ends, never holds the player up, and is gone with "Less movement".
The fourth measures how long a picture takes in the levels it is given, and looks for objects left behind.

## Build for Android

One-time setup: install the Android SDK (platform 36, build-tools 36.1.0) and the Godot 4.7 export
templates, then set the SDK and Java paths in Editor Settings > Export > Android. The ads need Godot's Gradle
build: choose Project > Install Android Build Template once. The first export downloads Google's SDKs.

    godot --headless --path . --export-debug "Android" build/boxwards-debug.apk
    adb install -r build/boxwards-debug.apk

To look at any level, switch on "Open every puzzle" in the settings, under More settings.

### Before Google Play

- `package/unique_name` is `com.mardev.boxwards`, chosen by the owner. It can never change after the first upload.
- Store title (25 of 30 characters): `Boxwards: Push Box Puzzle`
- Short description (78 of 80): `Push boxes into boxes, then step inside them. 423 logic puzzles, play offline.`
- Leave "Sokoban" (a registered trademark) and the name of the original game out of the title.
- Create your own release keystore, keep it out of git, and set it in the export dialog.
- Put in your AdMob IDs and go through the two checklists in `docs/ADS.md`. You need a web page with a privacy policy.
- Play takes an `.aab`: pick AAB as the format in the export dialog.
- Check the name "Boxwards" for trademarks in the countries you plan to sell in.
- The icon for the listing is `docs/store/icon-512.png`. The App Store wants `icon-1024.png`.
