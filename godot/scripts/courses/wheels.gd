extends Course
## Final race over the funfair, up to the moon. First on the golden pad wins. Three layouts, see Courses.LAYOUTS: each
## has its own wheels, rows of teacups and swing boats. The first one: up a big wheel, across the spinning teacups, over
## a small wheel that turns against you, past the swing boat and up the giant wheel.

const HALF_W := 5.6
const DECK := 0.9                                # thickness of a gondola's floor
## The three sizes of wheel: radius, gondolas, half their length. They fit the models in giants.glb.
const SIZES := [[10.0, 12, 1.75], [6.0, 8, 1.5], [15.0, 16, 1.9]]
const HUBS := [4.0, 3.0, 14.0]                   # so high above the water their legs were made
const CUP_X := 3.7
const CUP_R := 3.1
const SWING_L := 8.6
const SWING_UP := 10.2                           # the pivot of a swing boat above its deck

var layout_z := -9.0
## "z", "y": the hub. "size", "r", "n", "l": see SIZES. "w": turning speed (> 0 lifts the near side),
## "near": edge of the deck you come from, "far": edge of the deck you leave to, "from", "to": their heights
var wheels: Array = []
## Rows of two teacups: { "rows": [[z, y]], "from", "to": edges of the decks before and behind, "low", "high": their heights }
var cups: Array = []
var boats: Array = []            # swing boats: [pivot, phase]
var decks: Array = []            # [from z, to z, height, tint]
var goal := Vector3.ZERO
var riders := {}                  # gondola body -> [wheel, number]
var saucers := {}                # teacup body -> [group, row, side]

func _init() -> void:
	mode = "race"
	kill_y = -8.0
	sea_y = -12.0
	time_limit = 180.0
	custom_ai = true

func arrange() -> void:
	checkpoints = []
	nav = [{"p": Vector3(0, 0, -7.0), "w": 4.0}]
	match layout:
		1:
			# the giant wheel comes first, then swing boats on every deck, and a small wheel that turns against you
			_deck(17.0, 0.0, "pink", [8.5])
			_wheel_next(2, 0.26, 5.0, 13.0)
			_deck(18.0, 13.0, "mint", [5.6, 12.6])
			_wheel_next(1, -0.42, -5.0, 14.0)
			_deck(13.4, 14.0, "blue", [6.7])
			_wheel_next(0, 0.36, 4.0, 22.0)
		2:
			# two long rows of teacups, the first one climbs
			_deck(4.0, 0.0, "pink")
			_cups_next(5, 0.7, 3.5)
			_deck(8.0, 3.5, "blue")
			_wheel_next(0, 0.36, 4.0, 11.5)
			_deck(5.0, 11.5, "mint")
			_cups_next(4, 0.0, 11.5)
			_deck(13.4, 11.5, "lilac", [6.7])
			_wheel_next(1, 0.5, 2.5, 16.5)
		_:
			_deck(15.0, 0.0, "pink")
			_wheel_next(0, 0.34, 4.0, 8.0)
			_deck(6.0, 8.0, "blue")
			_cups_next(3, 0.0, 8.0)
			_deck(6.0, 8.0, "mint")
			_wheel_next(1, -0.42, -5.0, 9.0)
			_deck(13.4, 9.0, "lilac", [6.7])
			_wheel_next(2, 0.27, 5.0, 22.0)
	goal = Vector3(0, wheels[-1].to, layout_z - 4.0)
	finish_z = goal.z
	nav.append_array([
		{"p": goal + Vector3(0, 0, 2.6), "w": 1.5},
		{"p": goal + Vector3(0, 0.6, 0), "w": 0.3, "final": true},
		{"p": goal + Vector3(0, 0.6, -0.6), "w": 0.2},
	])

## A floor on the way. Whoever falls behind it comes back to it; every swing boat sweeps across it so far from its edge.
func _deck(long: float, y: float, tint: String, swings := []) -> void:
	var from := layout_z
	layout_z -= long
	decks.append([from, layout_z, y, tint])
	if from < -10.0:
		checkpoints.append({"test": func(p: Vector3) -> bool: return p.z < from and p.y > y - 1.0, "spawn": {"x": [-5, 5], "y": y + 1.2, "z": [from - 1.0, from - minf(3.2, long - 1.2)]}})
	for d in swings:
		boats.append([Vector3(0, y + SWING_UP, from - d), boats.size() * 1.9])
		nav.append({"p": Vector3(0, y, from - d + 3.4), "w": 4.0})
		if long - d > 5.0:
			# past the first of two boats there is a quiet strip, then the next one
			checkpoints.append({"test": func(p: Vector3) -> bool: return p.z < from - d - 3.0 and p.y > y - 1.0, "spawn": {"x": [-5, 5], "y": y + 1.2, "z": [from - d - 3.2, from - d - 4.2]}})
	nav.append({"p": Vector3(0, y, layout_z + 1.0), "w": 4.0})

## The next wheel. up: how far its hub lies above the deck in front of it.
func _wheel_next(size: int, w: float, up: float, to: float) -> void:
	var q: Array = SIZES[size]
	var from: float = decks[-1][2]
	var half: float = q[0] + q[2] + (0.4 if size == 2 else 0.3)
	wheels.append({"size": size, "z": layout_z - half, "y": from + up, "r": q[0], "n": q[1], "l": q[2], "w": w, "near": layout_z, "far": layout_z - 2.0 * half, "from": from, "to": to})
	layout_z -= 2.0 * half

func _cups_next(rows: int, step: float, to: float) -> void:
	var y: float = decks[-1][2]
	var all := []
	for i in rows:
		all.append([layout_z - 4.3 - i * 7.6, y + step * (i + 1 if step else 0)])
	var end := layout_z - 4.3 - (rows - 1) * 7.6 - 4.4
	cups.append({"rows": all, "from": layout_z, "to": end, "low": y, "high": to})
	layout_z = end

func finish_test(p: Vector3) -> bool:
	return Vector2(p.x - goal.x, p.z - goal.z).length() < 2.4 and p.y > goal.y + 0.4

func progress(c) -> float:
	var p: Vector3 = c.global_position
	return -p.z + p.y * 0.6 - (absf(p.x) * 0.4 if p.z < goal.z + 4.6 else 0.0)

func spawns(n: int) -> Array:
	return Course.spawn_grid(n, 4.0, 12.0, 3.0, 1.2, 6)

func way() -> Array[Vector3]:
	var pts: Array[Vector3] = [Vector3(0, 0, 0)]
	for d in decks:
		pts.append(Vector3(0, d[2] + 1.0, (d[0] + d[1]) / 2.0))
	for q in wheels:
		pts.append(Vector3(0, q.y + q.r + 2.0, q.z))
	for c in cups:
		pts.append(Vector3(0, c.high + 1.0, (c.from + c.to) / 2.0))
	pts.append(goal)
	pts.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.z > b.z)
	return pts

## A shot of the first wheel, one of the cups and the boats, one of the last wheel, and the moon.
func sights() -> Array:
	var one: Dictionary = wheels[0]
	var last: Dictionary = wheels[-1]
	var mid: Dictionary = wheels[1] if wheels.size() > 2 else {}
	var a: float = cups[-1].from + 2.0 if not cups.is_empty() else mid.near + 10.0
	var h: float = cups[-1].high if not cups.is_empty() else mid.from
	var far: float = last.r + 5.0
	return [
		[Vector3(one.r + 17.0, one.y + 3.0, one.z + one.r + 20.0), Vector3(one.r + 14.0, one.y + 9.0, one.z + one.r + 6.0), Vector3(0, one.y, one.z), Vector3(0, one.y + 3.0, one.z - 8.0)],
		[Vector3(-21, h + 7.0, a - 6.0), Vector3(-19, h + 5.0, a - 28.0), Vector3(0, h - 1.0, a - 20.0), Vector3(0, h - 2.0, a - 40.0)],
		[Vector3(far + 11.0, last.y + 6.0, last.z + far + 6.0), Vector3(far, last.y + 16.0, last.z + 2.0), Vector3(0, last.y - 1.0, last.z), Vector3(0, last.y + 8.0, last.far)],
		[goal + Vector3(7, 5, 12.6), goal + Vector3(4, 3, 9.6), goal + Vector3(0, 0.8, 0), goal + Vector3(0, 0.6, 0)],
	]

# ---------------------------------------------------------------- the wheels

func angle(w: int, i: int, t: float) -> float:
	var q: Dictionary = wheels[w]
	return t * q.w + TAU * i / q.n

## Middle of a gondola's floor.
func seat_at(w: int, i: int, t: float) -> Vector3:
	var q: Dictionary = wheels[w]
	var a := angle(w, i, t)
	return Vector3(0, q.y + sin(a) * q.r, q.z + cos(a) * q.r)

func build(k: Kit, _round) -> void:
	start_area(k, 18, 18, 0)
	for d in decks:
		var t: Array = Track.TINTS[d[3]]
		k.plat(Vector3(0, d[2] - 0.5, (d[0] + d[1]) / 2.0), Vector3(15, 1, d[0] - d[1]), t[0], t[1], t[2])
		k.pillar(Vector3(0, 0, (d[0] + d[1]) / 2.0), 2.2, d[2] - 1.0, -22, t[2])
	if layout == 0:
		k.sweeper(Vector3(0, 0, -15.5), 7.0, 0.62, Callable(), 1.5, 0.0, 2, 0.38, Mats.RED, 8.0, true, false, true, 2.0)
	for w in wheels.size():
		_wheel(k, w)
	var tones := [Mats.EDGE, Mats.MINT, Mats.YELLOW, Mats.BLUE, Mats.PURPLE, Mats.ORANGE]
	for g in cups.size():
		for i in cups[g].rows.size():
			for s in [-1.0, 1.0]:
				_teacup(k, Vector3(s * CUP_X, cups[g].rows[i][1], cups[g].rows[i][0]), s * (1.0 if (i + g) % 2 == 0 else -1.0) * (0.62 + 0.18 * g), [g, i, int(s > 0)], tones[(i * 2 + int(s > 0)) % 6])
	for b in boats:
		_swing(k, b[0], b[1])
	_moon(k)
	finish_area = {"x": [-1.5, 1.5], "z": [goal.z - 1.4, goal.z + 1.4], "y": goal.y + 1.4}

func _wheel(k: Kit, w: int) -> void:
	var q: Dictionary = wheels[w]
	var hub := Vector3(0, q.y, q.z)
	var tint: Array = [[Mats.EDGE, Mats.YELLOW, Mats.BLUE], [Mats.ORANGE, Mats.MINT, Mats.YELLOW], [Mats.PURPLE, Mats.EDGE, Mats.MINT]][q.size]
	# two rims with spokes, joined by the axle; the gondolas hang between them
	var side := HALF_W + 0.5          # close enough that nobody gets a foot between rim and gondola
	var frame := []
	for s in [-1.0, 1.0]:
		var steps: int = q.n * 2
		for i in steps:
			var a: float = TAU * (i + 0.5) / steps
			var long: float = TAU * (q.r + 0.1) / steps + 0.2
			frame.append([Mats.rbox(Vector3(0.5, 0.62, long), 0.16), Transform3D(Basis(Vector3.RIGHT, -a - PI / 2.0), Vector3(s * side, sin(a) * (q.r + 0.1), cos(a) * (q.r + 0.1))), tint[0] if i % 2 else Color("fffaf0")])
		for i in range(0, q.n, 2):
			var a: float = TAU * i / q.n
			frame.append([Mats.tube(0.17, 0.17, q.r, 8), Transform3D(Basis(Vector3.RIGHT, -a + PI / 2.0), Vector3(s * side, sin(a) * q.r * 0.5, cos(a) * q.r * 0.5)), Color("fffaf0")])
		frame.append([Mats.ball(1.35 + 0.05 * q.r, 20), Transform3D(Basis.from_scale(Vector3(0.45, 1, 1)), Vector3(s * (side + 0.1), 0, 0)), tint[1]])
	frame.append([Mats.tube(0.5, 0.5, side * 2.0, 16), Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3.ZERO), tint[2]])
	# the list above is only the solid part; what one sees is made in tools/blender/world_giants.py
	var g := Node3D.new()
	for s in [-1.0, 1.0]:
		var rim := World.prop("giants", "wheel_rim_" + "abc"[q.size])
		rim.transform = Transform3D(Basis(Vector3.UP, 0.0 if s > 0.0 else PI), Vector3(s * side, 0, 0))
		g.add_child(rim)
	g.add_child(World.prop("giants", "wheel_axle", tint[2]))
	k.mover(g, k.fit(frame, Transform3D.IDENTITY, 0.6), func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.RIGHT, -t * q.w), hub))
	# legs outside the rims, two on each side
	var legs := []
	for s in [-1.0, 1.0]:
		for d in [-1.0, 1.0]:
			var top: Vector3 = hub + Vector3(s * (side + 1.25), 0, 0)
			var foot := Vector3(s * (side + 2.4), -22.0, q.z + d * (3.0 + q.r * 0.55))
			var along := foot - top
			var up := -along.normalized()
			var rot := Basis(Quaternion(Vector3.UP, up))
			legs.append([Mats.tube(0.42, 0.62, along.length(), 14), Transform3D(rot, (top + foot) / 2.0), tint[2]])
		legs.append([Mats.ball(0.95, 16), Transform3D(Basis(), hub + Vector3(s * (side + 1.25), 0, 0)), Color("fffaf0")])
		# the beam between them sits a third of the way down the legs as they were made; higher wheels have longer ones
		var more: float = hub.y - HUBS[q.size]
		var made: float = HUBS[q.size] + 22.0
		var down := 0.32 * made + more * (0.32 * made - 1.2) / (made - 1.2)
		var bar: Array = [-1.0, 1.0].map(func(d: float) -> Vector3: return hub + Vector3(s * (side + 1.62), -down, d * 0.32 * (3.0 + q.r * 0.55)))
		legs.append([Mats.tube(0.26, 0.26, bar[0].distance_to(bar[1]), 12), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), (bar[0] + bar[1]) / 2.0), tint[2]])
		var kind: String = "wheel_legs_" + "abc"[q.size]
		var stand := World.prop("giants", kind, Color.WHITE, null if absf(more) < 0.01 else World.pulled("giants", kind, Vector3(0, more, 0), Vector3(0, 1.2, 0), Vector3(0, made, 0)))
		stand.transform = Transform3D(Basis(Vector3.UP, 0.0 if s > 0.0 else PI), hub)
		k.root.add_child(stand)
		k.overhead.append(stand)
	k.solid(legs)
	var size := Vector3(HALF_W * 2.0, DECK, q.l * 2.0)
	for i in q.n:
		var n := Node3D.new()
		var c: Color = tint[i % 3]
		k._mesh(Mats.rbox(size, 0.28), Mats.relief("studs", c, 0.45), Transform3D(Basis(), Vector3(0, -DECK / 2.0, 0)), n)
		var under := World.prop("giants", "gondola", c)
		under.scale.z = q.l / 1.75
		n.add_child(under)
		var no: int = i
		var body := k.mover(n, [{"shape": k._box(size + Vector3(0, 0.3, 0)), "xf": Transform3D(Basis(), Vector3(0, -DECK / 2.0 - 0.15, 0))}], func(t: float) -> Transform3D: return Transform3D(Basis(), seat_at(w, no, t)))
		riders[body] = [w, i]

func _teacup(k: Kit, p: Vector3, speed: float, no: Array, c: Color) -> void:
	var cup := [[Mats.tube(0.72, 1.15, 1.15, 26), Transform3D(Basis(), Vector3(0, 0.57, 0))], [Mats.tube(1.22, 1.22, 0.2, 26), Transform3D(Basis(), Vector3(0, 1.2, 0))]]
	for at in [Vector2(1.18, 1.05), Vector2(1.42, 1.0), Vector2(1.52, 0.78), Vector2(1.4, 0.52), Vector2(1.12, 0.46)]:
		cup.append([Mats.ball(0.17, 8), Transform3D(Basis(), Vector3(at.x, at.y, 0))])          # the handle
	var g := Node3D.new()
	k.toy("teacup", Vector3.ZERO, c, g)
	var disc := CylinderShape3D.new()
	disc.radius = CUP_R
	disc.height = 1.0
	var body := k.mover(g, [{"shape": disc, "xf": Transform3D(Basis(), Vector3(0, -0.5, 0))}] + k.fit(cup, Transform3D.IDENTITY, 0.3), func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, t * speed), p))
	saucers[body] = no
	k.pillar(p, 0.8, p.y - 1.0, -22, c)

func swing_angle(t: float, phase := 0.0) -> float:
	return 0.95 * sin(t * 1.55 + phase)

## A swing boat that sweeps across a deck.
func _swing(k: Kit, top: Vector3, phase: float) -> void:
	var g := Node3D.new()
	var hull := []
	for i in 9:
		var u := (i - 4.0) / 4.0
		hull.append([Mats.ball(1.05 - 0.35 * u * u, 16), Transform3D(Basis.from_scale(Vector3(1.0, 0.85, 1.15)), Vector3(u * 3.0, -SWING_L + 0.9 * u * u, 0)), Mats.RED if i % 2 else Color("fffaf0")])
	for s in [-1.0, 1.0]:
		hull.append([Mats.ball(0.42, 12), Transform3D(Basis(), Vector3(s * 3.35, -SWING_L + 1.75, 0)), Mats.YELLOW])
	var rods := []
	for s in [-1.0, 1.0]:
		var foot := Vector3(s * 2.2, -SWING_L + 0.9, 0)
		rods.append([Mats.tube(0.13, 0.13, foot.length(), 8), Transform3D(Basis(Quaternion(Vector3.UP, -foot.normalized())), foot / 2.0), Color("e7e9f5")])
	rods.append([Mats.ball(0.55, 14), Transform3D(), Mats.YELLOW])
	k._mesh(Mats.toy_mesh(rods), Mats.paint(), Transform3D.IDENTITY, g)
	var boat := World.prop("giants", "swing_boat")
	boat.position.y = -SWING_L
	g.add_child(boat)
	var motion := func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.BACK, swing_angle(t, phase)), top)
	k.mover(g, k.fit(hull, Transform3D.IDENTITY, 0.8) + k.fit(rods, Transform3D.IDENTITY, 0.8), motion, {"power": 10.0, "up": 0.5})
	k.add_hazard(motion, [{"c": Vector3(0, -SWING_L + 0.3, 0), "h": Vector3(3.6, 1.0, 1.25)}], top, SWING_L + 6.0)
	var frame := []
	var post := maxf(24.0, top.y + 15.0)
	for s in [-1.0, 1.0]:
		frame.append([Mats.tube(0.4, 0.5, post, 14), Transform3D(Basis(), Vector3(s * 11.6, top.y - post / 2.0, top.z)), Mats.BLUE])
		frame.append([Mats.ball(0.7, 14), Transform3D(Basis(), Vector3(s * 11.6, top.y, top.z)), Mats.YELLOW])
	frame.append([Mats.tube(0.4, 0.4, 23.2, 14), Transform3D(Basis(Vector3.BACK, PI / 2.0), top), Mats.BLUE])
	k.overhead.append(k._mesh(Mats.toy_mesh(frame), Mats.paint()))
	k.solid(frame)

## The moon is a boat with a sleepy face; the golden pad lies in its lap.
func _moon(k: Kit) -> void:
	k.plat(goal + Vector3(0, -0.5, 0.2), Vector3(10, 1, 7.4), Color("fff5c9"), Color("ffe48a"), Mats.ORANGE)
	var gold := Color("ffe48f")
	var parts := []
	for i in 16:
		parts.append([_moon_slice(i / 16.0, (i + 1) / 16.0), Transform3D(Basis(), goal + Vector3(0, 4.3, 0)), gold])
	k.solid(parts, Transform3D.IDENTITY, false, 0.3)
	for q in [[-5.6, -3.4, 0.75], [5.2, -4.4, 0.55], [-7.9, 1.2, 0.5], [7.6, 0.4, 0.7], [4.2, -5.9, 0.35], [-4.1, -5.6, 0.4]]:
		var deep := _moon_depth(Vector2(q[0], q[1]))
		parts.append([Mats.ball(q[2], 14), Transform3D(Basis.from_scale(Vector3(1, 1, 0.18)), goal + Vector3(q[0], q[1] + 4.3, deep)), Color("f5c96a")])
	for s in [-1.0, 1.0]:
		for j in 5:
			var b := lerpf(-0.95, 0.95, j / 4.0)
			parts.append([Mats.ball(0.16, 8), Transform3D(Basis(), _on_moon(s * 1.35 + sin(b) * 0.55, -3.0 - cos(b) * 0.4)), Color("5a3a7a")])
		parts.append([Mats.ball(0.55, 14), Transform3D(Basis.from_scale(Vector3(1, 0.65, 0.4)), _on_moon(s * 2.4, -4.1)), Color("ffa9b8")])
	for j in 5:
		var b := lerpf(-0.8, 0.8, j / 4.0)
		parts.append([Mats.ball(0.13, 8), Transform3D(Basis(), _on_moon(sin(b) * 0.6, -4.1 - cos(b) * 0.3)), Color("5a3a7a")])
	k._mesh(Mats.toy_mesh(parts), Mats.paint())
	k.cyl_plat(goal + Vector3(0, 0.2, 0), 2.4, 0.4, Color("ffc83d"), Color("ffe48a"), Color("ffb300"))
	var ring := TorusMesh.new()
	ring.inner_radius = 2.3
	ring.outer_radius = 2.6
	k.soft(k._mesh(ring, Mats.mat(Color("ffd23f"), 0.25, 0.6, Color("ff9d00"), 0.6), Transform3D(Basis(), goal + Vector3(0, 0.42, 0))))
	# a star on a string over the pad
	var star := Node3D.new()
	k.root.add_child(star)
	k.soft(star)
	var gem := []
	for i in 5:
		var a := TAU * i / 5.0
		gem.append([Mats.tube(0.46, 0.0, 0.95, 10), Transform3D(Basis(Vector3.BACK, -a), Vector3(sin(a), cos(a), 0) * 0.62), Color("ffd23f")])
	gem.append([Mats.ball(0.56, 16), Transform3D(Basis.from_scale(Vector3(1, 1, 0.75)), Vector3.ZERO), Color("ffd23f")])
	k._mesh(Mats.toy_mesh(gem), Mats.mat(Color("ffd23f"), 0.25, 0.5, Color("ff9d00"), 0.7), Transform3D.IDENTITY, star)
	k.updaters.append(func(t: float, _dt: float) -> void:
		star.position = goal + Vector3(0, 3.3 + sin(t * 2.0) * 0.25, 0)
		star.rotation.y = t * 1.5)
	for s in [-1, 1]:
		k.balloon(goal + Vector3(s * 12, 3 + s, -2), [Mats.EDGE, Mats.BLUE][(s + 1) / 2])

const MOON := [11.0, 9.3, 4.5]          # outer circle, inner circle, how far the inner one sits above it
const MOON_A := 2.147                   # half the angle between the tips, seen from the middle

## Inner edge of the moon in direction a.
static func _moon_in(a: float) -> float:
	var up := sin(a)
	return up * MOON[2] + sqrt(MOON[1] * MOON[1] - MOON[2] * MOON[2] * (1.0 - up * up))

## Half the depth of the moon at a place on its face, 0 outside it.
static func _moon_depth(p: Vector2) -> float:
	var edge := _moon_in(p.angle())
	var half: float = (MOON[0] - edge) / 2.0
	var off: float = (p.length() - edge - half) / maxf(half, 0.01)
	return half * 0.82 * sqrt(maxf(0.0, 1.0 - off * off))

func _on_moon(x: float, y: float) -> Vector3:
	return goal + Vector3(x, y, _moon_depth(Vector2(x, y - 4.3)) + 0.02)

static func _moon_slice(from: float, to: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 4
	var segs := 20
	for i in rows + 1:
		var a := -PI / 2.0 + lerpf(-MOON_A, MOON_A, lerpf(from, to, float(i) / rows))
		var e := Vector3(cos(a), sin(a), 0)
		var edge := _moon_in(a)
		var half: float = maxf(0.04, (MOON[0] - edge) / 2.0)
		for j in segs + 1:
			var f := TAU * j / segs
			st.set_normal((e * cos(f) + Vector3.BACK * sin(f) / 0.82).normalized())
			st.add_vertex(e * (edge + half + cos(f) * half) + Vector3.BACK * sin(f) * half * 0.82)
	for i in rows:
		for j in segs:
			var q := i * (segs + 1) + j
			for v in [q, q + 1, q + segs + 1, q + 1, q + segs + 2, q + segs + 1]:
				st.add_index(v)
	return st.commit()

# ---------------------------------------------------------------- the bots

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	var p: Vector3 = b.c.global_position
	for w in wheels.size():
		var q: Dictionary = wheels[w]
		if p.z < q.near + 4.0 and p.z > q.far - 0.2:
			return _ride(b, w, p, t, think)
	b.memo.erase("go")
	for g in cups:
		if p.z < g.from + 3.1 and p.z > g.to - 0.4 and p.y > g.low - 4.0:
			return _over_cups(b, p, g)
	return b.race_think(dt, t, think)

## One wheel: wait for a gondola at the right height, step on, run on over the top as soon as the next one is in
## reach, and jump off on the other side.
func _ride(b, w: int, p: Vector3, t: float, think: bool) -> Vector2:
	var q: Dictionary = wheels[w]
	var c: Contestant = b.c
	if not b.memo.has("x") or b.memo.get("wheel", -1) != w:
		b.memo.wheel = w
		b.memo.x = randf_range(-HALF_W + 0.9, HALF_W - 0.9)
		b.memo.erase("go")
	var pace: float = b.p.speed
	var to_x := clampf((b.memo.x - p.x) * 0.3, -0.5, 0.5)
	if not c.grounded:
		return _aim(b, w, p, t) if b.memo.has("go") else Vector2(to_x, -0.4)
	var here: Array = riders.get(c.ground_collider, [])
	var edge: float = q.near
	var level: float = q.from
	if not here.is_empty():
		var g := seat_at(here[0], here[1], t)
		edge = g.z - q.l
		level = g.y
	elif p.z < q.far:
		return Vector2(to_x, -pace)
	if think:
		b.memo.erase("go")
		# how well a racer judges the height
		if not b.memo.has("eye"):
			b.memo.eye = b.gauss() * (1.15 - b.p.skill) * 0.9
		var soon := t + 0.45
		if not here.is_empty():
			var out: float = edge - q.far
			var climb: float = q.to - seat_at(w, here[1], t + 0.12).y + b.memo.eye * 0.5
			if out < 3.6 and climb < 1.1:
				b.memo.go = -1
		if not b.memo.has("go"):
			var best := 9.0
			for i in q.n:
				if not here.is_empty() and here[1] == i:
					continue
				var g := seat_at(w, i, soon)
				if g.z > (p.z if here.is_empty() else edge + q.l) - 1.0:
					continue
				var gap: float = edge - (g.z + q.l)
				var up: float = g.y - level + b.memo.eye * 0.5
				if gap < 3.4 and gap > -1.4 and up < 1.05 and up > -2.6 and gap + absf(up) < best:
					# not one that is about to dive under the far side, unless there is nothing else
					best = gap + absf(up)
					b.memo.go = i
	if not b.memo.has("go"):
		# nothing in reach: stand ready, a step from the edge
		var stand: float = edge + (1.5 if here.is_empty() else q.l * 0.8)
		return Vector2(to_x, clampf((stand - p.z) * 0.8, -1.0, 1.0) * pace)
	if p.z < edge + 0.55 and randf() > b.p.mistake * 0.4:
		b.jump()
		b.memo.erase("eye")
	return Vector2(to_x * 0.6, -1.0).limit_length(1.0) * pace

## In the air: land on the middle of the gondola, or well on the deck behind the wheel.
func _aim(b, w: int, p: Vector3, t: float) -> Vector2:
	var q: Dictionary = wheels[w]
	var v: Vector3 = b.c.linear_velocity
	var aim := Vector3(0, q.to, q.far - 1.6)
	var left := 0.3
	for i in 2:
		if b.memo.go >= 0:
			aim = seat_at(w, b.memo.go, t + left)
		left = clampf((v.y + sqrt(maxf(0.0, v.y * v.y + 60.0 * (p.y - 0.85 - aim.y)))) / 30.0, 0.05, 1.2)
	return Vector2(clampf((b.memo.x - p.x) * 0.3, -0.4, 0.4), clampf((aim.z - p.z - v.z * left) * 0.9, -1.0, 1.0))

## The teacups: around the cup on the shorter side, then a hop onto the next saucer.
func _over_cups(b, p: Vector3, g: Dictionary) -> Vector2:
	var c: Contestant = b.c
	var pace: float = b.p.speed
	if not b.memo.has("cup"):
		b.memo.cup = CUP_X * (1.0 if p.x > 0.0 else -1.0) if randf() < 0.75 else CUP_X * (1.0 if randf() < 0.5 else -1.0)
	var row := 0                    # the saucer to reach next
	while row < g.rows.size() and p.z < g.rows[row][0] + CUP_R + 0.2:
		row += 1
	var next: float = g.rows[row][0] + 2.2 if row < g.rows.size() else g.to - 1.4
	var level: float = g.rows[row][1] if row < g.rows.size() else g.high
	var aim := Vector2(b.memo.cup, next)
	if not c.grounded:
		var v := c.linear_velocity
		var left := clampf((v.y + sqrt(maxf(0.0, v.y * v.y + 60.0 * (p.y - 0.85 - level)))) / 30.0, 0.05, 1.0)
		return ((aim - Vector2(p.x + v.x * left, p.z + v.z * left)) * 0.9).limit_length(1.0)
	var m: Vector2
	if not saucers.has(c.ground_collider):
		if p.z < g.to:
			return Vector2(0, -pace)
		m = Vector2(clampf((aim.x - p.x) * 0.5, -1.0, 1.0), -1.0 if absf(aim.x - p.x) < 1.6 or p.z > g.from + 1.5 else 0.0).limit_length(1.0) * pace
		if p.z < g.from + 0.6 and absf(aim.x - p.x) < 1.8:
			b.jump()
		return m
	var no: Array = saucers[c.ground_collider]
	var hub := Vector2(CUP_X * (1.0 if no[2] else -1.0), cups[no[0]].rows[no[1]][0])
	var off := Vector2(p.x, p.z) - hub
	# where to leave the saucer: on the side of the next one
	var gate := hub + (aim - hub).normalized() * (CUP_R - 0.35)
	var way_out := gate - Vector2(p.x, p.z)
	var k := clampf(-off.dot(way_out) / maxf(way_out.length_squared(), 0.01), 0.0, 1.0)
	if (off + way_out * k).length() < 1.75:
		# the cup is in the way: walk around it
		var turn := signf(off.cross(gate - hub))
		if absf(off.angle_to(gate - hub)) > 2.6:
			turn = 1.0 if c.cid % 2 else -1.0
		way_out = off.orthogonal().normalized() * -turn + off.normalized() * (2.15 - off.length())
	elif way_out.length() < 0.75 or off.length() > CUP_R - 0.25:
		b.jump()
		way_out = aim - Vector2(p.x, p.z)
	m = way_out.normalized() * pace
	return (m - Vector2(c.ground_vel.x, c.ground_vel.z) / 8.2 * (0.4 + 0.6 * b.p.skill)).limit_length(1.0)
