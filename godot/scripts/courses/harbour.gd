extends Course
## Team round: three flags. The side with more racers inside a ring raises its flag and earns points as long as it flies.

const SPOTS := [[-14.0, 0.0, 4.6, 0.0, 1], [0.0, 0.0, 4.8, 1.2, 2], [14.0, 0.0, 4.6, 0.0, 1]]        # x, z, radius, height, points a second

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

func build(k: Kit, _round) -> void:
	k.plat(Vector3(0, -0.5, 0), Vector3(44, 1, 24), Color("d8ecff"), Color("bcdcff"), Mats.BLUE)
	for s in [-1, 1]:
		k.pillar(Vector3(s * 13, 0, 0), 2.0, -1, -22, Mats.BLUE)
		k.bleachers(Vector3(0, -2, s * 19), 0.0 if s < 0 else PI, 28)
		k.balloon(Vector3(s * 25, 8, -6), G.COLORS.team_a if s < 0 else G.COLORS.team_b)
		k.balloon(Vector3(s * 25, 9, 6), G.COLORS.team_a if s < 0 else G.COLORS.team_b)
		k.sweeper(Vector3(s * 14, 0, 0), 5.6, 0.55, Callable(), 1.25 * s, 0.0, 1, 0.34, Mats.RED, 8.5, true, false, false)
		k.bounce_pad(Vector3(0, 0.05, s * 8.4), Vector2(4.2, 3.4), 13.0, Vector2(0, -s * 3.0))
		for x in [-7.0, 7.0]:
			k.wall(Vector3(x, 0.7, s * 8.6), Vector3(1.0, 1.4, 5.0), Mats.YELLOW)
	k.cyl_plat(Vector3(0, 0.6, 0), 4.8, 1.2, Color("fff0c4"), Color("ffe08a"), Mats.ORANGE, 40)
	var sign_maker: GDScript = load("res://scripts/courses/tussle.gd")
	for team in 2:
		signs.append(Mats.tex_mat(sign_maker._sign_tex(team), 0.55))
	var blank := Mats.mat(Color("f3efff"), 0.6)
	for d in SPOTS:
		var at := Vector3(d[0], d[3], d[1])
		k.floor_ring(at + Vector3(0, 0.02, 0), d[2] - 0.35, 0.5, Color.WHITE)
		var fill := []
		for team in 2:
			var disc := k._mesh(Mats.tube(d[2] - 0.7, d[2] - 0.7, 0.02, 40), Mats.mat((G.COLORS.team_a if team == 0 else G.COLORS.team_b).lightened(0.25), 0.6), Transform3D(Basis(), at + Vector3(0, 0.03, 0)))
			disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			disc.visible = false
			fill.append(disc)
		k._mesh(Mats.toy_mesh([[Mats.tube(0.32, 0.22, 7.0, 14), Transform3D(Basis(), Vector3(0, 3.5, 0)), Color("fffaf0")], [Mats.ball(0.42), Transform3D(Basis(), Vector3(0, 7.2, 0)), Mats.YELLOW], [Mats.tube(0.75, 0.5, 0.4, 20), Transform3D(Basis(), Vector3(0, 0.2, 0)), Mats.PURPLE]]), Mats.paint(), Transform3D(Basis(), at))
		var post := CylinderShape3D.new()
		post.radius = 0.4
		post.height = 7.0
		k._add_shape(k.statics, post, Transform3D(Basis(), at + Vector3(0, 3.5, 0)))
		k.solid([[Mats.ball(0.42), Transform3D(Basis(), at + Vector3(0, 7.2, 0))]])
		var flag := Node3D.new()
		flag.position = at + Vector3(0, 1.8, 0)
		k.root.add_child(flag)
		k.soft(flag)
		var cloth := BoxMesh.new()
		cloth.size = Vector3(2.2, 2.2, 0.08)
		# the picture has to fill each side of the cloth, a plain box would show only a part of it
		var face := QuadMesh.new()
		face.size = Vector2(2.2, 2.2)
		k._mesh(cloth, blank, Transform3D(Basis(), Vector3(1.35, 0, 0)), flag)
		var pics := [k._mesh(face, blank, Transform3D(Basis(), Vector3(1.35, 0, 0.05)), flag), k._mesh(face, blank, Transform3D(Basis(Vector3.UP, PI), Vector3(1.35, 0, -0.05)), flag)]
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
			l.position = at + Vector3(0, 8.6, 0)
			k.root.add_child(l)
		spots.append({"pos": at, "r": d[2], "worth": d[4], "hold": 0.0, "owner": -1, "fill": fill, "flag": flag, "pics": pics, "blank": blank, "wave": randf() * 6.0})

func spawns(n: int) -> Array:
	var out := []
	for i in n:
		var side := -1.0 if i % 2 == 0 else 1.0
		var k := i / 2
		out.append({"pos": Vector3(side * (15.6 + (k % 4) * 1.6), 1.2, (-1.0 if k < 8 else 1.0) * (6.4 + (k / 4 % 2) * 2.6)), "yaw": PI / 2 if side < 0 else -PI / 2})
	return out

func inside(s: Dictionary, p: Vector3) -> bool:
	return Vector2(p.x - s.pos.x, p.z - s.pos.z).length() < s.r and p.y > s.pos.y and p.y < s.pos.y + 3.4

func update(_t: float, dt: float, rnd) -> void:
	for s in spots:
		s.wave += dt
		s.flag.rotation.y = sin(s.wave * 1.7) * 0.22 - 0.25
		s.flag.position.y = lerpf(s.flag.position.y, s.pos.y + 1.8 + 4.0 * absf(s.hold), minf(1.0, dt * 6.0))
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
		m = b.seek(s.pos.x, s.pos.z, b.p.speed)
		if think and s.pos.y > 0.5 and p.y < 1.4 and off.length() < s.r + 1.5 and b.c.grounded:
			b.jump()
	if think:
		b.hop(m, t)
	return m
