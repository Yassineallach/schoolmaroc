extends Course
## Logic: pearls are put under some of five shells, the shells change places, and then only the shells with a pearl stay up.

const SLOTS := 5
const GAP := 6.4
const SHELL_R := 2.9
const FAR := Vector3(0, 1.0, -17.5)
const NEAR := Vector3(0, 0.0, -8.6)
const DECK := Vector3(35, 1, 15)
const DECK_Z := 3.0

var shells: Array = []        # { "slot", "pearl", "pos", "node", "lid", "gem", "drop" }
var step := "rest"
var left := 1.0
var clock := 0.0
var wave := 0
var swaps := 0
var swap_t := 0.0
var swap_len := 0.9
var pair := []
var deck_y := 0.0
var deck_down := false
var said := -1

func _init() -> void:
	mode = "survival"
	kill_y = -7.0
	sea_y = -11.0
	duration = 190.0
	custom_ai = true
	flyover = [Vector3(0, 26, 32), Vector3(26, 17, 14), Vector3(12, 13, 24), Vector3(-14, 12, 24), Vector3(0, 11, 24)]
	finish_area = {"x": [-10.0, 10.0], "z": [-1.0, 7.0]}

func build(k: Kit, _round) -> void:
	var g := Node3D.new()
	k._mesh(Mats.rbox(DECK, 0.35), Mats.tex_mat(Mats.pad_tex(Color("bfe9ff"), Color("dff5ff")), 0.5), Transform3D.IDENTITY, g)
	k._mesh(Mats.rbox(Vector3(DECK.x - 2.0, 1.4, DECK.z - 2.0), 0.5), Mats.mat(Mats.BLUE), Transform3D(Basis(), Vector3(0, -1.0, 0)), g)
	k.mover(g, [{"shape": k._box(DECK)}], func(_t: float) -> Transform3D: return Transform3D(Basis(), Vector3(0, -0.5 + deck_y, DECK_Z)))
	var gem := Mats.ball(0.95, 22)
	for i in SLOTS:
		var s := {"slot": i, "pearl": false, "pos": Vector3(slot_x(i), -14, FAR.z), "drop": 0.0, "open": 0.0}
		var n := Node3D.new()
		k._mesh(_dish(i), Mats.paint(), Transform3D.IDENTITY, n)
		s.lid = k._mesh(_lid(i), Mats.paint(), Transform3D.IDENTITY, n)
		s.gem = k._mesh(gem, Mats.mat(Color("ffe08a"), 0.15, 0.15, Color("ffb84d"), 0.12), Transform3D(Basis(), Vector3(0, 1.0, 0)), n)
		var cyl := CylinderShape3D.new()
		cyl.radius = SHELL_R
		cyl.height = 1.0
		s.body = k.mover(n, [{"shape": cyl, "xf": Transform3D(Basis(), Vector3(0, -0.5, 0))}], func(_t: float) -> Transform3D: return Transform3D(Basis(), s.pos))
		s.body.set_meta("no_climb", true)
		shells.append(s)
	k.bleachers(Vector3(0, -2, DECK_Z + 15), PI, 26)
	for s in [-1, 1]:
		k.bleachers(Vector3(s * 24, -2, DECK_Z), -s * PI / 2, 14)
		k.balloon(Vector3(s * 20, 8, -14), Mats.EDGE)
		k.balloon(Vector3(s * 23, 9.5, -6), Mats.YELLOW)
	k.arch(Vector3(0, -3, -25), 34, Mats.EDGE)

const COLS := [Color("ff8ec2"), Color("ffb45e"), Color("8f9bff"), Color("6fdcb4"), Color("ffd84a")]

## All shells look the same on purpose: only their places tell them apart.
static func _dish(_i: int) -> ArrayMesh:
	return Mats.toy_mesh([
		[Mats.tube(SHELL_R - 0.9, SHELL_R, 1.0, 36), Transform3D(Basis(), Vector3(0, -0.5, 0)), COLS[0]],
		[Mats.tube(SHELL_R - 0.35, SHELL_R - 0.35, 0.04, 36), Transform3D(Basis(), Vector3(0, 0.015, 0)), Color("fff1f8")]])

static func _lid(_i: int) -> ArrayMesh:
	var parts := [[Mats.ball(SHELL_R - 0.25, 30), Transform3D(Basis.from_scale(Vector3(1, 0.62, 1)), Vector3.ZERO), COLS[0]]]
	for i in 9:
		var a := (i - 4) * 0.33
		var cap := TorusMesh.new()
		cap.inner_radius = SHELL_R - 0.42
		cap.outer_radius = SHELL_R - 0.14
		cap.rings = 26
		cap.ring_segments = 8
		var squash := cos(a)
		parts.append([cap, Transform3D(Basis.from_scale(Vector3(1, 0.62, 1)) * Basis(Vector3.BACK, PI / 2) * Basis.from_scale(Vector3(squash, 1.0, squash)), Vector3(sin(a) * (SHELL_R - 0.28), 0, 0)), Color("ffd3e6")])
	return Mats.toy_mesh(parts)

static func slot_x(s: int) -> float:
	return (s - (SLOTS - 1) / 2.0) * GAP

func spawns(n: int) -> Array:
	var out := []
	for i in n:
		out.append({"pos": Vector3((i % 8 - 3.5) * 3.6, 1.3, (i / 8) * 3.0 - 1.5), "yaw": PI})
	out.shuffle()
	return out

func update(_t: float, dt: float, rnd) -> void:
	clock += dt
	deck_y = maxf(-16.0, deck_y - dt * (5.0 - deck_y * 1.6)) if deck_down else minf(0.0, deck_y + dt * 13.0)
	var lids := 1.0 if step in ["cover", "swap", "dock"] else 0.0
	for s in shells:
		var home := Vector3(slot_x(s.slot), 0, 0)
		var goal := FAR + home
		match step:
			"rest":
				goal = Vector3(home.x, -15.0, s.pos.z)
			"clear":
				goal = NEAR + home if left > 0.7 else Vector3(home.x, -15.0, NEAR.z)
			"dock", "call":
				goal = NEAR + home
			"drop":
				goal = NEAR + home if s.pearl else Vector3(home.x, -15.0, NEAR.z)
		if step == "swap" and pair.has(s):
			# the two change places, one passes in front and one behind
			var k := smoothstep(0.0, 1.0, clampf(swap_t / swap_len, 0.0, 1.0))
			var from: float = slot_x(s.from)
			s.pos = FAR + Vector3(lerpf(from, home.x, k), 0, sin(k * PI) * 3.3 * (1.0 if s == pair[0] else -1.0))
		elif step == "rest" and s.pos.y < -10.0:
			s.pos = Vector3(home.x, -15.0, FAR.z)
		else:
			var rate := 22.0 if step in ["dock", "call", "show"] else 13.0
			s.pos = s.pos.move_toward(goal, dt * rate)
		s.open = move_toward(s.open, lids, dt * 4.5)
		s.lid.visible = s.open > 0.02
		s.lid.scale = Vector3(1, maxf(0.02, s.open), 1)
		var shine: bool = s.pearl and step in ["show", "cover"] or s.pearl and step in ["drop", "clear"]
		s.gem.visible = shine
		s.gem.position.y = (1.0 if step in ["show", "cover"] else 3.6 + sin(clock * 4.0) * 0.2)
		s.gem.scale = Vector3.ONE * (1.0 - 0.75 * s.open)
	if rnd.phase != "play":
		return
	left -= dt
	if step == "swap":
		swap_t += dt
		if swap_t >= swap_len:
			_swap()
		return
	if step == "call":
		hud_text = "Stand on a shell with a pearl!  %d" % maxi(1, ceili(left))
		if ceili(left) != said and left < 3.0:
			said = ceili(left)
			Sfx.play("beep", null, 0.6)
	if left <= 0.0:
		_next(rnd)

func _next(rnd) -> void:
	match step:
		"rest":
			step = "show"
			wave += 1
			left = 2.7
			_hide_pearls(rnd)
			var many: bool = shells.filter(func(s): return s.pearl).size() > 1
			hud_text = "Watch the pearls!" if many else "Watch the pearl!"
			rnd.announce.emit("WATCH!", Color("ffd3e6"))
			Sfx.play("whoosh")
		"show":
			step = "cover"
			left = 0.7
			Sfx.play("thud", null, 0.6)
		"cover":
			swaps = 2 + wave
			swap_len = maxf(0.42, 0.98 - wave * 0.1)
			step = "swap"
			_swap()
		"dock":
			step = "call"
			said = -1
			left = maxf(4.0, 6.0 - wave * 0.3)
			for s in shells:
				s.open = minf(s.open, 0.3)
			rnd.announce.emit("GO!", Color("ffd23f"))
			Sfx.play("go", null, 0.7)
		"call":
			step = "drop"
			left = 2.6
			deck_down = true
			hud_text = ""
			Sfx.play("crack")
		"drop":
			step = "clear"
			left = 4.4
			deck_down = false
			hud_text = "Back to the deck, the shells dive!"
		"clear":
			step = "rest"
			left = 1.3
			hud_text = ""

func _swap() -> void:
	if swaps <= 0:
		step = "dock"
		left = 0.8
		hud_text = "Where is it?"
		return
	swaps -= 1
	swap_t = 0.0
	var a: Dictionary = shells.pick_random()
	# later waves always move a pearl
	if wave > 1 and randf() < 0.6:
		a = shells.filter(func(s): return s.pearl).pick_random()
	var b: Dictionary = shells.filter(func(s): return s != a).pick_random()
	a.from = a.slot
	b.from = b.slot
	a.slot = b.from
	b.slot = a.from
	pair = [a, b]
	hud_text = "Keep your eyes on it!"
	Sfx.play("swish", null, 0.8)

func _hide_pearls(rnd) -> void:
	var order := shells.duplicate()
	order.shuffle()
	var pearls := 2 if rnd.alive_count() > 14 else 1
	for i in order.size():
		order[i].pearl = i < pearls
	for c in rnd.contestants:
		if c.brain:
			c.brain.memo.sure = randf() < clampf(0.6 + 0.34 * c.brain.p.skill - 0.045 * wave, 0.3, 0.95)
			c.brain.memo.erase("shell")
			c.brain.memo.react = randf_range(0.1, 0.9)

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	var p: Vector3 = b.c.global_position
	if step == "clear" or (step == "rest" and p.z < -4.6):
		var home: Vector2 = b.seek(clampf(p.x, -12.0, 12.0), 1.0, b.p.speed)
		if think:
			b.hop(home, t)
		return home if p.z < 0.5 else Vector2.ZERO
	if step != "call" and step != "drop":
		var m: Vector2 = b.idle_around(dt, finish_area)
		return m
	b.memo.react = b.memo.get("react", 0.3) - dt
	if b.memo.react > 0.0:
		return Vector2.ZERO
	if not b.memo.has("shell"):
		var good: Array = shells.filter(func(s): return s.pearl == b.memo.get("sure", true))
		good.sort_custom(func(x, y): return absf(x.pos.x - p.x) < absf(y.pos.x - p.x))
		b.memo.shell = good[0] if randf() < 0.75 else good.pick_random()
		b.memo.off = Vector2(randf_range(-1.4, 1.4), randf_range(-1.2, 1.0))
	var s: Dictionary = b.memo.shell
	var goal := Vector2(s.pos.x + b.memo.off.x, s.pos.z + b.memo.off.y)
	if p.z > -4.0 and absf(p.x - s.pos.x) > 1.6 and b.c.grounded:
		goal.y = -2.6          # along the edge first, then straight across
	var m: Vector2 = b.seek(goal.x, goal.y, b.p.speed)
	if think:
		b.hop(m, t)
	return m
