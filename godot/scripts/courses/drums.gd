extends Course
## Rhythm: the octopus plays one bar, then everybody has to jump it back.
## Yellow beat = the drum kicks from below: be in the air. Pink beat = a tentacle whips overhead: keep your feet down.
## Layout 1: the drum has a blue and an orange half. A = only the blue one kicks, B = only the orange one.
## Layout 2: seven drums. He lights some of them up four times running, then they kick in the same order.
## Three hearts each. Later the lamps go dark for the answer, and the beat gets faster.

const R := 12.5
const STAGE := Vector3(0, 0, -19.5)
const HEARTS := 3
const WINDOW := 0.15          # phones play sound a little late, so this is generous
## Each bar has eight steps: L = low (jump), H = high (stay down), . = rest. Low beats that touch take one long jump.
const EASY := ["L...L...", "L...L.L.", "L.L.L...", "L..L..L.", "LL..L...", "L...LL.."]
const MIXED := ["L.H.L...", "H...L.H.", "L.H.L.H.", "LL.HL...", "H.L.H.L.", "L..HL..H"]
const HARD := ["L.HL.HL.", "LL.HLL.H", "H.LL.HL.", "L.HL.LL.", "HL.HL.HL", "LL.HL.HL"]
const SIDES := [["AAA.....", "BBB.....", "AAA.L...", "BBB.L...", "L...AAA.", "L...BBB."], ["AAA.BBB.", "BBB.AAA.", "AAA.BBBH", "BBB.AAAH", "L.AAA.L.", "L.BBB.L."], ["AAABBB.L", "BBBAAA.L", "HAAA.BBB", "HBBB.AAA", "AAABBBH.", "BBBAAAH."]]
const BLUE_HALF := Color("8fd0ff")
const ORANGE_HALF := Color("ffc27a")
## Seven drums: the middle one and six round it.
const SMALL := 3.1
const APART := 6.5
const TRAY := 10.6
const TINTS := ["fff4dc", "ff8fb4", "ffb46a", "ffe06a", "8fe6a8", "8fd0ff", "c5a6ff"]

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
var half_mat: StandardMaterial3D          # the orange half; skin_mat is the blue one then
var halves := [0.0, 0.0]                  # how brightly each half glows
var pans: Array = []                      # seven drums: { "p": Vector2, "mat", "node", "hop", "hot", "color" }
var song: Array = []                      # which of them kick, four times: [[int]]
var backwards := false

func _init() -> void:
	mode = "survival"
	kill_y = -6.0
	sea_y = -9.0
	duration = 110.0
	custom_ai = true
	flyover = [Vector3(0, 20, 32), Vector3(20, 10, 0), Vector3(0, 6, -8), Vector3(-18, 8, 2), Vector3(0, 11, 22)]
	finish_area = {"x": [-7.0, 7.0], "z": [-7.0, 7.0]}

func build(k: Kit, rnd) -> void:
	if layout == 2:
		_seven(k)
	else:
		_stage(k)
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
	k.toy("tentacle", Vector3.ZERO, Color.WHITE, whip)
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

func _stage(k: Kit) -> void:
	# the stage is a drum
	skin_mat = Mats.mat(Color("fff4dc"), 0.6).duplicate()
	if layout == 1:
		half_mat = Mats.mat(ORANGE_HALF, 0.6).duplicate()
		skin_mat.albedo_color = BLUE_HALF
		for s in [-1.0, 1.0]:
			k._mesh(_half(s), skin_mat if s < 0.0 else half_mat)
		k._mesh(Mats.rbox(Vector3(0.36, 0.08, R * 2.0 - 0.1), 0.04), Mats.mat(Color("fffaf0"), 0.5), Transform3D(Basis(), Vector3(0, 0.0, 0)))
	else:
		k._mesh(Mats.tube(R, R, 0.3, 56), skin_mat, Transform3D(Basis(), Vector3(0, -0.15, 0)))
	k.toy("drum_shell", Vector3(0, -5.0, 0))
	if layout == 0:
		k.floor_ring(Vector3(0, 0.02, 0), 4.5, 0.3, Color("ffc9e6"))
		k.floor_ring(Vector3(0, 0.02, 0), 8.5, 0.3, Color("c9e6ff"))
	var body := CylinderShape3D.new()
	body.radius = R
	body.height = 1.0
	k._add_shape(k.statics, body, Transform3D(Basis(), Vector3(0, -0.5, 0)))
	k.pillar(Vector3.ZERO, 4.0, -5, -20, Mats.PURPLE)

## Half a drum skin, left (-1) or right (1).
static func _half(s: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in 28:
		var a := lerpf(-PI / 2, PI / 2, i / 28.0)
		var b := lerpf(-PI / 2, PI / 2, (i + 1) / 28.0)
		var p := Vector3(cos(a) * s, 0, sin(a)) * R
		var q := Vector3(cos(b) * s, 0, sin(b)) * R
		for v in [Vector3.ZERO, p, q] if s > 0.0 else [Vector3.ZERO, q, p]:
			st.add_vertex(v)
	return st.commit()

## Seven drums close together in one big tray, whose floor lies a little lower.
func _seven(k: Kit) -> void:
	k.toy("drum_shell", Vector3(0, -5.24, 0)).scale = Vector3(TRAY, 1.0, TRAY) / Vector3(12.3, 1.0, 12.3)
	k._mesh(Mats.tube(TRAY, TRAY, 0.3, 56), Mats.relief("studs", Color("6f52c9")), Transform3D(Basis(), Vector3(0, -0.39, 0)))
	var tray := CylinderShape3D.new()
	tray.radius = TRAY + 0.2
	tray.height = 2.0
	k._add_shape(k.statics, tray, Transform3D(Basis(), Vector3(0, -1.24, 0)))
	k.pillar(Vector3.ZERO, 4.0, -5, -20, Mats.PURPLE)
	for i in 7:
		var a := TAU * (i - 1) / 6.0 + PI / 6.0
		var p := Vector2.ZERO if i == 0 else Vector2(cos(a), sin(a)) * APART
		var n := Node3D.new()
		n.position = Vector3(p.x, 0, p.y)
		k.root.add_child(n)
		var c := Color(TINTS[i])
		n.add_child(World.prop("tricks", "drum_small", c.lerp([Mats.PURPLE, Mats.HOT, Mats.ORANGE, Mats.YELLOW, Mats.MINT, Mats.BLUE, Mats.PURPLE][i], 0.75)))
		var m: StandardMaterial3D = Mats.mat(c, 0.6).duplicate()
		k._mesh(Mats.tube(SMALL, SMALL, 0.3, 40), m, Transform3D(Basis(), Vector3(0, -0.15, 0)), n)
		var body := CylinderShape3D.new()
		body.radius = SMALL + 0.1
		body.height = 2.2
		k._add_shape(k.statics, body, Transform3D(Basis(), Vector3(p.x, -1.1, p.y)))
		pans.append({"p": p, "mat": m, "node": n, "hop": 0.0, "hot": 0.0, "color": c})

func _octopus(k: Kit) -> void:
	octo = Node3D.new()
	octo.position = STAGE
	k.root.add_child(octo)
	k.toy("octopus", Vector3.ZERO, Color.WHITE, octo)
	# the arms that play his two drums
	for s in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(s * 3.2, 3.2, 2.4)
		octo.add_child(arm)
		k.toy("octo_arm", Vector3.ZERO, Color.WHITE, arm).scale.x = s
		arms.append(arm)

func spawns(n: int) -> Array:
	var out := []
	if layout == 2:
		for i in n:
			var p: Vector2 = pan_at(i % 7) + (Vector2.from_angle(TAU * (i / 7) / 5.0 + 0.4) * 1.7 if n > 7 else Vector2.ZERO)
			out.append({"pos": Vector3(p.x, 1.2, p.y), "yaw": PI})
		out.shuffle()
		return out
	for s in Course.ring_spawns(n, 1.2, 9.8):
		out.append({"pos": s.pos, "yaw": PI})
	return out

static func pan_at(i: int) -> Vector2:
	return Vector2.ZERO if i == 0 else Vector2.from_angle(TAU * (i - 1) / 6.0 + PI / 6.0) * APART

## The drum under this place.
static func pan_of(p: Vector3) -> int:
	var best := 0
	for i in range(1, 7):
		if pan_at(i).distance_to(Vector2(p.x, p.z)) < pan_at(best).distance_to(Vector2(p.x, p.z)):
			best = i
	return best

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
	if layout == 2:
		_beat_of_seven(s)
		return
	if bar == "call":
		shown[s] = what
		_drum(what, 0.8)
		if what in "AB":
			halves["AB".find(what)] = 0.45
	else:
		_drum(what, 1.0)
		judge = {"kind": what, "t": clock - s * step, "ok": {}, "done": false}
		if dark:
			shown[s] = what
		if what in "AB":
			halves["AB".find(what)] = 1.0
			Fx.dust(null, Vector3(-6.0 if what == "A" else 6.0, 0.1, randf_range(-6, 6)))
		elif what == "L":
			_kick()
		else:
			whip_t = -0.02
			Sfx.play("swish", Vector3(0, 3, 0), 1.0, 0.0, 0.7)

func _compose() -> void:
	if layout == 2:
		_compose_seven()
		return
	if layout == 1:
		_compose_sides()
		return
	var list: Array = EASY if round_no < 3 else (EASY + MIXED if round_no < 5 else (MIXED if round_no < 9 else MIXED + HARD))
	var old := tune
	while tune == old:
		tune = list.pick_random()
	step = maxf(0.265, 0.34 - 0.0065 * round_no)
	dark = round_no >= 5 and round_no % 2 == 1
	shown = "........"

func _compose_sides() -> void:
	var list: Array = SIDES[0] if round_no < 2 else (SIDES[0] + SIDES[1] if round_no < 4 else (SIDES[1] if round_no < 7 else SIDES[1] + SIDES[2]))
	var old := tune
	while tune == old:
		tune = list.pick_random()
	step = maxf(0.275, 0.35 - 0.0065 * round_no)
	dark = round_no >= 5 and round_no % 2 == 1
	shown = "........"

## Four beats in a bar, each with some of the seven drums. At least two of the quiet ones always lie next to a quiet one of the beat before.
func _compose_seven() -> void:
	tune = "D.D.D.D."
	step = maxf(0.36, 0.46 - 0.009 * round_no)
	backwards = round_no >= 4 and round_no % 3 == 1
	var many := mini(5, 2 + (round_no + 1) / 2)
	song = []
	for i in 4:
		var hot := []
		for tries in 40:
			var order := range(7)
			order.shuffle()
			hot = order.slice(0, many)
			if song.is_empty():
				break
			var ways := range(7).filter(func(x): return not hot.has(x) and range(7).any(func(y): return not song[-1].has(y) and (x == y or pan_at(x).distance_to(pan_at(y)) < APART + 0.5)))
			if ways.size() >= 7 - many and hot != song[-1] and range(7).any(func(x): return hot.has(x) and not song[-1].has(x)):
				break
		song.append(hot)
	shown = tune

## Which drums kick at this moment of the answer.
func hot_at(beat: int) -> Array:
	return song[3 - beat if backwards else beat]

func _beat_of_seven(s: int) -> void:
	var beat := s / 2
	var hot: Array = song[beat] if bar == "call" else hot_at(beat)
	for i in hot:
		pans[i].hop = 0.5 if bar == "call" else 1.0
		pans[i].hot = 1.0
	Sfx.play("drum_high" if bar == "call" else "drum_low", null, 0.9, 0.0, 0.8 + 0.12 * hot[0])
	arms[beat % 2].set_meta("hit", 1.0)
	thump = 1.0
	if bar == "answer":
		judge = {"kind": "D", "t": clock - s * step, "ok": {}, "done": false, "hot": hot}
		for i in hot:
			Fx.ring(Vector3(pans[i].p.x, 0.2, pans[i].p.y), Mats.RED, 6.4, 0.35)

func _drum(what: String, vol: float) -> void:
	Sfx.play("drum_high" if what == "H" else "drum_low", null, vol, 0.0, 1.0 if what in "LH" else (0.85 if what == "A" else 1.25))
	arms[0 if what in "LA" else 1].set_meta("hit", 1.0)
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
		if (judge.kind != "H" and air) or (judge.kind == "H" and (c.grounded or c.global_position.y - 0.85 < 0.55)):
			judge.ok[c] = true
		elif judge.kind == "A" and c.global_position.x > 0.0 or judge.kind == "B" and c.global_position.x < 0.0:
			judge.ok[c] = true
		elif judge.kind == "D" and not judge.hot.has(pan_of(c.global_position)):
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
	c.linear_velocity = Vector3(randf_range(-1.5, 1.5), 7.0 if judge.kind != "H" else -4.0, randf_range(-1.5, 1.5))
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
	var most := 0.35 if G.calm() else 0.75
	if layout == 0:
		skin_mat.albedo_color = Color("fff4dc").lerp(glow_color, beat_glow * most)
	elif layout == 1:
		for i in 2:
			halves[i] = move_toward(halves[i], 0.0, dt * 3.0)
			var m: StandardMaterial3D = [skin_mat, half_mat][i]
			m.albedo_color = [BLUE_HALF, ORANGE_HALF][i].lerp(glow_color, beat_glow * most).lerp([Color("1f6dff"), Color("ff5a1f")][i], halves[i] * (most + 0.2))
	for p in pans:
		p.hop = move_toward(p.hop, 0.0, dt * 4.0)
		p.hot = move_toward(p.hot, 0.0, dt / (step * 1.9))
		p.mat.albedo_color = p.color.lerp(Color("fffbe0") if bar == "call" else Color("ff3b4f"), p.hot * (0.6 if G.calm() else 1.0))
		p.mat.emission_enabled = p.hot > 0.0
		p.mat.emission = Color("ffd23f") if bar == "call" else Color("ff2d3f")
		p.mat.emission_energy_multiplier = p.hot * (0.35 if G.calm() else 0.9)
		p.node.scale = Vector3(1.0 + 0.02 * p.hop, 1.0 + 0.05 * p.hop, 1.0 + 0.02 * p.hop)
	for i in 3:
		ring_at[i] += dt * 2.6
		waves[i].visible = ring_at[i] < 1.0
		var r: float = 1.0 + ring_at[i] * (R - 1.0)
		waves[i].position = Vector3(0, 0.12, 0)
		waves[i].scale = Vector3(r, 3.0, r)
	whip_t += dt
	whip.visible = whip_t < 0.34
	whip.rotation.y = lerpf(-1.1, 1.1, clampf(whip_t / 0.32, 0.0, 1.0)) * (1.0 if round_no % 2 else -1.0)
	strip = {} if rnd.phase != "play" else {"tune": shown, "at": clock / step if bar != "rest" else -1.0, "mine": bar == "answer", "word": {"rest": "GET READY", "call": "LISTEN" if layout != 2 else "WATCH", "answer": "YOUR TURN!" if not backwards else "BACKWARDS!"}[bar]}
	for c in nodes:
		# hearts show for a moment when one is lost, over the heads they belong to
		var n: MeshInstance3D = nodes[c]
		told[c] = maxf(0.0, told.get(c, 0.0) - dt)
		n.visible = told[c] > 0.0 and not c.hidden_out and c.status != "eliminated"
		if n.visible:
			n.position = c.global_position + Vector3(0, 1.75 if c.look.get("hat", "none") == "none" else 2.1, 0)
	if rnd.watch and rnd.phase == "play":
		hud_text = "HEARTS  %d   ·   %s" % [hearts.get(rnd.watch, 0), rnd.alive_text()]

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	var c: Contestant = b.c
	var p := c.global_position
	var me := Vector2(p.x, p.z)
	if layout == 2:
		return _hop_drums(b, me, dt)
	var way := _pick_side(b, me) if layout == 1 and (bar == "answer" or bar == "call" and clock > step * 6.0) else Vector2.ZERO
	if bar != "answer" and way != Vector2.ZERO:
		return way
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
		if way != Vector2.ZERO:
			return way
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

## Left and Right: over to the good side before the next three beats. Whoever dozed off has to jump, and that only helps for two of them.
func _pick_side(b, me: Vector2) -> Vector2:
	if b.memo.get("tune_no", -1) != round_no:
		b.memo.tune_no = round_no
		b.memo.lag = randf_range(0.0, 0.5) * (1.3 - b.p.skill)
		b.memo.wrong = randf() < (1.05 - b.p.skill) * 0.10 + (0.07 if dark else 0.0) + 0.006 * round_no
	var now := int(clock / step) if bar == "answer" else -1
	for i in range(maxi(now, 0), 8):
		if tune[i] in "AB" and i * step - (clock if bar == "answer" else clock - 8.0 * step) > -0.05:
			var good := 1.0 if tune[i] == "A" else -1.0
			if b.memo.wrong:
				good = -good
			if me.x * good > 0.7 + 0.5 * (b.c.cid % 4):
				return Vector2.ZERO
			if i > 0 and tune[i - 1] in "AB" and tune[i - 1] != tune[i] and now < i:
				# the other side is still kicking: wait for its last beat
				if i * step - clock > step * (0.9 - b.memo.lag):
					return Vector2.ZERO
			return Vector2(good, 0) * b.p.speed
	return Vector2.ZERO

## Seven Drums: remembers which ones are quiet, more or less, and is on one of them when the beat comes.
func _hop_drums(b, me: Vector2, dt: float) -> Vector2:
	var c: Contestant = b.c
	c.input.hold = true
	var here := pan_of(c.global_position)
	if bar == "answer" or (bar == "call" and clock > step * 7.0):
		if b.memo.get("tune_no", -1) != round_no:
			b.memo.tune_no = round_no
			# what it thinks each beat looks like
			b.memo.guess = []
			for i in 4:
				var g: Array = hot_at(i).duplicate()
				if randf() < (1.12 - b.p.skill) * 0.16 + 0.015 * round_no + (0.05 if backwards else 0.0):
					g.remove_at(randi() % g.size())
					g.append(range(7).filter(func(x): return not g.has(x)).pick_random())
				b.memo.guess.append(g)
			b.memo.lag = randf_range(0.02, 0.2) * (1.4 - b.p.skill)
		var beat := clampi(ceili((clock - 0.16 - b.memo.lag) / (step * 2.0)), 0, 4) if bar == "answer" else 0
		if beat > 3:
			return Vector2.ZERO
		if b.memo.get("beat", -1) != round_no * 10 + beat:
			b.memo.beat = round_no * 10 + beat
			var quiet: Array = range(7).filter(func(x): return not b.memo.guess[beat].has(x))
			# near, and good for the beat after that too
			var cost := INF
			for x in quiet:
				var k: float = me.distance_to(pan_at(x)) + randf() * 1.5 - (2.0 if beat < 3 and not b.memo.guess[beat + 1].has(x) else 0.0)
				if k < cost:
					cost = k
					b.memo.pan = x
			b.memo.spot = Vector2.from_angle(randf() * TAU) * randf_range(0.3, 1.9)
		var goal: Vector2 = pan_at(b.memo.pan) + Vector2(b.memo.spot)
		if here == b.memo.pan and me.distance_to(pan_at(here)) < SMALL - 0.7:
			return b.seek(goal.x, goal.y, 0.35)
		return (goal - me).normalized() * b.p.speed
	# while he shows it: a place near the middle, with some room
	b.retarget_t -= dt
	if not (b.target is Vector2) or b.retarget_t <= 0.0:
		b.target = pan_at(randi() % 7) * 0.75 + Vector2.from_angle(randf() * TAU) * randf_range(0.0, 1.8)
		b.retarget_t = randf_range(2.0, 5.0)
	return b.seek(b.target.x, b.target.y, 0.5)
