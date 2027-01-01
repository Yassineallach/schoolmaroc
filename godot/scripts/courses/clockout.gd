extends Course
## Final: a giant clock face. The big hand points at the hour that drops next. Three layouts, see Courses.LAYOUTS:
## a red second hand that sweeps the floor, a pendulum that swings across it, and two rings of hours that turn.

const HUB := 3.2
const MID := 8.2
const RIM := 13.0
const HANG := 30.0                 # the pendulum: height of its pivot, length, how far it swings and how fast
const LONG := 28.1
const SWING := 0.47
const BEAT := 1.12
const BOB := 1.75
const CORE_LASTS := 42.0           # the middle of the pendulum clock goes as well in the end

var tiles: Array = []         # [hour][ring]: { "h", "ring", "state", "t", "node", "mat", "base", "shape", "y", "last" }
var hand: Node3D
var hand_a := 0.0
var hand_goal := 0.0
var next_strike := 1.6
var strikes := 0
var turn := [0.0, 0.0]             # how far each ring has turned, clockwise
var core := {}                     # the round piece in the middle of the pendulum clock
var bob_shadow: MeshInstance3D

func _init() -> void:
	mode = "survival"
	kill_y = -7.0
	sea_y = -11.0
	duration = 170.0
	custom_ai = true
	freeze_until_go = true
	flyover = [Vector3(0, 28, 32), Vector3(25, 14, 4), Vector3(0, 10, -25), Vector3(-21, 9, 0), Vector3(0, 11, 21)]
	finish_area = {"x": [-9.0, 9.0], "z": [5.0, 11.0]}

static func angle_of(h: float) -> float:
	return h * TAU / 12.0

## Twelve is at the far side, the hours run clockwise.
static func spot(h: float, r: float) -> Vector3:
	return Vector3(sin(angle_of(h)) * r, 0, -cos(angle_of(h)) * r)

## How far a ring has turned at this moment.
func turned(ring: int, t: float) -> float:
	return 0.0 if layout != 2 else (-(0.15 * t + 0.0008 * t * t) if ring else 0.22 * t + 0.0014 * t * t)

## Middle of the pendulum's weight.
func bob_at(t: float) -> Vector3:
	return _swinging(t) * Vector3(0, -LONG, 0)

func _swinging(t: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, t * 0.16 + 0.4) * Basis(Vector3.BACK, sin(t * BEAT) * SWING), Vector3(0, HANG, 0))

func build(k: Kit, _round) -> void:
	var rings := []
	if layout == 2:
		for ring in 2:
			rings.append(k.mover(Node3D.new(), [], func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, -turned(ring, t)), Vector3.ZERO)))
	var cols := [[Color("ff8a2b"), Color("ff6f2e")], [Color("5146c4"), Color("6a5cf0")]]
	for h in 12:
		var pair := []
		for ring in 2:
			var r0 := HUB if ring == 0 else MID + 0.06
			var r1 := MID - 0.06 if ring == 0 else RIM
			var node := Node3D.new()
			(rings[ring].get_child(0) if layout == 2 else k.root).add_child(node)
			var m := Mats.toy()
			var base: Color = cols[ring][h % 2]
			m.albedo_color = base
			m.roughness = 0.45
			k._mesh(_wedge(h, r0, r1), m, Transform3D.IDENTITY, node)
			var body: CollisionObject3D
			if layout == 2:
				body = rings[ring]
			else:
				body = StaticBody3D.new()
				body.collision_layer = Kit.L_WORLD
				body.collision_mask = 0
				k.root.add_child(body)
			var pts := PackedVector3Array()
			for j in 5:
				var a := h - 0.5 + j / 4.0
				for y in [0.0, -1.0]:
					pts.append(spot(a, r1) + Vector3(0, y, 0))
					if j == 0 or j == 4:
						pts.append(spot(a, r0) + Vector3(0, y, 0))
			var sh := ConvexPolygonShape3D.new()
			sh.points = pts
			var tile := {"h": h, "ring": ring, "state": "idle", "t": 0.0, "node": node, "mat": m, "base": base, "shape": k._add_shape(body, sh, Transform3D.IDENTITY), "last": false}
			if ring == 1:
				var l := Label3D.new()
				l.text = str(12 if h == 0 else h)
				l.font = Kit.title_font
				l.font_size = 260
				l.pixel_size = 0.011
				l.outline_size = 0
				l.modulate = Color.WHITE
				l.transform = Transform3D(Basis(Vector3.UP, -angle_of(h)) * Basis(Vector3.RIGHT, -PI / 2), spot(h, 10.9) + Vector3(0, 0.03, 0))
				node.add_child(l)
			pair.append(tile)
		tiles.append(pair)
	hand = Node3D.new()
	k.root.add_child(hand)
	k.soft(hand)
	if layout == 1:
		_pendulum(k)
	else:
		# the clock works in the middle
		# (low enough to look over it from the other side)
		var tower := [[Mats.tube(HUB, HUB - 0.5, 1.3, 36), Transform3D(Basis(), Vector3(0, 0.65, 0)), Mats.PURPLE], [Mats.tube(HUB + 0.03, HUB + 0.03, 0.4, 36), Transform3D(Basis(), Vector3(0, 0.2, 0)), Mats.YELLOW],
			[Mats.tube(HUB - 0.5, HUB - 0.5, 0.25, 36), Transform3D(Basis(), Vector3(0, 1.35, 0)), Mats.YELLOW], [Mats.ball(1.5, 24), Transform3D(Basis.from_scale(Vector3(1, 0.5, 1)), Vector3(0, 1.45, 0)), Mats.EDGE], [Mats.tube(0.46, 0.46, 0.8, 18), Transform3D(Basis(), Vector3(0, 2.42, 0)), Mats.YELLOW]]
		k.toy("clock_hub")
		k.solid(tower, Transform3D.IDENTITY, true)          # springy: nobody can sit out the round on top
		hand.position.y = 2.05
		k.toy("clock_hand", Vector3.ZERO, Color.WHITE, hand)
		var pace := 0.75 if layout == 0 else 0.5
		k.sweeper(Vector3.ZERO, RIM, 0.55, func(t: float) -> float: return -(pace * t + 0.0042 * t * t), 1.0, 0.0, 1, 0.36, Mats.RED, 6.5, true, false, false)
	k.pillar(Vector3.ZERO, 2.2, -1, -22, Mats.PURPLE)
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		k.mast(Vector3(cos(a) * 21, 7 + i % 2, sin(a) * 21), [Mats.EDGE, Mats.YELLOW, Mats.BLUE, Mats.MINT][i % 4])
	for s in [-1, 1]:
		k.bleachers(Vector3(0, -2, s * 21), 0.0 if s < 0 else PI, 22)

## The weight swings through the middle, a little further round each time. It is low there and high at the rim.
func _pendulum(k: Kit) -> void:
	# the middle is floor here, and the hand is painted on it
	var g := Node3D.new()
	k.root.add_child(g)
	var m := Mats.toy()
	m.albedo_color = Color("d9c8ff")
	m.roughness = 0.45
	var disc := CylinderMesh.new()
	disc.top_radius = HUB - 0.05
	disc.bottom_radius = HUB - 0.15
	disc.height = 0.95
	disc.radial_segments = 48
	k._mesh(disc, m, Transform3D(Basis(), Vector3(0, -0.475, 0)), g)
	var body := StaticBody3D.new()
	body.collision_layer = Kit.L_WORLD
	body.collision_mask = 0
	k.root.add_child(body)
	var sh := CylinderShape3D.new()
	sh.radius = HUB
	sh.height = 1.0
	core = {"state": "idle", "t": 0.0, "node": g, "mat": m, "base": m.albedo_color, "shape": k._add_shape(body, sh, Transform3D(Basis(), Vector3(0, -0.5, 0))), "last": true, "h": 0, "ring": 0}
	k.toy("clock_hand", Vector3.ZERO, Color.WHITE, hand).scale = Vector3(1.0, 0.16, 1.0)
	hand.position.y = 0.06
	# the weight on its rod, from a cloud high above the clock
	var swing := Node3D.new()
	swing.add_child(World.prop("finals", "bob"))
	swing.get_child(0).position.y = -LONG
	var rod := Trim.Heap.new()
	for i in 20:
		var from := -LONG + 2.0 + i * (LONG - 2.0) / 20.0
		var c := Mats.STEEL if i % 2 else Mats.NAVY
		Trim.puff(rod, func(u: float) -> Transform3D: return Transform3D(Basis(), Vector3(0, from + u * (LONG - 2.0) / 20.0, 0)), 0.13, 0.17, c, c)
	k._mesh(rod.mesh(), Mats.puff(), Transform3D.IDENTITY, swing)
	var ball := SphereShape3D.new()
	ball.radius = BOB
	var stick := CylinderShape3D.new()
	stick.radius = 0.16
	stick.height = LONG - BOB
	k.mover(swing, [{"shape": ball, "xf": Transform3D(Basis(), Vector3(0, -LONG, 0))}, {"shape": stick, "xf": Transform3D(Basis(), Vector3(0, -(LONG - BOB) / 2.0, 0))}], _swinging, {"power": 10.0, "up": 0.5})
	k.add_hazard(_swinging, [{"c": Vector3(0, -LONG, 0), "h": Vector3(BOB, BOB, BOB)}], Vector3.ZERO, RIM + 3.0)
	for q in [["cloud_a", Vector3(0, HANG + 1.0, 0)], ["cloud_b", Vector3(5, HANG + 2.5, -3)]]:
		var cloud := World.prop("common", q[0])
		var wide: float = 14.0 / cloud.mesh.get_aabb().size.x
		cloud.scale = Vector3.ONE * wide
		cloud.position = q[1]
		k.root.add_child(cloud)
		k.soft(cloud)
	# where it is right now, seen from above
	var spot_mesh := CylinderMesh.new()
	spot_mesh.top_radius = 1.5
	spot_mesh.bottom_radius = 1.5
	spot_mesh.height = 0.01
	bob_shadow = k._mesh(spot_mesh, Mats.glow(Color(0.25, 0.1, 0.4, 0.35)))
	bob_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	k.soft(bob_shadow)

func _wedge(h: int, r0: float, r1: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 6
	var gap := 0.012
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, nrm: Vector3) -> void:
		for v in [a, b, c, a, c, d]:
			st.set_normal(nrm)
			st.add_vertex(v)
	var down := Vector3(0, -0.9, 0)
	for i in n:
		var a0 := h - 0.5 + gap + (1.0 - 2.0 * gap) * i / n
		var a1 := h - 0.5 + gap + (1.0 - 2.0 * gap) * (i + 1) / n
		var i0 := spot(a0, r0)
		var i1 := spot(a1, r0)
		var o0 := spot(a0, r1)
		var o1 := spot(a1, r1)
		quad.call(i0, o0, o1, i1, Vector3.UP)
		quad.call(o0, o0 + down, o1 + down, o1, spot((a0 + a1) / 2, 1.0))
		quad.call(i1, i1 + down, i0 + down, i0, -spot((a0 + a1) / 2, 1.0))
		if i == 0:
			quad.call(i0, i0 + down, o0 + down, o0, spot(a0 - 3.0, 1.0))
		if i == n - 1:
			quad.call(o1, o1 + down, i1 + down, i1, spot(a1 + 3.0, 1.0))
	return st.commit()

func spawns(n: int) -> Array:
	var out := []
	for i in n:
		var a := 12.0 * i / n
		var r := 10.2 if i % 2 or n < 13 else 6.0
		out.append({"pos": spot(a, r) + Vector3(0, 1.2, 0), "yaw": atan2(-sin(angle_of(a)), cos(angle_of(a)))})
	out.shuffle()
	return out

## The hour of this ring that lies in this direction now, h counted from the top of the clock.
func hour_in(ring: int, h: float) -> int:
	return posmod(roundi(h - turn[ring] / TAU * 12.0), 12)

## A place on a piece, wherever its ring has carried it: off the middle by dh hours, r from the centre.
func place(tile: Dictionary, dh: float, r: float) -> Vector3:
	return spot(tile.h + dh + turn[tile.ring] / TAU * 12.0, r)

func _alive_tiles() -> Array:
	var out := []
	for pair in tiles:
		for tile in pair:
			if tile.state == "idle":
				out.append(tile)
	return out

## The clock strikes: one hour, a stretch of the inner or outer ring, or two hours opposite each other.
func _strike(play: float) -> void:
	strikes += 1
	var h := randi() % 12
	var hits := []
	var kind := randf()
	# in the pendulum clock the rim is safe from the weight, so it goes more often
	var edge := 0.68 if layout == 1 else 0.5
	if layout == 1 and play > CORE_LASTS and core.state == "idle":
		core.state = "warn"
		core.t = 0.0
	if kind < 0.45 or play < 8.0:
		hits = [tiles[hour_in(0, h)][0], tiles[hour_in(1, h)][1]]
	elif kind < 0.75:
		var ring := int(randf() < edge)
		var wide := 1 if play < 30.0 else 2
		for d in range(-wide, wide + 1):
			hits.append(tiles[hour_in(ring, h + d)][ring])
	else:
		for o in [0, 6]:
			for ring in 2:
				hits.append(tiles[hour_in(ring, h + o)][ring])
	hand_goal = hand_a + wrapf(angle_of(h) - hand_a, -PI, PI)
	for tile in hits:
		if tile.state == "idle":
			tile.state = "warn"
			tile.t = 0.0
			# after a while some of them never come back
			tile.last = randf() < clampf((play - 28.0) / 55.0, 0.0, 0.85)
	Sfx.play("tick", null, 1.0, 0.0, 0.8)
	if strikes % 4 == 0:
		Sfx.play("toll", null, 0.45, 0.02)

func update(t: float, dt: float, rnd) -> void:
	for ring in 2:
		turn[ring] = turned(ring, t)
	if bob_shadow:
		var at := bob_at(t)
		bob_shadow.position = Vector3(at.x, 0.03, at.z)
	hand_a = lerpf(hand_a, hand_goal, minf(1.0, dt * 9.0))
	hand.rotation.y = -hand_a
	var play: float = rnd.play_time
	if rnd.phase == "play":
		next_strike -= dt
		if next_strike <= 0.0:
			next_strike = maxf(0.8, 2.6 - play * 0.024)
			_strike(play)
	var warn := maxf(0.95, 2.0 - play * 0.012)
	for pair in tiles:
		for tile in pair:
			_age(tile, dt, warn)
	if not core.is_empty():
		_age(core, dt, 2.4)

func _age(tile: Dictionary, dt: float, warn: float) -> void:
	tile.t += dt
	var node: Node3D = tile.node
	match tile.state:
		"warn":
			var k := minf(1.0, tile.t / warn)
			tile.mat.albedo_color = tile.base.lerp(Color("ff3d6e"), 0.35 + 0.65 * k if fmod(tile.t, 0.28) < 0.18 else 0.2)
			node.position = Vector3(sin(tile.t * 61.0) * 0.05, -0.12 * k, 0)
			if tile.t > warn:
				tile.state = "fall"
				tile.t = 0.0
				tile.shape.set_deferred("disabled", true)
				Sfx.play("crack", place(tile, 0.0, 9.0), 0.8)
		"fall":
			node.position = Vector3(0, -0.12 - 9.0 * tile.t * tile.t, 0)
			if tile.t > 1.3:
				tile.state = "gone"
				tile.t = 0.0
				node.visible = false
		"gone":
			if tile.t > 3.0 and not tile.last:
				tile.state = "rise"
				tile.t = 0.0
				tile.mat.albedo_color = tile.base
				node.visible = true
		"rise":
			var k := minf(1.0, tile.t / 0.5)
			node.position = Vector3(0, -8.0 * (1.0 - ease(k, 0.4)), 0)
			if k >= 1.0:
				tile.state = "idle"
				tile.shape.set_deferred("disabled", false)

## The piece at or under this place.
func tile_at(p: Vector3) -> Dictionary:
	var ring := 0 if Vector2(p.x, p.z).length() < MID else 1
	return tiles[hour_in(ring, atan2(p.x, -p.z) / TAU * 12.0)][ring]

static func _worth(tile: Dictionary) -> float:
	match tile.state:
		"idle": return 0.0
		"rise": return 3.0
		"warn": return 7.0
		_: return 14.0

## The best floor within reach: [piece, hours off its middle, distance from the centre]. A single missing piece can be
## jumped, two in a row cannot.
func _choose(b, p: Vector3) -> Array:
	var h := atan2(p.x, -p.z) / TAU * 12.0
	var r := Vector2(p.x, p.z).length()
	var best := [tile_at(p), 0.0, clampf(r, 4.4, 11.8)]
	var cost := INF
	for way in [-1, 1]:
		var missing := 0
		for d in 5:
			if d == 0 and way > 0:
				continue
			var open := false
			for ring in 2:
				var hh := hour_in(ring, h + d * way)
				var tile: Dictionary = tiles[hh][ring]
				if tile.state in ["idle", "warn"]:
					open = true
				var mid := 6.0 if ring == 0 else 10.0
				var k: float = _worth(tile) + d * 1.5 + absf(r - mid) * 0.25 + randf() * 2.4 * (1.2 - b.p.skill)
				k += 0.35 * _worth(tiles[posmod(hh + 1, 12)][ring]) + 0.35 * _worth(tiles[posmod(hh - 1, 12)][ring]) + 0.2 * _worth(tiles[hour_in(1 - ring, h + d * way)][1 - ring])
				if layout == 1 and ring == 0:
					k += 2.2 * b.p.skill
				if k < cost:
					cost = k
					best = [tile, randf_range(-0.2, 0.2), mid + randf_range(-0.9, 0.9)]
			missing = 0 if open else missing + 1
			if missing >= 2:
				break
	return best

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	var p: Vector3 = b.c.global_position
	b.memo.hold = b.memo.get("hold", 0.0) - dt
	if think:
		var here := tile_at(p)
		var danger: bool = here.state != "idle" and randf() < 0.18 + 0.5 * b.p.skill
		var goal_bad: bool = b.memo.has("to") and b.memo.to[0].state in ["warn", "fall", "gone"] and randf() < 0.18 + 0.5 * b.p.skill
		if not b.memo.has("to") or b.memo.hold <= 0.0 or goal_bad or (danger and b.memo.get("fled", 0.0) < t):
			b.memo.to = _choose(b, p)
			b.memo.hold = randf_range(1.0, 2.6)
			b.memo.fled = t + 0.6
	if not b.memo.has("to"):
		return Vector2.ZERO
	var goal := place(b.memo.to[0], b.memo.to[1], b.memo.to[2])
	if layout == 1:
		var duck := _duck(b, p, t, think)
		if duck != Vector2.ZERO:
			return duck
	# go round the tower, not through it
	var a := atan2(p.x, -p.z)
	var to := atan2(goal.x, -goal.z)
	var turn_by := wrapf(to - a, -PI, PI)
	var r := Vector2(p.x, p.z).length()
	var want_r := Vector2(goal.x, goal.z).length()
	if absf(turn_by) > 0.35:
		var s := a + signf(turn_by) * 0.35
		var rr := lerpf(r, want_r, 0.4)
		goal = Vector3(sin(s) * rr, 0, -cos(s) * rr)
	var m: Vector2 = b.seek(goal.x, goal.z, b.p.speed if tile_at(p).state != "idle" or absf(turn_by) > 0.35 else 0.55)
	if think:
		b.hop(m, t)
	return m

## Out of the way of the pendulum: sideways, across the line it swings on.
func _duck(b, p: Vector3, t: float, think: bool) -> Vector2:
	if think:
		b.memo.erase("duck")
		for soon in [0.15, 0.35, 0.55, 0.8]:
			var at := bob_at(t + soon)
			var off := Vector2(p.x - at.x, p.z - at.z)
			if at.y - BOB < p.y + 0.9 and off.length() < BOB + 0.9 and randf() < 0.12 + 0.5 * b.p.skill:
				var ahead := bob_at(t + soon + 0.1) - at
				var line := Vector2(ahead.x, ahead.z).normalized()
				var side := off - line * off.dot(line)
				b.memo.duck = side.normalized() if side.length() > 0.05 else line.orthogonal()
				break
	return b.memo.get("duck", Vector2.ZERO) * b.p.speed
