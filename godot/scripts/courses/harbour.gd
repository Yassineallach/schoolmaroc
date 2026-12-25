extends Course
## Team round: three flags. The side with more racers inside a ring raises its flag and earns points as long as it flies.
## Layouts: three rings in a row, a harbour basin where the flag that counts double sails on a ferry, and a yard with the flags on
## top of stacked containers.

## x, z, radius, height, points a second
const PLACES := [
	[[-14.0, 0.0, 4.6, 0.0, 1], [0.0, 0.0, 4.8, 1.2, 2], [14.0, 0.0, 4.6, 0.0, 1]],
	[[0.0, -8.9, 3.3, 0.0, 1], [0.0, 0.0, 4.6, 0.0, 2], [0.0, 8.9, 3.3, 0.0, 1]],
	[[-13.0, 0.0, 3.6, 1.6, 1], [0.0, 0.0, 3.6, 3.2, 2], [13.0, 0.0, 3.6, 1.6, 1]]]
const QUAY := 5.3               # half the width of the basin
const SAIL := 13.4              # how far the ferry goes to each side
const STACK := 3.9              # half the side of a stack of containers
const CRANE_X := -2.1

var counts := [0, 0]
var sum := [0.0, 0.0]
var spots: Array = []         # { "pos", "r", "worth", "hold" (-1..1), "owner", "fill": [disc, disc], "flag", "ring" }
var signs := []
var helped := {}             # contestant id -> points won for the team

func _init() -> void:
	mode = "team"
	kill_y = -7.0
	sea_y = -11.0
	duration = 70.0
	custom_ai = true
	flyover = [Vector3(0, 26, 36), Vector3(30, 14, 6), Vector3(0, 11, -26), Vector3(-26, 10, 0), Vector3(0, 11, 24)]
	finish_area = {"x": [-14.0, 14.0], "z": [-9.0, 9.0]}

func arrange() -> void:
	freeze_until_go = layout == 1
	if layout == 1:
		finish_area = {"x": [-14.0, 14.0], "z": [6.6, 10.5]}
	elif layout == 2:
		finish_area = {"x": [-14.0, 14.0], "z": [7.5, 11.0]}

func build(k: Kit, _round) -> void:
	for s in [-1, 1]:
		k.bleachers(Vector3(0, -2, s * 19), 0.0 if s < 0 else PI, 28)
		k.balloon(Vector3(s * 25, 8, -6), G.COLORS.team_a if s < 0 else G.COLORS.team_b)
		k.balloon(Vector3(s * 25, 9, 6), G.COLORS.team_a if s < 0 else G.COLORS.team_b)
	var sign_maker: GDScript = load("res://scripts/courses/tussle.gd")
	for team in 2:
		signs.append(Mats.tex_mat(sign_maker._sign_tex(team), 0.55))
	match layout:
		0: _row(k)
		1: _basin(k)
		2: _yard(k)
	for i in 3:
		if layout != 1 or i != 1:
			_spot(k, PLACES[layout][i], k.root)
	if layout == 1:
		spots.insert(1, spots.pop_front())          # the ferry is the one in the middle

## Three rings in a row, the middle one on a round stage.
func _row(k: Kit) -> void:
	k.plat(Vector3(0, -0.5, 0), Vector3(44, 1, 24), Color("d8ecff"), Color("bcdcff"), Mats.BLUE)
	for s in [-1, 1]:
		k.pillar(Vector3(s * 13, 0, 0), 2.0, -1, -22, Mats.BLUE)
		k.sweeper(Vector3(s * 14, 0, 0), 5.6, 0.55, Callable(), 1.25 * s, 0.0, 1, 0.34, Mats.RED, 8.5, true, false, false)
		k.bounce_pad(Vector3(0, 0.05, s * 8.4), Vector2(4.2, 3.4), 13.0, Vector2(0, -s * 3.0))
		for x in [-7.0, 7.0]:
			k.wall(Vector3(x, 0.7, s * 8.6), Vector3(1.0, 1.4, 5.0), Mats.YELLOW)
	k.cyl_plat(Vector3(0, 0.6, 0), 4.8, 1.2, Color("fff0c4"), Color("ffe08a"), Mats.ORANGE, 40)

## Quays around a basin. The ferry with the double flag goes from one end to the other and back.
func _basin(k: Kit) -> void:
	for s in [-1, 1]:
		k.plat(Vector3(0, -0.5, s * (QUAY + 12.5) / 2.0), Vector3(44, 1, 12.5 - QUAY), Color("ffe9c9"), Color("ffd9a3"), Mats.ORANGE)
		k.plat(Vector3(s * 20.4, -0.5, 0), Vector3(3.2, 1, QUAY * 2.0), Color("ffe9c9"), Color("ffd9a3"), Mats.ORANGE)
		for x in [-15.0, 0.0, 15.0]:
			k.pillar(Vector3(x, 0, s * 9.0), 1.5, -1, -22, Mats.ORANGE)
		k.sweeper(Vector3(0, 0, s * 8.9), 3.6, 0.55, Callable(), 1.15 * s, 0.0, 1, 0.32, Mats.RED, 7.0, true, false, false)
		_container(k, Vector3(s * 10.2, 0.8, -11.0), Mats.MINT if s < 0 else Mats.HOT)
		_container(k, Vector3(s * 10.2, 0.8, 11.0), Mats.HOT if s < 0 else Mats.MINT)
	var g := Node3D.new()
	g.add_child(World.prop("games", "ferry"))
	var hull := CylinderShape3D.new()
	hull.radius = 4.9
	hull.height = 1.6
	var post := CylinderShape3D.new()
	post.radius = 0.4
	post.height = 7.0
	var knob := SphereShape3D.new()
	knob.radius = 0.42
	k.mover(g, [{"shape": hull, "xf": Transform3D(Basis(), Vector3(0, -0.8, 0))}, {"shape": post, "xf": Transform3D(Basis(), Vector3(0, 3.5, 0))}, {"shape": knob, "xf": Transform3D(Basis(), Vector3(0, 7.2, 0))}], func(t: float) -> Transform3D: return Transform3D(Basis(), ferry_at(t)))
	_spot(k, PLACES[1][1], g)

static func ferry_at(t: float) -> Vector3:
	return Vector3(SAIL * sin(PI / 2.0 * sin(0.21 * t)), 0, 0)

## Containers: one floor on the left and on the right, two in the middle, and a crane that swings a crate over it.
func _yard(k: Kit) -> void:
	k.plat(Vector3(0, -0.5, 0), Vector3(44, 1, 25), Color("d8ecff"), Color("bcdcff"), Mats.BLUE)
	for s in [-1, 1]:
		k.pillar(Vector3(s * 13, 0, 0), 2.0, -1, -22, Mats.BLUE)
		for i in 3:
			_container(k, Vector3(s * 13.0, 0.8, (i - 1) * 2.6), [Mats.MINT, Mats.YELLOW, Mats.HOT][(i + (s + 1) / 2) % 3])
			_container(k, Vector3((i - 1) * 2.6 * s, 2.4, 0), [Mats.YELLOW, Mats.PURPLE, Mats.MINT][i], true) if s > 0 else _container(k, Vector3(0, 0.8, (i - 1) * 2.6), [Mats.HOT, Mats.ORANGE, Mats.BLUE][i])
		_container(k, Vector3(0, 0.8, s * 5.2), Mats.MINT if s < 0 else Mats.PURPLE)
		for z in [-1.0, 1.0]:
			_ramp(k, s * 13.0, z * 8.6, z * STACK)
		_ramp(k, 2.5, s * 11.2, s * 6.5)
		k.sweeper(Vector3(s * 13.0, 1.6, 0), 3.4, 0.55, Callable(), 1.15 * s, 0.0, 1, 0.3, Mats.RED, 6.5, true, false, false)
		k.bounce_pad(Vector3(s * 6.5, 0.05, 0), Vector2(3.2, 3.2), 16.0, Vector2(-s * 4.6, 0), Mats.YELLOW)
	var beam := World.prop("games", "crane_beam")
	k.soft(beam)
	beam.position = Vector3(CRANE_X, 0, 0)
	beam.rotation.y = PI / 2.0
	k.root.add_child(beam)
	k.overhead.append(beam)
	for s in [-1.0, 1.0]:
		var leg := World.prop("games", "crane_leg")
		leg.position = Vector3(CRANE_X, 0, s * 11.3)
		leg.rotation.y = PI / 2.0
		k.root.add_child(leg)
		k.overhead.append(leg)
		for x in [-1.0, 1.0]:
			_rod(k, Vector3(CRANE_X + x * 1.6, 0, s * 11.3), Vector3(CRANE_X + x * 1.45, 3.0, s * 11.3), 0.42)
			_rod(k, Vector3(CRANE_X + x * 1.45, 3.0, s * 11.3), Vector3(CRANE_X + x * 0.62, 10.6, s * 11.3), 0.36)
	var g := Node3D.new()
	g.add_child(World.prop("games", "crane_load"))
	var crate := BoxShape3D.new()
	crate.size = Vector3(2.66, 1.7, 2.66)
	var motion := func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.RIGHT, 0.85 * sin(1.25 * t)), Vector3(CRANE_X, 11.05, 0))
	var ropes := ConvexPolygonShape3D.new()
	ropes.points = PackedVector3Array([Vector3(1.1, -5.76, 1.1), Vector3(-1.1, -5.76, 1.1), Vector3(1.1, -5.76, -1.1), Vector3(-1.1, -5.76, -1.1), Vector3(0.1, -4.0, 0), Vector3(-0.1, -4.0, 0), Vector3(0, -4.0, 0.1)])
	var hook := CapsuleShape3D.new()
	hook.radius = 0.2
	hook.height = 4.2
	k.mover(g, [{"shape": crate, "xf": Transform3D(Basis(), Vector3(0, -6.6, 0))}, {"shape": ropes, "xf": Transform3D.IDENTITY}, {"shape": hook, "xf": Transform3D(Basis(), Vector3(0, -2.1, 0))}], motion, {"power": 9.0, "up": 0.45})
	k.add_hazard(motion, [{"c": Vector3(0, -6.6, 0), "h": Vector3(1.33, 0.85, 1.33)}], Vector3(CRANE_X, 3.2, 0), 9.0)

func _container(k: Kit, p: Vector3, tint: Color, across := false) -> void:
	var c := World.prop("games", "container", tint)
	c.position = p
	c.rotation.y = PI / 2.0 if across else 0.0
	k.root.add_child(c)
	var box := BoxShape3D.new()
	box.size = Vector3(7.8, 1.6, 2.6)
	k._add_shape(k.statics, box, c.transform)

## From the ground at z0 up to the first container at z1.
func _ramp(k: Kit, x: float, z0: float, z1: float) -> void:
	var a := atan2(1.6, absf(z0 - z1)) * signf(z0 - z1)
	var long := Vector2(1.6, z0 - z1).length()
	k.plat(Vector3(x, 0.8, (z0 + z1) / 2.0) - Vector3(0, cos(a), sin(a)) * 0.15, Vector3(2.4, 0.3, long + 0.1), Color("ffe08a"), Color("fff5c9"), Mats.ORANGE, "stripe", Vector3(a, 0, 0), 0.1)

func _rod(k: Kit, from: Vector3, to: Vector3, r: float) -> void:
	var rod := CylinderShape3D.new()
	rod.radius = r
	rod.height = from.distance_to(to)
	k._add_shape(k.statics, rod, Transform3D(Basis(Quaternion(Vector3.UP, (to - from).normalized())), (from + to) / 2.0))

## A ring with its flag. It belongs to the course, or to the ferry that carries it.
func _spot(k: Kit, d: Array, to: Node3D) -> void:
	var at := Vector3(d[0], d[3], d[1])
	var here := at if to == k.root else Vector3.ZERO
	var line := TorusMesh.new()
	line.inner_radius = d[2] - 0.6
	line.outer_radius = d[2] - 0.1
	line.rings = 56
	line.ring_segments = 6
	k._mesh(line, Mats.mat(Color.WHITE, 0.5), Transform3D(Basis.from_scale(Vector3(1, 0.06, 1)), here + Vector3(0, 0.02, 0)), to).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fill := []
	for team in 2:
		var disc := k._mesh(Mats.tube(d[2] - 0.7, d[2] - 0.7, 0.02, 40), Mats.mat((G.COLORS.team_a if team == 0 else G.COLORS.team_b).lightened(0.25), 0.6), Transform3D(Basis(), here + Vector3(0, 0.03, 0)), to)
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		disc.visible = false
		fill.append(disc)
	k.toy("flag_mast", here, Color.WHITE, to)
	if to == k.root:
		var post := CylinderShape3D.new()
		post.radius = 0.4
		post.height = 7.0
		k._add_shape(k.statics, post, Transform3D(Basis(), at + Vector3(0, 3.5, 0)))
		k.solid([[Mats.ball(0.42), Transform3D(Basis(), at + Vector3(0, 7.2, 0))]])
	var flag := Node3D.new()
	flag.position = here + Vector3(0, 1.8, 0)
	to.add_child(flag)
	k.soft(flag)
	# one cloth in the plain colour, and the same cloth with the picture of the crew that holds the berth
	var blank := Mats.mat(Color("f3efff"), 0.6)
	var face := Kit.flag_mesh(2.2, 2.2)
	k._mesh(face, blank, Transform3D(Basis(), Vector3(1.35, 0, 0)), flag)
	var pics := [k._mesh(face, blank, Transform3D(Basis.from_scale(Vector3(1, 1, 1.04)), Vector3(1.35, 0, 0)), flag)]
	if d[4] > 1:
		var l := Label3D.new()
		l.text = "x2"
		l.font = Kit.title_font
		l.font_size = 140
		l.pixel_size = 0.01
		l.outline_size = 28
		l.outline_modulate = Color("2a1f4d")
		l.modulate = Mats.YELLOW
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.position = here + Vector3(0, 8.6, 0)
		to.add_child(l)
	spots.append({"pos": at, "base": here.y, "r": d[2], "worth": d[4], "hold": 0.0, "owner": -1, "fill": fill, "flag": flag, "pics": pics, "blank": blank, "wave": randf() * 6.0, "sails": to != k.root})

func spawns(n: int) -> Array:
	var out := []
	for i in n:
		var side := -1.0 if i % 2 == 0 else 1.0
		var k := i / 2
		out.append({"pos": Vector3(side * (15.6 + (k % 4) * 1.6), 1.2, (-1.0 if k < 8 else 1.0) * (6.4 + (k / 4 % 2) * 2.6)), "yaw": PI / 2 if side < 0 else -PI / 2})
	return out

func inside(s: Dictionary, p: Vector3) -> bool:
	return Vector2(p.x - s.pos.x, p.z - s.pos.z).length() < s.r and p.y > s.pos.y and p.y < s.pos.y + 3.4

func update(t: float, dt: float, rnd) -> void:
	for s in spots:
		if s.sails:
			s.pos = ferry_at(t)
		s.wave += dt
		s.flag.rotation.y = sin(s.wave * 1.7) * 0.22 - 0.25
		s.flag.position.y = lerpf(s.flag.position.y, s.base + 1.8 + 4.0 * absf(s.hold), minf(1.0, dt * 6.0))
		if rnd.phase != "play":
			continue
		var n := [0, 0]
		for c in rnd.contestants:
			if not c.hidden_out and c.team >= 0 and c.state != "tumble" and inside(s, c.global_position):
				n[c.team] += 1
		# more racers pull harder, but never more than three times as hard
		var pull := clampf(float(n[1] - n[0]), -3.0, 3.0) * 0.42
		s.hold = clampf(s.hold + pull * dt, -1.0, 1.0)
		var was: int = s.owner
		if s.owner >= 0 and s.hold * (1.0 if s.owner == 1 else -1.0) <= 0.0:
			s.owner = -1
		if absf(s.hold) >= 1.0:
			s.owner = 1 if s.hold > 0.0 else 0
		if s.owner != was:
			for pic in s.pics:
				pic.material_override = s.blank if s.owner < 0 else signs[s.owner]
			if s.owner >= 0:
				Sfx.play("ding", s.pos)
				Fx.confetti(s.pos + Vector3(0, 2, 0), 16, 3.0)
		for team in 2:
			var k: float = maxf(0.0, s.hold if team == 1 else -s.hold)
			s.fill[team].visible = k > 0.01
			s.fill[team].scale = Vector3(maxf(0.01, k), 1, maxf(0.01, k))
		if s.owner >= 0:
			sum[s.owner] += dt * s.worth
			counts = [int(sum[0]), int(sum[1])]
			# everybody who helps to hold a flag scores for the results list
			for c in rnd.contestants:
				if c.team == s.owner and not c.hidden_out and inside(s, c.global_position):
					helped[c.cid] = helped.get(c.cid, 0.0) + dt * s.worth
					c.score = int(helped[c.cid])

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	var p: Vector3 = b.c.global_position
	var me: int = b.c.team
	if me < 0:
		return Vector2.ZERO
	b.memo.hold = b.memo.get("hold", 0.0) - dt
	if not b.memo.has("spot") or b.memo.hold <= 0.0:
		var best := 0
		var most := -INF
		for i in spots.size():
			var s: Dictionary = spots[i]
			var mine: float = s.hold if me == 1 else -s.hold
			var k: float = s.worth * (1.6 - mine) - Vector2(s.pos.x - p.x, s.pos.z - p.z).length() * 0.09 + randf() * 2.4
			if layout == 1 and s.pos.z * p.z < 0.0:
				k -= 1.5          # that one lies across the water
			if k > most:
				most = k
				best = i
		b.memo.spot = best
		b.memo.hold = randf_range(3.0, 8.0)
	var s: Dictionary = spots[b.memo.spot]
	var off := Vector2(p.x - s.pos.x, p.z - s.pos.z)
	var m := Vector2.ZERO
	if inside(s, p):
		b.retarget_t -= dt
		if not (b.target is Vector2) or b.retarget_t <= 0.0:
			b.retarget_t = randf_range(0.8, 2.2)
			b.target = Vector2.from_angle(randf() * TAU) * randf_range(1.2, s.r - 1.4)
		m = b.seek(s.pos.x + b.target.x, s.pos.z + b.target.y, 0.6)
		if think and b.c.grounded and randf() < 0.05 * b.p.aggression:
			# push somebody from the other side out of the ring
			for o in b.round_ref.contestants:
				if o.team != me and not o.hidden_out and o.global_position.distance_to(p) < 2.6 and inside(s, o.global_position):
					var d := Vector2(o.global_position.x - p.x, o.global_position.z - p.z).normalized()
					b.c.input.dive = off.dot(d) < 2.0
					return d
	else:
		b.target = null
		match layout:
			0:
				m = b.seek(s.pos.x, s.pos.z, b.p.speed)
				if think and s.pos.y > 0.5 and p.y < 1.4 and off.length() < s.r + 1.5 and b.c.grounded:
					b.jump()
			1:
				var to := _by_water(p, s, t)
				m = b.seek(to.x, to.y, b.p.speed)
			2:
				var to := _up(p, s)
				m = b.seek(to.x, to.y, b.p.speed)
				# a wall of containers ahead: jump up
				var ahead := p + Vector3(m.x, 0, m.y).normalized() * 1.5
				if think and b.c.grounded and m.length() > 0.2 and top_at(ahead.x, ahead.z) > p.y - 0.85 + 0.5:
					b.jump()
	if think:
		b.hop(m, t)
	return m

## The way to a ring in the harbour basin: along the own quay until the ferry lies alongside, or round the end.
func _by_water(p: Vector3, s: Dictionary, t: float) -> Vector2:
	var ferry := ferry_at(t)
	var aboard := absf(p.z) < QUAY and Vector2(p.x - ferry.x, p.z).length() < 5.2
	if s.sails:
		var side := signf(p.z) if absf(p.z) > 0.5 else 1.0
		if absf(p.z) < QUAY and absf(p.x) > 18.6 and absf(ferry.x - p.x) > 6.5:
			return Vector2(signf(p.x) * 20.4, side * 7.0)
		return Vector2(ferry.x, 0) if absf(ferry_at(t + 0.4).x - p.x) < 2.6 else Vector2(clampf(ferry_at(t + 0.8).x, -17.0, 17.0), side * 6.6)
	if aboard:
		return Vector2(ferry.x, signf(s.pos.z) * 7.0)
	if s.pos.z * p.z < 0.0 or absf(p.z) < QUAY:
		var end := signf(p.x) if absf(p.x) > 0.5 else 1.0
		return Vector2(end * 20.4, signf(s.pos.z) * 7.0) if absf(p.x) > 19.2 else Vector2(end * 20.4, signf(p.z) * 7.0)
	return Vector2(s.pos.x, s.pos.z)

## How high the containers are at this place.
func top_at(x: float, z: float) -> float:
	if absf(x) < STACK and absf(z) < 6.5:
		return 3.2 if absf(z) < STACK else 1.6
	return 1.6 if absf(absf(x) - 13.0) < STACK and absf(z) < STACK else 0.0

## The way up to a ring in the container yard. Only the middle one is too high for one jump.
func _up(p: Vector3, s: Dictionary) -> Vector2:
	var feet := p.y - 0.85
	if s.worth == 1 or feet > 2.8:
		return Vector2(s.pos.x, s.pos.z)
	if absf(p.z) < 4.2 and absf(p.x) < 11.0 and feet < 1.2:
		return Vector2(signf(p.x) * 6.5, 0.0)          # the pad throws them up
	var side := signf(p.z) if absf(p.z) > 0.5 else 1.0
	if feet > 1.2 and absf(p.x) < STACK:
		return Vector2(clampf(p.x, -2.5, 2.5), 0.0)
	return Vector2(clampf(p.x, -2.4, 2.4), side * 5.2) if absf(p.z) > 4.4 else Vector2(p.x, side * 6.0)
