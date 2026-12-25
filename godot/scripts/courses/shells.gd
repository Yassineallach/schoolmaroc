extends Course
## Layout 1: seven shells in a circle round the deck. Layout 2: a hermit crab carries pearls from one shell to another.
## Logic: pearls are put under some of five shells, the shells change places, and then only the shells with a pearl stay up.

const SLOTS := 5
const GAP := 6.4
const SHELL_R := 2.9
const FAR := Vector3(0, 1.0, -17.5)
const NEAR := Vector3(0, 0.0, -8.6)
const DECK := Vector3(35, 1, 15)
const DECK_Z := 3.0
## Layout 1: seven shells round a round deck. How far out they are while they change places, and when they dock.
const CIRCLE := 7
const DECK_R := 9.0
const FAR_R := 17.4
const NEAR_R := 13.15
## Layout 2: the hermit crab waits here.
const DEN := Vector3(0, 0.0, -22.6)

var shells: Array = []        # { "slot", "pearl", "pos", "node", "lid", "gem", "drop" }
var step := "rest"
var left := 1.0
var clock := 0.0
var wave := 0
var swaps := 0
var swap_t := 0.0
var swap_len := 0.9
var pace := 0.9
var deck_y := 0.0
var deck_down := false
var said := -1
var crew: Array = []          # all shells that are moving right now
var moved_on := false         # the whole circle moves by some places
var thief: Node3D
var loot: MeshInstance3D
var heist := {}               # { "from": shell, "to": shell, "t", "len", "bluff" }
var heists := 0

func _init() -> void:
	mode = "survival"
	kill_y = -7.0
	sea_y = -11.0
	duration = 190.0
	custom_ai = true
	flyover = [Vector3(0, 26, 32), Vector3(26, 17, 14), Vector3(12, 13, 24), Vector3(-14, 12, 24), Vector3(0, 11, 24)]
	finish_area = {"x": [-10.0, 10.0], "z": [-1.0, 7.0]}

func arrange() -> void:
	if layout == 1:
		finish_area = {"x": [-5.5, 5.5], "z": [-5.5, 5.5]}
		flyover = [Vector3(0, 28, 32), Vector3(28, 17, 6), Vector3(0, 13, -26), Vector3(-24, 12, 4), Vector3(0, 13, 25)]

func build(k: Kit, _round) -> void:
	var g := Node3D.new()
	if layout == 1:
		# seven slices in two blues, one for each shell
		var pie := [[Mats.tube(DECK_R, DECK_R, 0.68, 56), Transform3D(Basis(), Vector3(0, 0.15, 0)), Color("8fdcff")], [Mats.tube(1.6, 1.6, 0.02, 30), Transform3D(Basis(), Vector3(0, 0.5, 0)), Color("fffaf0")]]
		for i in CIRCLE * 2:
			pie.append([_slice(1.75, DECK_R - 0.55, TAU * i / (CIRCLE * 2.0), TAU * (i + 1) / (CIRCLE * 2.0)), Transform3D(Basis(Vector3.UP, TAU / CIRCLE / 4.0), Vector3(0, 0.505, 0)), Color("8fdcff") if i % 2 else Color("6cc6f7")])
		k._mesh(Mats.toy_mesh(pie), Mats.paint(), Transform3D.IDENTITY, g)
		k._mesh(Mats.tube(DECK_R - 1.6, DECK_R - 0.5, 1.2, 44), Mats.mat(Mats.BLUE), Transform3D(Basis(), Vector3(0, -0.8, 0)), g)
		var rim := TorusMesh.new()
		rim.inner_radius = DECK_R - 0.42
		rim.outer_radius = DECK_R + 0.02
		rim.rings = 56
		rim.ring_segments = 10
		k._mesh(rim, Mats.mat(Mats.EDGE), Transform3D(Basis.from_scale(Vector3(1, 1.6, 1)), Vector3(0, 0.12, 0)), g)
		var disc := CylinderShape3D.new()
		disc.radius = DECK_R
		disc.height = 1.0
		k.mover(g, [{"shape": disc}], func(_t: float) -> Transform3D: return Transform3D(Basis(), Vector3(0, -0.5 + deck_y, 0)))
	else:
		k._mesh(Mats.rbox(DECK, 0.35), Mats.relief("quilt", Color("8fdcff"), 0.5), Transform3D.IDENTITY, g)
		k._mesh(Mats.rbox(Vector3(DECK.x - 2.0, 1.4, DECK.z - 2.0), 0.5), Mats.mat(Mats.BLUE), Transform3D(Basis(), Vector3(0, -1.0, 0)), g)
		k.mover(g, [{"shape": k._box(DECK)}], func(_t: float) -> Transform3D: return Transform3D(Basis(), Vector3(0, -0.5 + deck_y, DECK_Z)))
	var gem := Mats.ball(0.95, 22)
	for i in slots():
		var s := {"slot": i, "from": i, "pearl": false, "pos": home(i, false) + Vector3(0, -15, 0), "drop": 0.0, "open": 0.0, "peek": 0.0}
		var n := Node3D.new()
		k.toy("shell_dish", Vector3.ZERO, Color.WHITE, n)          # all look the same on purpose: only their places tell them apart
		s.lid = k.toy("shell_lid", Vector3.ZERO, Color.WHITE, n)
		k.soft(s.lid)
		s.gem = k._mesh(gem, Mats.mat(Color("ffe08a"), 0.15, 0.15, Color("ffb84d"), 0.12), Transform3D(Basis(), Vector3(0, 1.0, 0)), n)
		var cyl := CylinderShape3D.new()
		cyl.radius = SHELL_R
		cyl.height = 1.0
		s.body = k.mover(n, [{"shape": cyl, "xf": Transform3D(Basis(), Vector3(0, -0.5, 0))}], func(_t: float) -> Transform3D: return Transform3D(Basis(), s.pos))
		s.body.set_meta("no_climb", true)
		shells.append(s)
	if layout == 1:
		for i in 3:
			var a := TAU * i / 3.0 + 0.55
			k.bleachers(Vector3(sin(a) * 29, -2, cos(a) * 29), a + PI, 18)
		for i in 6:
			var a := TAU * i / 6.0
			k.balloon(Vector3(sin(a) * 25, 9 + i % 2, cos(a) * 25), [Mats.EDGE, Mats.YELLOW, Mats.BLUE][i % 3])
		return
	if layout == 2:
		_hideout(k)
	k.bleachers(Vector3(0, -2, DECK_Z + 15), PI, 26)
	for s in [-1, 1]:
		k.bleachers(Vector3(s * 24, -2, DECK_Z), -s * PI / 2, 14)
		k.balloon(Vector3(s * 20, 8, -14), Mats.EDGE)
		k.balloon(Vector3(s * 23, 9.5, -6), Mats.YELLOW)
	k.arch(Vector3(0, -3, -25), 34, Mats.EDGE)

static func slot_x(s: int) -> float:
	return (s - (SLOTS - 1) / 2.0) * GAP

static func _slice(r0: float, r1: float, a0: float, a1: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in 5:
		var a := lerpf(a0, a1, i / 4.0)
		st.add_vertex(Vector3(cos(a) * r0, 0, sin(a) * r0))
		st.add_vertex(Vector3(cos(a) * r1, 0, sin(a) * r1))
	for i in 4:
		for v in [0, 1, 2, 1, 3, 2]:
			st.add_index(i * 2 + v)
	return st.commit()

func slots() -> int:
	return CIRCLE if layout == 1 else SLOTS

## Where a shell on this place is, far out or docked.
func home(slot: int, near: bool) -> Vector3:
	if layout != 1:
		return (NEAR if near else FAR) + Vector3(slot_x(slot), 0, 0)
	var a := TAU * slot / CIRCLE + PI
	return Vector3(sin(a), 0, cos(a)) * (NEAR_R if near else FAR_R) + Vector3(0, NEAR.y if near else FAR.y, 0)

## The robber's raft, and himself on it.
func _hideout(k: Kit) -> void:
	k.cyl_plat(DEN + Vector3(0, -0.5, 0), 2.3, 1.0, Color("ffe9bd"), Color("fff3d4"), Mats.PURPLE, 32)
	k.pillar(DEN, 0.8, -1.0, -22, Mats.PURPLE)
	thief = Node3D.new()
	thief.position = DEN
	thief.scale = Vector3.ONE * 1.25
	k.root.add_child(thief)
	thief.add_child(World.prop("tricks", "thief"))
	k.soft(thief)
	loot = k._mesh(Mats.ball(0.62, 18), Mats.mat(Color("ffe08a"), 0.15, 0.15, Color("ffb84d"), 0.12), Transform3D(Basis(), Vector3(0, 2.05, 0.35)), thief)
	loot.visible = false

func spawns(n: int) -> Array:
	var out := []
	if layout == 1:
		return Course.ring_spawns(n, 1.3, 7.2)
	for i in n:
		out.append({"pos": Vector3((i % 8 - 3.5) * 3.6, 1.3, (i / 8) * 3.0 - 1.5), "yaw": PI})
	out.shuffle()
	return out

func update(_t: float, dt: float, rnd) -> void:
	clock += dt
	deck_y = maxf(-16.0, deck_y - dt * (5.0 - deck_y * 1.6)) if deck_down else minf(0.0, deck_y + dt * 13.0)
	var lids := 1.0 if step in ["cover", "swap", "dock"] else 0.0
	for s in shells:
		var far := home(s.slot, false)
		var near := home(s.slot, true)
		var down := Vector3(0, -15.0, 0)
		var goal := far
		match step:
			"rest":
				goal = Vector3(s.pos.x, -15.0, s.pos.z)
			"clear":
				goal = near if left > 0.7 else near + down
			"dock", "call":
				goal = near
			"drop":
				goal = near if s.pearl else near + down
		if step == "swap" and crew.has(s):
			s.pos = _on_the_way(s, smoothstep(0.0, 1.0, clampf(swap_t / swap_len, 0.0, 1.0)))
		elif step == "rest" and s.pos.y < -10.0:
			s.pos = far * Vector3(1, 0, 1) + down
		else:
			var rate := 22.0 if step in ["dock", "call", "show"] else 13.0
			s.pos = s.pos.move_toward(goal, dt * rate)
		s.open = move_toward(s.open, lids, dt * 4.5)
		s.peek = move_toward(s.peek, 0.0, dt * 2.2)
		var shut: float = s.open * (1.0 - 0.7 * sin(minf(1.0, s.peek) * PI))
		s.lid.visible = shut > 0.02
		s.lid.scale = Vector3(1, maxf(0.02, shut), 1)
		var shine: bool = s.pearl and step in ["show", "cover"] or s.pearl and step in ["drop", "clear"]
		s.gem.visible = shine
		s.gem.position.y = (1.0 if step in ["show", "cover"] else 3.6 + sin(clock * 4.0) * 0.2)
		s.gem.scale = Vector3.ONE * (1.0 - 0.75 * s.open)
	if thief:
		_sneak(dt)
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
			swaps = [2 + wave, 2 + wave, 1 + wave][layout]
			pace = maxf(0.42, 0.98 - wave * 0.1) if layout != 1 else maxf(0.55, 1.1 - wave * 0.09)
			heists = 0 if layout != 2 else (1 if wave < 3 else 2)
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

## Two shells change places, one passes in front and one behind. Or the whole circle moves on.
func _on_the_way(s: Dictionary, k: float) -> Vector3:
	if layout != 1:
		return Vector3(lerpf(slot_x(s.from), slot_x(s.slot), k), FAR.y, FAR.z + sin(k * PI) * 3.3 * (1.0 if s == crew[0] else -1.0))
	var a0: float = TAU * s.from / CIRCLE + PI
	var a1: float = TAU * s.slot / CIRCLE + PI
	var a := a0 + wrapf(a1 - a0, -PI, PI) * k
	var r := FAR_R + (0.0 if moved_on else sin(k * PI) * 3.2 * (1.0 if s == crew[0] else -1.0))
	return Vector3(sin(a) * r, FAR.y, cos(a) * r)

func _swap() -> void:
	if heists > 0 and swaps <= heists * 2 and heist.is_empty():
		_rob()
		return
	heist = {}
	if swaps <= 0:
		step = "dock"
		left = 0.8
		hud_text = "Where is it?"
		return
	swaps -= 1
	swap_t = 0.0
	swap_len = pace
	moved_on = layout == 1 and wave > 1 and swaps % 3 == 1
	if moved_on:
		# at most three places, so everybody can see which way round it goes
		var by: int = [-3, -2, 2, 3].pick_random()
		for s in shells:
			s.from = s.slot
			s.slot = posmod(s.slot + by, CIRCLE)
		crew = shells.duplicate()
		swap_t = -0.25
		hud_text = "They all move on!"
		Sfx.play("whoosh", null, 0.8)
		return
	var a: Dictionary = shells.pick_random()
	# later waves always move a pearl
	if wave > 1 and randf() < 0.6:
		a = shells.filter(func(s): return s.pearl).pick_random()
	var others: Array = shells.filter(func(s): return s != a)
	if layout == 1:
		# not straight across the deck
		others = others.filter(func(s): return absi(wrapi(s.slot - a.slot, -3, 4)) <= 2)
	var b: Dictionary = others.pick_random()
	a.from = a.slot
	b.from = b.slot
	a.slot = b.from
	b.slot = a.from
	crew = [a, b]
	hud_text = "Keep your eyes on it!"
	Sfx.play("swish", null, 0.8)

## The hermit crab goes to work: from his raft to a shell, on to another one, and home again.
func _rob() -> void:
	heists -= 1
	swap_t = 0.0
	crew = []
	var full: Array = shells.filter(func(s): return s.pearl)
	var empty: Array = shells.filter(func(s): return not s.pearl)
	var bluff := wave > 1 and randf() < 0.3
	heist = {"from": full.pick_random(), "to": empty.pick_random(), "bluff": bluff, "len": maxf(1.9, 3.1 - 0.2 * wave), "did": 0}
	if bluff and empty.size() > 1:
		heist.from = empty.filter(func(s): return s != heist.to).pick_random()
	swap_len = heist.len
	hud_text = "Stop, thief!"
	Sfx.play("whistle", null, 0.5, 0.0, 1.3)

func _sneak(dt: float) -> void:
	var to := DEN
	var face := 0.0
	if heist.is_empty() or step != "swap":
		thief.position = thief.position.lerp(to, minf(1.0, dt * 6.0))
		thief.position.y = absf(sin(clock * 2.5)) * 0.12
		loot.visible = false
		thief.rotation.y = lerp_angle(thief.rotation.y, 0.0, minf(1.0, dt * 6.0))
		return
	var u: float = clampf(swap_t / heist.len, 0.0, 1.0)
	var a: Vector3 = heist.from.pos + Vector3(0, 1.0, 0)
	var b: Vector3 = heist.to.pos + Vector3(0, 1.0, 0)
	# three leaps with a short stop on each shell
	var legs := [[0.0, 0.24, DEN, a], [0.36, 0.64, a, b], [0.76, 1.0, b, DEN]]
	to = a if u < 0.5 else b
	for l in legs:
		if u >= l[0] and u <= l[1]:
			var k: float = (u - l[0]) / (l[1] - l[0])
			to = (l[2] as Vector3).lerp(l[3], k) + Vector3(0, sin(k * PI) * 2.6, 0)
			face = atan2(l[3].x - l[2].x, l[3].z - l[2].z)
	thief.position = to
	thief.rotation.y = lerp_angle(thief.rotation.y, face, minf(1.0, dt * 12.0))
	if u > 0.25 and heist.did == 0:
		heist.did = 1
		heist.from.peek = 1.0
		Sfx.play("clam", heist.from.pos, 0.9)
		if not heist.bluff:
			heist.from.pearl = false
			loot.visible = true
	elif u > 0.66 and heist.did == 1:
		heist.did = 2
		heist.to.peek = 1.0
		Sfx.play("clam", heist.to.pos, 0.9, 0.0, 0.8)
		if not heist.bluff:
			heist.to.pearl = true
			loot.visible = false

func _hide_pearls(rnd) -> void:
	var order := shells.duplicate()
	order.shuffle()
	var pearls := 2 if rnd.alive_count() > 14 else 1
	if layout == 1:
		pearls += 1 if rnd.alive_count() > 7 else 0
	for i in order.size():
		order[i].pearl = i < pearls
	for c in rnd.contestants:
		if c.brain:
			c.brain.memo.sure = randf() < clampf([0.6, 0.62, 0.56][layout] + 0.34 * c.brain.p.skill - 0.045 * wave, 0.3, 0.95)
			c.brain.memo.erase("shell")
			c.brain.memo.react = randf_range(0.1, 0.9)

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	var p: Vector3 = b.c.global_position
	if layout == 1:
		return _round_deck(b, p, dt, t, think)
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

## The bots on the round deck.
func _round_deck(b, p: Vector3, dt: float, t: float, think: bool) -> Vector2:
	var me := Vector2(p.x, p.z)
	if step == "clear" or (step == "rest" and me.length() > DECK_R):
		var back: Vector2 = b.seek(me.normalized().x * 4.0, me.normalized().y * 4.0, b.p.speed)
		if think:
			b.hop(back, t)
		return back if me.length() > 5.5 else Vector2.ZERO
	if step != "call" and step != "drop":
		return b.idle_around(dt, finish_area)
	b.memo.react = b.memo.get("react", 0.3) - dt
	if b.memo.react > 0.0:
		return Vector2.ZERO
	if not b.memo.has("shell"):
		var good: Array = shells.filter(func(s): return s.pearl == b.memo.get("sure", true))
		good.sort_custom(func(x, y): return me.distance_to(Vector2(x.pos.x, x.pos.z)) < me.distance_to(Vector2(y.pos.x, y.pos.z)))
		b.memo.shell = good[0] if randf() < 0.75 else good.pick_random()
		b.memo.off = Vector2(randf_range(-1.3, 1.3), randf_range(-1.3, 1.3))
	var s: Dictionary = b.memo.shell
	var at := Vector2(s.pos.x, s.pos.z)
	var goal := at + Vector2(b.memo.off)
	# first to the edge in front of it, then straight across the gap
	var gate := at.normalized() * (DECK_R - 1.8)
	if me.length() < DECK_R and absf(me.angle_to(at)) * me.length() > 1.6 and me.distance_to(gate) > 1.2:
		goal = gate
	var m: Vector2 = b.seek(goal.x, goal.y, b.p.speed)
	if think:
		b.hop(m, t)
	return m
