# Wobble Rush

An offline, single-player party knockout game for Android, built with **Godot 4.7** (GDScript, Jolt physics, Mobile renderer).
You and 31 computer players go through obstacle rounds until one winner is left. There is no online play and no account.

This is an original game with its own name, characters, courses, look and sound. The orange character and its
dinosaur costume are modelled in Blender (see `assets/characters/mascot/`), courses, materials and UI are built in
code, and the music and sound effects are synthesized by `tools/make_audio.py`. The only third-party asset is the
font Fredoka, under the SIL Open Font License (see `assets/fonts/OFL.txt`).

## What's in the game

- **Four shows**, all described as data in `G.SHOWS` (`scripts/g.gd`):

  | Show | Rounds |
  |---|---|
  | Classic Show | 3 mixed rounds and a final (32 > 20 > 12 > 6 > 1) |
  | Quick Show | 2 mixed rounds and a final (32 > 16 > 6 > 1) |
  | Race Day | 3 races and a race final |
  | Mix-Up | 3 rounds without races and a survival final |

  The director draws rounds by weight, never plays a round twice in a show, and never plays the same kind of round
  twice in a row when the show has more than one kind. Qualifying spots can be Generous, Normal or Tight.
- **Races:**
  - *Whirly Way*: sweepers, conveyor and stepping stones.
  - *Teeter Trouble*: seesaws, sliding walls and crumbling tiles.
  - *Hammer Heights*: hammer bridges, rolling logs, a piston corridor and bounce pads.
  - *Rattle Doors*: five walls of doors (the real ones rattle now and then), a bridge with side winds and a climb against rolling balls.
- **Survival:**
  - *Honeycomb Havoc*: 3 floors of crumbling hex tiles.
  - *Spin Zone*: a low bar to jump and a high bar to stay under, both speeding up.
- **Logic:** *Picture Panic*: remember the pictures on the tiles, then stand on the one that is called, or keep off it when the red bar shows.
- **Points:** *Starfall Garden*: catch falling stars. The first players to reach 10 qualify, gold stars count three times.
- **Team:** *Tile Tussle*: every tile you step on takes your team's sign, and bells flip a whole patch. The winning team qualifies; if spots are left, the best painters of the other team fill them.
- **Finals:**
  - *Summit Scramble*: first to the golden pad wins.
  - *Final Fall*: last one standing on collapsing floors.
- **Movement:** run, jump, dive, grab and pull. Hits cause knockback, tumbling and get-ups. Riding moving platforms, conveyors and bouncers all work.
- **Bots:** five personalities: speedy, steady, bully, chaotic and clumsy. They have skill, caution and mistakes, plan routes, time hazards, grab rivals and pick lanes.
- **Spectating:** after you qualify or are eliminated you can watch the others, cycle between them or fast-forward.
- **Customization:** the original character or the dinosaur costume, colours, patterns, hats and extras. Items unlock by level and by wins, and progress is saved locally in `user://save.json`.
- **Settings:** music, game and menu volume, reduced motion (no camera shake or flights, less confetti), changeable keys, camera sensitivity, auto-centre camera, touch-control size, left-handed layout, graphics (Auto, Low, Medium, High), bot skill, qualifying spots, FPS counter and reset progress.
- **Mobile:**
  - Floating joystick, JUMP, DIVE and GRAB buttons, and drag-to-look.
  - Auto quality lowers resolution scale, shadows and MSAA when the frame rate drops.
  - Pauses when the app goes to the background; the Android back button works.
- **Desktop and gamepad:**
  - Keyboard: WASD or arrows to move, Space to jump, Shift to dive, E to grab, Esc to pause. Keys can be changed in Settings.
  - Gamepad: left stick to move, right stick for the camera, A to jump, B or X to dive, LB or RB to grab.

## Running

Open `godot/project.godot` in Godot 4.7 and press **F5**. A mouse emulates touch, so the on-screen controls work on desktop.

```sh
godot --path godot                              # play
godot --path godot -- --autoplay --autoshow     # watch a full show with your character on autopilot
```

## Building the Android APK

1. Install the **Godot 4.7 export templates** (Editor > Manage Export Templates > Download).
2. Install **JDK 17** and the **Android SDK** (platform-tools, build-tools 35, platform 35). Set their paths in Editor Settings > Export > Android.
3. Godot creates a debug keystore automatically. For a release build, create your own:
   `keytool -genkeypair -v -keystore release.keystore -alias wobble -keyalg RSA -validity 10000`
   Then set it in the *Android* preset under Keystore > Release.
4. Choose Project > Export > Android > *Export Project*, or from the command line:

```sh
godot --headless --path godot --export-release "Android" build/WobbleRush.apk
```

The preset (`export_presets.cfg`) targets arm64-v8a in landscape and immersive mode, with no internet permission.
It leaves out the `tests/` and `tools/` folders, the Blender files, the preview pictures and the older Wobbler models.

## Tests and tools

| Command | What it does |
|---|---|
| `godot --headless --fixed-fps 60 --path godot res://tests/sim_test.tscn -- hammer 90 32` | Runs a course with 32 bots for 90 s and prints progress. Use it to tune obstacles and the AI. |
| `godot --headless --path godot res://tests/show_test.tscn -- 1 teeter,honeycomb,hammer,summit` | Plays a full show (intro, rounds, results, final, victory, rewards) with the player on autopilot. Give a show name (`classic`, `quick`, `raceday`, `mixup`) to let the director choose. |
| `godot --path godot --rendering-driver opengl3 res://tests/look_test.tscn -- /tmp/shots` | Saves sheets of the player character: moves, hats, extras, patterns, costume colours. |
| `godot --path godot --rendering-driver opengl3 res://tests/shots.tscn -- /tmp/shots menu` | Saves screenshots of the menu screens. Pass `flow`, `pause` or a course id for other scenes. |
| `python3 godot/tools/make_audio.py` | Regenerates every music track and sound effect into `assets/audio/`. |

Set `WOB_DEBUG=1` to print every hazard hit and fall.

## Layout

```
scripts/
  main.gd          game flow: menu, show, rounds, spectating, rewards, settings
  round.gd         one round: spawning, rules, knockbacks, qualifying and eliminating
  contestant.gd    one racer: movement state machine, grabs, tumbling
  bot_brain.gd     AI: path following, hazard timing, personalities
  mascot_model.gd  the visible character: skins, colours, patterns, hats, animation
  kit.gd, mover.gd obstacle building blocks (platforms, sweepers, hammers, bouncers...)
  courses/         one script per course, plus a shared hex-floor arena
  stage.gd         sky, sun, lagoon, scenery
  follow_cam.gd    follow, flyover and orbit camera
  fx.gd, audio.gd  particles, music and sound
  g.gd             save data, cosmetics catalogue, progression, show director
  ui/              theme kit, touch controls, every screen and the HUD
```
