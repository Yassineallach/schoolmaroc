extends Course
## Race: racers climb into cannons that swing by themselves and fire themselves from island to island.
## A cannon takes any number of racers at once, so nobody waits. Where a shot would land is always shown.

const GRAV := 30.0
const DRAG := 0.1
const DOTS := 14
const RISE := 21.0                # upward speed of every shot
const DECK_Y := 4.0
const ISLES := [[-11.0, -44.0, 4.8], [0.0, -47.0, 4.8], [11.0, -44.0, 4.8]]
const FLOATS := [[-5.5, -50.0], [5.5, -50.0], [-16.0, -48.0], [16.0, -48.0]]
const FERRY_R := 5.4
const DECK := [-92.6, -107.0]
const WHEEL_R := 10.0
const EYE_R := 9.0

## Where a shot may come down: round places { "x", "z", "r" } (some of them on the move, "ferry"), and floors
## { "half", "z0", "z1" }.
var lands: Array = []
## What the computer players do on the way: [down to this z, what]. It is the first and last cannon to choose from,
## or a function (brain, place, time) -> where to run.
var stages: Array = []
var ferries: Array = []           # { "x", "z", "y", "phase", "rate" }
var aimed := {}                   # racer -> height of the place it was shot at

var guns: Array = []              # { "p", "amp", "speed", "phase", "reach", "to", "barrel", "kick" }
var riding := {}                  # racer -> [cannon, seconds inside]
var cool := {}
var flying: Array = []
var now := 0.0
var marker: MeshInstance3D
var beacon: MeshInstance3D        # arrow over the landing place: the ring alone cannot be seen from below
var dots: MultiMeshInstance3D      # the way through the air
var good: StandardMaterial3D
var poor: StandardMaterial3D

func arrange() -> void:
	mode = "race"
	kill_y = -8.0
	sea_y = -12.0
	finish_min_y = 1.0
	time_limit = 180.0
	custom_ai = true
	finish_z = [-294.0, -290.0, -276.0][layout]
	flyover = [Vector3(0, 20, finish_z - 11), Vector3(-20, 18, -240), Vector3(18, 18, -190), Vector3(16, 18, -120), Vector3(-14, 18, -82), Vector3(12, 14, -46), Vector3(0, 9, 16)]
	# from this z on, at least this high; back to: x range, height, z range
	for c in [
		[[-39, -1, 2.5, 0.0, -43.5, -46], [DECK[0], 3, 8, 4.0, -94, -96.5], [-134, 1, 8, 2.0, -138, -141], [-183, 3, 3, 4.0, -188, -193], [-213, 3, 8, 4.0, -214.5, -216.5]],
		[[-53, 0, 8, 2.0, -54, -56.5], [-93, 3, 3, 4.0, -98, -103], [-117.5, 3, 8, 4.0, -119, -121.5], [-196, 0.5, 8, 2.0, -197, -199.5], [-238, 3, 2.5, 4.0, -243, -246]],
		[[-39, -1, 2.5, 0.0, -44.5, -46.5], [-66, 0, 2.5, 1.5, -72.5, -74.5], [-94, 1.5, 2.5, 3.0, -100.5, -102.5], [-123, 3, 8, 4.0, -133, -135.5], [-179, 3, 3, 4.0, -186, -191], [-208, 3, 8, 4.0, -209.5, -212]]][layout]:
		checkpoints.append({"test": func(p: Vector3) -> bool: return p.z < c[0] and p.y > c[1], "spawn": {"x": [-c[2], c[2]], "y": c[3] + 1.2, "z": [c[4], c[5]]}})

func sights() -> Array:
	if layout == 1:
		return [
			[Vector3(0, 11, 4), Vector3(0, 13, -22), Vector3(0, 0, -17), Vector3(0, 1, -56)],
			[Vector3(-4, 17, -86), Vector3(0, 15, -110), Vector3(0, 4, -102), Vector3(0, 4, -127)],
			[Vector3(0, 15, -166), Vector3(0, 12, -178), Vector3(0, 2, -186), Vector3(0, 2, -203)],
			sight_of_finish()]
	if layout == 2:
		return [
			[Vector3(0, 11, 4), Vector3(0, 12, -24), Vector3(0, 0, -17), Vector3(0, 0, -50)],
			[Vector3(0, 14, -56), Vector3(0, 18, -108), Vector3(0, 0, -78), Vector3(0, 3, -138)],
			[Vector3(-4, 17, -174), Vector3(0, 15, -198), Vector3(0, 4, -188), Vector3(0, 4, -214)],
			sight_of_finish()]
	return [
		[Vector3(0, 9, -4), Vector3(0, 7, -13), Vector3(0, 0, -17), Vector3(0, -1, -36)],
		[Vector3(0, 18, -76), Vector3(0, 13, -88), Vector3(0, 4, -94), Vector3(0, 4, -102)],
		[Vector3(-4, 17, -176), Vector3(0, 15, -200), Vector3(0, 4, -192), Vector3(0, 4, -217)],
		sight_of_finish()]

func build(k: Kit, _round) -> void:
	start_area(k, 26, 18, 0)
	k.plat(Vector3(0, -0.5, -13.5), Vector3(26, 1, 9.4), Color("ffe3c4"), Color("ffcf9c"), Mats.ORANGE)
	if layout == 0:
		_island_hop(k)
	elif layout == 1:
		_ferry_fire(k)
	else:
		_chain_shot(k)
	good = _flat(Color(0.2, 0.95, 0.45, 1.0))
	poor = _flat(Color(1.0, 0.22, 0.32, 1.0))
	var tm := TorusMesh.new()
	tm.inner_radius = 1.15
	tm.outer_radius = 1.6
	tm.rings = 30
	tm.ring_segments = 6
	marker = k._mesh(tm, poor)
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.visible = false
	beacon = k._mesh(Mats.toy_mesh([[Mats.tube(0.02, 1.3, 1.7, 20), Transform3D(), Color.WHITE], [Mats.tube(0.5, 0.5, 1.5, 14), Transform3D(Basis(), Vector3(0, 1.5, 0)), Color.WHITE]]), poor)
	beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beacon.visible = false
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Mats.ball(0.46, 12)
	mm.instance_count = DOTS
	dots = MultiMeshInstance3D.new()
	dots.multimesh = mm
	dots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dots.visible = false
	k.root.add_child(dots)
	# the course is 300 m long: what is lost in the haze anyway need not be drawn
	for n in k.root.find_children("*", "GeometryInstance3D", true, false):
		n.visibility_range_end = 165.0

# ---------------------------------------------------------------- the three layouts

func _island_hop(k: Kit) -> void:
	for x in [-7.8, -2.6, 2.6, 7.8]:
		_gun(k, Vector3(x, 0, -14.6), 0.52, 1.15 if x < 0 else -1.15, absf(x) * 0.26, 31.5, 0.0, Mats.HOT)
	for i in ISLES.size():
		_isle(k, i, ISLES[i][0], ISLES[i][1], 0.0, ISLES[i][2])
		_gun(k, Vector3(ISLES[i][0], 0, ISLES[i][1] - 2.7), 0.42, 1.05 if i % 2 else -1.05, i * 1.9, ISLES[i][1] - 2.7 + 85.4, DECK_Y, Mats.BLUE)
	# a second chance for a shot that falls short or wide
	for f in FLOATS:
		_float(k, Vector3(f[0], -2.2, f[1]), 17.5, Vector2(0, 2.0))
	_ferries(k, -86.0, DECK_Y)
	var mid: float = (DECK[0] + DECK[1]) / 2.0
	_deck(k, DECK[0], DECK[1], DECK_Y, "mint")
	k.sweeper(Vector3(0, DECK_Y, mid + 1.5), 11.5, 0.6, Callable(), 1.45, 0.0, 2, 0.38, Mats.RED, 8.5)
	for i in 4:
		_gun(k, Vector3(-9.0 + i * 6.0, DECK_Y, DECK[1] + 1.9), 0.4, 1.2 if i % 2 else -1.2, i * 1.4, 37.0, 2.0, Mats.PURPLE)
	# two heavy balls swing through the last flight path
	for s in [-1.0, 1.0]:
		k.pendulum(Vector3(s * 6.5, 24.0, -125.0), 12.5, 2.0, 0.75, 1.35, 0.0 if s < 0 else 1.7, "z", Mats.ORANGE, 12.0)
	k.plat(Vector3(0, 1.4, -140), Vector3(26, 1.2, 14), Color("ffe3f1"), Color("ffc9e3"), Mats.EDGE)
	for x in [-6.5, 6.5]:
		k.sweeper(Vector3(x, 2.0, -146.5), 5.4, 0.55, Callable(), 1.7 * signf(x), 0.0, 1, 0.34, Mats.ORANGE, 8.0)
	k.plat(Vector3(0, 1.4, -150.5), Vector3(26, 1.2, 7.4), Color("ffe3f1"), Color("ffc9e3"), Mats.EDGE)
	k.pillar(Vector3(-9, 0, -143), 1.4, 0.8, -22, Mats.EDGE)
	k.pillar(Vector3(9, 0, -143), 1.4, 0.8, -22, Mats.EDGE)
	for x in [-7.0, 0.0, 7.0]:
		_gun(k, Vector3(x, 2.0, -151.8), 0.46, 1.3 if x < 0 else -1.1, 1.0 + x * 0.3, 39.2, DECK_Y, Mats.BLUE)
	_wheel(k, -191.0)
	lands.append({"half": 13.0, "z0": -133.0, "z1": -154.0})
	for f in [[-7.0, -177.5], [7.0, -177.5], [-13.5, -188.0], [13.5, -188.0], [0.0, -265.0], [-9.0, -266.5], [9.0, -266.5], [-13.0, -276.0], [13.0, -276.0]]:
		var inwards: float = -signf(f[0]) * 5.0 if absf(f[0]) > 12.0 else 0.0
		_float(k, Vector3(f[0], -1.4, f[1]), 19.0, Vector2(inwards, 0.0 if inwards else -4.5))
	_twin_bridges(k, -198.7)
	_deck(k, -213.0, -226.2, DECK_Y, "mint")
	_gun(k, Vector3(0, DECK_Y, -221.0), 0.27, 1.0, 0.0, 57.0, 2.0, Mats.RED, 25.5, 1.9)
	_eye(k, -278.0)
	var tr := Track.new(k, self, Vector3(0, 2, -286.6))
	tr.plate(9.0, 26, "gold")
	Stretch.traffic(tr, 5, "pink")
	Stretch.balls(tr, 4, 4.0, "blue")
	Stretch.mills(tr, "mint")
	tr.finish()
	lands.append({"half": 13.0, "z0": -285.0, "z1": -320.0})
	stages = [[-38.0, [0, 4]], [-56.0, [4, 7]], [DECK[0] + 0.4, _onward], [DECK[1] - 1.0, [7, 11]], [-156.0, [11, 14]],
		[-201.0, _over_wheel.bind(-191.0)], [-213.4, _under_ball.bind(-198.7)], [-227.0, [14, 15]]]

## Straight onto the boats, two mills, the turning island, and the giant cannon in the middle of the race.
func _ferry_fire(k: Kit) -> void:
	for x in [-7.8, -2.6, 2.6, 7.8]:
		_gun(k, Vector3(x, 0, -14.6), 0.4, 1.1 if x < 0 else -1.1, absf(x) * 0.3, 32.0, 2.0, Mats.HOT)
	for x in [-5.5, 5.5]:
		_float(k, Vector3(x, -2.0, -36.5), 17.0, Vector2(0, -3.5))
	_ferries(k, -46.5, 2.0)
	_deck(k, -52.6, -68.0, 2.0, "pink")
	for s in [-1.0, 1.0]:
		k.sweeper(Vector3(s * 6.4, 2.0, -58.6), 5.9, 0.6, Callable(), s * 1.6, 0.0, 1, 0.38, Mats.RED if s < 0 else Mats.ORANGE, 8.0)
	for i in 4:
		_gun(k, Vector3(-9.0 + i * 6.0, 2.0, -66.2), 0.36, 1.2 if i % 2 else -1.2, i * 1.4, 35.5, DECK_Y, Mats.PURPLE)
	for x in [-7.0, 7.0]:
		_float(k, Vector3(x, -1.4, -88.0), 19.0, Vector2(0, -4.5))
	_wheel(k, -101.5)
	_twin_bridges(k, -109.2)
	_deck(k, -123.6, -138.0, DECK_Y, "mint")
	_gun(k, Vector3(0, DECK_Y, -132.0), 0.25, 1.05, 0.0, 54.0, 2.0, Mats.RED, 25.5, 1.9)
	for x in [-9.0, 0.0, 9.0]:
		_float(k, Vector3(x, -1.4, -174.25), 19.0, Vector2(0, -4.5))
	_eye(k, -186.0)
	_deck(k, -194.6, -209.0, 2.0, "gold")
	k.sweeper(Vector3(0, 2.0, -200.6), 11.5, 0.6, Callable(), -1.5, 0.0, 2, 0.38, Mats.HOT, 8.0)
	for x in [-8.0, 0.0, 8.0]:
		_gun(k, Vector3(x, 2.0, -207.0), 0.42, 1.2 if x < 0 else -1.15, 0.6 + x * 0.2, 36.0, DECK_Y, Mats.BLUE)
	for i in 3:
		var x := -11.0 + i * 11.0
		_isle(k, i, x, -244.0, DECK_Y, 5.4)
		_gun(k, Vector3(x, DECK_Y, -246.8), 0.32, 1.2 if i % 2 else -1.1, i * 2.0, 34.0, 2.0, Mats.HOT)
	for x in [-5.5, 5.5]:
		_float(k, Vector3(x, -1.4, -238.0), 19.0, Vector2(0, -1.0))
	for s in [-1.0, 1.0]:
		k.pendulum(Vector3(s * 7.0, 24.0, -264.0), 12.5, 2.0, 0.7, 1.3, 0.0 if s < 0 else 1.8, "z", Mats.ORANGE, 12.0)
	var tr := Track.new(k, self, Vector3(0, 2, -272.0))
	tr.plate(17.0, 26, "gold")
	Stretch.hammers(tr, 3, "blue")
	Stretch.discs(tr, 4)
	Stretch.balls(tr, 3, 3.0, "lilac")
	tr.finish()
	lands.append({"half": 13.0, "z0": -272.0, "z1": -300.0})
	stages = [[-37.0, [0, 4]], [-52.4, _onward], [-69.0, [4, 8]], [-111.5, _over_wheel.bind(-101.5)], [-123.9, _under_ball.bind(-109.2)], [-139.0, [8, 9]],
		[-195.0, _onward], [-210.0, [9, 12]], [-250.0, [12, 15]]]

## From island to island: four quick shots in a row, and each row stands differently from the one before.
func _chain_shot(k: Kit) -> void:
	for x in [-7.8, -2.6, 2.6, 7.8]:
		_gun(k, Vector3(x, 0, -14.6), 0.42, 1.2 if x < 0 else -1.2, absf(x) * 0.26, 30.5, 0.0, Mats.HOT)
	var n := 0
	var chain := [[[-9.5, 0.0, 9.5], -45.5, 0.0], [[-9.5, 0.0, 9.5], -73.5, 1.5], [[-9.5, 0.0, 9.5], -101.5, 3.0]]
	for r in chain.size():
		var z: float = chain[r][1]
		var y: float = chain[r][2]
		var next: Array = chain[r + 1] if r < 2 else [[], -132.0, 4.0]
		for x in chain[r][0]:
			_isle(k, n, x, z, y, 5.0)
			_gun(k, Vector3(x, y, z - 2.7), 0.34 + r * 0.03, (1.15 + r * 0.08) * (1.0 if n % 2 else -1.0), n * 1.7, z - 2.7 - next[1], next[2], [Mats.BLUE, Mats.PURPLE, Mats.HOT][r], 18.0)
			n += 1
		for x in [-4.75, 4.75]:
			_float(k, Vector3(x, y - 2.6, z + 5.6), 16.0, Vector2(0, -4.0))
	_deck(k, -126.0, -146.0, DECK_Y, "mint")
	k.sweeper(Vector3(0, DECK_Y, -136.8), 11.5, 0.6, Callable(), 1.45, 0.0, 2, 0.38, Mats.RED, 8.0)
	for i in 4:
		_gun(k, Vector3(-9.0 + i * 6.0, DECK_Y, -144.0), 0.36, 1.25 if i % 2 else -1.25, i * 1.4, 44.0, DECK_Y, Mats.PURPLE, 23.0)
	for s in [-1.0, 1.0]:
		k.pendulum(Vector3(s * 6.5, 26.0, -165.0), 12.5, 2.0, 0.75, 1.35, 0.0 if s < 0 else 1.7, "z", Mats.ORANGE, 12.0)
	for x in [-7.0, 7.0]:
		_float(k, Vector3(x, -1.4, -175.5), 19.0, Vector2(0, -4.5))
	_wheel(k, -189.0)
	_twin_bridges(k, -196.7)
	_deck(k, -211.0, -224.0, DECK_Y, "pink")
	for x in [-7.0, 0.0, 7.0]:
		_gun(k, Vector3(x, DECK_Y, -221.8), 0.3, 1.2 if x < 0 else -1.1, 1.0 + x * 0.3, 40.0, 2.0, Mats.RED, 22.0)
	for x in [-9.0, 0.0, 9.0]:
		_float(k, Vector3(x, -1.4, -250.0), 19.0, Vector2(0, -4.5))
	_eye(k, -262.0)
	var tr := Track.new(k, self, Vector3(0, 2, -270.6))
	tr.plate(9.0, 26, "gold")
	Stretch.belts(tr, 5)
	Stretch.traffic(tr, 5, "mint")
	Stretch.balls(tr, 4, 4.0, "pink")
	tr.finish()
	lands.append({"half": 13.0, "z0": -269.0, "z1": -300.0})
	stages = [[-38.0, [0, 4]], [-56.0, [4, 7]], [-84.0, [7, 10]], [-112.0, [10, 13]], [-147.0, [13, 17]],
		[-199.0, _over_wheel.bind(-189.0)], [-211.4, _under_ball.bind(-196.7)], [-225.0, [17, 20]]]

# ---------------------------------------------------------------- the pieces

func _isle(k: Kit, i: int, x: float, z: float, y: float, r: float) -> void:
	var tone: Color = [Mats.EDGE, Mats.BLUE, Mats.MINT][i % 3]
	k.cyl_plat(Vector3(x, y - 0.6, z), r, 1.2, Color("fff0c4"), Color("ffe08a"), tone, 40)
	k.pillar(Vector3(x, 0, z), 1.6, y - 1.2, -22, tone)
	k.floor_ring(Vector3(x, y + 0.02, z), 2.6, 0.4, Color.WHITE)
	lands.append({"x": x, "z": z, "r": r})

## A second chance for a shot that falls short or wide.
func _float(k: Kit, p: Vector3, power: float, push: Vector2) -> void:
	k.bounce_pad(p, Vector2(4.4, 4.4), power, push)
	k.pillar(Vector3(p.x, 0, p.z), 0.7, p.y - 0.4, -20, Mats.MINT)

func _deck(k: Kit, z0: float, z1: float, y: float, tint: String, stand := true) -> void:
	var t: Array = Track.TINTS[tint]
	var mid := (z0 + z1) / 2.0
	k.plat(Vector3(0, y - 0.6, mid), Vector3(26, 1.2, z0 - z1), t[0], t[1], t[2])
	for s in [-1, 1]:
		k.pillar(Vector3(s * 9, 0, mid), 1.5, y - 1.2, -22, t[2])
		if stand:
			k.bleachers(Vector3(s * 17, y - 2, mid), -PI / 2 * s, 14)
	lands.append({"half": 13.0, "z0": z0, "z1": z1})

## Three round boats that swing from side to side.
func _ferries(k: Kit, z: float, y: float) -> void:
	for d in [[-11.0, 0.0, 0.55], [0.0, 2.1, -0.7], [11.0, 4.2, 0.6]]:
		var i := ferries.size()
		ferries.append({"x": d[0], "z": z, "y": y, "phase": d[1], "rate": d[2]})
		lands.append({"ferry": i, "r": FERRY_R})
		var g := Node3D.new()
		k.toy("table", Vector3.ZERO, [Mats.EDGE, Mats.YELLOW, Mats.BLUE][i % 3], g, World.widened("props", "table", FERRY_R - 4.5, 1.0, 3.5))
		var cs := CylinderShape3D.new()
		cs.radius = FERRY_R
		cs.height = 1.2
		k.mover(g, [{"shape": cs, "xf": Transform3D(Basis(), Vector3(0, -0.6, 0))}], func(t: float) -> Transform3D: return Transform3D(Basis(), ferry_at(i, t)))

func ferry_at(i: int, t: float) -> Vector3:
	var f: Dictionary = ferries[i]
	return Vector3(f.x + sin(t * f.rate + f.phase) * 2.6, f.y, f.z)

## Two bridges under one big ball, from this z on.
func _twin_bridges(k: Kit, z: float) -> void:
	for s in [-1.0, 1.0]:
		k.plat(Vector3(s * 4.4, DECK_Y - 0.5, z - 7.4), Vector3(5.2, 1.0, 14.8), Color("fff0c4"), Color("ffe08a"), Mats.ORANGE)
	k.pendulum(Vector3(0, 17.3, z - 7.8), 12.0, 1.7, 0.85, 1.7, 0.0, "z", Mats.PURPLE, 12.0)

func _eye(k: Kit, z: float) -> void:
	k.cyl_plat(Vector3(0, 1.4, z), EYE_R, 1.2, Color.WHITE, Color("ffe3e8"), Mats.RED, 48)
	k._mesh(Mats.toy_mesh([[Mats.tube(EYE_R * 0.78, EYE_R * 0.78, 0.02, 44), Transform3D(Basis(), Vector3(0, 2.01, z)), Mats.RED], [Mats.tube(EYE_R * 0.52, EYE_R * 0.52, 0.02, 36), Transform3D(Basis(), Vector3(0, 2.02, z)), Color.WHITE], [Mats.tube(EYE_R * 0.26, EYE_R * 0.26, 0.02, 28), Transform3D(Basis(), Vector3(0, 2.03, z)), Mats.YELLOW]]), Mats.paint()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	k.pillar(Vector3(0, 0, z), 2.4, 0.8, -22, Mats.RED)
	for s in [-1, 1]:
		k.bleachers(Vector3(s * 19, 0, z), -PI / 2 * s, 16)
	lands.append({"x": 0.0, "z": z, "r": EYE_R})

static func _flat(c: Color) -> StandardMaterial3D:
	var m := Mats.toy()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = c
	return m

## A round island that turns, with soft domes on it.
func _wheel(k: Kit, z: float) -> void:
	lands.append({"x": 0.0, "z": z, "r": WHEEL_R})
	var g := Node3D.new()
	k.toy("table", Vector3.ZERO, Mats.PURPLE, g, World.widened("props", "table", WHEEL_R - 4.5, 1.0, 3.5))
	var cyl := CylinderShape3D.new()
	cyl.radius = WHEEL_R
	cyl.height = 1.0
	var cols := [{"shape": cyl, "xf": Transform3D(Basis(), Vector3(0, -0.5, 0))}]
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		var q := Vector3(cos(a), 0, sin(a)) * 6.4
		k.toy("jelly", q + Vector3(0, 0.1, 0), [Mats.RED, Mats.BLUE][i % 2], g)
		var sh := SphereShape3D.new()
		sh.radius = 1.35
		cols.append({"shape": sh, "xf": Transform3D(Basis(), q + Vector3(0, 0.1, 0))})
	k.mover(g, cols, func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, t * 0.5), Vector3(0, DECK_Y, z)))
	k.pillar(Vector3(0, 0, z), 2.0, DECK_Y - 1.7, -22, Mats.PURPLE)

func _gun(k: Kit, p: Vector3, amp: float, speed: float, phase: float, reach: float, to: float, col: Color, rise := RISE, size := 1.0) -> void:
	var g := Node3D.new()
	k.soft(g)                          # whoever touches it is inside
	g.position = p
	g.scale = Vector3(size, size, size)
	k.root.add_child(g)
	k.toy("cannon_foot", Vector3.ZERO, col, g)
	var turn := Node3D.new()
	turn.position = Vector3(0, 1.0, 0)
	g.add_child(turn)
	var barrel := k.toy("cannon", Vector3.ZERO, col, turn)
	k.floor_ring(p + Vector3(0, 0.03, 0), 2.0 * size, 0.28, col.lightened(0.3))
	# fly the shot once in thought, step by step like the physics does it (with its bit of drag)
	var vy := rise
	var y := p.y + 2.1 * size - 0.55
	var time := 0.0
	var way := 0.0
	var keep := 1.0
	var path := []
	while vy > 0.0 or y > to + 0.85:
		vy = (vy - GRAV / 60.0) * (1.0 - DRAG / 60.0)
		keep *= 1.0 - DRAG / 60.0
		y += vy / 60.0
		way += keep / 60.0
		path.append(Vector2(way, y))
		time += 1.0 / 60.0
	guns.append({"p": p, "amp": amp, "speed": speed, "phase": phase, "reach": reach, "to": to, "turn": turn, "barrel": barrel, "kick": 0.0, "time": time, "path": path, "flat": (reach - 0.9 * size) / way, "rise": rise, "size": size})

func spawns(n: int) -> Array:
	return Course.spawn_grid(n, 6.0, 20.0)

func heading(g: Dictionary, t: float) -> float:
	return sin(t * g.speed + g.phase) * g.amp

func _muzzle(g: Dictionary, a: float) -> Vector3:
	return g.p + Vector3(sin(a) * 0.9, 2.1, -cos(a) * 0.9) * g.size

func airtime(g: Dictionary) -> float:
	return g.time

## Where a shot fired at this moment comes down.
func landing(g: Dictionary, t: float) -> Vector3:
	var a := heading(g, t)
	return Vector3(g.p.x + sin(a) * g.reach, g.to, g.p.z - cos(a) * g.reach)

## How far inside a landing place this point is (negative: into the water).
func margin(p: Vector3, t: float) -> float:
	var best := -99.0
	for l in lands:
		if l.has("half"):
			best = maxf(best, minf(l.half - absf(p.x), minf(l.z0 - p.z, p.z - l.z1)))
		else:
			best = maxf(best, l.r - _middle(l, t).distance_to(Vector2(p.x, p.z)))
	return best

func _middle(l: Dictionary, t: float) -> Vector2:
	if l.has("ferry"):
		var f := ferry_at(l.ferry, t)
		return Vector2(f.x, f.z)
	return Vector2(l.x, l.z)

func on_seat_jump(c) -> void:
	if not riding.has(c) or riding[c][1] < 0.3:
		return
	var g: Dictionary = riding[c][0]
	_leave(c)
	var a := heading(g, now)
	var flat: float = g.flat
	c.linear_velocity = Vector3(sin(a) * flat, g.rise, -cos(a) * flat)
	c.launched = true
	c.ballistic = true
	c.shot_t = 0.2
	c.state = "normal"
	c.yaw = PI - a
	c.model.kick(6.0)
	cool[c] = now + 0.9
	aimed[c] = g.to
	g.kick = 1.0
	var mine: bool = c.round_ref and c == c.round_ref.watch
	Sfx.play("boom", g.p, 1.0 if mine else 0.45, 0.08)
	Sfx.voice("yay", c, 0.5)
	Fx.poof(null, _muzzle(g, a) + Vector3(0, 0.6, 0))
	if mine:
		c.round_ref.jolt("bounce", 1.0)
		Fx.confetti(_muzzle(g, a), 12, 2.0)

func _leave(c: Contestant) -> void:
	riding.erase(c)
	c.seat = null
	c.model.visible = true
	if c.status == "active":
		# friends fired at the same moment must not knock each other off course
		c.collision_mask = Kit.L_WORLD | Kit.L_OBST
		flying.append(c)

func update(t: float, dt: float, rnd) -> void:
	now = t
	for g in guns:
		var a := heading(g, t)
		g.kick = move_toward(g.kick, 0.0, dt * 4.0)
		g.turn.rotation = Vector3(-0.62, -a, 0)
		g.barrel.scale = Vector3(1.0 + g.kick * 0.18, 1.0 - g.kick * 0.28, 1.0 + g.kick * 0.18)
	for c in riding.keys():
		var g: Dictionary = riding[c][0]
		if c.hidden_out or c.status != "active":
			_leave(c)
			continue
		riding[c][1] += dt
		c.seat = _muzzle(g, heading(g, t)) - Vector3(0, 0.55, 0)
		c.yaw = PI - heading(g, t)
		if riding[c][1] > 7.0:
			on_seat_jump(c)                       # nobody can camp in there
	for c in flying.duplicate():
		if c.hidden_out or c.status != "active" or cool.get(c, 0.0) <= t:
			flying.erase(c)
			if c.status == "active":
				c.collision_layer = Kit.L_CHAR
				c.collision_mask = Kit.L_WORLD | Kit.L_CHAR | Kit.L_OBST
	if rnd.phase == "play":
		for c in rnd.contestants:
			if c.hidden_out or c.status != "active" or c.seat != null or c.state == "tumble" or c.fall_t > 0.0 or cool.get(c, 0.0) > t:
				continue
			for g in guns:
				var d: Vector3 = c.global_position - g.p
				if absf(d.y - 0.85) < 1.5 and Vector2(d.x, d.z).length() < 1.75 * g.size:
					riding[c] = [g, 0.0]
					c.release_grab()
					c.seat = _muzzle(g, heading(g, t)) - Vector3(0, 0.55, 0)
					c.collision_layer = 0
					c.collision_mask = 0
					c.model.visible = c == rnd.watch
					Sfx.play("pop", g.p, 0.7 if c == rnd.watch else 0.3)
					break
	var w: Contestant = rnd.watch
	hud_text = ""
	marker.visible = w != null and riding.has(w)
	beacon.visible = marker.visible
	dots.visible = marker.visible
	if marker.visible:
		var g: Dictionary = riding[w][0]
		var at := landing(g, t)
		var ok := margin(at, t + airtime(g)) > 0.5
		marker.position = at + Vector3(0, 0.1, 0)
		var paint := good if ok else poor
		marker.material_override = paint
		beacon.material_override = paint
		beacon.position = at + Vector3(0, 3.0 + 0.4 * sin(t * 6.0), 0)
		dots.material_override = paint
		var a := heading(g, t)
		for i in DOTS:
			var q: Vector2 = g.path[int((i + 1.5 + fmod(t * 2.0, 1.0)) / (DOTS + 2.0) * g.path.size())]
			var far: float = 0.9 * g.size + q.x * g.flat
			var s: float = 0.7 + 0.9 * far / g.reach
			dots.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(s, s, s)), Vector3(g.p.x + sin(a) * far, q.y, g.p.z - cos(a) * far)))
		hud_text = "JUMP WHEN THE LINE IS GREEN   ·   %s" % rnd.through_text()

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	var c: Contestant = b.c
	var p := c.global_position
	if c.seat != null:
		if not riding.has(c):
			return Vector2.ZERO
		var g: Dictionary = riding[c][0]
		if not b.memo.has("need"):
			b.memo.need = lerpf(-0.4, 2.0, b.p.skill) + b.gauss() * 0.5
			b.memo.slow = randf_range(0.35, 1.4 - 0.6 * b.p.skill)
		if riding[c][1] > b.memo.slow and margin(landing(g, t), t + airtime(g)) > b.memo.need - maxf(0.0, riding[c][1] - 3.0):
			c.input.jump = true
			b.memo.erase("need")
			b.memo.erase("gun")
		return Vector2.ZERO
	if not c.grounded and (c.ballistic or c.launched):
		return _steer(b, p, t)
	var m := Vector2.ZERO
	var plan = stages.filter(func(q): return p.z > q[0])
	if not plan.is_empty():
		var what = plan[0][1]
		m = _to_gun(b, p, what[0], what[1]) if what is Array else what.call(b, p, t)
	else:
		return b.race_think(dt, t, think)          # from the last landing on it is a race like any other
	if think:
		b.hop(m, t)
	return m

func _onward(b, p: Vector3, _t: float) -> Vector2:
	return Vector2(clampf(-p.x * 0.02, -0.3, 0.3), -1.0) * b.p.speed

## Over the turning island to one of the two bridges, around the domes.
func _over_wheel(b, p: Vector3, t: float, z: float) -> Vector2:
	var side := 4.4 * (1.0 if b.c.cid % 2 else -1.0)
	var m: Vector2 = b.seek(side, z - 13.0, b.p.speed)
	if p.z < z - 4.0 and absf(p.x - side) > 1.6:
		# line up first; the wheel keeps pulling sideways
		m = Vector2(signf(side - p.x), 0.25 if p.z < z - 7.0 else -0.1).normalized() * b.p.speed
	for i in 4:
		var a: float = TAU * i / 4.0 + 0.4 - t * 0.5
		var off := Vector2(p.x, p.z) - Vector2(cos(a) * 6.4, z + sin(a) * 6.4)
		if off.length() < 2.7 and m.dot(off) < 0.0:
			var by := off.orthogonal().normalized()
			m = by * signf(by.dot(m) + 0.001) * m.length()
	return m

func _under_ball(b, p: Vector3, t: float, z: float) -> Vector2:
	var m: Vector2 = Vector2(clampf((4.4 * signf(p.x) - p.x) * 0.5, -0.8, 0.8), -1.0).normalized() * b.p.speed
	# let the ball swing past before crossing its line
	var ball := 12.0 * sin(0.85 * sin(t * 1.7))
	if p.z > z - 5.9 and p.z < z - 3.7 and absf(ball - p.x) < 5.0 and b.p.skill > 0.25:
		m = Vector2(m.x, 0.0)
	return m

func _to_gun(b, p: Vector3, first: int, last: int) -> Vector2:
	if not b.memo.has("gun") or b.memo.gun < first or b.memo.gun >= last:
		var best := first
		var cost := INF
		for i in range(first, last):
			var k: float = Vector2(guns[i].p.x - p.x, guns[i].p.z - p.z).length() + randf() * (5.0 if last - first == 4 else 0.5)
			if k < cost:
				cost = k
				best = i
		b.memo.gun = best
	var g: Dictionary = guns[b.memo.gun]
	return b.seek(g.p.x, g.p.z, b.p.speed)

## In the air: a nudge towards the nearest landing place, judged from where the flight would end.
func _steer(b, p: Vector3, t: float) -> Vector2:
	var v: Vector3 = b.c.linear_velocity
	var up: float = aimed.get(b.c, 0.0) + 0.85 - p.y
	var left: float = maxf(0.0, (v.y + sqrt(maxf(0.0, v.y * v.y - 2.0 * GRAV * up))) / GRAV)
	var end := Vector2(p.x + v.x * left, p.z + v.z * left)
	var goal := end
	var near := INF
	for l in lands:
		var off := 0.0
		var o := end
		if l.has("half"):
			o = Vector2(clampf(end.x, -l.half + 3.0, l.half - 3.0), clampf(end.y, l.z1 + 2.0, l.z0 - 2.0))
			off = o.distance_to(end)
		else:
			o = _middle(l, t + left)
			off = o.distance_to(end) - l.r * 0.5
		if off < near:
			near = off
			goal = o
	return ((goal - end) * 0.4).limit_length(1.0) * (0.3 + 0.7 * b.p.skill)
