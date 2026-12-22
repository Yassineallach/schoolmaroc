extends Course
## Final: a giant clock face. The big hand points at the hour that drops next, the red second hand sweeps the floor.

const HUB := 3.2
const MID := 8.2
const RIM := 13.0

var tiles: Array = []         # [hour][ring]: { "h", "ring", "state", "t", "node", "mat", "base", "shape", "y", "last" }
var hand: Node3D
var hand_a := 0.0
var hand_goal := 0.0
var next_strike := 1.6
var strikes := 0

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

func build(k: Kit, _round) -> void:
	var cols := [[Color("ffe9a8"), Color("fff7dd")], [Color("ffb7d8"), Color("ffd9ec")]]
	for h in 12:
		var pair := []
		for ring in 2:
			var r0 := HUB if ring == 0 else MID + 0.06
			var r1 := MID - 0.06 if ring == 0 else RIM
			var node := Node3D.new()
			k.root.add_child(node)
			var m := Mats.toy()
			var base: Color = cols[ring][h % 2]
			m.albedo_color = base
			m.roughness = 0.45
			k._mesh(_wedge(h, r0, r1), m, Transform3D.IDENTITY, node)
			var body := StaticBody3D.new()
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
				l.modulate = Color("6a3fd0")
				l.transform = Transform3D(Basis(Vector3.UP, -angle_of(h)) * Basis(Vector3.RIGHT, -PI / 2), spot(h, 10.9) + Vector3(0, 0.03, 0))
				node.add_child(l)
			pair.append(tile)
		tiles.append(pair)
	# the clock works in the middle
	# (low enough to look over it from the other side)
	var tower := [[Mats.tube(HUB - 0.1, HUB - 0.6, 1.3, 36), Transform3D(Basis(), Vector3(0, 0.65, 0)), Mats.PURPLE], [Mats.tube(HUB, HUB - 0.05, 0.4, 36), Transform3D(Basis(), Vector3(0, 0.2, 0)), Mats.YELLOW],
		[Mats.tube(HUB - 0.5, HUB - 0.5, 0.25, 36), Transform3D(Basis(), Vector3(0, 1.35, 0)), Mats.YELLOW], [Mats.ball(1.5, 24), Transform3D(Basis.from_scale(Vector3(1, 0.5, 1)), Vector3(0, 1.45, 0)), Mats.EDGE], [Mats.ball(0.36), Transform3D(Basis(), Vector3(0, 2.4, 0)), Mats.YELLOW]]
	k._mesh(Mats.toy_mesh(tower), Mats.paint())
	var cyl := CylinderShape3D.new()
	cyl.radius = HUB - 0.15
	cyl.height = 9.0
	var core := StaticBody3D.new()
	core.collision_layer = Kit.L_OBST          # much taller than it looks: nobody can sit out the round on top
	core.collision_mask = 0
	core.set_meta("no_climb", true)
	k.root.add_child(core)
	k._add_shape(core, cyl, Transform3D(Basis(), Vector3(0, 0.2, 0)))
	hand = Node3D.new()
	hand.position.y = 2.05
	k.root.add_child(hand)
	var tip := PrismMesh.new()
	tip.size = Vector3(2.4, 2.4, 0.3)
	k._mesh(Mats.toy_mesh([[Mats.rbox(Vector3(0.8, 0.3, 7.6), 0.14), Transform3D(Basis(), Vector3(0, 0, -5.0)), Color("6a3fd0")], [tip, Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 0, -9.7)), Color("6a3fd0")]]), Mats.paint(), Transform3D.IDENTITY, hand)
	k.sweeper(Vector3.ZERO, RIM, 0.55, func(t: float) -> float: return -(0.75 * t + 0.0042 * t * t), 1.0, 0.0, 1, 0.36, Mats.RED, 6.5, true, false, false)
	k.pillar(Vector3.ZERO, 2.2, -1, -22, Mats.PURPLE)
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		k.balloon(Vector3(cos(a) * 21, 7 + i % 2, sin(a) * 21), [Mats.EDGE, Mats.YELLOW, Mats.BLUE, Mats.MINT][i % 4])
	for s in [-1, 1]:
		k.bleachers(Vector3(0, -2, s * 21), 0.0 if s < 0 else PI, 22)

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
	if kind < 0.45 or play < 8.0:
		hits = [tiles[h][0], tiles[h][1]]
	elif kind < 0.75:
		var ring := randi() % 2
		var wide := 1 if play < 30.0 else 2
		for d in range(-wide, wide + 1):
			hits.append(tiles[posmod(h + d, 12)][ring])
	else:
		for o in [0, 6]:
			hits.append_array(tiles[posmod(h + o, 12)])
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

func update(_t: float, dt: float, rnd) -> void:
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
						Sfx.play("crack", spot(tile.h, 9.0), 0.8)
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

static func hour_at(p: Vector3) -> int:
	return posmod(roundi(atan2(p.x, -p.z) / TAU * 12.0), 12)

static func _worth(tile: Dictionary) -> float:
	match tile.state:
		"idle": return 0.0
		"rise": return 3.0
		"warn": return 7.0
		_: return 14.0

## The best floor within reach. A single missing piece can be jumped, two in a row cannot.
func _choose(b, p: Vector3) -> Vector3:
	var h := hour_at(p)
	var r := Vector2(p.x, p.z).length()
	var best := p
	var cost := INF
	for way in [-1, 1]:
		var missing := 0
		for d in 5:
			if d == 0 and way > 0:
				continue
			var hh := posmod(h + d * way, 12)
			var open := false
			for ring in 2:
				var tile: Dictionary = tiles[hh][ring]
				if tile.state in ["idle", "warn"]:
					open = true
				var mid := 6.0 if ring == 0 else 10.0
				var k: float = _worth(tile) + d * 1.5 + absf(r - mid) * 0.25 + randf() * 2.4 * (1.2 - b.p.skill)
				k += 0.35 * _worth(tiles[posmod(hh + 1, 12)][ring]) + 0.35 * _worth(tiles[posmod(hh - 1, 12)][ring]) + 0.2 * _worth(tiles[hh][1 - ring])
				if k < cost:
					cost = k
					best = spot(hh + randf_range(-0.2, 0.2), mid + randf_range(-0.9, 0.9))
			missing = 0 if open else missing + 1
			if missing >= 2:
				break
	return best

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	var p: Vector3 = b.c.global_position
	b.memo.hold = b.memo.get("hold", 0.0) - dt
	if think:
		var here: Dictionary = tiles[hour_at(p)][0 if Vector2(p.x, p.z).length() < MID else 1]
		var danger: bool = here.state != "idle" and randf() < 0.18 + 0.5 * b.p.skill
		var goal_bad := false
		if b.target is Vector3:
			var g: Dictionary = tiles[hour_at(b.target)][0 if Vector2(b.target.x, b.target.z).length() < MID else 1]
			goal_bad = g.state in ["warn", "fall", "gone"] and randf() < 0.18 + 0.5 * b.p.skill
		if not (b.target is Vector3) or b.memo.hold <= 0.0 or goal_bad or (danger and b.memo.get("fled", 0.0) < t):
			b.target = _choose(b, p)
			b.memo.hold = randf_range(1.0, 2.6)
			b.memo.fled = t + 0.6
	if not (b.target is Vector3):
		return Vector2.ZERO
	# go round the tower, not through it
	var a := atan2(p.x, -p.z)
	var to := atan2(b.target.x, -b.target.z)
	var turn := wrapf(to - a, -PI, PI)
	var r := Vector2(p.x, p.z).length()
	var want_r := Vector2(b.target.x, b.target.z).length()
	var goal: Vector3 = b.target
	if absf(turn) > 0.35:
		var s := a + signf(turn) * 0.35
		var rr := lerpf(r, want_r, 0.4)
		goal = Vector3(sin(s) * rr, 0, -cos(s) * rr)
	var here2: Dictionary = tiles[hour_at(p)][0 if r < MID else 1]
	var m: Vector2 = b.seek(goal.x, goal.z, b.p.speed if here2.state != "idle" or absf(turn) > 0.35 else 0.55)
	if think:
		b.hop(m, t)
	return m
