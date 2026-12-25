extends Course
## Chase: marmots run from burrow to burrow under the snow. The bump shows where they are, the shaking heap where
## one comes up. Catch them while they look around, or stamp on the bump: then they pop out dizzy.
## Layouts: a meadow full of burrows; a slope where they come down on sledges, with snowballs between them; and burrows from which now
## and then only a marmot made of snow comes up, which throws back whoever grabs it.

const HALF := 18.0
const REACH := 1.45
const PACK := 13
const ROCKS := [[-5.4, 4.4, 1.5], [6.2, -4.6, 1.7], [4.6, 7.4, 1.2], [-6.8, -6.0, 1.3]]
const SLOPE_ROCKS := [[-7.4, -4.0, 1.4], [6.6, 2.5, 1.6], [-4.0, 10.5, 1.3], [12.0, 12.0, 1.3], [-13.0, 5.0, 1.3]]
const DOUBLE_ROCKS := [[0.0, 4.6, 1.5], [-11.4, -0.6, 1.4], [11.0, -0.2, 1.6], [0.6, -9.0, 1.3]]
## Sledging Day: how steep, how far down from the middle, and where the tunnels are
const STEEP := 0.13
const HILL := 22.0
const TUNNELS := [-13.2, -6.6, 0.0, 6.6, 13.2]
const START_Z := -18.4
const ICE_Z := -8.6              # above this line the ice carries everybody down again, nobody can wait at the tunnels
const SNOWED := 0.35             # Snow Doubles: how many of them are only made of snow

## Vector2 places of the burrows
var holes: Array = []
var rocks: Array = ROCKS
## Sledging Day: { "x" (tunnel), "sway", "wave", "phase", "s" (metres from the start), "v", "gold", "t" (until it starts), "gone", "node", "rider", "looks" }
var sleds: Array = []
var full := {}                   # when a racer has a hand free again
## { "state" (run, shake, up, dizzy, gone), "t", "p": Vector2, "from", "to" (hole), "gold", "rise" (0..1), "yaw", "node", "bump", "whistled" }
var pack: Array = []
var bodies: Array = []
var trail_t := 0.0
var now := 0.0

func _init() -> void:
	mode = "points"
	points_goal = 9
	points_name = "MARMOTS"
	kill_y = -7.0
	sea_y = -11.0
	duration = 100.0
	custom_ai = true
	flyover = [Vector3(0, 25, 38), Vector3(27, 13, 6), Vector3(4, 6, -24), Vector3(-23, 8, 0), Vector3(0, 11, 26)]
	finish_area = {"x": [-7.0, 7.0], "z": [9.0, 14.0]}

func arrange() -> void:
	match layout:
		1:
			rocks = SLOPE_ROCKS
			points_goal = 14
			kill_y = -11.0
			sea_y = -14.0
			flyover = [Vector3(0, 24, 40), Vector3(27, 12, 12), Vector3(6, 7, -10), Vector3(-23, 10, 4), Vector3(0, 9, 28)]
			return
		2:
			rocks = DOUBLE_ROCKS
			points_goal = 7
			for row in 5:
				for i in [3, 4, 3, 4, 3][row]:
					holes.append(Vector2((i - ([3, 4, 3, 4, 3][row] - 1) / 2.0) * 7.4 + 0.6 * sin(row * 5.0 + i * 3.0), (row - 2) * 6.6 + 0.6 * cos(row * 3.0 + i * 7.0)))
			return
	for ring in [[5, 5.2, 0.3], [11, 12.6, 0.1]]:
		for i in ring[0]:
			var a: float = TAU * i / ring[0] + ring[2]
			holes.append(Vector2(cos(a), sin(a)) * (ring[1] + (0.9 if i % 2 else -0.6)))
	holes.append(Vector2.ZERO)

## Height of the ground: only the sledging hill has a slope.
func ground(z: float) -> float:
	return -tan(STEEP) * z if layout == 1 else 0.0

func build(k: Kit, _round) -> void:
	if layout == 1:
		_hill(k)
		return
	k.plat(Vector3(0, -0.5, 0), Vector3(HALF * 2, 1, HALF * 2), Color("f2f8ff"), Color("dcebff"), Mats.BLUE)
	k.pillar(Vector3.ZERO, 4.0, -1, -22, Mats.BLUE)
	var heaps := []
	var rims := []
	for h in holes:
		var at := Vector3(h.x, 0, h.y)
		# a ring of earth and snow around a dark hole, low enough to run over
		for i in 14:
			var a := TAU * i / 14.0
			heaps.append([Mats.ball(0.42, 10), Transform3D(Basis.from_scale(Vector3(1.1, 0.42, 1.1)), at + Vector3(cos(a) * 1.12, 0.0, sin(a) * 1.12)), Color("b98a63") if i % 2 else Color("cfa27a")])
			heaps.append([Mats.ball(0.3, 8), Transform3D(Basis.from_scale(Vector3(1.4, 0.4, 1.4)), at + Vector3(cos(a + 0.2) * 1.45, 0.0, sin(a + 0.2) * 1.45)), Color("ffffff")])
		rims.append([Mats.tube(0.95, 0.95, 0.02, 24), Transform3D(Basis(), at + Vector3(0, 0.02, 0)), Color("4a3040")])
	k.soft(k._mesh(Mats.toy_mesh(heaps + rims), Mats.paint()))
	for r in rocks:
		_boulder(k, Vector3(r[0], 0, r[1]), r[2])
	for s in [-1, 1]:
		k.bleachers(Vector3(0, -2, s * (HALF + 6)), 0.0 if s < 0 else PI, 24)
		_sign(k, Vector3(s * 15.4, 0, -15.4))
	for i in 6:
		var a := TAU * i / 6.0
		k.balloon(Vector3(cos(a) * 26, 9 + i % 2, sin(a) * 26), [Mats.YELLOW, Mats.EDGE, Mats.BLUE][i % 3])
	# flowers that look out of the snow
	var bloom := []
	for i in 46:
		var a := i * 2.4
		var q := Vector2(cos(a), sin(a)) * (3.0 + fposmod(i * 3.7, 14.0))
		if holes.any(func(h): return h.distance_to(q) < 2.0) or rocks.any(func(r): return Vector2(r[0], r[1]).distance_to(q) < r[2] + 0.8):
			continue
		for j in 5:
			var b := TAU * j / 5.0
			bloom.append([Mats.ball(0.1, 7), Transform3D(Basis.from_scale(Vector3(1, 0.4, 1)), Vector3(q.x + cos(b) * 0.13, 0.16, q.y + sin(b) * 0.13)), [Color("6f8cff"), Color("ff8fc0"), Color("b48cff")][i % 3]])
		bloom.append([Mats.ball(0.08, 7), Transform3D(Basis(), Vector3(q.x, 0.2, q.y)), Mats.YELLOW])
		bloom.append([Mats.tube(0.03, 0.03, 0.18, 5), Transform3D(Basis(), Vector3(q.x, 0.08, q.y)), Color("3fae6a")])
	k.soft(k._mesh(Mats.toy_mesh(bloom), Mats.paint()))
	bodies = [_marmot(false), _marmot(true), _double()]
	var bump := Mats.toy_mesh([[Mats.ball(1.0, 18), Transform3D(Basis.from_scale(Vector3(1.05, 0.2, 1.35)), Vector3(0, 0.03, -0.1)), Color("b98a63")], [Mats.ball(0.8, 18), Transform3D(Basis.from_scale(Vector3(0.95, 0.72, 1.25)), Vector3.ZERO), Color("ffffff")], [Mats.ball(0.5, 14), Transform3D(Basis.from_scale(Vector3(1, 0.5, 1.2)), Vector3(0, 0.02, -0.95)), Color("e4efff")],
		[Mats.ball(0.2, 8), Transform3D(Basis(), Vector3(0.5, 0.3, 0.4)), Color("cfa27a")], [Mats.ball(0.16, 8), Transform3D(Basis(), Vector3(-0.42, 0.4, -0.1)), Color("b98a63")], [Mats.ball(0.14, 8), Transform3D(Basis(), Vector3(0.1, 0.5, 0.35)), Color("cfa27a")]])
	for i in PACK:
		var n := k._mesh(bodies[0], Mats.paint())
		var b := k._mesh(bump, Mats.paint())
		k.soft(n)
		k.soft(b)
		n.visible = false
		b.visible = false
		var home := i % holes.size()
		pack.append({"state": "gone", "t": 0.4 + i * 0.12, "p": holes[home], "from": home, "to": home, "gold": false, "snow": false, "rise": 0.0, "yaw": 0.0, "node": n, "bump": b, "whistled": false})

## A hill with five tunnels at the top. Marmots come down it on sledges, snowballs roll between them.
func _hill(k: Kit) -> void:
	var tilt := Vector3(STEEP, 0, 0)
	var long := HILL * 2.0 / cos(STEEP)
	k.plat(Vector3(0, -0.5 / cos(STEEP), 0), Vector3(HALF * 2 + 2, 1, long), Color("f2f8ff"), Color("dcebff"), Mats.BLUE, "pad", tilt)
	# blue ice below the tunnels
	var ice_long := (ICE_Z - START_Z + 1.0) / cos(STEEP)
	var ice_mid := (ICE_Z + START_Z - 1.0) / 2.0
	k.plat(Vector3(0, ground(ice_mid) - 0.09, ice_mid), Vector3(HALF * 2 - 0.3, 0.3, ice_long), Color("8fd0ff"), Color("b9e6ff"), Mats.BLUE, "diag", tilt, 0.1, 4.0, {"conveyor": Vector3(0, 0, 9.4), "slip": 0.5})
	var arrows := []
	for x in TUNNELS:
		for z in [-15.2, -12.6, -10.0]:
			for s in [-1.0, 1.0]:
				arrows.append([Mats.rbox(Vector3(1.5, 0.05, 0.42), 0.02), Transform3D(Basis(Vector3.RIGHT, STEEP) * Basis(Vector3.UP, s * 0.75), Vector3(x + s * 0.5, ground(z) + 0.08, z)), Color("ffffff")])
	k.soft(k._mesh(Mats.toy_mesh(arrows), Mats.paint()))
	for z in [-12.0, 12.0]:
		k.pillar(Vector3(0, 0, z), 3.0, ground(z) - 1.4, -24, Mats.BLUE)
	for s in [-1, 1]:
		k.plat(Vector3(s * 18.6, 0.35, 0), Vector3(1.4, 1.5, long), Color("ffffff"), Color("f4f9ff"), Mats.BLUE, "", tilt, 0.6)
		k.bleachers(Vector3(s * 25, -3, 0), PI / 2 * -s, 26)
		for z in [-14.0, 0.0, 14.0]:
			k.balloon(Vector3(s * 22, 8 + ground(z), z), [Mats.YELLOW, Mats.EDGE, Mats.BLUE][int(z / 14.0) + 1])
	var bank := World.prop("games", "tunnels")
	bank.position = Vector3(0, ground(-18.4), -20.6)
	k.root.add_child(bank)
	var snow: ConcavePolygonShape3D = bank.mesh.create_trimesh_shape()
	snow.backface_collision = true
	k._add_shape(k.statics, snow, bank.transform)
	for r in rocks:
		_boulder(k, Vector3(r[0], ground(r[1]), r[1]), r[2])
	for i in 3:
		var x: float = [-9.9, 3.3, 9.9][i]
		k.roller(Vector3(x, ground(-15.0) + 1.12, -15.0), Vector3(x, ground(HILL - 0.6) + 1.12, HILL - 0.6), 1.1, 8.0, [0.0, 17.0, 31.0][i], 1.3, Color.WHITE, 8.5, World.prop("finals", "snowball"))
	bodies = [_marmot(false), _marmot(true)]
	for i in 20:
		var g := Node3D.new()
		k.root.add_child(g)
		k.soft(g)
		var looks := []
		for col in [Mats.RED, Mats.BLUE, Mats.YELLOW]:
			var l := World.prop("games", "sled", col)
			g.add_child(l)
			l.visible = false
			looks.append(l)
		var rider := k._mesh(bodies[0], Mats.paint(), Transform3D(Basis(), Vector3(0, 0.40, 0.1)), g)
		g.visible = false
		sleds.append({"x": 0.0, "off": 0.0, "sway": 0.0, "wave": 0.2, "phase": 0.0, "s": 0.0, "v": 7.0, "gold": false, "t": 0.3 * i, "gone": true, "node": g, "rider": rider, "looks": looks})

## Where a sledge is after s metres: out of its tunnel, then in curves down the hill and round the rocks.
func sled_at(d: Dictionary, s: float) -> Vector2:
	var z := START_Z + s
	var x: float = d.x + d.off + d.sway * smoothstep(1.0, 9.0, s) * sin(d.wave * s + d.phase)
	for r in rocks:
		var off: float = x - r[0]
		var room: float = r[2] + 1.5
		if absf(off) < room:
			x += (room - absf(off)) * (1.0 if off >= 0.0 else -1.0) * smoothstep(5.5, 1.2, absf(z - r[1]))
	return Vector2(clampf(x, -16.2, 16.2), z)

func _slide(racers: Array, dt: float, rnd) -> void:
	var wanted := clampi(ceili(racers.size() * 0.6), 5, sleds.size())
	for i in sleds.size():
		var d: Dictionary = sleds[i]
		if d.gone:
			d.t -= dt
			if d.t <= 0.0 and i < wanted:
				d.x = TUNNELS.pick_random()
				d.gold = randf() < 0.13
				d.sway = randf_range(1.0, 3.6)
				d.wave = randf_range(0.16, 0.30)
				d.phase = randf() * TAU
				d.v = (randf_range(8.6, 9.6) if d.gold else randf_range(6.2, 8.2)) + minf(1.5, rnd.play_time * 0.02)
				d.s = 0.0
				d.off = 0.0
				d.gone = false
				d.rider.mesh = bodies[1 if d.gold else 0]
				var tint := 2 if d.gold else randi() % 2
				for j in 3:
					d.looks[j].visible = j == tint
			else:
				d.node.visible = false
				continue
		d.s += d.v * dt
		var at := sled_at(d, d.s)
		# it steers round whoever stands in the way
		var by := 0.0
		for c in racers:
			var off := Vector2(c.global_position.x - at.x, c.global_position.z - at.y)
			if off.y > -0.5 and off.y < 5.5 and absf(off.x) < 2.6:
				by -= (1.0 if off.x >= 0.0 else -1.0) * (2.6 - absf(off.x))
		if absf(at.x) > 14.5 and by * at.x > 0.0:
			by = 0.0
		d.off += clampf(by * 1.6, -1.0, 1.0) * (4.2 if d.gold else 3.2) * dt
		var next := sled_at(d, d.s + 0.4)
		var y := ground(at.y)
		var fall := 0.0
		if at.y > HILL:          # over the edge, with a cheer
			fall = (at.y - HILL) / d.v
			y = ground(HILL) - 11.0 * fall * fall
			if y < -13.0:
				d.gone = true
				d.t = randf_range(0.2, 1.2)
				continue
		d.node.visible = true
		var way := next - at
		var lean := clampf(-way.x * 1.2, -0.3, 0.3)
		d.node.transform = Transform3D(Basis(Vector3.RIGHT, STEEP + fall * 0.7) * Basis(Vector3.UP, atan2(way.x, way.y)) * Basis(Vector3.BACK, lean), Vector3(at.x, y + 0.03 + 0.05 * absf(sin(d.s * 1.9)), at.y))
		d.rider.rotation.z = lean * 0.7 + 0.06 * sin(now * 9.0 + i)
		if trail_t <= 0.0 and fall == 0.0:
			Fx.crumbs(Vector3(at.x, y + 0.15, at.y), Color.WHITE)
		if rnd.phase != "play" or fall > 0.0 or d.s < 2.2:
			continue
		var who: Contestant = null
		var near := INF
		for c in racers:
			if c.state == "tumble" or c.status != "active" or now < full.get(c, 0.0):
				continue
			var p: Vector3 = c.global_position
			var l: float = Vector2(p.x - at.x, p.z - at.y).length() - (0.5 if c.state == "dive" else 0.0)
			if p.y - y < 2.7 and l < REACH + 0.1 and l < near:
				near = l
				who = c
		if who:
			full[who] = now + 0.8
			var here := Vector3(at.x, y + 1.0, at.y)
			rnd.add_points(who, 3 if d.gold else 1)
			Sfx.play("whistle_m", here, 0.8, 0.08, 1.5)
			Fx.confetti(here, 16 if d.gold else 8, 1.8)
			who.model.kick(3.0)
			d.gone = true
			d.t = randf_range(0.3, 1.4)

func _boulder(k: Kit, p: Vector3, r: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, p.x * 1.7), p)          # every one shows another side
	k.solid([[Mats.ball(r, 20), Transform3D(Basis.from_scale(Vector3(1.0, 0.78, 0.94)), Vector3(0, r * 0.25, 0))], [Mats.ball(r * 0.62, 16), Transform3D(Basis(), Vector3(r * 0.62, r * 0.12, r * 0.4))]], xf, true)
	k.toy("boulder").transform = xf * Transform3D(Basis.from_scale(Vector3.ONE * r), Vector3.ZERO)

func _sign(k: Kit, p: Vector3) -> void:
	var parts := [[Mats.tube(0.14, 0.16, 2.0, 10), Transform3D(Basis(), p + Vector3(0, 1.0, 0)), Color("a06a45")], [Mats.rbox(Vector3(2.2, 1.0, 0.2), 0.1), Transform3D(Basis(Vector3.BACK, 0.06), p + Vector3(0, 1.9, 0.12)), Color("c98d5e")]]
	k.toy("paw_sign", p)
	k.solid(parts)

## Sits up straight with folded paws, looks to +z.
static func _marmot(gold: bool) -> ArrayMesh:
	var fur := Color("c58a58")
	var light := Color("f0cfa0")
	var dark := Color("8a5a3c")
	var parts := [
		[Mats.ball(0.62, 20), Transform3D(Basis.from_scale(Vector3(0.96, 1.18, 0.9)), Vector3(0, 0.62, 0)), fur],
		[Mats.ball(0.5, 18), Transform3D(Basis.from_scale(Vector3(0.84, 1.1, 0.7)), Vector3(0, 0.56, 0.26)), light],
		[Mats.ball(0.47, 20), Transform3D(Basis.from_scale(Vector3(1.05, 0.95, 1.0)), Vector3(0, 1.42, 0.04)), fur],
		[Mats.ball(0.27, 14), Transform3D(Basis.from_scale(Vector3(1.25, 0.85, 0.9)), Vector3(0, 1.28, 0.4)), light],
		[Mats.ball(0.1, 10), Transform3D(Basis.from_scale(Vector3(1.25, 0.8, 0.8)), Vector3(0, 1.42, 0.62)), Color("3a2436")],
		[Mats.rbox(Vector3(0.18, 0.2, 0.06), 0.03), Transform3D(Basis(), Vector3(0, 1.1, 0.6)), Color("fffaf0")],
		[Mats.ball(0.3, 12), Transform3D(Basis(Vector3.RIGHT, -0.5) * Basis.from_scale(Vector3(0.6, 0.45, 1.4)), Vector3(0, 0.2, -0.72)), dark]]
	for s in [-1.0, 1.0]:
		parts.append([Mats.ball(0.085, 10), Transform3D(Basis.from_scale(Vector3(0.8, 1.35, 0.7)), Vector3(s * 0.2, 1.56, 0.42)), Color("2a1f4d")])
		parts.append([Mats.ball(0.12, 10), Transform3D(Basis.from_scale(Vector3(1, 0.6, 0.5)), Vector3(s * 0.36, 1.33, 0.36)), Color("ff9aa8")])
		parts.append([Mats.ball(0.16, 12), Transform3D(Basis.from_scale(Vector3(1, 1, 0.5)), Vector3(s * 0.36, 1.78, -0.04)), dark])
		parts.append([Mats.ball(0.15, 12), Transform3D(Basis(Vector3.BACK, s * 0.5) * Basis.from_scale(Vector3(0.9, 1.9, 0.9)), Vector3(s * 0.4, 0.86, 0.36)), dark])
		parts.append([Mats.ball(0.2, 12), Transform3D(Basis.from_scale(Vector3(1, 0.5, 1.5)), Vector3(s * 0.3, 0.06, 0.34)), dark])
	if gold:
		parts.append([Mats.ball(0.5, 18), Transform3D(Basis.from_scale(Vector3(1.1, 0.72, 1.06)), Vector3(0, 1.74, 0)), Color("ffc21f")])
		parts.append([Mats.tube(0.62, 0.58, 0.09, 22), Transform3D(Basis(), Vector3(0, 1.68, 0)), Color("ffe27a")])
		parts.append([Mats.ball(0.13, 12), Transform3D(Basis(), Vector3(0, 1.94, 0.44)), Color("fffbe0")])
	return Mats.toy_mesh(parts)

## Somebody has built it with love: a snowman of a marmot, with a carrot and arms of twigs.
static func _double() -> ArrayMesh:
	var snow := Color("eaf2ff")
	var twig := Color("8a5a3c")
	var parts := [
		[Mats.ball(0.64, 18), Transform3D(Basis.from_scale(Vector3(1.0, 1.05, 0.95)), Vector3(0, 0.58, 0)), Color("ffffff")],
		[Mats.ball(0.48, 18), Transform3D(Basis(), Vector3(0, 1.42, 0.04)), snow],
		[Mats.tube(0.11, 0.0, 0.46, 9), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 1.38, 0.70)), Color("ff8a2a")],
		[Mats.tube(0.50, 0.47, 0.17, 18), Transform3D(Basis(), Vector3(0, 1.06, 0.03)), Color("ff5a64")],
		[Mats.rbox(Vector3(0.2, 0.52, 0.1), 0.05), Transform3D(Basis(Vector3.BACK, 0.25), Vector3(0.26, 0.82, 0.52)), Color("ff5a64")]]
	for s in [-1.0, 1.0]:
		parts.append([Mats.ball(0.08, 8), Transform3D(Basis(), Vector3(s * 0.19, 1.56, 0.44)), Color("2a2438")])
		parts.append([Mats.ball(0.17, 12), Transform3D(Basis.from_scale(Vector3(1, 1, 0.5)), Vector3(s * 0.36, 1.80, -0.04)), Color("ffffff")])
		parts.append([Mats.tube(0.05, 0.035, 0.7, 6), Transform3D(Basis(Vector3.BACK, -s * 1.0), Vector3(s * 0.78, 1.0, 0.1)), twig])
		parts.append([Mats.tube(0.035, 0.025, 0.28, 5), Transform3D(Basis(Vector3.BACK, -s * 0.3), Vector3(s * 0.92, 1.18, 0.1)), twig])
	for i in 3:
		parts.append([Mats.ball(0.07, 8), Transform3D(Basis(), Vector3(0, 0.36 + 0.22 * i, 0.60 - 0.02 * absf(i - 1))), Color("2a2438")])
	return Mats.toy_mesh(parts)

func spawns(n: int) -> Array:
	var out := []
	for i in n:
		if layout == 1:
			var at := Vector2((i % 8 - 3.5) * 3.7 + (0.9 if i / 8 % 2 else -0.9), 7.4 + (i / 8) * 2.9)
			for r in rocks:
				if at.distance_to(Vector2(r[0], r[1])) < r[2] + 1.0:
					at.x += r[2] + 1.2
			out.append({"pos": Vector3(at.x, ground(at.y) + 1.2, at.y), "yaw": PI})
			continue
		var a := TAU * i / n
		out.append({"pos": Vector3(cos(a) * 16.0, 1.2, sin(a) * 16.0), "yaw": atan2(-cos(a), -sin(a))})
	out.shuffle()
	return out

# ---------------------------------------------------------------- the game

func update(_t: float, dt: float, rnd) -> void:
	now += dt
	trail_t -= dt
	var racers: Array = rnd.contestants.filter(func(c): return not c.hidden_out and c.status == "active" and c.fall_t == 0.0)
	if layout == 1:
		_slide(racers, dt, rnd)
		if trail_t <= 0.0:
			trail_t = 0.12
		return
	var wanted := clampi(ceili(racers.size() * (0.42 if layout == 0 else 0.7)), 4 if layout == 0 else 6, PACK)
	for i in pack.size():
		_live(pack[i], i < wanted, racers, dt, rnd)
	if trail_t <= 0.0:
		trail_t = 0.12

func _live(d: Dictionary, wanted: bool, racers: Array, dt: float, rnd) -> void:
	d.t -= dt
	var up := false
	match d.state:
		"gone":
			if d.t <= 0.0 and wanted:
				d.gold = randf() < 0.15
				_send(d, racers)
		"run":
			var goal: Vector2 = holes[d.to]
			var way: Vector2 = goal - d.p
			var step: float = (8.2 if d.gold else 6.6) * dt
			d.yaw = lerp_angle(d.yaw, atan2(way.x, way.y), minf(1.0, dt * 9.0))
			if way.length() <= step:
				d.p = goal
				d.state = "shake"
				d.t = randf_range(0.55, 0.9)
				Sfx.play("dig", Vector3(d.p.x, 0.4, d.p.y), 0.5, 0.1)
			else:
				# weaves around rocks
				var dir := way.normalized()
				for r in rocks:
					var off: Vector2 = d.p - Vector2(r[0], r[1])
					if off.length() < r[2] + 1.5 and off.dot(dir) < 0.0:
						var by := off.orthogonal().normalized()
						dir = (dir + by * signf(by.dot(dir) + 0.001) * 1.6).normalized()
				d.p += dir * step
				if trail_t <= 0.0:
					Fx.crumbs(Vector3(d.p.x, 0.3, d.p.y), Color("ffffff") if randf() < 0.6 else Color("cfa27a"))
				if rnd.phase == "play" and _stamped(d, racers, rnd):
					if d.snow:
						_burst(d, null, rnd)
						return
					d.state = "dizzy"
					d.t = 2.4
		"shake":
			if d.t <= 0.0:
				d.state = "up"
				d.t = randf_range(1.5, 2.6) * (0.75 if d.gold else 1.0)
				d.whistled = false
				var near := _nearest(d.p, racers)
				d.yaw = atan2(near.x - d.p.x, near.y - d.p.y)
				Sfx.play("pop", Vector3(d.p.x, 0.8, d.p.y), 0.5, 0.1, 1.3)
		"up", "dizzy":
			up = d.t > 0.0
			if d.state == "up" and up:
				var near := _nearest(d.p, racers)
				d.yaw = lerp_angle(d.yaw, atan2(near.x - d.p.x, near.y - d.p.y) + sin(now * 5.0 + d.from) * 0.5, minf(1.0, dt * 6.0))
				if near.distance_to(d.p) < 5.0 and not d.whistled:
					# one whistle, then it goes down sooner than planned
					d.whistled = true
					d.t = minf(d.t, randf_range(0.6, 1.0))
					Sfx.play("whistle_m", Vector3(d.p.x, 1.4, d.p.y), 0.75, 0.08, 1.2 if d.gold else 1.0)
			if rnd.phase == "play" and up and d.rise > 0.45 and _caught(d, racers, rnd):
				return
			if not up and d.rise <= 0.02:
				_send(d, racers)
	d.rise = move_toward(d.rise, 1.0 if up else 0.0, dt * (6.0 if up else 7.5))
	_draw(d)

func _nearest(p: Vector2, racers: Array) -> Vector2:
	var best := Vector2(0, 40)
	for c in racers:
		var q := Vector2(c.global_position.x, c.global_position.z)
		if q.distance_to(p) < best.distance_to(p):
			best = q
	return best

## Off to another burrow, rather one with nobody around.
func _send(d: Dictionary, racers: Array) -> void:
	d.state = "run"
	d.snow = layout == 2 and randf() < SNOWED
	d.gold = d.gold and not d.snow
	d.node.mesh = bodies[2 if d.snow else (1 if d.gold else 0)]
	var best := -INF
	for i in 4:
		var h := randi() % holes.size()
		if h == d.to or pack.any(func(o): return o != d and o.state != "gone" and o.to == h):
			continue
		var room: float = minf(9.0, _nearest(holes[h], racers).distance_to(holes[h])) - 0.35 * holes[h].distance_to(d.p) + randf() * 3.0
		if room > best:
			best = room
			d.from = d.to
			d.to = h
	if best == -INF:
		d.from = d.to
		d.to = (d.to + 1 + randi() % (holes.size() - 1)) % holes.size()

## Somebody comes down on the running bump.
func _stamped(d: Dictionary, racers: Array, rnd) -> bool:
	for c in racers:
		var p: Vector3 = c.global_position
		if c.linear_velocity.y < -2.0 and p.y < 1.75 and Vector2(p.x - d.p.x, p.z - d.p.y).length() < 1.35:
			c.linear_velocity.y = 7.0
			c.model.kick(-4.0)
			var at := Vector3(d.p.x, 0.4, d.p.y)
			Fx.impact(at, 0.8)
			Fx.ring(at, Color.WHITE, 2.8, 0.3)
			Sfx.play("bonk", at, 0.8 if c == rnd.watch else 0.4, 0.1)
			if c == rnd.watch:
				rnd.jolt("land", 0.6)
				rnd.announce.emit("+STAMP!", Mats.ORANGE)
			return true
	return false

func _caught(d: Dictionary, racers: Array, rnd) -> bool:
	var who: Contestant = null
	var near := INF
	for c in racers:
		if c.state == "tumble" or c.status != "active":
			continue
		var p: Vector3 = c.global_position
		var l: float = Vector2(p.x - d.p.x, p.z - d.p.y).length() - (0.5 if c.state == "dive" else 0.0)
		if p.y < 2.6 and l < REACH and l < near:
			near = l
			who = c
	if who == null:
		return false
	if d.snow:
		_burst(d, who, rnd)
		return true
	var at := Vector3(d.p.x, 1.0, d.p.y)
	rnd.add_points(who, 3 if d.gold else 1)
	Sfx.play("whistle_m", at, 0.8, 0.08, 1.5)
	Fx.confetti(at, 16 if d.gold else 8, 1.8)
	who.model.kick(3.0)
	d.state = "gone"
	d.t = randf_range(0.8, 1.6)
	d.rise = 0.0
	d.to = randi() % holes.size()
	d.p = holes[d.to]
	d.node.visible = false
	d.bump.visible = false
	return true

## Only snow: it falls to pieces, and whoever grabbed it sits down.
func _burst(d: Dictionary, who: Contestant, rnd) -> void:
	var at := Vector3(d.p.x, 1.0, d.p.y)
	for i in 5:
		Fx.crumbs(at + Vector3(randf_range(-0.5, 0.5), randf_range(-0.5, 0.6), randf_range(-0.5, 0.5)), Color.WHITE)
	Fx.puff(at, 16)
	Sfx.play("splat", at, 0.9, 0.08, 0.8)
	if who:
		var away := Vector3(who.global_position.x - d.p.x, 0, who.global_position.z - d.p.y)
		who.knock((away.normalized() if away.length() > 0.1 else Vector3.BACK) * 6.5 + Vector3(0, 4.5, 0))
		if who == rnd.watch:
			rnd.jolt("hit", 0.6)
			rnd.announce.emit("+ONLY SNOW!", Mats.BLUE)
	d.state = "gone"
	d.t = randf_range(0.8, 1.6)
	d.rise = 0.0
	d.to = randi() % holes.size()
	d.p = holes[d.to]
	d.node.visible = false
	d.bump.visible = false

func _draw(d: Dictionary) -> void:
	var n: MeshInstance3D = d.node
	var b: MeshInstance3D = d.bump
	var at := Vector3(d.p.x, 0, d.p.y)
	n.visible = d.rise > 0.02
	if n.visible:
		var size := 1.14 if d.gold else 1.0
		var pop: float = 1.0 + 0.16 * sin(minf(1.0, d.rise) * PI)
		var tip := sin(now * 9.0) * 0.28 if d.state == "dizzy" else 0.0
		n.transform = Transform3D(Basis(Vector3.UP, d.yaw + (now * 5.0 if d.state == "dizzy" else 0.0)) * Basis(Vector3.BACK, tip) * Basis.from_scale(Vector3(size / pop, size * pop, size / pop)), at + Vector3(0, -2.2 * (1.0 - d.rise), 0))
	b.visible = d.state in ["run", "shake"]
	if b.visible:
		var shake := 0.0 if d.state == "run" else 1.0
		var hop := absf(sin(now * (14.0 if shake == 0.0 else 30.0) + d.from))
		b.transform = Transform3D(Basis(Vector3.UP, d.yaw) * Basis.from_scale(Vector3(1.0 + 0.12 * hop, 0.85 + 0.3 * hop, 1.0)), at + Vector3(sin(now * 41.0) * 0.07 * shake, 0.02, cos(now * 37.0) * 0.07 * shake))

# ---------------------------------------------------------------- the bots

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	var c: Contestant = b.c
	var p := c.global_position
	var me := Vector2(p.x, p.z)
	b.memo.hold = b.memo.get("hold", 0.0) - dt
	if layout == 1:
		return _intercept(b, me, p, dt, t, think)
	var mine: int = b.memo.get("one", -1)
	if think and (mine < 0 or pack[mine].state == "gone" or b.memo.hold <= 0.0):
		var cost := INF
		mine = -1
		for i in pack.size():
			var d: Dictionary = pack[i]
			if d.state == "gone":
				continue
			var goal: Vector2 = holes[d.to] if d.state == "run" else d.p
			var far: float = me.distance_to(goal) * (0.75 if d.gold else 1.0) + randf() * 8.0 * (1.15 - b.p.skill)
			if d.state in ["up", "dizzy"] and me.distance_to(goal) > d.t * 8.0 + 1.0:
				far += 8.0          # too late for that one
			if d.snow and d.rise > 0.3 and randf() < 0.55 + 0.4 * b.p.skill:
				far += 40.0         # the carrot gives it away
			if far < cost:
				cost = far
				mine = i
		b.memo.one = mine
		b.memo.hold = randf_range(0.7, 1.8)
	if mine < 0:
		return b.idle_around(dt, finish_area)
	var d: Dictionary = pack[mine]
	if think and d.snow and d.rise > 0.3 and randf() < 0.12 + 0.3 * b.p.skill:
		b.memo.one = -1
		return (me - d.p).normalized() * 0.6
	var goal: Vector2 = holes[d.to] if d.state == "run" else d.p
	var far: float = me.distance_to(goal)
	if d.state == "run" and me.distance_to(d.p) < 4.0 and b.p.skill > 0.45:
		# close to the running bump: jump on it
		goal = d.p + (holes[d.to] - d.p).normalized() * 2.6
		if think and c.grounded and me.distance_to(goal) < 2.4 and randf() < 0.3:
			b.jump()
	elif d.state in ["run", "shake"] and far < 2.4:
		# wait a step beside the burrow
		return Vector2.ZERO if far > 1.6 else (me - goal).normalized() * 0.4
	elif think and d.state in ["up", "dizzy"] and far < 3.2 and far > 1.4 and c.grounded and randf() < 0.2 + 0.4 * b.p.dive and goal.length() < HALF - 3.5:
		c.input.dive = true
	var m: Vector2 = b.seek(goal.x, goal.y, b.p.speed)
	for r in rocks:
		var off := me - Vector2(r[0], r[1])
		if off.length() < r[2] + 1.3 and off.dot(m) < 0.0:
			var by := off.orthogonal().normalized()
			m = by * signf(by.dot(m) + 0.001) * m.length()
	if think:
		b.hop(m, t)
	return m

## Sledging Day: where can a sledge be met? Go there, and out of the way of the snowballs.
func _intercept(b, me: Vector2, p: Vector3, dt: float, t: float, think: bool) -> Vector2:
	var mine: int = b.memo.get("one", -1)
	if not b.memo.has("deep"):
		b.memo.deep = randf_range(-6.0, 15.0)          # everybody has their own height to wait at
	if think and (mine < 0 or sleds[mine].gone or b.memo.hold <= 0.0 or sled_at(sleds[mine], sleds[mine].s).y > me.y + 2.0):
		mine = -1
		var cost := INF
		for i in sleds.size():
			var d: Dictionary = sleds[i]
			if d.gone:
				continue
			for j in range(1, 9):
				var tau := 0.28 * j
				var at := sled_at(d, d.s + d.v * tau)
				if at.y > HILL - 1.5:
					break
				if at.y < ICE_Z + 1.0:
					continue
				if me.distance_to(at) < 7.6 * tau + 0.9:
					var k: float = tau * 6.0 + absf(at.y - b.memo.deep) * 0.8 + randf() * 8.0 * (1.15 - b.p.skill) - (4.0 if d.gold else 0.0)
					if k < cost:
						cost = k
						mine = i
					break
		b.memo.one = mine
		b.memo.hold = randf_range(0.8, 2.0)
	if mine < 0:
		return b.idle_around(dt, {"x": [-13.0, 13.0], "z": [b.memo.deep - 2.0, b.memo.deep + 2.0]})
	var d: Dictionary = sleds[mine]
	var goal := sled_at(d, d.s)
	for j in 9:
		var at := sled_at(d, d.s + d.v * 0.22 * j)
		goal = at
		if me.distance_to(at) < 7.6 * 0.22 * j + 0.7:
			break
	goal.y = clampf(goal.y, ICE_Z + 1.0, HILL - 1.6)
	if think and b.c.grounded and me.distance_to(sled_at(d, d.s)) < 2.8 and randf() < 0.12 * b.p.dive and me.y < HILL - 6.0:
		b.c.input.dive = true
	var m: Vector2 = b.seek(goal.x, goal.y, b.p.speed)
	for r in rocks:
		var off := me - Vector2(r[0], r[1])
		if off.length() < r[2] + 1.3 and off.dot(m) < 0.0:
			var by := off.orthogonal().normalized()
			m = by * signf(by.dot(m) + 0.001) * m.length()
	if think:
		var hz: Dictionary = b.hazard_check(p, m.normalized() if m.length() > 0.1 else Vector2.ZERO, 8.0 * m.length(), t)
		b.memo.dodge = 0.35 if hz.t >= 0.0 and hz.t < 0.65 and randf() < 0.3 + 0.7 * b.p.skill else b.memo.get("dodge", 0.0) - 0.1
		if b.memo.dodge > 0.3:
			b.memo.side = 1.0 if randf() < 0.5 else -1.0
			for h in kit.hazards:
				var c3: Vector3 = h.motion.call(t).origin
				if Vector2(c3.x, c3.z).distance_to(me) < 6.0:
					b.memo.side = signf(me.x - c3.x + 0.001)
	return Vector2(b.memo.side, 0.0) if b.memo.get("dodge", 0.0) > 0.0 else m
