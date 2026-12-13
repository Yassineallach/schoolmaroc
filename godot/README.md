# Wobble Rush

An offline party knockout game for Android, built with **Godot 4.7** (GDScript, Jolt physics, Mobile renderer).
You and 31 AI Wobblers race and survive through obstacle rounds until one is crowned.

Everything is original. The bean characters, courses, materials and UI are built in code, and the music and
sound effects are synthesized by `tools/make_audio.py`. The only third-party assets are two fonts,
Fredoka and Titan One, under the SIL Open Font License (see `assets/fonts/OFL.txt`).

## What's in the game

- **Shows:** 32 players, then 20, 12 and 6, then the final. Qualifying spots can be set to Generous, Normal or Tight in Settings. Courses are drawn at random, and two survival rounds never come back to back.
- **Races:**
  - *Whirly Way*: sweepers, conveyor and stepping stones.
  - *Teeter Trouble*: seesaws, sliding walls and crumbling tiles.
  - *Hammer Heights*: hammer bridges, rolling logs, a piston corridor and bounce pads.
- **Survivals:**
  - *Honeycomb Havoc*: 3 floors of crumbling hex tiles.
  - *Spin Zone*: a low bar to jump and a high bar to duck, both speeding up.
- **Finals:**
  - *Summit Scramble*: first to the golden pad wins.
  - *Final Fall*: last Wobbler standing on collapsing floors.
- **Movement:** run, jump, dive, grab and pull. Hits cause knockback, tumbling and get-ups. Riding moving platforms, conveyors and bouncers all work.
- **Bots:** five personalities: speedy, steady, bully, chaotic and clumsy. They have skill, caution and mistakes, plan routes, time hazards, grab rivals and pick lanes.
- **Spectating:** after you qualify or are eliminated you can watch the others, cycle between them or fast-forward.
- **Customization:** colours, patterns, hats, extras and eyes. Items unlock by level and by wins, and progress is saved locally in `user://save.json`.
- **Settings:** music and SFX volume, camera sensitivity, auto-centre camera, touch-control size, left-handed layout, graphics (Auto, Low, Medium, High), bot skill, qualifying spots, FPS counter and reset progress.
- **Mobile:**
  - Floating joystick, JUMP, DIVE and GRAB buttons, and drag-to-look.
  - Auto quality lowers resolution scale, shadows and MSAA when the frame rate drops.
  - Pauses when the app goes to the background; the Android back button works.
- **Desktop and gamepad:**
  - Keyboard: WASD or arrows to move, Space to jump, Shift to dive, E to grab, Esc to pause.
  - Gamepad: left stick to move, right stick for the camera, A to jump, B or X to dive, LB or RB to grab.

## Running

Open `godot/project.godot` in Godot 4.7 and press **F5**. A mouse emulates touch, so the on-screen controls work on desktop.

```sh
godot --path godot                              # play
godot --path godot -- --autoplay --autoshow     # watch a full show with your Wobbler on autopilot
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
It excludes the `tests/` and `tools/` folders from the package.

## Tests and tools

| Command | What it does |
|---|---|
| `godot --headless --fixed-fps 60 --path godot res://tests/sim_test.tscn -- hammer 90 32` | Runs a course with 32 bots for 90 s and prints progress. Use it to tune obstacles and the AI. |
| `godot --headless --path godot res://tests/show_test.tscn -- 1 teeter,honeycomb,hammer,summit` | Plays a full show (intro, rounds, results, final, victory, rewards) with the player on autopilot. Leave out the plan to use a random one. |
| `godot --path godot --rendering-driver opengl3 res://tests/shots.tscn -- /tmp/shots menu` | Saves screenshots of the menu screens. Pass `flow`, `pause` or a course id for other scenes. |
| `python3 godot/tools/make_audio.py` | Regenerates every music track and sound effect into `assets/audio/`. |

Set `WOB_DEBUG=1` to print every hazard hit and fall.

## Layout

```
scripts/
  main.gd          game flow: menu, show, rounds, spectating, rewards, settings
  round.gd         one round: spawning, rules, knockbacks, qualifying and eliminating
  contestant.gd    the Wobbler body: movement state machine, grabs, tumbling
  bot_brain.gd     AI: path following, hazard timing, personalities
  bean_model.gd    procedural character mesh and animation
  kit.gd, mover.gd obstacle building blocks (platforms, sweepers, hammers, bouncers...)
  courses/         one script per course, plus a shared hex-floor arena
  stage.gd         sky, sun, slime sea, scenery
  follow_cam.gd    follow, flyover and orbit camera
  fx.gd, audio.gd  particles, music and sound
  g.gd             save data, cosmetics catalogue, progression, show planning
  ui/              theme kit, touch controls, every screen and the HUD
```
