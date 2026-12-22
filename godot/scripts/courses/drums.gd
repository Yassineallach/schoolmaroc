extends Course
## Rhythm: the octopus plays one bar, then everybody has to jump it back.
## Yellow beat = the drum kicks from below: be in the air. Pink beat = a tentacle whips overhead: keep your feet down.
## Three hearts each. Later the lamps go dark for the answer, and the beat gets faster.

const R := 12.5
const STAGE := Vector3(0, 0, -19.5)
const HEARTS := 3
const WINDOW := 0.15          # phones play sound a little late, so this is generous
## Each bar has eight steps: L = low (jump), H = high (stay down), . = rest. Low beats that touch take one long jump.
const EASY := ["L...L...", "L...L.L.", "L.L.L...", "L..L..L.", "LL..L...", "L...LL.."]
const MIXED := ["L.H.L...", "H...L.H.", "L.H.L.H.", "LL.HL...", "H.L.H.L.", "L..HL..H"]
const HARD := ["L.HL.HL.", "LL.HLL.H", "H.LL.HL.", "L.HL.LL.", "HL.HL.HL", "LL.HL.HL"]

var step := 0.34
var clock := 0.0                  # time inside the current bar
var bar := "rest"                 # rest, call, answer
var tune := ""
var round_no := 0
var last_step := -1
var hearts := {}
var nodes := {}                   # racer -> hearts over its head
var shown := ""                   # what the strip on the screen shows right now
var told := {}                    # racers whose hearts are visible for a moment
var skin_mat: StandardMaterial3D
var waves: Array = []
var ring_at: Array = [99.0, 99.0, 99.0]
var arms: Array = []
var octo: Node3D
var whip: Node3D
var whip_t := 9.0
var thump := 0.0
var judge := {}                   # the beat being judged: { "kind", "t", "ok": {} }
var hurt_until := {}
var dark := false
var beat_glow := 0.0
var glow_color := Color.WHITE

func _init() -> void:
	mode = "survival"
	kill_y = -6.0
	sea_y = -9.0
	duration = 110.0
	custom_ai = true
	flyover = [Vector3(0, 20, 32), Vector3(20, 10, 0), Vector3(0, 6, -8), Vector3(-18, 8, 2), Vector3(0, 11, 22)]
	finish_area = {"x": [-7.0, 7.0], "z": [-7.0, 7.0]}

func build(k: Kit, rnd) -> void:
	# the stage is a drum
	skin_mat = Mats.mat(Color("fff4dc"), 0.6).duplicate()
	k._mesh(Mats.tube(R, R, 0.3, 56), skin_mat, Transform3D(Basis(), Vector3(0, -0.15, 0)))
	k._mesh(Mats.tube(R - 1.2, R - 0.2, 5.0, 56), Mats.tex_mat(Mats.stripe_tex(Mats.PURPLE, Color("a98bff"), 16)), Transform3D(Basis(), Vector3(0, -2.85, 0)))
	var trim := []
	for i in 36:
		var a := TAU * i / 36.0
		trim.append([Mats.ball(0.55, 10), Transform3D(Basis.from_scale(Vector3(1, 0.6, 1)), Vector3(cos(a) * (R + 0.1), -0.28, sin(a) * (R + 0.1))), Mats.YELLOW if i % 2 else Mats.HOT])
		if i % 3 == 0:
			trim.append([Mats.tube(0.12, 0.12, 4.6, 6), Transform3D(Basis(Vector3(-sin(a), 0, cos(a)), 0.0), Vector3(cos(a) * (R + 0.02), -2.6, sin(a) * (R + 0.02))), Color("fffaf0")])
	k._mesh(Mats.toy_mesh(trim), Mats.paint())
	k.floor_ring(Vector3(0, 0.02, 0), 4.5, 0.3, Color("ffc9e6"))
	k.floor_ring(Vector3(0, 0.02, 0), 8.5, 0.3, Color("c9e6ff"))
	var body := CylinderShape3D.new()
	body.radius = R
	body.height = 1.0
	k._add_shape(k.statics, body, Transform3D(Basis(), Vector3(0, -0.5, 0)))
	k.pillar(Vector3.ZERO, 4.0, -5, -20, Mats.PURPLE)
	for s in [-1, 1]:
		k.bleachers(Vector3(s * (R + 8), -2, 2), -PI / 2 * s, 20)
		k.balloon(Vector3(s * 17, 8, -6), [Mats.YELLOW, Mats.EDGE][(s + 1) / 2])
		k.balloon(Vector3(s * 19, 7, 12), [Mats.BLUE, Mats.MINT][(s + 1) / 2])
	_octopus(k)
	var tm := TorusMesh.new()
	tm.inner_radius = 0.94
	tm.outer_radius = 1.0
	tm.rings = 48
	tm.ring_segments = 6
	for i in 3:
		var n := k._mesh(tm, Mats.glow(Color(1, 0.85, 0.3, 0.9)))
		n.visible = false
		waves.append(n)
	# the tentacle that whips over everybody
	whip = Node3D.new()
	k.root.add_child(whip)
	var parts := []
	for i in 22:
		var u := i / 21.0
		parts.append([Mats.ball(lerpf(1.0, 0.45, u), 12), Transform3D(Basis(), Vector3(0, 3.0 + sin(u * 9.0) * 0.2, 6.0 + u * 27.0)), Color("ff6fae") if i % 2 else Color("ff9cc8")])
	k._mesh(Mats.toy_mesh(parts), Mats.paint(), Transform3D.IDENTITY, whip)
	whip.position = STAGE
	whip.visible = false
	var heart := []
	for n in HEARTS:
		var hs := []
		for i in n + 1:
			var x := (i - n / 2.0) * 0.4
			for s in [-1.0, 1.0]:
				hs.append([Mats.ball(0.115, 8), Transform3D(Basis(), Vector3(x + s * 0.075, 0.05, 0)), Color("ff3d6e")])
			hs.append([Mats.tube(0.0, 0.175, 0.24, 8), Transform3D(Basis.from_scale(Vector3(1, 1, 0.6)), Vector3(x, -0.11, 0)), Color("ff3d6e")])
		heart.append(Mats.toy_mesh(hs))
	for c in rnd.contestants:
		hearts[c] = HEARTS
		var n := k._mesh(heart[HEARTS - 1], Mats.paint())
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.set_meta("sizes", heart)
		nodes[c] = n

func _octopus(k: Kit) -> void:
	octo = Node3D.new()
	octo.position = STAGE
	k.root.add_child(octo)
	var skin := Color("ff7fb8")
	var dark_c := Color("e0559a")
	var parts := [[Mats.ball(4.4, 32), Transform3D(Basis.from_scale(Vector3(1, 1.08, 0.92)), Vector3(0, 4.6, 0)), skin], [Mats.ball(3.7, 26), Transform3D(Basis.from_scale(Vector3(1.05, 0.5, 1)), Vector3(0, 1.6, 0.3)), skin]]
	for b in [[-2.6, 7.4, 1.9, 0.5], [2.4, 7.9, 1.4, 0.65], [0.4, 8.7, 1.9, 0.4], [-3.6, 5.4, 1.9, 0.35], [3.6, 5.9, 1.7, 0.4]]:
		parts.append([Mats.ball(b[3], 10), Transform3D(Basis(), Vector3(b[0], b[1], b[2])), Color("ffb3d9")])
	for s in [-1.0, 1.0]:
		# two pill eyes like everybody in this world, and round cheeks
		parts.append([Mats.ball(0.62, 16), Transform3D(Basis.from_scale(Vector3(0.75, 1.15, 0.4)), Vector3(s * 1.35, 4.9, 3.95)), Color("2a1f4d")])
		parts.append([Mats.ball(0.16, 8), Transform3D(Basis(), Vector3(s * 1.35 + 0.14, 5.25, 4.2)), Color.WHITE])
		parts.append([Mats.ball(0.55, 12), Transform3D(Basis.from_scale(Vector3(1, 0.6, 0.35)), Vector3(s * 2.45, 3.85, 3.55)), Color("ff4f93")])
		# headphones
		parts.append([Mats.ball(1.25, 16), Transform3D(Basis.from_scale(Vector3(0.5, 1, 1)), Vector3(s * 4.35, 5.0, 0)), Mats.YELLOW])
		parts.append([Mats.ball(0.8, 12), Transform3D(Basis.from_scale(Vector3(0.5, 1, 1)), Vector3(s * 4.8, 5.0, 0)), Mats.PURPLE])
		for i in 3:
			for j in 7:
				var u := j / 6.0
				var a: float = 0.35 + i * 0.75
				parts.append([Mats.ball(lerpf(0.85, 0.35, u), 12), Transform3D(Basis(), Vector3(s * (1.8 + u * 4.6) * cos(a * 0.6), 0.9 - sin(u * PI) * 0.6 + u * u * 1.0, 2.4 - i * 2.2 + u * 0.8)), skin if j % 2 else dark_c])
	for i in 13:
		var a := PI * i / 12.0
		parts.append([Mats.ball(0.36, 10), Transform3D(Basis(), Vector3(cos(a) * 4.45, 5.4 + sin(a) * 4.5, 0)), Color("5b3fd0")])
	# a small open smile
	parts.append([Mats.ball(0.6, 12), Transform3D(Basis.from_scale(Vector3(1.1, 0.7, 0.3)), Vector3(0, 3.75, 4.0)), Color("8a1f5c")])
	k._mesh(Mats.toy_mesh(parts), Mats.paint(), Transform3D.IDENTITY, octo)
	# two drums of his own and the arms that play them
	for s in [-1.0, 1.0]:
		var low: bool = s < 0
		var c: Color = Mats.YELLOW if low else Mats.EDGE
		k._mesh(Mats.toy_mesh([[Mats.tube(1.35, 1.7, 1.6, 26), Transform3D(Basis(), Vector3(s * 4.6, 0.6, 5.2)), c], [Mats.tube(1.6, 1.6, 0.14, 26), Transform3D(Basis(), Vector3(s * 4.6, 1.46, 5.2)), Color("fff8e8")]]), Mats.paint(), Transform3D.IDENTITY, octo)
		var arm := Node3D.new()
		arm.position = Vector3(s * 3.2, 3.2, 2.4)
		octo.add_child(arm)
		var ps := []
		for j in 8:
			var u := j / 7.0
			ps.append([Mats.ball(lerpf(0.8, 0.42, u), 12), Transform3D(Basis(), Vector3(s * u * 1.4, sin(u * PI) * 1.5, u * 2.9)), skin if j % 2 else dark_c])
		ps.append([Mats.tube(0.13, 0.13, 1.7, 8), Transform3D(Basis(Vector3.RIGHT, 1.25), Vector3(s * 1.4, 0.0, 3.2)), Color("fffaf0")])
		ps.append([Mats.ball(0.34, 10), Transform3D(Basis(), Vector3(s * 1.4, -0.25, 4.0)), c])
		k._mesh(Mats.toy_mesh(ps), Mats.paint(), Transform3D.IDENTITY, arm)
		arms.append(arm)

func spawns(n: int) -> Array:
	var out := []
	for s in Course.ring_spawns(n, 1.2, 9.8):
		out.append({"pos": s.pos, "yaw": PI})
	return out

func update(t: float, dt: float, rnd) -> void:
	if rnd.phase == "play":
		clock += dt
		_play(rnd)
		_judging(dt, rnd)
	_show(t, dt, rnd)

func bar_length() -> float:
	return step * (4.0 if bar == "rest" else 8.0)

func _play(rnd) -> void:
	if clock >= bar_length():
		clock -= bar_length()
		last_step = -1
		match bar:
			"rest":
				bar = "call"
				_compose()
			"call":
				bar = "answer"
				if dark:
					shown = "????????"
			"answer":
				bar = "rest"
				round_no += 1
	var s := int(clock / step)
	if s == last_step:
		return
	last_step = s
	# a quiet groove underneath, so there is always a beat to lean on
	Sfx.play("drum_hat", null, 0.55 if s % 2 == 0 else 0.3, 0.0, 1.0 if s % 4 else 1.25)
	if bar == "rest":
		if s % 2 == 0:
			Sfx.play("tick", null, 0.5)
		return
	var what := tune[s]
	if what == ".":
		return
	if bar == "call":
		shown[s] = what
		_drum(what, 0.8)
	else:
		_drum(what, 1.0)
		judge = {"kind": what, "t": clock - s * step, "ok": {}, "done": false}
		if dark:
			shown[s] = what
		if what == "L":
			_kick()
		else:
			whip_t = -0.02
			Sfx.play("swish", Vector3(0, 3, 0), 1.0, 0.0, 0.7)

func _compose() -> void:
	var list: Array = EASY if round_no < 3 else (EASY + MIXED if round_no < 5 else (MIXED if round_no < 9 else MIXED + HARD))
	var old := tune
	while tune == old:
		tune = list.pick_random()
	step = maxf(0.265, 0.34 - 0.0065 * round_no)
	dark = round_no >= 5 and round_no % 2 == 1
	shown = "........"

func _drum(what: String, vol: float) -> void:
	Sfx.play("drum_low" if what == "L" else "drum_high", null, vol, 0.0)
	arms[0 if what == "L" else 1].set_meta("hit", 1.0)
	thump = 1.0

func _kick() -> void:
	beat_glow = 1.0
	glow_color = Mats.YELLOW
	for i in 3:
		if ring_at[i] > 1.0:
			ring_at[i] = 0.0
			break

## A racer passes if it is right at any moment close to the beat: nobody loses a heart over a single frame.
func _judging(dt: float, rnd) -> void:
	if judge.is_empty() or judge.done:
		return
	judge.t += dt
	for c in rnd.contestants:
		if c.hidden_out or c.status != "active":
			continue
		var air: bool = not c.grounded and c.global_position.y - 0.85 > 0.12
		if (judge.kind == "L" and air) or (judge.kind == "H" and (c.grounded or c.global_position.y - 0.85 < 0.55)):
			judge.ok[c] = true
	if judge.t < WINDOW:
		return
	judge.done = true
	var good := 0
	for c in rnd.contestants:
		if c.hidden_out or c.status != "active" or c.global_position.y < -0.5:
			continue
		if judge.ok.has(c):
			good += 1
			if c == rnd.watch:
				Fx.ring(c.global_position - Vector3(0, 0.6, 0), Mats.MINT, 2.2, 0.25)
		elif rnd.play_time > hurt_until.get(c, 0.0):
			_miss(c, rnd)

func _miss(c: Contestant, rnd) -> void:
	hurt_until[c] = rnd.play_time + step * 3.0
	hearts[c] -= 1
	Sfx.play("miss", c.global_position, 1.0 if c == rnd.watch else 0.35, 0.08)
	Fx.impact(c.global_position + Vector3(0, 1.0, 0), 0.5)
	if c == rnd.watch:
		rnd.jolt("hit", 0.8)
	if hearts[c] <= 0:
		if rnd.alive_count() > rnd.target:
			Fx.poof(null, c.global_position)
			Fx.confetti(c.global_position + Vector3(0, 1, 0), 12, 2.0)
			Sfx.play("pop", c.global_position, 0.9)
			Sfx.voice("fall", c, 0.6)
			rnd.eliminate(c)
			return
		hearts[c] = 1
	told[c] = 1.6
	nodes[c].mesh = nodes[c].get_meta("sizes")[hearts[c] - 1]
	# up in the air or flat on the belly, but never off the stage
	c.linear_velocity = Vector3(randf_range(-1.5, 1.5), 7.0 if judge.kind == "L" else -4.0, randf_range(-1.5, 1.5))
	c.model.kick(-4.0)
	c.model.flop(randf_range(-4, 4), randf_range(-4, 4))

func _show(t: float, dt: float, rnd) -> void:
	thump = move_toward(thump, 0.0, dt * 4.0)
	beat_glow = move_toward(beat_glow, 0.0, dt * 3.4)
	octo.scale = Vector3(1.0 + 0.05 * thump, 1.0 - 0.07 * thump, 1.0 + 0.05 * thump)
	octo.rotation.z = sin(t * PI / (step * 4.0)) * 0.05
	octo.position = STAGE + Vector3(0, -0.6 + sin(t * 1.5) * 0.15, 0)
	for a in arms:
		var h: float = move_toward(a.get_meta("hit", 0.0), 0.0, dt * 5.0)
		a.set_meta("hit", h)
		a.rotation.x = lerpf(-0.45, 0.22, h * h)
	skin_mat.albedo_color = Color("fff4dc").lerp(glow_color, beat_glow * (0.35 if G.calm() else 0.75))
	for i in 3:
		ring_at[i] += dt * 2.6
		waves[i].visible = ring_at[i] < 1.0
		var r: float = 1.0 + ring_at[i] * (R - 1.0)
		waves[i].position = Vector3(0, 0.12, 0)
		waves[i].scale = Vector3(r, 3.0, r)
	whip_t += dt
	whip.visible = whip_t < 0.34
	whip.rotation.y = lerpf(-1.1, 1.1, clampf(whip_t / 0.32, 0.0, 1.0)) * (1.0 if round_no % 2 else -1.0)
	strip = {} if rnd.phase != "play" else {"tune": shown, "at": clock / step if bar != "rest" else -1.0, "mine": bar == "answer", "word": {"rest": "GET READY", "call": "LISTEN", "answer": "YOUR TURN!"}[bar]}
	for c in nodes:
		# hearts show for a moment when one is lost, over the heads they belong to
		var n: MeshInstance3D = nodes[c]
		told[c] = maxf(0.0, told.get(c, 0.0) - dt)
		n.visible = told[c] > 0.0 and not c.hidden_out and c.status != "eliminated"
		if n.visible:
			n.position = c.global_position + Vector3(0, 1.75 if c.look.get("hat", "none") == "none" else 2.1, 0)
	if rnd.watch and rnd.phase == "play":
		hud_text = "HEARTS  %d   ·   ALIVE  %d   ·   NEED  %d" % [hearts.get(rnd.watch, 0), rnd.alive_count(), rnd.target]

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	var c: Contestant = b.c
	var p := c.global_position
	var me := Vector2(p.x, p.z)
	if bar == "answer":
		# decide about every beat once, a little before it comes
		var s := int(clock / step)
		for i in range(s, mini(s + 3, 8)):
			var key := round_no * 10 + i
			var eta := i * step - clock
			if tune[i] == "L" and b.memo.get("done", -1) < key and eta > -0.05:
				if not b.memo.has("off") or b.memo.get("off_key", -1) != key:
					b.memo.off_key = key
					var nerve: float = 1.05 - b.p.skill + (0.12 if dark else 0.0) + 0.012 * round_no
					b.memo.off = b.gauss() * nerve * 0.23
					b.memo.forget = randf() < nerve * 0.13 + b.p.mistake * 0.3
				if eta < 0.15 + b.memo.off:
					b.memo.done = key
					# one jump covers two beats that touch
					if i < 7 and tune[i + 1] == "L":
						b.memo.done = key + 1
					if not b.memo.forget and c.grounded:
						c.input.jump = true
						# short hop if the next beat wants feet on the ground
						b.memo.short = i < 6 and (tune[i + 1] == "H" or tune[i + 2] == "H")
				break
		if not c.grounded:
			c.input.hold = not (b.memo.get("short", false) and c.linear_velocity.y > 0.0 and c.global_position.y > 1.5)
		else:
			c.input.hold = true
			if think and randf() < (1.0 - b.p.skill) * 0.012:
				c.input.jump = true          # nerves
		return -me * 0.02 if me.length() > R - 3.0 else Vector2.ZERO
	# find some room and face the octopus while he plays
	b.retarget_t -= dt
	if not (b.target is Vector2) or b.retarget_t <= 0.0:
		b.target = Vector2.from_angle(randf() * TAU) * sqrt(randf()) * (R - 3.5)
		b.retarget_t = randf_range(3.0, 7.0)
	var push := Vector2.ZERO
	for o in b.round_ref.contestants:
		if o != c and not o.hidden_out:
			var d := me - Vector2(o.global_position.x, o.global_position.z)
			if d.length() < 1.7 and d.length() > 0.01:
				push += d.normalized() * (1.7 - d.length())
	if bar == "rest":
		return (b.seek(b.target.x, b.target.y, 0.55) + push * 0.6).limit_length(1.0)
	if push.length() > 0.3:
		return push.limit_length(0.5)
	return Vector2(0, -0.09) if absf(wrapf(c.yaw - PI, -PI, PI)) > 0.4 else Vector2.ZERO
