class_name Courses
## Registry of every round.

const RACES := ["whirly", "teeter", "hammer", "gates", "lighthouse", "puffer", "cannons", "flume", "tide"]
const SURVIVALS := ["honeycomb", "spinzone", "raft", "sunbeam"]
const LOGIC := ["memory", "shells"]
const POINTS := ["starfall", "pinata"]
const CHASES := ["ducks", "marmots"]
const TEAMS := ["tussle", "harbour", "pumps"]
const GLIDES := ["glide"]
const BOSSES := ["crab", "hothead"]
const RHYTHMS := ["drums", "merry"]
const BUMPERS := ["bumper"]
const TAGS := ["clam"]
const SPLASHES := ["splash"]
const DELIVERIES := ["parcels"]
const FINALS := ["summit", "wheels", "finalfall", "clockout", "whale", "conch"]

const INFO := {
	# the introduction: not in any list, so it never comes up in a show
	"warmup": {"mood": "day", "name": "First Steps", "type": "race", "desc": "Learn to run, jump, dive and climb. The coach shows you how.", "tip": "Nothing can go wrong here: take your time."},
	"whirly": {"mood": "dusk", "name": "Whirly Way", "type": "race", "desc": "Hop the spinning bars, ride the bouncers and dodge the swinging wrecking balls.", "tip": "Jump just before a bar reaches you."},
	"teeter": {"mood": "crisp", "name": "Teeter Trouble", "type": "race", "desc": "Balance on the seesaws, time your hops and squeeze through the sliding walls.", "tip": "Wait for a platform to line up before you jump."},
	"hammer": {"mood": "glow", "name": "Hammer Heights", "type": "race", "desc": "Slip past the swinging hammers, keep your footing on the rolling logs and dodge the punchers.", "tip": "Run against the spin when you are on a log."},
	"honeycomb": {"mood": "dusk", "name": "Honeycomb Havoc", "type": "survival", "desc": "Every tile you touch crumbles. Keep moving and do not fall into the lake.", "tip": "Walk, do not run: slow feet save tiles."},
	"spinzone": {"mood": "neon", "name": "Spin Zone", "type": "survival", "desc": "Jump the low bar, stay grounded under the high bar. They keep speeding up!", "tip": "Never jump when the high bar is coming."},
	"gates": {"mood": "floss", "name": "Rattle Doors", "type": "race", "desc": "Walls of doors, but only some of them open. In between the wind blows you about and big balls come rolling.", "tip": "Real doors rattle for a moment. Watch them before you run."},
	"memory": {"mood": "floss", "name": "Picture Panic", "type": "logic", "desc": "Remember which tile shows which picture. When one is called, find it before the other floors drop.", "tip": "Look out for the red bar: it means keep OFF that picture."},
	"starfall": {"mood": "neon", "name": "Starfall Garden", "type": "points", "desc": "Catch falling stars. Rings show where they land. Gold stars on the high decks count three times.", "tip": "The yellow bounce pads throw you up to the top deck."},
	"tussle": {"mood": "crisp", "name": "Tile Tussle", "type": "team", "min_players": 8, "desc": "Two teams. Every tile you step on takes your team's sign. The team with more tiles qualifies.", "tip": "Ring a bell to flip the whole patch around it."},
	"lighthouse": {"mood": "night", "name": "Lighthouse Dash", "type": "race", "desc": "Walls of light roll down from the lighthouse and blow you back. Run from shell to shell and hide while they pass.", "tip": "The dark patch behind a shell is safe. Everywhere else is not."},
	"puffer": {"mood": "day", "name": "Puffer Hop", "type": "race", "desc": "Cross the lagoon on the backs of puffer fish. They go flat under your feet and dive.", "tip": "Pick a round, full fish. The more racers on it, the faster it sinks."},
	"raft": {"mood": "sunset", "name": "Tippy Raft", "type": "survival", "desc": "The raft tips towards the crowd and the waves keep growing. Stay on board and watch out for the beach balls.", "tip": "Run uphill early. Do not follow the crowd."},
	"shells": {"mood": "candy", "name": "Shell Shuffle", "type": "logic", "desc": "Pearls hide under the shells, then the shells change places. Stand on one with a pearl before everything else drops.", "tip": "Follow one pearl only. Trying to watch two loses both."},
	"ducks": {"mood": "dusk", "name": "Runaway Ducks", "type": "chase", "desc": "Catch the wind-up ducks! They run when you come close. Gold ducks are quicker and count three times.", "tip": "Their spring runs down, so keep after the same duck. A dive reaches further."},
	"harbour": {"mood": "sunset", "name": "Harbour Hold", "type": "team", "min_players": 8, "desc": "Two teams, three flags. Have more friends inside a ring than the others to raise your flag and earn points.", "tip": "The flag in the middle counts double."},
	"glide": {"mood": "crisp", "name": "Brolly Drop", "type": "glide", "desc": "Jump off, hold JUMP and float down under your umbrella. Ride the rising air and fly through the hoops for a burst of speed.", "tip": "Let go of JUMP to drop, hold it to float. Rain clouds shut your umbrella."},
	"crab": {"mood": "sunset", "name": "King Crab", "type": "boss", "desc": "Everybody against the King! Stay out of the red circles. When a claw gets stuck in the sand, bop it for points.", "tip": "A dive scores double. When the King is dizzy, go for his face!"},
	"drums": {"mood": "neon", "name": "Octo Beat", "type": "rhythm", "desc": "The octopus plays a beat, then you jump it back. Be in the air on every yellow beat and keep your feet down on every pink one.", "tip": "Listen first. You have three hearts, and a short tap makes a short hop."},
	"hothead": {"mood": "glow", "name": "Hothead", "type": "boss", "desc": "The giant kettle is boiling with rage! Fetch ice from the edge and bring it to him. Keep out of the red, and jump when he boils over.", "tip": "Once he is frozen solid, bop him for double points. A dive counts even more."},
	"marmots": {"mood": "crisp", "name": "Marmot Meadow", "type": "chase", "desc": "Marmots dash from burrow to burrow under the snow. Catch them when they peek out! Marmots with a golden helmet count three times.", "tip": "Follow the running bump: it shows where the next one comes up. Or jump on it, and the marmot pops out dizzy."},
	"pinata": {"mood": "floss", "name": "Piñata Plaza", "type": "points", "desc": "Jump and dive into the piñatas until they burst, then grab the sweets that fly out. Golden sweets count three times.", "tip": "A dive hits twice as hard. The big golden piñata on the stage holds the most sweets."},
	"merry": {"mood": "dusk", "name": "Merry-Go-Stop", "type": "rhythm", "desc": "Stay on the turning carousel while the organ plays. When the music stops, seahorses pop up. There are never enough of them!", "tip": "Stay in the middle ring: it is never far to a seat from there. A dive gets you on faster."},
	"bumper": {"mood": "neon", "name": "Pinball Plaza", "type": "bumper", "desc": "Everyone wears a rubber ring! Bounce off the bumpers for points and knock the others off the table for a lot more.", "tip": "Dive to ram. A bumper that glows gives three points."},
	"clam": {"mood": "sunset", "name": "Clam Jam", "type": "tag", "desc": "A ticking clam is stuck on your head? Touch somebody to pass it on. When it snaps shut, whoever wears it is out.", "tip": "Clam wearers run faster. Without one, keep moving and use the walls."},
	"splash": {"mood": "floss", "name": "Balloon Bash", "type": "splash", "desc": "Water balloon fight! Pick up balloons from the tubs and press THROW. Every racer you soak is a point.", "tip": "Lead your target and hide behind the sand walls. A soaked racer cannot throw for a moment."},
	"cannons": {"mood": "sunset", "name": "Cannon Cove", "type": "race", "desc": "Climb into a cannon and fire yourself from island to island. It swings all by itself, so the moment is up to you.", "tip": "Press JUMP when the dotted line turns green."},
	"flume": {"mood": "flurry", "name": "Flume Frenzy", "type": "race", "desc": "One long, winding water slide. Steer through the bends, hit the arrows and fly over the gaps.", "tip": "Cut the bends, and jump at the end of a ramp if you are slow."},
	"tide": {"mood": "candy", "name": "Tide Rush", "type": "race", "desc": "Run across the sea floor while the water is out. When the bell rings, climb a rock before the tide washes you back.", "tip": "At high tide little rafts come up. The brave run on over them."},
	"sunbeam": {"mood": "aurora", "name": "Sunbeam Squeeze", "type": "survival", "desc": "It is freezing! Stay in the moving sunbeams to keep warm. Whoever runs out of warmth turns into an ice cube.", "tip": "A crowded beam warms nobody. Look for one with room."},
	"parcels": {"mood": "flurry", "name": "Parcel Post", "type": "delivery", "desc": "Grab a parcel and carry it to the house with the same colour and shape. The houses like to change places!", "tip": "Dive into somebody to make them drop their parcel."},
	"pumps": {"mood": "candy", "name": "Pump Party", "type": "team", "min_players": 8, "desc": "Two teams, two giant balloon fish. Jump on your pumps until your fish goes bang, before the others do it.", "tip": "Sneak over and stand on their valve to let the air out."},
	"whale": {"mood": "sunset", "name": "Whale Rodeo", "type": "final", "mode": "survival", "desc": "The final takes place on a whale who would rather be alone. It rolls, spouts, slaps its tail and gets the hiccups. Last one on board wins!", "tip": "Watch the words: they say what it does next."},
	"conch": {"mood": "night", "name": "Golden Conch", "type": "final", "mode": "points", "desc": "Hold the golden conch to earn a point every second, and two on top of the hill. It slips away after a while, and a dive takes it from you.", "tip": "The conch blows everybody back when you pick it up. Use that head start."},
	"clockout": {"mood": "dusk", "name": "Clock Out", "type": "final", "mode": "survival", "desc": "A giant clock face. The big hand points at the hour that drops next, and the last racer standing wins.", "tip": "Red floor is about to fall. Keep one jump away from the second hand."},
	"summit": {"mood": "glow", "name": "Summit Scramble", "type": "final", "mode": "race", "desc": "First racer to stand on the golden pad at the top wins the show!", "tip": "Only one can win. Grab rivals near the top!"},
	"wheels": {"mood": "neon", "name": "Moon Wheels", "type": "final", "mode": "race", "desc": "Climb the big wheels of the funfair, from gondola to gondola, all the way up to the moon. First on the golden pad wins the show!", "tip": "Do not just ride along: run over the top from one gondola to the next."},
	"finalfall": {"mood": "aurora", "name": "Final Fall", "type": "final", "mode": "survival", "desc": "Three floors, one winner. The floors start crumbling on their own.", "tip": "Drop down on purpose before your floor runs out."},
}

## Most rounds come in several layouts: the same kind of obstacles in another order, on other ways and at other heights, or the same game
## with another twist. "whirly:1" means the second layout of Whirly Way; without a number it is the first one.
const LAYOUTS := {
	"whirly": ["Boardwalk", "Mill Yard", "Wrecking Row"],
	"teeter": ["Seesaw Street", "Crumble Corner", "Tilt Town"],
	"hammer": ["Three Bridges", "Punch Alley", "Timber Yard"],
	"gates": ["Door Street", "Crosswinds", "Ball Alley"],
	"lighthouse": ["Harbour Mile", "Narrow Quays", "Shell Drift"],
	"puffer": ["Three Shoals", "Stair School", "Two Channels"],
	"cannons": ["Island Hop", "Ferry Fire", "Chain Shot"],
	"flume": ["River Run", "Hairpins", "Big Air"],
	"tide": ["Rock Steps", "Coral Maze", "Long Haul"],
	"honeycomb": ["Four Floors", "Seven Blossoms", "Honey Hill"],
	"spinzone": ["Two Bars", "Four Tops", "Turntable"],
	"raft": ["Round Raft", "Twin Rafts", "Barrel Boat"],
	"sunbeam": ["Frozen Pond", "Ice Islands", "Chase the Light"],
	"summit": ["Hammer Pass", "Snowball Run", "Sky Ladder"],
	"wheels": ["Moon Ride", "Swing Time", "Teacup Mile"],
	"finalfall": ["Three Floors", "Corkscrew", "Closing In"],
	"clockout": ["Twelve Hours", "The Pendulum", "Turning Rings"],
	"whale": ["Old Grump", "Mother and Calf", "Barnacle Back"],
	"conch": ["Three Steps", "Whirl Hill", "Two Hills"],
	"tussle": ["One Big Floor", "Paint Rollers", "Golden Isles"],
	"harbour": ["Three Berths", "The Ferry", "Container Yard"],
	"pumps": ["Two Halves", "Pump Carousel", "Big Bellows"],
	"starfall": ["Three Decks", "Comet Chase", "Trampoline Sky"],
	"pinata": ["Market Square", "On Parade", "Sweet Factory"],
	"ducks": ["Flower Beds", "Cross Goose", "Duck Picnic"],
	"marmots": ["Snowy Meadow", "Sledging Day", "Snow Doubles"],
	"memory": ["Picture Floor", "Picture Wheel", "Lamplight"],
	"shells": ["Five in a Row", "Pearl Circle", "Pearl Thief"],
	"glide": ["Windmill Way", "Up and Away", "Crosswind"],
	"crab": ["Royal Beach", "Round the Beach", "Little Crabs"],
	"hothead": ["Kettle Corner", "Hot Plates", "Cocoa Flood"],
	"drums": ["The Big Drum", "Left and Right", "Seven Drums"],
	"merry": ["Old Carousel", "Two Rings", "Runaway Herd"],
	"bumper": ["Long Table", "Whirlpool", "Top Table"],
	"clam": ["Sand Castles", "Shallow Lagoon", "Bubble Shelter"],
	"splash": ["Sand Walls", "Water Castle", "Moving Walls"],
	"parcels": ["Village Green", "Belt Street", "House Parade"],
}

## Where another layout plays differently, its card says so.
const TWISTS := {
	"honeycomb:1": {"desc": "Seven blossoms, joined by single cells. Every cell you touch crumbles, the bridges too!", "tip": "Leave a crowded blossom early. When its stem is gone, you have to jump."},
	"honeycomb:2": {"desc": "A hill of crumbling cells. The golden ones are full of honey and hold three times as long.", "tip": "Hop from gold to gold. A golden cell that flickers is about to go."},
	"spinzone:1": {"desc": "Four spinning tops, each with a bar of its own, and one high bar over them all. One top after the other goes under!", "tip": "When your top starts to wobble, jump across to the next one."},
	"spinzone:2": {"desc": "Jump the low arms, stay grounded under the high ones. The outer ring will not last, and the stage in the middle has its own bar.", "tip": "On the stage the bar comes against the turn, so it is there twice as fast."},
	"raft:1": {"desc": "Two rafts side by side. The one with more racers sinks deeper and tips further. Hop across when yours gets too full!", "tip": "Look at the other raft now and then. The emptier one is the calmer one."},
	"raft:2": {"desc": "A boat in rough water, and barrels rolling from end to end. Jump over them and stay on board!", "tip": "Barrels keep to their lane: stand between two lanes or jump."},
	"sunbeam:1": {"desc": "The sunbeams wander from island to island. Jump after them, but do not slip off the ice!", "tip": "A crowded beam warms nobody. Look for one with room, even if it is two islands away."},
	"sunbeam:2": {"desc": "The sunbeams run round and round the ice lantern. Keep up with them, over the banks of snow!", "tip": "At the ring of the bell the beams turn round. Then the last are the first."},
	"summit:1": {"desc": "Up the mountain while giant snowballs come down it. First racer on the golden pad wins the show!", "tip": "Snowballs keep to their lane. The safe way lies between two of them."},
	"summit:2": {"desc": "Four floors into the sky, and only bounce pads lead from one to the next. First racer on the golden pad wins the show!", "tip": "Run straight onto the middle of a pad. On a belt, walk against it and jump in between."},
	"wheels:1": {"desc": "The giant wheel comes first, then a small one that turns against you, and swing boats sweep every deck between them. First on the golden pad wins the show!", "tip": "Wait for a swing boat to pass, then run right behind it."},
	"wheels:2": {"desc": "A long way over spinning teacups, on and on, and two wheels up to the moon. First on the golden pad wins the show!", "tip": "Let the saucer carry you round the cup, then hop to the next one."},
	"finalfall:1": {"desc": "One long ramp winds down round a tower, and every cell you touch crumbles. Keep going down, but not too fast: at the bottom there is only snow!", "tip": "A hole is no disaster: the next turn of the ramp is right below."},
	"finalfall:2": {"desc": "Ring after ring drops away, from the outside in, and what is left crumbles under your feet. Last one standing wins!", "tip": "A ring that flashes falls next. Move inwards, but look out for the bar."},
	"clockout:1": {"desc": "A heavy pendulum swings right across the clock face, a little further round each time, while the hours drop. Last racer standing wins!", "tip": "The pendulum is low in the middle and high at the rim. Let it pass, then cross."},
	"clockout:2": {"desc": "The outer hours turn one way and the inner hours the other, holes and all. Last racer standing wins!", "tip": "A hole in your ring travels with you. A hole in the other one comes round to you."},
	"whale:1": {"desc": "The whale has brought her calf, and it wants to play: it leaps right across her back. Look out for the pink spot, that is where it lands!", "tip": "Stay off the line between the pink spot and the calf, and hold on when the big one rolls."},
	"whale:2": {"desc": "When this whale dives, the sea washes over its back. Barnacle rocks come up just in time, but fewer and fewer of them!", "tip": "No room on a rock? Run to the head and against the stream."},
	"conch:1": {"desc": "Hold the golden conch while the hill turns under you, the outside one way and the inside the other. A second is a point, on top it is two.", "tip": "Run with the turning floor and nobody catches you. Run against it and you stand still."},
	"conch:2": {"desc": "Two hills and one golden conch. Two points a second on the hill that shines, one point everywhere else, and the light keeps changing hills!", "tip": "Be on the bridge when the bell rings: the light is about to change."},
	"tussle:1": {"desc": "Two teams, and two giant paint rollers on their way round. Touch a roller and it paints a whole lane for your team!", "tip": "A roller keeps painting for whoever touched it last. Take it back as soon as you can."},
	"tussle:2": {"desc": "Two teams on islands. The tiles on the golden island in the middle count three times.", "tip": "Jump up to the golden island, but mind the bar that turns there."},
	"harbour:1": {"desc": "Two teams, three flags. The middle flag is on a ferry that sails to and fro, and it counts double.", "tip": "Get on while the ferry is at your quay. Then stay in the ring for the whole trip."},
	"harbour:2": {"desc": "Two teams, three flags high up on the containers. The middle one counts double, and a crane swings its load across.", "tip": "The yellow pads throw you up. Step aside when the load comes by."},
	"pumps:1": {"desc": "Two teams and one big carousel. A pump works for the side it is on right now, and it never stays there for long!", "tip": "Do not ride over to the other side. Hop back to the next pump that comes round."},
	"pumps:2": {"desc": "Two teams with big bellows. One alone hardly moves them. Jump together and your fish grows in leaps!", "tip": "Watch your friends and land when they land. Three at once do far more than three in turn."},
	"starfall:1": {"desc": "Two comets race round the planet and lose stars on their way. Gold stars count three times.", "tip": "Do not chase the comet. Cut across the middle and wait where it comes by next."},
	"starfall:2": {"desc": "The stars hang high in the air, right above the trampolines. Bounce up and grab them! Gold stars count three times.", "tip": "Steer while you fly: with one good bounce you reach the next trampoline too."},
	"pinata:1": {"desc": "The piñatas ride round on a rail. Hit them until they burst, then grab the sweets. The golden one is on the move too!", "tip": "The pads throw you up to the rail. At the whistle the parade turns round."},
	"pinata:2": {"desc": "The sweet machine spits sweets onto four belts, and the belts carry them over the edge. Be quicker! There are piñatas in the corners as well.", "tip": "Run ahead of the sweets, not behind them. The belt carries you off too."},
	"ducks:1": {"desc": "Catch the ducklings, but keep an eye on their mother! Take one near her and she runs after you.", "tip": "Her spring runs down after a few steps. Then the ducklings are easy to get."},
	"ducks:2": {"desc": "The ducks hide under the picnic tables, and nobody gets them there. Jump on top and they all run out!", "tip": "Let somebody else jump on the table and wait beside it."},
	"marmots:1": {"desc": "Marmots race down the hill on sledges. Catch them before they are gone over the edge, and mind the snowballs! Golden helmets count three times.", "tip": "Do not run behind them. Stand where they will pass, a little further down."},
	"marmots:2": {"desc": "Some of these marmots are only made of snow. Grab one of those and it throws you over!", "tip": "Look for the carrot and the twigs. Jump on a snow marmot and it just falls to pieces."},
	"memory:1": {"desc": "The pictures lie on two rings. Once they are hidden, the rings turn against each other. Then one picture is called!", "tip": "Find your picture on the ring you stand on: that one turns with you."},
	"memory:2": {"desc": "It is dark, and three fireflies carry their lamps over the floor. You see a picture only while a lamp shines on it.", "tip": "Do not follow all three. Learn a few pictures near you, and stay there."},
	"shells:1": {"desc": "Seven shells all round you, and pearls under some of them. They change places, and sometimes the whole circle moves on.", "tip": "Stand with your back to the shells without a pearl. Then you see the ones you need."},
	"shells:2": {"desc": "A hermit crab is on the prowl! He takes a pearl from one shell and hides it under another. Now and then he only pretends.", "tip": "Watch his back: that is where he carries the pearl."},
	"drums:1": {"desc": "Half the drum is blue, half is orange. Blue beats kick the blue half only, and three of them are too many to jump. Get over to the other side!", "tip": "Stay close to the line in the middle. Then the good side is only a step away."},
	"drums:2": {"desc": "Seven drums! The octopus lights up some of them, four times in a row. Then the same drums kick in the same order. Do not stand on them.", "tip": "Look for one drum that stays dark for long, and the way to the next one."},
	"merry:1": {"desc": "Two rings that turn against each other. When the music stops, seahorses pop up on both. There are never enough of them!", "tip": "Stand near the gap between the rings. Then both rings bring you seats."},
	"merry:2": {"desc": "When the music stops, the seahorses run off! Catch one and hop on. There are never enough of them!", "tip": "Do not run after them. Turn round and meet the next one head-on."},
	"bumper:1": {"desc": "The table is a whirlpool with a hole in the middle, and the bumpers go round and round. Bounce off them, and do not get swallowed.", "tip": "Run against the stream. The inner bumpers give two points, the outer ones are safer."},
	"bumper:2": {"desc": "A second table stands on top of the first. Up there every bumper gives double, but everybody wants to push you down.", "tip": "Ramps lead up on four sides. The bumper that glows is worth three times as much."},
	"clam:1": {"desc": "Islands in a shallow lagoon. The bridges are fast, the water makes you slow. Pass the clam on before it snaps shut!", "tip": "Running from a clam? Stay on the bridges. Chasing somebody? Cut across the water."},
	"clam:2": {"desc": "Soap bubbles float over the beach. Pop into one and nobody can give you a clam for three seconds.", "tip": "Do not take a bubble too early. The last three seconds are the ones that count."},
	"splash:1": {"desc": "A water castle stands in the middle, with the biggest tub on top. Throw down from up there, or soak whoever holds it!", "tip": "Two ramps and two trampolines lead up. From above you throw further."},
	"splash:2": {"desc": "Nothing stays where it is: the walls turn round the middle and the tubs drive round the edge.", "tip": "Walk along with a wall, and it hides you the whole way round."},
	"parcels:1": {"desc": "The parcels ride in on two long belts, and at the end they are gone. Pick yours in time and take it to the right house.", "tip": "The belts carry you as well. Use the one that runs your way."},
	"parcels:2": {"desc": "The houses are on parade! They roll round the green on wheels, so your door is never where it was.", "tip": "Do not run behind a house. Cut across the green and wait for it."},
	"glide:1": {"desc": "This time you go up! Ride the rising air from tower to tower, higher and higher, and float down to the finish at the very end.", "tip": "Stay in the middle of the rising air until it lets go of you. Height is everything."},
	"glide:2": {"desc": "Giant fans blow across the way, first from one side, then from the other. Steer against it, or let it carry you through the hoops.", "tip": "The ribbons show where the wind blows. Start on the side it comes from."},
	"crab:1": {"desc": "The King walks round the beach today! Keep out of the red circles, and bop the claw that is stuck in the sand.", "tip": "Keep an eye on where he goes next. When he is dizzy, his face is your best target."},
	"crab:2": {"desc": "The King has brought his little ones, and they pinch! When a claw thumps the sand they fall on their backs. Then bop them for double points.", "tip": "Lure a claw to where the little crabs are."},
	"hothead:1": {"desc": "He stands on hot plates, and they turn against each other. Fetch ice from the edge, bring it to him and keep out of the red.", "tip": "Let the plates carry you round while you wait. Run with them, not against them."},
	"hothead:2": {"desc": "When he boils over, cocoa floods the whole floor! Get up on a sugar cube in time. Until then: fetch ice and keep out of the red.", "tip": "Stay near a sugar cube when his face turns red. There is not room for everybody!"},
}

static func base(id: String) -> String:
	return id.get_slice(":", 0)

static func layout_name(id: String, layout: int) -> String:
	return LAYOUTS[base(id)][layout] if LAYOUTS.has(base(id)) else ""

static func all() -> Array:
	return RACES + SURVIVALS + LOGIC + POINTS + CHASES + TEAMS + GLIDES + BOSSES + RHYTHMS + BUMPERS + TAGS + SPLASHES + DELIVERIES + FINALS

## For the practice list: one of every kind first, then the rest.
static func by_variety() -> Array:
	var kinds := {}
	var first := []
	var rest := []
	for id in all():
		var kind: String = INFO[id].type
		if kinds.has(kind):
			rest.append(id)
		else:
			kinds[kind] = true
			first.append(id)
	return first + rest

static func info(id: String) -> Dictionary:
	return INFO[base(id)] if not TWISTS.has(id) else INFO[base(id)].merged(TWISTS[id], true)

static func create(id: String) -> Course:
	var script: GDScript = load("res://scripts/courses/%s.gd" % base(id))
	var c: Course = script.new()
	c.id = base(id)
	c.layout = int(id.get_slice(":", 1)) if ":" in id else 0
	c.arrange()
	return c
