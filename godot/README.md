# Wobble Rush

An offline, single-player party knockout game for Android, built with **Godot 4.7** (GDScript, Jolt physics, Mobile renderer).
You and 31 computer players go through obstacle rounds until one winner is left. There is no online play and no account.

This is an original game with its own name, characters, courses, look and sound. The orange character and its
costumes are modelled in Blender (see `assets/characters/mascot/`), and so is the scenery of the three worlds
(`tools/blender/world_*.py`). Courses, materials and UI are built in code, and the music and sound effects are synthesized by `tools/make_audio.py`. The only third-party asset is the
font Kanit, under the SIL Open Font License (see `assets/fonts/OFL.txt`).

## What's in the game

- **37 rounds of 14 kinds:** 9 races, 4 survival, 2 logic, 3 team rounds, 6 finals, two each of points, chase, boss and rhythm, and one each of glide, bumper, tag, splash and delivery. Every round has three layouts of its own, 111 in all.
- **Introduction** (*First Steps*, `scripts/courses/warmup.gd`): six short lessons (run, jump, dive, climb, dodge, bounce) with a coach who shows every move first and shows it again after two falls. A card names the button as this player has it: on the screen, on the keyboard or on the gamepad. On the screen, buttons appear one by one as they are taught. It is offered at the first start, can be skipped, and is always there under Practice > How to play. It counts for nothing.
- **Six shows**, all described as data in `G.SHOWS` (`scripts/g.gd`):

  | Show | Rounds |
  |---|---|
  | Classic Show | 3 mixed rounds and a final (32 > 20 > 12 > 6 > 1) |
  | Quick Show | 2 mixed rounds and a final (32 > 16 > 6 > 1) |
  | Race Day | 3 races and a race final |
  | Mix-Up | 3 rounds without races and a survival final |
  | Pairs Show | 3 mixed rounds and a final for you and a computer partner (16 > 10 > 6 > 3 > 1 pairs) |
  | Crew Show | 3 mixed rounds and a final for crews of four (8 > 6 > 4 > 2 > 1 crews) |

  The director draws rounds by weight, never plays a round twice in a show, and never plays the same kind of round
  twice in a row when the show has more than one kind. Qualifying spots can be Generous, Normal or Tight.
- **League** (`scripts/league.gd`), all on the device and without a connection: Bronze, Silver, Gold and Pearl, three steps each up to Pearl, four stars a step.
  - A won show brings 3 stars, reaching the final 2, getting through half of the rounds 1. From Silver on, going out in the first round costs one, but a league you have reached is never lost. The computer players get a little better with every league.
  - Seven rivals with names, looks and manners of their own climb the same ladder. Three of them drop in on every show in which you play alone; their names float over their heads when they are near.
- **Weekly cup:** from Friday to Sunday, three shows with one theme, and points for your place in each. The table shows you among the seven rivals, the best three climb the podium. The week decides which of the six themes it is, the rounds and their layouts, so a show can be played again after a break but not chosen.
  - Medals bring XP and stars and stand in the cabinet. A cup that was started and not finished ends without you, and you are told the result.
  - Only from here: a peacock costume, three hats, three extras, a pattern and a colour.
- **Crews** (`scripts/crew.gd`, rules in `scripts/round.gd`): in the Pairs Show and the Crew Show whole crews go on or go home together, whoever of them was out early.
  - Races: the first place is worth as many points as there are racers, the next one less, and the best crews go on. Survival: whoever holds out longer earns more. Collecting: everybody's points go into one pot. Two sides: a crew stays on one side.
  - Finals: the first at the top wins for the crew, and so does the last crew with somebody still standing.
  - Partners do not knock each other over. Someone standing close gets a fallen partner up sooner, and GRAB next to a partner is a high five that makes both a little faster for a moment.
  - Their names float over their heads, with an arrow at the edge of the screen when they are out of sight. A panel shows how each of them is doing and whether the crew would go on right now.
  - Before the show you meet your partners and can ask for others. If you are out, you watch your partners, who can still take you to the next round.
- **Races**, each in three layouts (`Courses.LAYOUTS`). A new player gets the first one, listed here; then all three come in turn, in an order nobody knows, and never the same one twice running. The card before the round names the layout and explains it where it plays differently (`Courses.TWISTS`). Seven of them are 250 to 430 m long (Flume Frenzy 640 m), and the first racer needs about 40 to 60 seconds.
  - *Turnstile Run* (Turnstiles, Mill Yard, Wrecking Row): Clear the spinning bars, ride the bouncers and get past the swinging wrecking balls.
  - *Tilt Track* (Tilt Street, Crumble Corner, Loose Ground): Balance on the tilting decks, time your jumps and slip through the sliding walls.
  - *Hammer Heights* (Three Bridges, Punch Alley, Roller Yard): Get past the swinging hammers, keep your footing on the rolling drums and dodge the punchers.
  - *Rattle Doors* (Door Street, Crosswinds, Ball Alley): Walls of doors, but only some of them open. In between the wind blows you about and big balls come rolling.
  - *Lighthouse Dash* (Harbour Mile, Narrow Quays, Shell Drift): Walls of light roll down from the lighthouse and blow you back. Run from shell to shell and hide while they pass.
  - *Buoy Run* (Three Shoals, Stair School, Two Channels): Cross the lagoon on floating drums. They sink under your feet and come up again.
  - *Cannon Cove* (Island Hop, Ferry Fire, Chain Shot): Climb into a cannon and fire yourself from island to island. It swings all by itself, so the moment is up to you.
  - *Flume Frenzy* (River Run, Hairpins, Big Air): One long, winding water slide. Steer through the bends, hit the arrows and fly over the gaps.
  - *Tide Rush* (Rock Steps, Coral Maze, Long Haul): Run across the sea floor while the water is out. When the bell rings, climb a rock before the tide washes you back.
  - **Sections** (`scripts/courses/stretch.gd`): ten building blocks that long races are put together from: mills, cross traffic, lifts, a wave deck, wrecking balls on a slope, a slalom, revolving doors, belts, turning discs and hammers. Each one ends with a checkpoint and tells the computer players the way.
- **Survival**
  - *Honeycomb Havoc* (Four Floors, Seven Platforms, Golden Hill): Every tile you touch crumbles. Keep moving and do not fall into the lake.
  - *Spin Zone* (Two Bars, Four Discs, Turntable): Jump the low bar, stay grounded under the high bar. They keep speeding up!
  - *Rough Water* (Round Deck, Twin Decks, Barrel Boat): The deck tips towards the crowd and the waves keep growing. Stay on board and watch out for the loose buoys.
  - *Heat Zone* (Frozen Lake, Ice Islands, Chase the Light): It is freezing! Stay in the moving beams of heat. Whoever runs out of warmth turns into a block of ice.
- **Logic**
  - *Picture Panic* (Picture Floor, Picture Wheel, Searchlight): Remember which tile shows which picture. When one is called, find it before the other floors drop.
  - *Shell Shuffle* (Five in a Row, Pearl Circle, Pearl Thief): Pearls hide under the shells, then the shells change places. Stand on one with a pearl before everything else drops.
- **Points**
  - *Starfall* (Three Decks, Comet Chase, High Bounce): Catch falling stars. Rings show where they land. Gold stars on the high decks count three times.
  - *Smash Plaza* (Market Square, On the Rail, Token Factory): Jump and dive into the targets until they burst, then grab the tokens that fly out. Golden tokens count three times.
- **Chase**
  - *Runaway Rovers* (Open Field, The Guard, Under Cover): Catch the rovers! They run when you come close. Orange ones are quicker and count three times.
  - *Marmot Chase* (Snow Field, Downhill, Snow Doubles): Marmots dash from burrow to burrow under the snow. Catch them when they peek out! Marmots with a golden helmet count three times.
- **Team**. The whole winning team qualifies.
  - *Tile Tussle* (One Big Floor, Paint Rollers, Golden Isles): Two teams. Every tile you step on takes your team's sign. The team with more tiles qualifies.
  - *Harbour Hold* (Three Berths, The Ferry, Container Yard): Two teams, three flags. Have more friends inside a ring than the others to raise your flag and earn points.
  - *Pressure Pumps* (Two Halves, Round Trip, Big Bellows): Two teams, two giant pressure tanks. Jump on your pumps until your tank blows, before the others do it.
- **Glide:** *Sky Glide* (Windmill Way, Up and Away, Crosswind): Jump off, hold JUMP and glide down under your canopy. Ride the rising air and fly through the hoops for a burst of speed.
- **Boss**
  - *King Crab* (Royal Arena, On the March, King's Guard): Everybody against the King! Stay out of the red circles. When a claw gets stuck in the sand, bop it for points.
  - *Hothead* (Boiler Room, Hot Plates, Meltdown): The giant boiler is about to blow! Fetch ice from the edge and bring it to him. Keep out of the red, and jump when he boils over.
- **Rhythm**
  - *Bass Line* (Main Stage, Left and Right, Seven Drums): The sound system plays a beat, then you jump it back. Be in the air on every yellow beat and keep your feet down on every pink one.
  - *Last Seat* (One Stage, Two Rings, Runaway Bikes): Stay on the turning stage while the music plays. When it stops, hover bikes come up. There are never enough of them!
- **Bumper:** *Pinball Plaza* (Long Table, Whirlpool, Top Table): Everyone wears a rubber ring. Bounce off the bumpers for points and knock the others off the table for a lot more.
- **Tag:** *Clam Jam* (Five Towers, Shallow Lagoon, Shields Up): A ticking clam is stuck on your head? Touch somebody to pass it on. When it snaps shut, whoever wears it is out.
- **Splash:** *Splash Zone* (Cover, High Tower, Moving Walls): Water bomb fight! Pick up bombs from the tubs and press THROW. Every racer you soak is a point.
- **Delivery:** *Parcel Post* (Ring Road, Belt Street, Moving Houses): Grab a parcel and carry it to the house with the same colour and shape. The houses like to change places!
- **Finals**. A final that is played for practice has 8 racers, as many as get there in a show.
  - *Summit Scramble* (Hammer Pass, Avalanche, Sky Ladder): First racer to stand on the golden pad at the top wins the show!
  - *Moon Wheels* (Moon Ride, Swing Time, Drum Mile): Climb the giant wheels over the harbour, from deck to deck, all the way up to the moon. First on the golden pad wins the show!
  - *Final Fall* (Three Floors, Corkscrew, Closing In): Three floors, one winner. The floors start crumbling on their own.
  - *Clock Out* (Twelve Hours, The Pendulum, Turning Rings): A giant clock face. The big hand points at the hour that drops next, and the last racer standing wins.
  - *Whale Rodeo* (Old Grump, Mother and Calf, Reef Back): The final takes place on the back of a whale. It rolls, spouts, slaps its tail and dives. Last one on board wins!
  - *Golden Conch* (Three Steps, Whirl Hill, Two Hills): Hold the golden conch to earn a point every second, and two on top of the hill. It slips away after a while, and a dive takes it from you.
- **Movement:** run, jump, dive, grab and pull. Hits cause knockback, tumbling and get-ups. Riding moving platforms, conveyors and bouncers all work.
  - Hold jump to go higher, tap it for a short hop. Falling is a little heavier than rising.
  - Hold grab at a ledge that is too high to jump onto, and you climb it.
  - Press jump during a belly slide to spring up, or after being knocked over to get up sooner.
  - Bodies lean and flop with every start, stop and shove; bumping into somebody makes both wobble.
- **Fair rules:**
  - A round never sends on more racers than promised. In a photo finish the one further ahead gets the place; when several fall together, the lowest is out first.
  - Points ties go to whoever got there first, but a final plays on: the next point wins. In team rounds the whole winning team goes on, and a draw plays on.
  - When time runs out, only finishers go through. If hardly anyone finished, the leaders fill up half the places so the show can go on.
  - Skipping ahead after qualifying gives the open places to whoever is in front.
  - Qualified racers block nobody. Coming back after a fall gives a moment of protection in a free spot.
  - Tap jump to wriggle out of a grab; the same racer cannot be grabbed again straight away.
  - Rounds are fitted to the racers who are really left, so every round sends somebody home.
- **Impact:** hit-pause, stars, rings, streaks, camera kicks, vibration, and slow motion when you qualify or go out. *Reduce motion* switches the camera kicks, slow motion and most confetti off; vibration has its own switch.
- **Three places:** each round belongs to one of them, and a show travels between them. All of them are dressed as arenas: steel, light strips and floodlights.
  - *Coral Bay* (12 rounds): islands with cliffs, beaches and palms, a rock arch and a lighthouse in a sea with shallows and foam, wind turbines, boats and hot-air balloons.
  - *Skyline Arena* (14 rounds): a harbour at night with towers, piers, video walls, a big wheel, search lights and fireworks over dark water.
  - *Summit Station* (11 rounds): a snowy valley with frozen lakes and woods between rocky mountains, a station of domes, a cable car, falling snow and northern lights. Courses have snow lips and icicles.
  - The mood of a round (`MOODS` in `scripts/stage.gd`) decides its place, light and weather. The spectators do the wave everywhere.
- **Colour language:** hot colours with navy bands and yellow bolts knock you over, mint pads with a ring throw you up, arrows carry you, and plain strong tones of violet, blue, green and amber are safe floor.
- **Sound:** ten music loops with key changes (the skyline and the mountains have their own), footsteps on wood and in snow, a winner's fanfare, several takes of every common effect, a voice pitch for every character, and a crowd that cheers and sighs. The music speeds up in the last 20 seconds and is muffled while paused.
- **Bots:** five personalities: speedy, steady, bully, chaotic and clumsy. They have skill, caution and mistakes, plan routes, time hazards, grab rivals and pick lanes.
- **Scenes** (`scripts/interlude.gd`): between rounds everybody waits on the terraces, each on a plate of light. It turns red under whoever is out and throws them into the air; the player and their partners come down on a parachute. The winner rides a lift up between jets of fire, and a drone brings the trophy, a cut golden star that also stands beside the rewards. The button to go on is there after a second.
- **Spectating:** after you qualify or are eliminated you can watch the others, cycle between them or fast-forward.
- **Customization:** the original character or one of twenty costumes: eight from the world of sports (racing driver, boxer, dojo fighter, downhill skier, fencer, ice keeper, masked wrestler, Titan) and twelve from the fancy-dress box (dinosaur, shark, octopus, axolotl, bumblebee, toadstool, toucan, deep-sea diver, potted cactus, popcorn box, yeti, peacock). Every costume can be recoloured, and capes, belts, tails, fins and wings swing along. Also colours, 22 patterns, 32 hats and 24 extras, each with its own picture in the wardrobe; new things carry a NEW tag. Progress is saved locally in `user://save.json`, and the save before it is kept in case the app is closed in the middle of saving.
- **Goals** (`scripts/goals.gd`): three for the day and three for the week, chosen by the date of the device, so they need no connection. They pay XP after a show; practice does not count.
- **Rewards:** every level from 2 to 40 brings something new, and trophies bring a few more. The screen *Goals and Rewards* shows what is yours and what comes next.
- **Settings:** music, game and menu volume, reduced motion (no camera shake or flights, less confetti), changeable keys, camera sensitivity, inverted camera, auto-centre camera, touch-control size, left-handed layout, graphics (Auto, Low, Medium, High), large text, bot skill, qualifying spots, FPS counter and reset progress.
- **Mobile:**
  - Floating joystick, JUMP, DIVE and GRAB buttons, and drag-to-look.
  - Auto quality lowers resolution scale, shadows and MSAA when the frame rate drops.
  - Pauses when the app goes to the background; the Android back button works.
- **Emotes:** ten to choose from, four at a time, plus your own winner celebration. Use them in a round with the smiley button, keys 1 to 4 or the D-pad. During the countdown JUMP, DIVE and GRAB play the first three.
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

The launcher icons in `assets/icon/` are rendered from the orange hero by `tools/make_icon.tscn`.
Keep the signing key safe: Android only installs an update over an older version when both were signed with the same key.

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
| `godot --headless --path godot res://tests/show_test.tscn -- 1 teeter,honeycomb,hammer,summit` | Plays a full show (intro, rounds, results, final, victory, rewards) with the player on autopilot. Give a show name (`classic`, `quick`, `raceday`, `mixup`) to let the director choose, or `-- 3 cup:2` for a weekly cup from the first show to the podium. |
| `godot --path godot --rendering-driver opengl3 res://tests/look_test.tscn -- /tmp/shots` | Saves sheets of the player character: moves, hats, extras, patterns, costume colours. |
| `godot --path godot --rendering-driver opengl3 res://tests/shots.tscn -- /tmp/shots menu` | Saves screenshots of the menu screens. Pass `flow`, `pause` or a course id for other scenes, `at <course id> 8 20 30` for pictures at chosen seconds, or `crews` and `pairs` for a crew show from the choice to the winner (`crews "stand crown" whirly` for only some parts and a round of your choice). |
| `godot --headless --fixed-fps 60 --path godot res://tests/feel_test.tscn` | Checks every move (short hop, climb, slide jump, knock-down and get-up, braking, emotes, bounce, lean) and that every sound exists. |
| `godot --headless --fixed-fps 60 --path godot res://tests/rules_test.tscn` | Tries to break the rules: photo finishes, falls in the same moment, ties, empty rounds, odd player counts. |
| `godot --headless --fixed-fps 60 --path godot res://tests/rounds_test.tscn` | Checks the rules of the newer rounds and of every layout that plays differently, and the show plans. |
| `godot --headless --fixed-fps 60 --path godot res://tests/flow_test.tscn` | Checks skipping ahead, quitting, spectating and wriggling free in the real game. |
| `godot --headless --fixed-fps 60 --path godot res://tests/crews_test.tscn` | Checks the rules of the crew shows in every kind of round: points, ties, two sides, finals, high fives and help. |
| `godot --headless --fixed-fps 60 --path godot res://tests/crewflow_test.tscn` | Plays the crew shows in the real game: meeting the crew, other partners, being out while the crew plays on, a win by a partner. `-- fit` checks instead that the texts of all rounds leave room for the crew panel. |
| `godot --headless --fixed-fps 60 --path godot res://tests/falls_test.tscn -- teeter` | Runs a race and prints where the bots fall. Use it to find unfair spots. |
| `godot --headless --fixed-fps 60 --path godot res://tests/layouts_test.tscn -- teeter:1 v` | 32 bots try a layout. Races: 20 must be home within 95 s with no more than 4 falls each on average. Survival: played with 32, 20 and 12 racers, it must end at least 5 s before the clock, not before 14 s, and nobody may be out in the first 2 s. Finals: played with 10 and 6 racers, they must end between 16 and 110 s and at least 5 s before the clock; only in Golden Conch may the clock decide. Points and chase rounds: at least 60 % of the places must be won by reaching the goal, nobody within the first 9 s. The rounds with bosses, bumpers, balloons and parcels count as points rounds, memory, rhythm and tag rounds as survival, Sky Glide as a race. Team rounds: never level, and the smaller side needs at least 35 % of the points of the bigger one. `v` prints where they fall, `SEED=21` in front gives another run, `pick` checks only how layouts are chosen. Without a name: everything. |
| `godot --headless --fixed-fps 60 --path godot res://tests/pace_test.tscn -- whirly:1` | Runs a race with 32 bots and prints its length, when the first, the tenth and the twentieth are home, falls and knock-downs. |
| `godot --headless --fixed-fps 60 --path godot res://tests/stretch_test.tscn -- hammers` | Runs one section of the long races on its own. `look=<folder>` takes a picture (needs a renderer). |
| `godot --headless --fixed-fps 60 --path godot res://tests/launch_test.tscn -- hammer 28 3` | Forces a hit-pause every second and reports racers thrown at impossible speeds. |
| `godot --path godot --rendering-method mobile res://tests/light_test.tscn` | Checks that every shared material keeps its sunlight when shadows are on. New materials should start from `Mats.toy()`; toys made of many parts should use `Mats.toy_mesh()`, which costs one draw call. |
| `godot --path godot --rendering-method mobile res://tests/draw_test.tscn -- whirly` | Counts draw calls with and without the scenery, always without the racers, whose costumes are drawn by lot. |
| `xvfb-run -a godot --fixed-fps 60 --path godot --rendering-method gl_compatibility res://tests/solid_test.tscn -- hammer` | Compares what you see with what is solid: things you can walk through, unseen walls, floors at the wrong height, cracks. All rounds without a name. Needs a renderer. |
| `godot --headless --fixed-fps 60 --path godot res://tests/monkey_test.tscn -- 25 hammer` | Twelve racers move at random among the bots; reports anybody stuck, squeezed into something, pushed through a wall, thrown too fast or knocked over by nothing. |
| `godot --headless --fixed-fps 60 --path godot res://tests/camera_test.tscn -- 18 tide` | Follows a racer with the game camera and measures how long something hides them, and whether the camera ends up inside a wall. Chance plays a part: `SEED=8` in front gives another run. |
| `godot --headless --fixed-fps 60 --path godot res://tests/rafts_test.tscn` | Drops 1,920 racers around the rafts of Tide Rush while the water moves: nobody may stay inside one. |
| `godot --headless --fixed-fps 60 --path godot res://tests/scenes_test.tscn` | Plays the scenes between rounds and for the winner with 2 to 32 racers: who is thrown off, what the camera sees, skipping, leaving. `-- out.png crown 1,3,5 6` takes pictures (needs a renderer). |
| `godot --headless --fixed-fps 60 --path godot res://tests/school_test.tscn` | Plays the introduction with the stick and the buttons like a new player, falls on purpose, and checks the coach, the card and what is offered before and after. `-- out.png` takes pictures (needs a renderer). |
| `godot --headless --fixed-fps 60 --path godot res://tests/moves_test.tscn -- moves.csv` | Plays every move once through the game camera and writes down pose, size and place on the screen (`-- x.csv flights` checks the flights at the start instead). Results: `docs/MOVES.md`. |
| `godot --headless --fixed-fps 60 --path godot res://tests/skins_test.tscn` | Checks every costume (files, triangles, recolouring, swinging parts), every emote and every wardrobe picture. |
| `godot --headless --fixed-fps 60 --path godot res://tests/goals_test.tscn` | Checks the goals (new day, new week, counting, never paid twice), damaged save files and the rewards of every level. |
| `godot --headless --fixed-fps 60 --path godot res://tests/league_test.tscn` | Checks the ladder, the plans of 60 weekly cups, damaged saves, cups that were left behind, and plays a cup up to the podium. `-- podium out.png 1 3,6,8` takes pictures (needs a renderer). |
| `godot --path godot --rendering-driver opengl3 res://tools/portraits.tscn` | Takes the wardrobe pictures in `assets/ui/portraits/` again. Run it after changing a costume, hat, extra, pattern or emote; add names (`-- hat_cone extra`) for only some. |
| `godot --headless --path godot res://tests/worlds_test.tscn -- 5` | Builds every round in its world and checks that no scenery stands in a course, that only one world is shown, and that shows travel. The number is the seed of the scenery: try a few. |
| `godot --headless --path godot res://tests/settings_test.tscn` | Checks keys, reduced motion and the show planner. |
| `godot --headless --fixed-fps 60 --path godot res://tests/hands_test.tscn` | Real fingers on the glass: a thumb that is down before GO, two buttons at once, taps in the pause menu, the phone's Back button on every screen, the app in the background, double taps, and a camera hole in the screen. |
| `godot --headless --fixed-fps 60 --path godot res://tests/chaos_test.tscn -- 420 1` | Taps everything at random for 420 s (seed 1) and looks for screens nobody gets out of. |
| `godot --headless --fixed-fps 60 --path godot res://tests/idle_test.tscn -- whirly drums` | The player puts the phone down: every round must end by itself, and the game must not hold on to more and more memory. |
| `godot --headless --fixed-fps 60 --path godot res://tests/saves_test.tscn` | Starts the real game with damaged save files: empty, cut off, wrong kinds, things that do not exist, enormous. |
| `godot --headless --fixed-fps 60 --path godot res://tests/seen_test.tscn -- 40 hothead:0` | Reports whenever the camera loses the racer or comes too close. |
| `xvfb-run -a godot --fixed-fps 15 --path godot --rendering-method gl_compatibility --resolution 1200x540 res://tests/shape_shot.tscn -- <folder> 84 0 44 20 1` | Pictures of every screen in any shape of glass, with a camera hole (left, top, right, bottom) and large text. |
| `godot --headless --fixed-fps 60 --path godot res://tests/text_test.tscn` | Opens every screen with the longest contents it can get, in the usual size and with large text, and looks for texts that are cut off, broken inside a word, out of the picture or on top of each other. `-- menus,league,after,crews,cards` picks parts, `-- menus <folder> large` saves pictures too (needs a renderer). |
| `python3 godot/tools/make_audio.py` | Regenerates every music track and sound effect into `assets/audio/`. Needs numpy, scipy and ffmpeg. Pass names (`menu sfx`) for only some of them. |

Set `WOB_DEBUG=1` to print every hazard hit and fall.

## Surfaces and solid shapes

`tools/make_textures.py` bakes the surfaces of the arena (deck, hexagon deck, ramp, panels, frost) in `assets/textures/` (a grey picture that the game tints, and a relief). Run
`godot --headless --path godot --import` afterwards. `Mats.relief("grip", colour)` puts one on an object.

Everything a racer can touch must be as solid as it looks. In a course, build the visible parts as a list and use the same list for the
solid shape: `kit.solid(parts)` for things that stand still, `kit.fit(parts)` for the shapes of a `kit.mover`. Mark decoration that is
meant to be walked through with `kit.soft(node)`, and barriers nobody sees with `kit.fence`. `solid_test` finds what was forgotten.

## Worlds

Scenery is modelled by scripts: `blender -b -P godot/tools/blender/world_fair.py -- godot/assets/worlds/fair.glb`. Each model is one mesh with
painted vertex colours; lamps are a second surface that glows. `lagoon.gd`, `fair.gd` and `alps.gd` in `scripts/worlds/` place and move them.
`world_common.py` holds what every world shares (clouds, spectators, grandstand) and props of the courses, `world_show.py` the stage of the scenes (lift, trophy, drone, parachute). Names after the output file
build only those models, to try something out.

- `tools/blender/sculpt.py` makes round shapes that melt into each other: describe a shape as a distance, `clay()` turns it into a mesh,
  `thin()` cuts it down to a number of triangles, `tint()` paints it. `land()` builds an island with cliffs, lawn and beach.
- The material name chooses the shader in `scripts/worlds/world.gd`: `paint`, `glow`, `land` and `frost` (rock layers and grass or
  snow drawn per pixel), `peak`, `cloud`.
- After moving an island of the lagoon, run `godot --headless --path godot res://tools/coast.tscn` and import again: it draws the
  map of the beaches that the sea needs for shallows and foam.
- `res://tests/toys_view.tscn -- out.png lagoon day` takes a picture of every model of a world,
  `res://tests/env_shot.tscn -- <folder> whirly tide` clean pictures of rounds without buttons,
  `res://tests/over_shot.tscn -- <folder> whirly:1` a race layout from above, stretch by stretch, and
  `res://tests/back_shot.tscn -- <folder> bare whirly` the scenery from cameras that never move, to compare two versions.
- Far scenery fades into the colour of the air (`veil` close by, `calm` from 75 m on, both per mood in `scripts/stage.gd`), so that the
  course and the racers stand out. Every grandstand cheers in one colour for the same reason.

The obstacles come from the same workshop: `tools/blender/world_props.py` builds `assets/worlds/props.glb`
(`blender -b --factory-startup --python tools/blender/world_props.py -- assets/worlds/props.glb`), and `kit.toy("cannon", place, tint)`
puts one of them into a round. The biggest ones, the whale, the parcel houses, the ice posts, the wheels and the tilting decks, are in
`world_giants.py` and `giants.glb` (`World.prop("giants", "whale")`).
What only the finals need (snowball, calf, barnacle rocks, pendulum, tower, turning floors) is in `world_finals.py` and `finals.glb`; what the layouts of the team, points and chase rounds need (ferry, crane, containers, paint rollers, rail, comets, planet, trampolines, token machine, guard, bench, sledge, tunnels) is in `world_games.py` and `games.glb`; what the other layouts need (fireflies, pearl thief, little crabs, small drum, shield machine, wagon, dry blocks, water tower, sky towers) is in `world_tricks.py` and `tricks.glb`. A model with `dye=1.0` takes the tint. `World.pulled()` gives a model another length and `World.widened()`
another radius without squashing its ends. What you see and what stops a racer are two things: run `solid_test` after every change to
a model. To look at the obstacles of a round from close by:
`godot --path godot --fixed-fps 15 --rendering-method gl_compatibility res://tests/close_shot.tscn -- <folder> cannons drums`,
or from places of your own, eye and aim: `whale@20,8,10@0,0,-5`.
Something that knocks racers over is ignored by the camera, because it is gone in a moment; give it the mark
`body.set_meta("stays", true)` if it can roll along with a racer.

`Mats.world` decides which patterns floors and walls get, and `Trim.dress` adds light strips or snow to the edges of every platform.

## Texts on the screen

Give every text its size with `UIKit.label`, `UIKit.button` or `UIKit.write`, never with a theme override: they remember it, so that
**Large text** (Settings) can change it at once. Small texts grow the most (16 becomes 23, 22 becomes 28), headlines from 60 on stay.
Where a screen needs more room for it, use `_fit()` with `UIKit.pick(usual, roomy)`. Then run `text_test`.

## New layouts

`Track` (`scripts/courses/track.gd`) lays a race from the start towards the finish: `plate`, `slope`, `gap`, `pads`, `table`, `timber`; `Stretch` has whole sections (`Stretch.lifts(track, "pink")`).
Each piece writes down where computer players run and jump, and `save` puts a checkpoint in front of the next piece. A course asks
`layout` in `arrange()`, which runs before anything is built; add the new name to `Courses.LAYOUTS`. Every round id can carry a
layout: `whirly:2`. Then run `layouts_test`, `solid_test`, `monkey_test` and `camera_test` on it, and `text_test`, because its card must fit in both text sizes.

## Costumes, hats and extras

`tools/blender/costume_kit.py` is the workshop, `sports.py` holds the sports line and `costumes.py` the other ones:
`blender -b --factory-startup --python tools/blender/sports.py -- assets/characters/mascot/skins racer` builds one costume in both versions
(`BAKE=4` in front of it for a quick look). For a new one, add its colour to `MascotModel.COSTUMES`, an entry to `G.SKINS`, and its name to
`G.SPORTS` or `G.FANCY`, so that computer players wear it; about four out of five of them turn up in sports gear (`G.random_look`). In the import
settings of its two pictures, *Fix Alpha Border* must be off and *Mipmaps* on. Then run `portraits.tscn` and `skins_test`.

`blender -b -P godot/tools/blender/wear.py -- godot/assets/wear/wear.glb` models all of them. `scripts/wear.gd` puts them on the character and
hands the loose parts (propeller, wings, balloon, flame) to `mascot_model.gd`, which moves them.

## Cups and badges

`blender -b -P godot/tools/blender/league.py -- godot/assets/league/league.glb` models the six cups, the badges and the podium. `scripts/prizes.gd` paints a cup in gold, silver or bronze. Their pictures come from `tools/portraits.tscn` (`-- cup badge rival`).

## Layout

```
scripts/
  main.gd          game flow: menu, show, rounds, spectating, rewards, settings
  round.gd         one round: spawning, rules, knockbacks, qualifying and eliminating
  contestant.gd    one racer: movement state machine, grabs, tumbling
  bot_brain.gd     AI: path following, hazard timing, personalities
  mascot_model.gd  the visible character: skins, colours, patterns, hats, animation
  wear.gd          hats and extras
  crew.gd          crews of two or four: names, colours, points, ranking
  league.gd        the league, the rivals and the weekly cup
  prizes.gd        cups, badges and the podium
  goals.gd         goals of the day and the week
  kit.gd, mover.gd obstacle building blocks (platforms, sweepers, hammers, bouncers...)
  courses/         one script per course, plus a shared hex-floor arena; track.gd lays a race piece by piece
  stage.gd         sky, sun, water, the mood of each round
  worlds/          the bay, the skyline and the mountains (files `lagoon`, `fair`, `alps`)
  trim.gd          light strips, snow and icicles on the edges of platforms
  mats.gd          colours, surfaces per world, rounded shapes
  interlude.gd     the scenes between rounds, for the winner and on the podium
  follow_cam.gd    follow, flyover and orbit camera; rises over whatever hides the racer
  fx.gd, audio.gd  particles, music and sound
  g.gd             save data, cosmetics catalogue, progression, show director
  ui/              theme kit, touch controls, every screen and the HUD, names over partners, crew panel, league screens
```
