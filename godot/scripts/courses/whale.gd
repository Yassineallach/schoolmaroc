extends Course
## Final on the back of a whale who wants to be alone. It rolls, spouts, slaps its tail and gets the hiccups, faster
## and faster. The last racer on board wins.

const R := 12.5
const WORDS := {"roll": "IT ROLLS!", "spout": "SPOUT! LEAVE THE MIDDLE", "tail": "TAIL SLAP! JUMP", "hic": "HICCUPS!"}

var tilt := Vector2.ZERO
var tilt_v := Vector2.ZERO
var lean := Vector2.ZERO
var bump := 0.0
var bump_v := 0.0
var deck := {"conveyor": Vector3.ZERO, "slip": 0.62}
var act := ""                     # what comes next or happens now
var last_act := ""
var phase_ := "rest"              # rest, warn, go
var act_t := 1.6
var hics := 0
var swung := false
var front := 99.0                 # where the tail wave is
var washed := {}
var play := 0.0
var seen := {}
var now := 0.0
var jet: MeshInstance3D
var jet_t := 9.0
var ripple: MeshInstance3D
var flukes: Node3D
var lids: Array = []
var bubbles := 0.0

func _init() -> void:
	mode = "survival"
	kill_y = -6.5
	sea_y = -7.5
	duration = 110.0
	custom_ai = true
	flyover = [Vector3(0, 24, 36), Vector3(27, 13, 0), Vector3(6, 8, 26), Vector3(-24, 10, -6), Vector3(0, 11, 25)]
	finish_area = {"x": [-5.0, 5.0], "z": [-5.0, 5.0]}

func basis() -> Basis:
	var a := tilt.length()
	if a < 0.0005:
		return Basis()
	return Basis(Vector3(tilt.y, 0, -tilt.x) / a, a)

func build(k: Kit, _round) -> void:
	var skin := Color("5b8cff")
	var g := Node3D.new()
	k._mesh(Mats.tube(R - 0.2, R, 0.6, 56), Mats.tex_mat(Mats.stripe_tex(Color("86aeff"), Color("9dc0ff"), 7), 0.4), Transform3D(Basis(), Vector3(0, -0.3, 0)), g)
	var parts := [[Mats.ball(10.0, 40), Transform3D(Basis.from_scale(Vector3(1.32, 0.72, 1.75)), Vector3(0, -7.95, 0)), skin], [Mats.ball(9.4, 36), Transform3D(Basis.from_scale(Vector3(1.28, 0.62, 1.7)), Vector3(0, -9.0, -0.8)), Color("fff3e0")]]
	for i in 40:
		var a := TAU * i / 40.0
		parts.append([Mats.ball(0.62, 12), Transform3D(Basis(), Vector3(cos(a), 0, sin(a)) * (R - 0.1) + Vector3(0, -0.32, 0)), skin if i % 2 else skin.lightened(0.25)])
	# the head, with big grumpy eyes that look back at the riders
	parts.append([Mats.ball(6.6, 32), Transform3D(Basis.from_scale(Vector3(1.35, 0.82, 1.0)), Vector3(0, -3.2, -15.5)), skin])
	parts.append([Mats.ball(6.2, 28), Transform3D(Basis.from_scale(Vector3(1.32, 0.6, 1.0)), Vector3(0, -5.2, -16.1)), Color("fff3e0")])
	for s in [-1.0, 1.0]:
		parts.append([Mats.ball(1.75, 24), Transform3D(Basis(), Vector3(s * 3.4, 2.3, -14.6)), Color.WHITE])
		parts.append([Mats.ball(0.92, 18), Transform3D(Basis(), Vector3(s * 3.1, 2.4, -13.3)), Color("2a1f4d")])
		parts.append([Mats.ball(0.28, 8), Transform3D(Basis(), Vector3(s * 3.1 + 0.32, 2.85, -12.55)), Color.WHITE])
		parts.append([Mats.ball(3.4, 20), Transform3D(Basis(Vector3.BACK, s * 0.4) * Basis.from_scale(Vector3(1.5, 0.22, 0.8)), Vector3(s * 16.0, -5.2, -4.0)), skin.lightened(0.12)])
	var eyes := parts.filter(func(q): return q[0] is SphereMesh and (q[1].origin.y > 1.5 or (q[0].radius > 6.5 and q[1].origin.z < -12.0)))
	# barnacles and freckles
	for i in 16:
		var a := i * 2.4
		var r := 4.6 + (i * 1.9 - floorf(i * 1.9 / 6.6) * 6.6)
		parts.append([Mats.ball(0.42 + 0.14 * sin(i), 10), Transform3D(Basis.from_scale(Vector3(1, 0.06, 1)), Vector3(cos(a) * r, 0.01, sin(a) * r)), Color("b7d2ff") if i % 3 else Color("ffd6ea")])
	# the blowhole
	for i in 16:
		var a := TAU * i / 16.0
		parts.append([Mats.ball(0.34, 10), Transform3D(Basis.from_scale(Vector3(1, 0.45, 1)), Vector3(cos(a) * 1.5, 0.04, sin(a) * 1.5)), Color("3f6fe0")])
	parts.append([Mats.tube(1.35, 1.35, 0.03, 26), Transform3D(Basis(), Vector3(0, 0.02, 0)), Color("27407f")])
	k._mesh(Mats.toy_mesh(parts), Mats.paint(), Transform3D.IDENTITY, g)
	for s in [-1.0, 1.0]:
		var lid := k._mesh(Mats.toy_mesh([[Mats.rbox(Vector3(3.4, 0.7, 1.4), 0.3), Transform3D(), Color("2f58c4")]]), Mats.paint(), Transform3D(Basis(Vector3.BACK, -s * 0.35), Vector3(s * 3.3, 3.75, -13.6)), g)
		lids.append(lid)
		k.soft(lid)
	flukes = Node3D.new()
	flukes.position = Vector3(0, -4.5, 15.5)
	g.add_child(flukes)
	var tail := [[Mats.ball(2.6, 18), Transform3D(Basis.from_scale(Vector3(0.9, 0.7, 2.1)), Vector3(0, 0.6, 3.0)), skin]]
	for s in [-1.0, 1.0]:
		tail.append([Mats.ball(3.2, 20), Transform3D(Basis(Vector3.UP, s * 0.55) * Basis.from_scale(Vector3(1.45, 0.24, 0.75)), Vector3(s * 3.6, 1.6, 8.4)), skin.lightened(0.12)])
	k._mesh(Mats.toy_mesh(tail), Mats.paint(), Transform3D.IDENTITY, flukes)
	var floor_s := CylinderShape3D.new()
	floor_s.radius = R
	floor_s.height = 1.0
	k.mover(g, [{"shape": floor_s, "xf": Transform3D(Basis(), Vector3(0, -0.5, 0))}] + k.fit(eyes), func(_t: float) -> Transform3D: return Transform3D(basis(), Vector3(0, bump, 0)), {}, deck)
	jet = k._mesh(Mats.tube(1.3, 2.3, 9.0, 24), Mats.glow(Color(0.65, 0.92, 1.0, 0.65)))
	jet.visible = false
	jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var wave := []
	for i in 21:
		wave.append([Mats.ball(0.62, 12), Transform3D(Basis.from_scale(Vector3(1.3, 1.15, 0.8)), Vector3((i - 10) * 1.24, 0.25 + 0.12 * (i % 2), 0)), Color("e8fbff") if i % 2 else Color("8fe0ff")])
	ripple = k._mesh(Mats.toy_mesh(wave), Mats.paint())
	k.soft(ripple)
	ripple.visible = false
	for i in 8:
		var a := TAU * i / 8.0
		k.balloon(Vector3(cos(a) * 24, 8 + i % 2, sin(a) * 24), [Mats.EDGE, Mats.YELLOW, Mats.MINT, Mats.ORANGE][i % 4])
	for s in [-1, 1]:
		k.bleachers(Vector3(s * (R + 13), -3, 0), -PI / 2 * s, 22)

func spawns(n: int) -> Array:
	var out := []
	for i in n:
		var a := TAU * i / n + 0.3
		var r := 6.2 if n <= 12 or i % 2 else 10.2
		out.append({"pos": Vector3(cos(a) * r, 1.2, sin(a) * r), "yaw": atan2(-cos(a), -sin(a))})
	out.shuffle()
	return out

func heat() -> float:
	return clampf(play / 35.0, 0.0, 1.0)

## After half a minute it really loses its temper, so the round always ends.
func fury() -> float:
	return clampf((play - 26.0) / 48.0, 0.0, 1.0)

func start(what: String) -> void:
	act = what
	phase_ = "warn"
	act_t = lerpf(1.35, 0.8, heat())
	if what == "roll":
		var side := 1.0 if randf() < 0.5 else -1.0
		lean = Vector2(side, randf_range(-0.7, 0.7)).normalized()
	elif what == "hic":
		hics = 1 + randi() % (1 + int(heat() * 2.6))
	Sfx.play("whale", Vector3(0, 0, -14), 0.9, 0.1)

func update(t: float, dt: float, rnd) -> void:
	now = t
	var live: bool = rnd.phase == "play"
	if live:
		play += dt
		act_t -= dt
		match phase_:
			"rest":
				if act_t <= 0.0:
					var list := ["roll", "roll", "spout", "tail", "hic"]
					list = list.filter(func(x): return x != last_act)
					start(list.pick_random())
					if not seen.has(act):
						seen[act] = true
						rnd.announce.emit(WORDS[act], Mats.YELLOW)
			"warn":
				if act_t <= 0.0:
					_go(rnd)
			"go":
				if act == "hic" and act_t <= 0.0 and hics > 0:
					_hic(rnd)
				elif act_t <= 0.0:
					last_act = act
					act = ""
					phase_ = "rest"
					act_t = lerpf(1.3, 0.25, heat())
		deck.slip = lerpf(0.62, 0.36, heat()) - 0.12 * fury()
		if act == "roll" and phase_ == "go" and not swung and heat() > 0.6 and act_t < 1.1:
			# and back to the other side
			swung = true
			act_t = 1.9
			lean = -lean
	var want := Vector2(sin(t * 0.7), cos(t * 0.53)) * 0.035
	if act == "roll":
		# a small lean the other way first, then the real one
		want = lean * (-0.07 if phase_ == "warn" else lerpf(0.25, 0.43, heat()))
	tilt_v += ((want - tilt) * 11.0 - tilt_v * 4.4) * dt
	tilt = (tilt + tilt_v * dt).limit_length(0.46)
	bump_v += (-bump * 90.0 - bump_v * 9.0) * dt
	bump += bump_v * dt
	deck.conveyor = Vector3(tilt.x, 0, tilt.y).normalized() * maxf(0.0, tilt.length() - 0.07) * (lerpf(16.0, 27.0, fury()) + maxf(0.0, play - 50.0) * 0.45)
	_show(t, dt, rnd)
	if front < 90.0:
		_wash(dt, rnd)
	if live:
		var what: String = WORDS[act] if act != "" else "HOLD ON..."
		hud_text = "%s   ·   ALIVE  %d" % [what, rnd.alive_count()]

func _go(rnd) -> void:
	phase_ = "go"
	match act:
		"roll":
			act_t = lerpf(1.9, 2.5, heat())
			swung = false
			Sfx.play("wave", null, 0.8, 0.05, 1.3)
		"spout":
			act_t = 0.9
			jet_t = 0.0
			Sfx.play("boom", Vector3.ZERO, 0.9, 0.05, 1.3)
			for i in 3:
				Fx.splash(Vector3(randf_range(-1, 1), 1.0 + i * 2.0, randf_range(-1, 1)), Color("c8f4ff"))
			for c in rnd.contestants:
				if c.hidden_out or c.status != "active":
					continue
				var d := Vector2(c.global_position.x, c.global_position.z)
				if d.length() < 3.7 and c.global_position.y < 5.0:
					d = d.normalized() if d.length() > 0.2 else Vector2.from_angle(randf() * TAU)
					c.knock(Vector3(d.x * 7.5, 13.5, d.y * 7.5), true)
					if c == rnd.watch:
						rnd.jolt("hit", 1.0)
		"tail":
			act_t = 2.3
			front = R + 0.5
			washed = {}
			Sfx.play("stamp", Vector3(0, 0, R), 1.0, 0.05, 0.8)
			Fx.splash(Vector3(-4, 0, R + 1), Color("c8f4ff"))
			Fx.splash(Vector3(4, 0, R + 1), Color("c8f4ff"))
			if rnd.watch:
				rnd.jolt("land", 0.7)
		"hic":
			_hic(rnd)

func _hic(rnd) -> void:
	hics -= 1
	act_t = 1.15
	bump_v = 7.5
	Sfx.play("bounce", Vector3.ZERO, 1.0, 0.05, 0.7)
	for c in rnd.contestants:
		if not c.hidden_out and c.grounded and c.global_position.y > -2.0:
			var d := Vector2(c.global_position.x, c.global_position.z).normalized()
			c.linear_velocity += Vector3(d.x * 2.2, 11.5 + 2.0 * heat(), d.y * 2.2)
			c.launched = true
			c.model.kick(4.0)
			if c == rnd.watch:
				rnd.jolt("bounce", 1.0)

func _wash(dt: float, rnd) -> void:
	var was := front
	front -= dt * lerpf(9.5, 12.5, heat())
	if front < -R - 1.0:
		front = 99.0
		return
	var inv := basis().inverse()
	for c in rnd.contestants:
		if c.hidden_out or c.status != "active" or washed.has(c):
			continue
		var l: Vector3 = inv * c.global_position
		if l.z <= was + 0.45 and l.z > front - 0.45:
			if l.y - 0.85 < 0.62 and l.y > -0.5:
				washed[c] = true
				c.knock(Vector3(randf_range(-1.5, 1.5), 5.0, -9.5), true)
				if c == rnd.watch:
					rnd.jolt("hit", 0.8)

func _show(t: float, dt: float, rnd) -> void:
	jet_t += dt
	jet.visible = jet_t < 0.9
	if jet.visible:
		var s := sin(clampf(jet_t / 0.9, 0.0, 1.0) * PI)
		jet.scale = Vector3(0.7 + 0.5 * s, maxf(0.05, s), 0.7 + 0.5 * s)
		jet.position = Vector3(0, 4.5 * s, 0)
	bubbles -= dt
	if act == "spout" and phase_ == "warn" and bubbles <= 0.0:
		bubbles = 0.09
		Fx.puff(basis() * Vector3(randf_range(-1.2, 1.2), 0.3, randf_range(-1.2, 1.2)), 2)
	ripple.visible = front < 90.0
	if ripple.visible:
		var wide := sqrt(maxf(0.5, R * R - front * front)) / R
		ripple.transform = Transform3D(basis() * Basis.from_scale(Vector3(maxf(0.15, wide), 1, 1)), basis() * Vector3(0, 0.0, front))
	var raise := 0.0
	if act == "tail":
		raise = 0.75 if phase_ == "warn" else -0.12
	flukes.rotation.x = lerp_angle(flukes.rotation.x, -raise + 0.08 * sin(t * 1.6), minf(1.0, dt * (5.0 if raise > 0.0 else 16.0)))
	# the brows drop when something is coming
	var cross := 0.5 if act != "" else 0.18
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		lids[i].rotation.z = lerpf(lids[i].rotation.z, s * cross, minf(1.0, dt * 8.0))
		lids[i].position.y = lerpf(lids[i].position.y, 3.45 if act != "" else 3.75, minf(1.0, dt * 8.0))

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	var c: Contestant = b.c
	var p := c.global_position
	var me := Vector2(p.x, p.z)
	if think:
		b.memo.lag = b.memo.get("lag", Vector2.ZERO).lerp(tilt, 0.14 + 0.3 * b.p.skill)
		b.retarget_t -= 0.1
		if not (b.target is Vector2) or b.retarget_t <= 0.0:
			b.target = Vector2.from_angle(randf() * TAU) * randf_range(3.6, 6.4)
			b.retarget_t = randf_range(1.4, 3.6)
		if b.memo.get("act", "") != act + phase_:
			b.memo.act = act + phase_
			b.memo.late = randf_range(0.1, 0.75 - 0.45 * b.p.skill)
			b.memo.asleep = randf() < b.p.mistake * 1.4 + 0.22 * fury()
			b.memo.beat = b.gauss() * (1.0 - b.p.skill) * 0.2
	if not (b.target is Vector2):
		return Vector2.ZERO
	b.memo.late = b.memo.get("late", 0.3) - dt
	var goal: Vector2 = (b.target - b.memo.get("lag", Vector2.ZERO) * (9.0 + 13.0 * b.p.skill)).limit_length(9.0)
	if act == "spout" and phase_ == "warn" and b.memo.late <= 0.0 and not b.memo.asleep and me.length() < 5.0:
		goal = (me.normalized() if me.length() > 0.3 else Vector2(1, 0)) * 6.4
	if front < 90.0 and c.grounded and not b.memo.asleep:
		var eta: float = (front - p.z) / 11.0
		if eta > 0.0 and eta < 0.24 + b.memo.beat:
			b.jump()
	var far := goal - me
	var m: Vector2 = far.normalized() * minf(1.0, far.length() * 0.45) * (0.5 + 0.5 * minf(1.0, tilt.length() * 5.0)) if far.length() > 0.7 else Vector2.ZERO
	m = (m - Vector2(deck.conveyor.x, deck.conveyor.z) / 8.2 * (0.35 + 0.65 * b.p.skill)).limit_length(1.0)
	if think and c.grounded and act != "roll" and randf() < 0.035 * b.p.aggression:
		for o in b.round_ref.contestants:
			if o != c and not o.hidden_out and o.status == "active" and o.global_position.distance_to(p) < 2.6 and me.length() < 7.0:
				c.input.dive = true
				return Vector2(o.global_position.x - p.x, o.global_position.z - p.z).normalized()
	return m
