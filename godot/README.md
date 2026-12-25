# Wobble Rush

An offline, single-player party knockout game for Android, built with **Godot 4.7** (GDScript, Jolt physics, Mobile renderer).
You and 31 computer players go through obstacle rounds until one winner is left. There is no online play and no account.

This is an original game with its own name, characters, courses, look and sound. The orange character and its
costumes are modelled in Blender (see `assets/characters/mascot/`), and so is the scenery of the three worlds
(`tools/blender/world_*.py`). Courses, materials and UI are built in code, and the music and sound effects are synthesized by `tools/make_audio.py`. The only third-party asset is the
font Fredoka, under the SIL Open Font License (see `assets/fonts/OFL.txt`).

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
- **Races**, each in three layouts (`Courses.LAYOUTS`). A new player gets the first one, listed here; then all three come in turn, in an order nobody knows, and never the same one twice running. The card before the round names the layout.
  - *Whirly Way* (Boardwalk, Mill Yard, Wrecking Row): sweepers, conveyor and stepping stones.
  - *Teeter Trouble* (Seesaw Street, Crumble Corner, Tilt Town): seesaws, sliding walls and crumbling tiles with an island to rest on.
  - *Hammer Heights* (Three Bridges, Punch Alley, Timber Yard): hammer bridges, rolling logs, a piston corridor and bounce pads.
  - *Rattle Doors* (Door Street, Crosswinds, Ball Alley): five walls of doors (the real ones rattle now and then), a bridge with side winds and a climb against rolling balls.
  - *Lighthouse Dash* (Harbour Mile, Narrow Quays, Shell Drift): walls of light roll towards you; run from shell to shell and hide behind them.
  - *Puffer Hop* (Three Shoals, Stair School, Two Channels): hop across puffer fish that go flat and dive under the weight.
  - *Cannon Cove* (Island Hop, Ferry Fire, Chain Shot): climb into a swinging cannon and fire yourself from island to island. A dotted line shows the flight and turns green when it ends on solid ground. The last one is a giant cannon aimed at a bullseye in front of the finish.
  - *Flume Frenzy* (River Run, Hairpins, Big Air): a 640 m water slide with bends, boost arrows, buoys and two gaps to fly over.
  - *Tide Rush* (Rock Steps, Coral Maze, Long Haul): run across the sea floor while the water is out, and climb a rock before it comes back.
- **Survival**, each in three layouts too. Where a layout plays differently, its card explains it (`Courses.TWISTS`).
  - *Honeycomb Havoc* (Four Floors, Seven Blossoms, Honey Hill): four floors of crumbling cells. On Seven Blossoms, islands hang together by single cells; on Honey Hill, a hill in terraces, golden cells hold three times as long.
  - *Spin Zone* (Two Bars, Four Tops, Turntable): a low bar to jump and a high bar to stay under, both speeding up. Four Tops: four spinning tops, each with its own bar, go under one after the other. Turntable: a turning stage with four arms, and an outer ring that falls away.
  - *Tippy Raft* (Round Raft, Twin Rafts, Barrel Boat): a round raft that tips towards the crowd, in growing waves, with beach balls rolling about. Twin Rafts: the fuller one sinks deeper and tips further, so it pays to hop across. Barrel Boat: a long boat with barrels rolling from end to end.
  - *Sunbeam Squeeze* (Frozen Pond, Ice Islands, Chase the Light): keep warm in sunbeams that wander over the ice. A crowded beam warms nobody; without warmth you freeze. Ice Islands: the beams wander from island to island, a jump apart. Chase the Light: they run round a lantern tower and turn back when the bell rings.
- **Logic**, each in three layouts too:
  - *Picture Panic* (Picture Floor, Picture Wheel, Lamplight): remember the pictures on the tiles, then stand on the one that is called, or keep off it when the red bar shows. Picture Wheel: the tiles lie in two rings that turn against each other once the pictures are gone. Lamplight: three fireflies carry lamps over the dark floor, and a picture only shows while the light is on it.
  - *Shell Shuffle* (Five in a Row, Pearl Circle, Pearl Thief): pearls hide under shells that change places; stand on one with a pearl before the rest drops. Pearl Circle: seven shells round a round deck, and at times the whole circle moves on. Pearl Thief: a thief leaps from shell to shell and puts a pearl somewhere else, or only pretends to.
- **Points**, each in three layouts too:
  - *Starfall Garden* (Three Decks, Comet Chase, Trampoline Sky): catch falling stars. The first players to reach 12 qualify, gold stars count three times. Comet Chase: two comets race round a planet and lose stars on their way, first to 18. Trampoline Sky: the stars hang in the air over thirteen trampolines.
  - *Piñata Plaza* (Market Square, On Parade, Sweet Factory): run, jump or dive into paper piñatas until they burst, and collect the sweets. The big golden one over the stage holds the most. On Parade: they ride round on a rail and turn back when it whistles. Sweet Factory: a machine spits sweets onto four belts that carry them over the edge.
- **Chase**, each in three layouts too:
  - *Runaway Ducks* (Flower Beds, Cross Goose, Duck Picnic): wind-up ducks run from everybody. The first players to catch 7 qualify, gold ducks count three times. Cross Goose: take a duckling near its mother and she runs after you until her spring has run down. Duck Picnic: they hide under tables until somebody jumps on top, first to 8.
  - *Marmot Meadow* (Snowy Meadow, Sledging Day, Snow Doubles): marmots dash from burrow to burrow as bumps under the snow. Catch them when they peek out, or jump on the bump to make one dizzy. Sledging Day: they come down a hill on sledges, with giant snowballs between them. Snow Doubles: a third of them are only made of snow and throw over whoever grabs them.
- **Team**, each in three layouts too:
  - *Tile Tussle* (One Big Floor, Paint Rollers, Golden Isles): every tile you step on takes your team's sign, and bells flip a whole patch. Paint Rollers: two giant rollers paint for whoever touched them last. Golden Isles: islands, with golden tiles in the middle that count three times.
  - *Harbour Hold* (Three Berths, The Ferry, Container Yard): three flags; the side with more racers in a ring raises its flag and earns points. The middle counts double. The Ferry: the double flag sails to and fro. Container Yard: the flags stand on stacked containers, and a crane swings its load over the middle.
  - *Pump Party* (Two Halves, Pump Carousel, Big Bellows): jump on pumps to blow up your balloon fish. Standing on the other side's valve lets their air out. Pump Carousel: the pumps turn round and work for the side they are on. Big Bellows: two bellows for each side that do far more when friends land on them together.
  - The whole winning team qualifies.
- **Glide:** *Brolly Drop* (Windmill Way, Up and Away, Crosswind): jump off and float down under an umbrella. Rising air lifts you, hoops give speed, and rain clouds shut the umbrella for a moment. Up and Away: from tower to tower, up to 40 m high, and one long flight down to the finish. Crosswind: giant fans blow across the way, from the left and then from the right; ribbons show where.
- **Boss**, each in three layouts too:
  - *King Crab* (Royal Beach, Round the Beach, Little Crabs): everybody against the King. Bop a claw while it is stuck in the sand; when he is dizzy, his face counts double. He gets angrier every time. First to 20 bops. Round the Beach: he walks round the edge and strikes from somewhere else. Little Crabs: seven small ones run about and pinch, until a claw thumps the sand and throws them on their backs; then each is worth two.
  - *Hothead* (Kettle Corner, Hot Plates, Cocoa Flood): a giant kettle in a rage. Fetch ice and bring it to him, keep out of the cocoa and the marshmallows, jump when he boils over. Cooled right down he freezes solid and can be bopped for double points. Hot Plates: the floor is two rings that turn against each other, and change direction every time he thaws. Cocoa Flood: when he boils over, cocoa covers the floor; only six sugar cubes stay dry, and they melt a little every time.
- **Rhythm**, each in three layouts too:
  - *Octo Beat* (The Big Drum, Left and Right, Seven Drums): the octopus plays eight beats and you play them back by jumping or staying down. Three hearts. Left and Right: the drum has a blue and an orange half, and some beats hit only one of them. Seven Drums: seven small drums light up in turn, and the same ones kick when it is your turn.
  - *Merry-Go-Stop* (Old Carousel, Two Rings, Runaway Herd): a carousel with music. When it stops, seahorses pop up, but fewer than there are racers. Whoever finds no seat is thrown off. Two Rings: an inner and an outer floor turn against each other. Runaway Herd: the seahorses gallop round in lanes and have to be caught.
- **Bumper:** *Pinball Plaza* (Long Table, Whirlpool, Top Table): everybody wears a rubber ring on a giant pinball table. Bumpers give points, and knocking somebody off gives five. First to 50. Whirlpool: a round table with a hole in the middle that pulls everybody in, and bumpers that circle round it. Top Table: a smaller table stands on the big one, with four ramps up to bumpers that count double.
- **Tag:** *Clam Jam* (Sand Castles, Shallow Lagoon, Bubble Shelter): pass on the ticking clam by touching somebody before it snaps shut. Shallow Lagoon: five islands with bridges; the water between them makes everybody slow. Bubble Shelter: whoever pops into a soap bubble cannot be given a clam for three seconds.
- **Splash:** *Balloon Bash* (Sand Walls, Water Castle, Moving Walls): a water balloon fight. The GRAB button becomes THROW, tubs hand out balloons, sand walls give cover. First to soak 14. Water Castle: a fort in the middle with the fastest tub on its roof, up two ramps or two trampolines. Moving Walls: the walls turn round the middle, and the tubs drive round the edge on wagons.
- **Delivery:** *Parcel Post* (Village Green, Belt Street, House Parade): carry parcels to the house with the same colour and shape. A hit makes you drop yours, and the houses change places. First to 4. Belt Street: parcels ride in on two belts and out again at the other end. House Parade: the houses roll round the green on wagons and turn back when it whistles.
- **Finals**, each in three layouts too. A final that is played for practice has 8 racers, as many as get there in a show.
  - *Summit Scramble* (Hammer Pass, Snowball Run, Sky Ladder): first to the golden pad wins. Snowball Run: slopes with giant snowballs rolling down them. Sky Ladder: four floors in the sky, and only bounce pads lead from one to the next.
  - *Moon Wheels* (Moon Ride, Swing Time, Teacup Mile): a race over a night funfair, on giant wheels, spinning teacups and past swing boats up to the moon. Swing Time: the giant wheel first, a small one that turns against you, and a swing boat across every deck. Teacup Mile: two long rows of teacups and two wheels.
  - *Final Fall* (Three Floors, Corkscrew, Closing In): last one standing on collapsing floors. Corkscrew: one long ramp of crumbling cells, three times round a tower. Closing In: ring after ring falls, upstairs from the outside in and downstairs from the inside out.
  - *Clock Out* (Twelve Hours, The Pendulum, Turning Rings): last one standing on a giant clock face whose hours drop out. The Pendulum: a heavy weight swings across the face, a little further round each time. Turning Rings: the two rings of hours turn against each other, holes and all.
  - *Whale Rodeo* (Old Grump, Mother and Calf, Barnacle Back): last one on the back of a whale that rolls, spouts, slaps its tail and gets the hiccups. Mother and Calf: her calf leaps across her back and lands on the pink spot. Barnacle Back: this whale dives, and only the rocks on its back stay above the sea, fewer every time and in the end none.
  - *Golden Conch* (Three Steps, Whirl Hill, Two Hills): hold the conch to earn points, double on the hilltop, first to 15. It slips away after 6 seconds, and a dive steals it. Whirl Hill: the two lower floors turn against each other. Two Hills: only the hill that shines counts double, and the light changes hills every 12 seconds.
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
- **Three worlds:** each round belongs to one of them, and a show travels between them.
  - *Sunny Lagoon* (12 rounds): islands with cliffs, beaches and palms, a rock arch and a lighthouse in a sea with shallows and foam, swim rings, boats, big pinwheels, hot-air balloons and the orange hero on a beach.
  - *Moonlight Funfair* (14 rounds): a turning Ferris wheel, carousel, swings and roller coaster over dark water, giant sweets, cakes with icing, gumdrop hills on the shore, strings of lights, sky lanterns and fireworks. Courses are boardwalks with awnings and running bulbs.
  - *Frosty Peaks* (11 rounds): a snowy valley with frozen lakes and woods between rocky mountains, log cabins with smoking chimneys, a cable car, falling snow and northern lights. Courses have snow lips, icicles and knitted arches.
  - The mood of a round (`MOODS` in `scripts/stage.gd`) decides its world, light and weather. The spectators do the wave everywhere.
- **Colour language:** hot colours with white stripes knock you over, mint pads with a ring throw you up, blue arrows carry you, soft pinks and creams are safe floor.
- **Sound:** ten music loops with key changes (the funfair and the mountains have their own), footsteps on wood and in snow, a winner's fanfare, several takes of every common effect, a voice pitch for every character, and a crowd that cheers and sighs. The music speeds up in the last 20 seconds and is muffled while paused.
- **Bots:** five personalities: speedy, steady, bully, chaotic and clumsy. They have skill, caution and mistakes, plan routes, time hazards, grab rivals and pick lanes.
- **Scenes** (`scripts/interlude.gd`): between rounds everybody waits on a floating grandstand, and whoever is out drifts home in a soap bubble. The winner rides up on a whale's water spout and catches the golden starfish, which also stands beside the rewards. The button to go on is there after a second.
- **Spectating:** after you qualify or are eliminated you can watch the others, cycle between them or fast-forward.
- **Customization:** the original character or one of twelve costumes (dinosaur, shark, octopus, axolotl, bumblebee, toadstool, toucan, deep-sea diver, potted cactus, popcorn box, yeti, peacock). Every costume can be recoloured, and tails, fins, tentacles and wings swing along. Also colours, 17 patterns, 26 hats and 18 extras, each with its own picture in the wardrobe; new things carry a NEW tag. Progress is saved locally in `user://save.json`, and the save before it is kept in case the app is closed in the middle of saving.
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
| `godot --headless --fixed-fps 60 --path godot res://tests/layouts_test.tscn -- teeter:1 v` | 32 bots try a layout. Races: 20 must be home within 80 s with no more than 4 falls each on average. Survival: played with 32, 20 and 12 racers, it must end at least 5 s before the clock, not before 14 s, and nobody may be out in the first 2 s. Finals: played with 10 and 6 racers, they must end between 16 and 110 s and at least 5 s before the clock; only in Golden Conch may the clock decide. Points and chase rounds: at least 60 % of the places must be won by reaching the goal, nobody within the first 9 s. The rounds with bosses, bumpers, balloons and parcels count as points rounds, memory, rhythm and tag rounds as survival, Brolly Drop as a race. Team rounds: never level, and the smaller side needs at least 35 % of the points of the bigger one. `v` prints where they fall, `SEED=21` in front gives another run, `pick` checks only how layouts are chosen. Without a name: everything. |
| `godot --headless --fixed-fps 60 --path godot res://tests/launch_test.tscn -- hammer 28 3` | Forces a hit-pause every second and reports racers thrown at impossible speeds. |
| `godot --path godot --rendering-method mobile res://tests/light_test.tscn` | Checks that every shared material keeps its sunlight when shadows are on. New materials should start from `Mats.toy()`; toys made of many parts should use `Mats.toy_mesh()`, which costs one draw call. |
| `godot --path godot --rendering-method mobile res://tests/draw_test.tscn -- whirly` | Counts draw calls with and without the scenery, always without the racers, whose costumes are drawn by lot. |
| `xvfb-run -a godot --fixed-fps 60 --path godot --rendering-method gl_compatibility res://tests/solid_test.tscn -- hammer` | Compares what you see with what is solid: things you can walk through, unseen walls, floors at the wrong height, cracks. All rounds without a name. Needs a renderer. |
| `godot --headless --fixed-fps 60 --path godot res://tests/monkey_test.tscn -- 25 hammer` | Twelve racers move at random among the bots; reports anybody stuck, squeezed into something, pushed through a wall, thrown too fast or knocked over by nothing. |
| `godot --headless --fixed-fps 60 --path godot res://tests/camera_test.tscn -- 18 tide` | Follows a racer with the game camera and measures how long something hides them, and whether the camera ends up inside a wall. Chance plays a part: `SEED=8` in front gives another run. |
| `godot --headless --fixed-fps 60 --path godot res://tests/rafts_test.tscn` | Drops 1,920 racers around the rafts of Tide Rush while the water moves: nobody may stay inside one. |
| `godot --headless --fixed-fps 60 --path godot res://tests/scenes_test.tscn` | Plays the scenes between rounds and for the winner with 2 to 32 racers: who floats away, what the camera sees, skipping, leaving. `-- out.png crown 1,3,5 6` takes pictures (needs a renderer). |
| `godot --headless --fixed-fps 60 --path godot res://tests/school_test.tscn` | Plays the introduction with the stick and the buttons like a new player, falls on purpose, and checks the coach, the card and what is offered before and after. `-- out.png` takes pictures (needs a renderer). |
| `godot --headless --fixed-fps 60 --path godot res://tests/moves_test.tscn -- moves.csv` | Plays every move once through the game camera and writes down pose, size and place on the screen (`-- x.csv flights` checks the flights at the start instead). Results: `docs/MOVES.md`. |
| `godot --headless --fixed-fps 60 --path godot res://tests/skins_test.tscn` | Checks every costume (files, triangles, recolouring, swinging parts), every emote and every wardrobe picture. |
| `godot --headless --fixed-fps 60 --path godot res://tests/goals_test.tscn` | Checks the goals (new day, new week, counting, never paid twice), damaged save files and the rewards of every level. |
| `godot --headless --fixed-fps 60 --path godot res://tests/league_test.tscn` | Checks the ladder, the plans of 60 weekly cups, damaged saves, cups that were left behind, and plays a cup up to the podium. `-- podium out.png 1 3,6,8` takes pictures (needs a renderer). |
| `godot --path godot --rendering-driver opengl3 res://tools/portraits.tscn` | Takes the wardrobe pictures in `assets/ui/portraits/` again. Run it after changing a costume, hat, extra, pattern or emote; add names (`-- hat_cone extra`) for only some. |
| `godot --headless --path godot res://tests/worlds_test.tscn -- 5` | Builds every round in its world and checks that no scenery stands in a course, that only one world is shown, and that shows travel. The number is the seed of the scenery: try a few. |
| `godot --headless --path godot res://tests/settings_test.tscn` | Checks keys, reduced motion and the show planner. |
| `godot --headless --fixed-fps 60 --path godot res://tests/text_test.tscn` | Opens every screen with the longest contents it can get, in the usual size and with large text, and looks for texts that are cut off, broken inside a word, out of the picture or on top of each other. `-- menus,league,after,crews,cards` picks parts, `-- menus <folder> large` saves pictures too (needs a renderer). |
| `python3 godot/tools/make_audio.py` | Regenerates every music track and sound effect into `assets/audio/`. Needs numpy, scipy and ffmpeg. Pass names (`menu sfx`) for only some of them. |

Set `WOB_DEBUG=1` to print every hazard hit and fall.

## Surfaces and solid shapes

`tools/make_textures.py` bakes the vinyl patterns in `assets/textures/` (a grey picture that the game tints, and a relief). Run
`godot --headless --path godot --import` afterwards. `Mats.relief("grip", colour)` puts one on an object.

Everything a racer can touch must be as solid as it looks. In a course, build the visible parts as a list and use the same list for the
solid shape: `kit.solid(parts)` for things that stand still, `kit.fit(parts)` for the shapes of a `kit.mover`. Mark decoration that is
meant to be walked through with `kit.soft(node)`, and barriers nobody sees with `kit.fence`. `solid_test` finds what was forgotten.

## Worlds

Scenery is modelled by scripts: `blender -b -P godot/tools/blender/world_fair.py -- godot/assets/worlds/fair.glb`. Each model is one mesh with
painted vertex colours; lamps are a second surface that glows. `lagoon.gd`, `fair.gd` and `alps.gd` in `scripts/worlds/` place and move them.
`world_common.py` holds what every world shares (clouds, spectators, grandstand) and props of the courses. Names after the output file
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
puts one of them into a round. The biggest ones, the whale, the parcel houses, the snowmen, the wheels and the seesaws, are in
`world_giants.py` and `giants.glb` (`World.prop("giants", "whale")`).
What only the finals need (snowball, calf, barnacle rocks, pendulum, tower, turning floors) is in `world_finals.py` and `finals.glb`; what the layouts of the team, points and chase rounds need (ferry, crane, containers, paint rollers, carousel, comets, planet, trampolines, sweet machine, mother goose, picnic table, sledge, tunnels) is in `world_games.py` and `games.glb`; what the other layouts need (fireflies, pearl thief, little crabs, small drum, soap machine, wagon, sugar cube, sand fort, sky towers) is in `world_tricks.py` and `tricks.glb`. A model with `dye=1.0` takes the tint. `World.pulled()` gives a model another length and `World.widened()`
another radius without squashing its ends. What you see and what stops a racer are two things: run `solid_test` after every change to
a model. To look at the obstacles of a round from close by:
`godot --path godot --fixed-fps 15 --rendering-method gl_compatibility res://tests/close_shot.tscn -- <folder> cannons drums`,
or from places of your own, eye and aim: `whale@20,8,10@0,0,-5`.
Something that knocks racers over is ignored by the camera, because it is gone in a moment; give it the mark
`body.set_meta("stays", true)` if it can roll along with a racer.

`Mats.world` decides which patterns floors and walls get, and `Trim.dress` adds awnings or snow to the edges of every platform.

## Texts on the screen

Give every text its size with `UIKit.label`, `UIKit.button` or `UIKit.write`, never with a theme override: they remember it, so that
**Large text** (Settings) can change it at once. Small texts grow the most (16 becomes 23, 22 becomes 28), headlines from 60 on stay.
Where a screen needs more room for it, use `_fit()` with `UIKit.pick(usual, roomy)`. Then run `text_test`.

## New layouts

`Track` (`scripts/courses/track.gd`) lays a race from the start towards the finish: `plate`, `slope`, `gap`, `pads`, `table`, `timber`.
Each piece writes down where computer players run and jump, and `save` puts a checkpoint in front of the next piece. A course asks
`layout` in `arrange()`, which runs before anything is built; add the new name to `Courses.LAYOUTS`. Every round id can carry a
layout: `whirly:2`. Then run `layouts_test`, `solid_test`, `monkey_test` and `camera_test` on it, and `text_test`, because its card must fit in both text sizes.

## Hats and extras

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
  stage.gd         sky, sun, water, the lagoon, the mood of each round
  worlds/          the lagoon, the funfair and the mountains
  trim.gd          awnings and light bulbs, snow and icicles on the edges of platforms
  mats.gd          colours, surfaces per world, rounded shapes
  interlude.gd     the scenes between rounds, for the winner and on the podium
  follow_cam.gd    follow, flyover and orbit camera; rises over whatever hides the racer
  fx.gd, audio.gd  particles, music and sound
  g.gd             save data, cosmetics catalogue, progression, show director
  ui/              theme kit, touch controls, every screen and the HUD, names over partners, crew panel, league screens
```
