extends Course
## Tag: ticking clams sit on a few heads. Touch somebody to pass yours on. When the time is up the clams snap shut
## and whoever wears one is out.

const HALF := 16.0
const CASTLES := [[-8.5, -8.5, 2.0], [8.5, -8.5, 2.0], [-8.5, 8.5, 2.0], [8.5, 8.5, 2.0], [-11.5, 0.0, 1.5], [11.5, 0.0, 1.5]]
const WHEEL := 4.6
const REACH := 1.5
const FAST := 1.14

var clams: Array = []             # { "who", "giver", "lock", "node", "lid", "hop", "from" }
var fuse := 0.0
var fuse_len := 14.0
var pause := 2.5
var wave := 0
var tick_t := 0.0
var spin := 0.0
var marks: Array = []
var time := 0.0

func _init() -> void:
	mode = "survival"
	kill_y = -6.0
	sea_y = -9.0
	duration = 150.0
	custom_ai = true
	flyover = [Vector3(0, 24, 34), Vector3(26, 12, 4), Vector3(0, 8, -24), Vector3(-22, 8, 0), Vector3(0, 11, 24)]
	finish_area = {"x": [-6.0, 6.0], "z": [5.0, 12.0]}

func build(k: Kit, _round) -> void:
	k.plat(Vector3(0, -0.5, 0), Vector3(HALF * 2, 1, HALF * 2), Color("ffe6c9"), Color("ffd6ae"), Mats.PURPLE)
	k.pillar(Vector3.ZERO, 5.0, -1, -20, Mats.PURPLE)
	# a soft rail: you can jump over it, but you do not just slip off
	for s in [-1.0, 1.0]:
		for ax in 2:
			var p := Vector3(s * (HALF - 0.45), 0.45, 0) if ax == 0 else Vector3(0, 0.45, s * (HALF - 0.45))
			var size := Vector3(0.9, 0.9, HALF * 2) if ax == 0 else Vector3(HALF * 2 - 1.8, 0.9, 0.9)
			k._mesh(Mats.rbox(size, 0.42), Mats.tex_mat(Mats.stripe_tex(Mats.BLUE, Color.WHITE, 6, true), 0.35, Color.WHITE, true), Transform3D(Basis(), p))
			k._add_shape(k.statics, k._box(size), Transform3D(Basis(), p))
		k.bleachers(Vector3(0, -2, s * (HALF + 6)), 0.0 if s < 0 else PI, 24)
	for c in CASTLES:
		_castle(k, Vector3(c[0], 0, c[1]), c[2])
	# a merry-go-round in the middle carries you away from trouble, or into it
	var g := Node3D.new()
	var parts := [[Mats.tube(WHEEL, WHEEL - 0.1, 0.3, 40), Transform3D(Basis(), Vector3(0, 0.12, 0)), Color("fff3d4")]]
	for i in 8:
		var a := TAU * i / 8.0
		parts.append([Mats.rbox(Vector3(WHEEL * 0.72, 0.06, 0.8), 0.03), Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a), 0, sin(a)) * WHEEL * 0.56 + Vector3(0, 0.28, 0)), [Mats.EDGE, Mats.YELLOW, Mats.BLUE, Mats.MINT][i % 4]])
	parts.append([Mats.ball(0.85, 16), Transform3D(Basis.from_scale(Vector3(1, 0.8, 1)), Vector3(0, 0.5, 0)), Mats.HOT])
	k._mesh(Mats.toy_mesh(parts), Mats.paint(), Transform3D.IDENTITY, g)
	var disc := CylinderShape3D.new()
	disc.radius = WHEEL
	disc.height = 0.5
	k.mover(g, [{"shape": disc, "xf": Transform3D(Basis(), Vector3(0, 0.02, 0))}], func(_t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, spin), Vector3.ZERO), {}, {"soft": true})
	for i in 4:
		k.bounce_pad(Vector3([0, 0, -5.8, 5.8][i], 0.05, [-11.5, 11.5, 0, 0][i]), Vector2(2.6, 2.6), 15.0, Vector2.ZERO, [Mats.MINT, Mats.MINT, Mats.YELLOW, Mats.YELLOW][i])
	for i in 4:
		var a := TAU * i / 4.0 + 0.78
		k.balloon(Vector3(cos(a) * 26, 9 + i % 2, sin(a) * 26), [Mats.YELLOW, Mats.EDGE, Mats.BLUE, Mats.MINT][i])
	for i in 7:
		_clam(k)

func _castle(k: Kit, p: Vector3, r: float) -> void:
	var sand := Color("ffcf87")
	# low enough to look over, with a round top nobody can sit on
	var parts := [[Mats.tube(r, r * 0.86, 1.5, 22), Transform3D(Basis(), p + Vector3(0, 0.75, 0)), sand], [Mats.ball(r * 0.66, 20), Transform3D(Basis.from_scale(Vector3(1, 0.62, 1)), p + Vector3(0, 1.45, 0)), Mats.HOT]]
	for i in 8:
		var a := TAU * i / 8.0
		parts.append([Mats.rbox(Vector3(0.55, 0.55, 0.55), 0.12), Transform3D(Basis(Vector3.UP, -a), p + Vector3(cos(a) * r * 0.78, 1.62, sin(a) * r * 0.78)), Color("ffdca3")])
	parts.append([Mats.ball(0.24, 10), Transform3D(Basis(), p + Vector3(0, 1.5 + r * 0.42, 0)), Mats.YELLOW])
	k._mesh(Mats.toy_mesh(parts), Mats.paint())
	var cyl := CylinderShape3D.new()
	cyl.radius = r * 0.96
	cyl.height = 1.9
	k._add_shape(k.statics, cyl, Transform3D(Basis(), p + Vector3(0, 0.95, 0)))
	var dome := SphereShape3D.new()
	dome.radius = r * 0.98
	k._add_shape(k.statics, dome, Transform3D(Basis(), p + Vector3(0, 1.9, 0)))

func _clam(k: Kit) -> void:
	var n := Node3D.new()
	k.root.add_child(n)
	var shell := func(up: bool) -> ArrayMesh:
		var parts := []
		for i in 7:
			var a := (i - 3) * 0.4
			var c := Color("b06bff") if i % 2 else Color("ff8fd0")
			parts.append([Mats.ball(0.34, 12), Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(0.9, 0.62, 2.0)), Vector3(sin(a) * 0.52, (0.14 if up else -0.12), cos(a) * 0.52 + 0.1)), c])
		if up:
			for s in [-1.0, 1.0]:
				parts.append([Mats.ball(0.2, 10), Transform3D(Basis(), Vector3(s * 0.3, 0.42, 0.75)), Color.WHITE])
				parts.append([Mats.ball(0.11, 8), Transform3D(Basis(), Vector3(s * 0.3, 0.46, 0.91)), Color("2a1f4d")])
		else:
			parts.append([Mats.ball(0.5, 12), Transform3D(Basis.from_scale(Vector3(1.1, 0.3, 1)), Vector3(0, 0.02, 0.6)), Color("ff5b7f")])
		for i in 7:
			var a := (i - 3) * 0.36
			parts.append([Mats.tube(0.09, 0.0, 0.2, 6), Transform3D(Basis(Vector3.RIGHT, PI) if up else Basis(), Vector3(sin(a) * 1.02, -0.02 if up else 0.08, cos(a) * 1.02 + 0.12)), Color.WHITE])
		return Mats.toy_mesh(parts)
	k._mesh(shell.call(false), Mats.paint(), Transform3D(Basis(), Vector3(0, 0, -0.5)), n)
	var hinge := Node3D.new()
	hinge.position = Vector3(0, 0.08, -0.5)
	n.add_child(hinge)
	k._mesh(shell.call(true), Mats.paint(), Transform3D.IDENTITY, hinge)
	n.visible = false
	var ring := TorusMesh.new()
	ring.inner_radius = 0.84
	ring.outer_radius = 1.0
	ring.rings = 28
	ring.ring_segments = 6
	var m := Mats.toy()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("ff2d55")
	var mark := k._mesh(ring, m)
	mark.visible = false
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marks.append(mark)
	clams.append({"who": null, "giver": null, "lock": 0.0, "node": n, "lid": hinge, "hop": 1.0, "from": Vector3.ZERO})

func spawns(n: int) -> Array:
	var out := []
	for i in n:
		var a := TAU * i / n
		var r := 6.6 if i % 2 else 13.2
		out.append({"pos": Vector3(cos(a) * r, 1.2, sin(a) * r), "yaw": atan2(-cos(a), -sin(a))})
	for s in out:
		for c in CASTLES:
			var off := Vector2(s.pos.x - c[0], s.pos.z - c[1])
			if off.length() < c[2] + 0.8:
				off = off.normalized() * (c[2] + 0.9) if off.length() > 0.05 else Vector2(0, c[2] + 0.9)
				s.pos = Vector3(c[0] + off.x, 1.2, c[1] + off.y)
	out.shuffle()
	return out

func holder(c) -> Dictionary:
	for cl in clams:
		if cl.who == c:
			return cl
	return {}

func update(t: float, dt: float, rnd) -> void:
	time = t
	spin = sin(t * 0.22) * 6.0
	if rnd.phase == "play":
		if pause > 0.0:
			pause -= dt
			if pause <= 0.0:
				_deal(rnd)
		else:
			_tick(dt, rnd)
	elif rnd.phase == "over":
		for cl in clams:
			_drop(cl)
	_show(dt, rnd)

func _deal(rnd) -> void:
	var list: Array = rnd.contestants.filter(func(c): return c.status == "active" and not c.hidden_out)
	list.shuffle()
	var n := clampi(ceili(list.size() / 5.5), 1, mini(clams.size(), maxi(1, list.size() - rnd.target)))
	for i in n:
		clams[i].giver = null
		_give(clams[i], list[i], rnd, true)
	wave += 1
	fuse_len = maxf(8.5, 14.5 - wave * 1.1)
	fuse = fuse_len
	tick_t = 0.0
	Sfx.play("ooh", null, 0.7)

func _give(cl: Dictionary, c: Contestant, rnd, first := false) -> void:
	var old: Contestant = cl.who
	if old:
		old.speed_mul = 1.0
	cl.from = old.global_position + Vector3(0, 1.5, 0) if old else c.global_position + Vector3(0, 9.0, 0)
	cl.giver = old
	cl.who = c
	cl.lock = 0.75
	cl.hop = 0.0
	c.speed_mul = FAST
	c.model.kick(-3.0)
	Sfx.play("clam", c.global_position, 1.0 if c == rnd.watch or old == rnd.watch else 0.45, 0.05, 1.3)
	if not first:
		# a short daze, so whoever passed it on gets a head start
		var d := c.global_position - old.global_position
		d.y = 0.0
		c.hit_immune = 0.0
		c.knock(d.normalized() * 3.0 + Vector3(0, 2.0, 0), false)
		Fx.ring(c.global_position, Color("ff8fd0"), 2.6, 0.3)
	if c == rnd.watch:
		rnd.jolt("hit", 0.6)
		if c.is_player:
			rnd.announce.emit("YOU HAVE A CLAM!", Color("ff5b7f"))
	elif old == rnd.watch and old and old.is_player:
		rnd.announce.emit("PASSED!", Mats.MINT)

func _drop(cl: Dictionary) -> void:
	if cl.who:
		cl.who.speed_mul = 1.0
	cl.who = null

func _tick(dt: float, rnd) -> void:
	fuse -= dt
	for cl in clams:
		var c: Contestant = cl.who
		if c == null:
			continue
		if c.status != "active" or c.hidden_out:
			# it went swimming: the clam looks for the nearest other head
			var others: Array = rnd.contestants.filter(func(x): return x.status == "active" and not x.hidden_out and holder(x).is_empty())
			cl.who = null
			c.speed_mul = 1.0
			if not others.is_empty() and rnd.alive_count() > rnd.target:
				_give(cl, others.pick_random(), rnd, true)
			continue
		cl.lock -= dt
		if cl.lock > 0.0 or c.state == "tumble" or c.state == "stun":
			continue
		var best: Contestant = null
		var near := REACH + (0.55 if c.state == "dive" else 0.0)
		for o in rnd.contestants:
			if o == c or o.hidden_out or o.status != "active" or not holder(o).is_empty():
				continue
			if o == cl.giver and cl.lock > -1.2:
				continue             # not straight back
			var d: Vector3 = o.global_position - c.global_position
			if absf(d.y) < 1.6 and Vector2(d.x, d.z).length() < near:
				near = Vector2(d.x, d.z).length()
				best = o
		if best:
			_give(cl, best, rnd)
	tick_t -= dt
	if tick_t <= 0.0:
		var hurry := clampf(fuse / fuse_len, 0.0, 1.0)
		tick_t = lerpf(0.13, 0.7, hurry)
		var mine: bool = rnd.watch and not holder(rnd.watch).is_empty()
		Sfx.play("clam", null, 0.8 if mine else 0.35, 0.0, lerpf(1.35, 0.9, hurry))
	if fuse <= 0.0:
		_snap(rnd)

func _snap(rnd) -> void:
	pause = 2.6
	for cl in clams:
		var c: Contestant = cl.who
		if c == null:
			continue
		_drop(cl)
		if c.status != "active":
			continue
		var p := c.global_position
		Sfx.play("snap", p, 1.0 if c == rnd.watch else 0.75, 0.08)
		Sfx.voice("fall", c, 0.7)
		Fx.poof(null, p + Vector3(0, 0.6, 0))
		Fx.confetti(p + Vector3(0, 1.2, 0), 18, 2.4)
		Fx.ring(p, Color("ff5b7f"), 5.0, 0.45)
		if rnd.alive_count() > rnd.target:
			rnd.eliminate(c)
	if rnd.watch and rnd.watch.status == "active":
		rnd.jolt("land", 0.7)

func _show(dt: float, rnd) -> void:
	var hurry := 1.0 - clampf(fuse / fuse_len, 0.0, 1.0)
	for i in clams.size():
		var cl: Dictionary = clams[i]
		var c: Contestant = cl.who
		var on: bool = c != null and not c.hidden_out
		cl.node.visible = on
		marks[i].visible = on
		if not on:
			continue
		cl.hop = minf(1.0, cl.hop + dt * 3.6)
		var seat := c.global_position + Vector3(0, 1.32, 0)
		cl.node.position = cl.from.lerp(seat, cl.hop) + Vector3(0, sin(cl.hop * PI) * 1.8, 0)
		cl.node.rotation.y = c.yaw
		var beat := 1.0 - clampf(tick_t / lerpf(0.7, 0.13, hurry), 0.0, 1.0)
		cl.lid.rotation.x = -0.75 * absf(sin(beat * PI)) * (0.45 + 0.55 * hurry) - 0.12
		var s := 1.15 + 0.12 * hurry + 0.08 * sin(time * lerpf(6.0, 26.0, hurry))
		cl.node.scale = Vector3(s, s, s)
		marks[i].position = Vector3(c.global_position.x, maxf(c.shadow_y, 0.0) + 0.08, c.global_position.z)
		var r := 1.25 + 0.25 * sin(time * lerpf(5.0, 20.0, hurry))
		marks[i].scale = Vector3(r, 0.5, r)
	if rnd.phase == "play" and rnd.watch:
		var alive := "ALIVE  %d   ·   NEED  %d" % [rnd.alive_count(), rnd.target]
		if pause > 0.0:
			hud_text = "NEXT CLAMS IN  %d   ·   %s" % [ceili(pause), alive]
		elif not holder(rnd.watch).is_empty():
			hud_text = "PASS IT ON!   ·   SNAPS IN  %d" % ceili(fuse)
		else:
			hud_text = "SNAPS IN  %d   ·   %s" % [ceili(fuse), alive]

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	var c: Contestant = b.c
	var p := c.global_position
	var me := Vector2(p.x, p.z)
	var mine := holder(c)
	var goal = null
	if not mine.is_empty():
		b.memo.hold = b.memo.get("hold", 0.0) - dt
		var prey = b.memo.get("prey")
		if prey == null or not is_instance_valid(prey) or prey.hidden_out or not holder(prey).is_empty() or b.memo.hold <= 0.0:
			prey = null
			var cost := INF
			for o in b.round_ref.contestants:
				if o == c or o.hidden_out or o.status != "active" or not holder(o).is_empty() or o == mine.giver:
					continue
				var k: float = me.distance_to(Vector2(o.global_position.x, o.global_position.z)) + (0.0 if o.state != "tumble" else -2.0) + randf() * 4.0 * (1.1 - b.p.skill)
				if k < cost:
					cost = k
					prey = o
			b.memo.prey = prey
			b.memo.hold = randf_range(0.6, 1.6)
		if prey:
			var at := Vector2(prey.global_position.x + prey.linear_velocity.x * 0.28 * b.p.skill, prey.global_position.z + prey.linear_velocity.z * 0.28 * b.p.skill)
			goal = at
			var far := me.distance_to(at)
			if think and c.grounded and far < 3.6 and far > 1.8 and randf() < 0.22 * b.p.dive:
				c.input.dive = true
	else:
		# run from clams that are close, more from those coming this way
		var flee := Vector2.ZERO
		if pause <= 0.0:
			for cl in clams:
				if cl.who == null or cl.who == c:
					continue
				var off := me - Vector2(cl.who.global_position.x, cl.who.global_position.z)
				var reach: float = 5.0 + 4.0 * b.p.caution
				if off.length() < reach and off.length() > 0.01:
					flee += off.normalized() * (reach - off.length()) / reach * (1.0 if cl.giver != c else 0.4)
		if flee.length() > 0.08:
			for ax in 2:
				var over: float = absf(me[ax]) - (HALF - 4.5)
				if over > 0.0:
					flee[ax] -= signf(me[ax]) * over * 0.35
			if me.length() > 9.0:
				# along the rail instead of into the corner
				flee += me.orthogonal().normalized() * signf(me.orthogonal().dot(flee) + 0.001) * 0.35
			goal = me + flee.normalized() * 5.0
	if goal == null:
		b.retarget_t -= dt
		if not (b.target is Vector2) or b.retarget_t <= 0.0 or me.distance_to(b.target) < 1.0:
			b.target = Vector2(randf_range(-12.5, 12.5), randf_range(-12.5, 12.5))
			b.retarget_t = randf_range(1.5, 4.0)
		goal = b.target
	goal = goal.clamp(Vector2(-HALF + 1.8, -HALF + 1.8), Vector2(HALF - 1.8, HALF - 1.8))
	goal = _around(me, goal)
	return b.seek(goal.x, goal.y, b.p.speed)

func _around(me: Vector2, goal: Vector2) -> Vector2:
	var way := goal - me
	for b in CASTLES:
		var c := Vector2(b[0], b[1])
		var k := clampf((c - me).dot(way) / maxf(way.length_squared(), 0.01), 0.0, 1.0)
		var near := me + way * k
		if k > 0.0 and near.distance_to(c) < b[2] + 0.6:
			var side := (near - c).normalized() if near.distance_to(c) > 0.05 else way.orthogonal().normalized()
			return c + side * (b[2] + 1.5)
	return goal
