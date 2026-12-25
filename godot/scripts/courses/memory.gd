extends Course
## Memory: the tiles show pictures, hide them, then one picture is called. Every other tile drops.
## Layout 1: the tiles lie on two rings that turn against each other once the pictures are hidden.
## Layout 2: it is dark. The pictures only show where one of three fireflies shines its lamp.

const COLS := 5
const ROWS := 4
const PITCH := 5.4
const TILE := 5.3
## Turntable: how many tiles each ring has, from which radius to which. The dome in the middle fills the rest.
const RINGS := [[6, 2.3, 7.1], [12, 7.25, 12.2]]
const DOME := 2.2
## Lamplight: how far a lamp reaches.
const BEAM := 3.3

var tiles: Array = []        # { "x", "z", "kind", "node", "card", "shape", "drop" }, on the turntable also "ring", "a" (its place on the ring), "r"
var turns := [0.0, 0.0]      # how far the rings have turned, and from where to where they are turning
var turn_from := [0.0, 0.0]
var turn_to := [0.0, 0.0]
var turn_len := 2.0
var creep := 0.0             # later the rings do not even stand still while everybody looks for a tile
var flies: Array = []        # { "node", "path": [Vector2], "p": Vector2 }
var flight := 0.0
var boards: Array = []       # [picture material, label]
var step := "rest"
var left := 1.2
var wave := 0
var kinds := 2
var called := -1
## Later waves sometimes ask for the opposite: every picture is safe except the one shown.
var avoid := false
var clock := 0.0

func _init() -> void:
	mode = "survival"
	kill_y = -7.0
	sea_y = -11.0
	duration = 170.0
	custom_ai = true
	flyover = [Vector3(0, 26, 34), Vector3(24, 16, 4), Vector3(0, 12, -22), Vector3(-18, 10, 0), Vector3(0, 11, 20)]

func build(k: Kit, _round) -> void:
	if layout == 1:
		_turntable(k)
	for i in COLS * ROWS if layout != 1 else 0:
		var x := (i % COLS - (COLS - 1) / 2.0) * PITCH
		var z := (i / COLS - (ROWS - 1) / 2.0) * PITCH
		var body := StaticBody3D.new()
		body.collision_layer = Kit.L_WORLD
		body.collision_mask = 0
		body.position = Vector3(x, -0.5, z)
		k.root.add_child(body)
		var shape := k._add_shape(body, k._box(Vector3(TILE, 1, TILE)), Transform3D.IDENTITY)
		var node := Node3D.new()
		body.add_child(node)
		k._mesh(Mats.rbox(Vector3(TILE, 1, TILE), 0.3), Mats.mat((Color("8f7bea") if (i + i / COLS) % 2 else Color("a693f2")) if layout != 2 else (Color("3d3590") if (i + i / COLS) % 2 else Color("4a41a6")), 0.5), Transform3D.IDENTITY, node)
		tiles.append({"x": x, "z": z, "kind": 0, "node": node, "card": _card(k, node, TILE - 0.9), "shape": shape, "drop": 0.0})
	if layout == 2:
		_fireflies(k)
	# picture boards on all four sides
	var hw := COLS * PITCH / 2 + 5.0
	var hd := ROWS * PITCH / 2 + 5.0
	for b in [[Vector3(0, 6, -hd), 0.0], [Vector3(0, 6, hd), PI], [Vector3(-hw, 6, 0), PI / 2], [Vector3(hw, 6, 0), -PI / 2]]:
		var g := Node3D.new()
		g.transform = Transform3D(Basis(Vector3.UP, b[1]), b[0])
		k.root.add_child(g)
		k.toy("big_screen", Vector3.ZERO, Color.WHITE, g)
		var pic_mesh := QuadMesh.new()
		pic_mesh.size = Vector2(4.2, 4.2)
		var pic_mat := Mats.toy()
		pic_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var pic := k._mesh(pic_mesh, pic_mat, Transform3D(Basis(), Vector3(0, 0, 0.52)), g)
		pic.visible = false
		var l := Label3D.new()
		l.font = Kit.title_font
		l.font_size = 150
		l.pixel_size = 0.009
		l.position = Vector3(0, 0, 0.55)
		l.modulate = Mats.YELLOW
		l.text = "READY?"
		g.add_child(l)
		# crossed-out bar for "keep off"
		var bar := k._mesh(Mats.rbox(Vector3(5.6, 0.5, 0.12), 0.05), Mats.mat(Mats.RED, 0.5, 0.0, Mats.RED, 0.4), Transform3D(Basis(Vector3.BACK, PI / 4), Vector3(0, 0, 0.68)), g)
		bar.visible = false
		boards.append([pic, l, bar])
		k.pillar(b[0], 0.5, 3.4, -22, Mats.PURPLE)
	k.bleachers(Vector3(0, -2, -hd - 6), 0.0, 22)
	for i in 6:
		var a := TAU * i / 6.0 + 0.4
		k.balloon(Vector3(cos(a) * 24, 8 + i % 2, sin(a) * 22), [Mats.EDGE, Mats.YELLOW, Mats.BLUE][i % 3])
	finish_area = {"x": [-6.0, 6.0], "z": [-5.0, 5.0]}

func _card(k: Kit, node: Node3D, size: float) -> MeshInstance3D:
	var q := PlaneMesh.new()
	q.size = Vector2(size, size)
	var card := k._mesh(q, null, Transform3D(Basis(), Vector3(0, 0.515, 0)), node)
	card.visible = false
	return card

## Two rings of tiles round a dome that nobody can stand on.
func _turntable(k: Kit) -> void:
	k.pillar(Vector3.ZERO, 2.0, -0.6, -22, Mats.PURPLE)
	k.toy("jelly", Vector3.ZERO, Mats.HOT).scale = Vector3(DOME, 1.5, DOME) / 1.35
	k.solid([[Mats.ball(DOME, 22), Transform3D(Basis.from_scale(Vector3(1, 1.5 / DOME, 1)), Vector3.ZERO)]], Transform3D.IDENTITY, true)
	for r in RINGS.size():
		var n: int = RINGS[r][0]
		var wide := TAU / n
		var group := Node3D.new()
		var mid: float = (RINGS[r][1] + RINGS[r][2]) / 2.0
		var mover := k.mover(group, [], func(_t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, turns[r]), Vector3.ZERO))
		var mesh := _wedge(RINGS[r][1], RINGS[r][2], wide)
		var hull := ConvexPolygonShape3D.new()
		hull.points = _wedge_points(RINGS[r][1], RINGS[r][2], wide)
		for i in n:
			var a := wide * i
			var turned := Basis(Vector3.UP, a)
			var node := Node3D.new()
			node.transform = Transform3D(turned, Vector3(0, -0.5, 0))
			group.add_child(node)
			k._mesh(mesh, Mats.mat(([Color("8f7bea"), Color("a693f2")] if r == 0 else [Color("4bb4ff"), Color("7cc9ff")])[i % 2], 0.5), Transform3D.IDENTITY, node)
			var card := _card(k, node, 3.7)
			card.position.z = mid - (0.0 if r else 0.25)
			tiles.append({"x": 0.0, "z": 0.0, "kind": 0, "node": node, "card": card, "shape": k._add_shape(mover, hull, Transform3D(turned, Vector3(0, -0.5, 0))), "drop": 0.0, "ring": r, "a": a, "r": mid})
	_place()

## Outline of a tile that is a slice of a ring, looking to +z and `wide` radians across.
static func _slice(r0: float, r1: float, wide: float, inset: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 9:
		var r := r1 - inset
		var a := lerpf(-1.0, 1.0, i / 8.0) * (wide / 2.0 - (0.06 + inset) / r)
		out.append(Vector2(sin(a), cos(a)) * r)
	for i in 5:
		var r := r0 + inset
		var a := lerpf(1.0, -1.0, i / 4.0) * (wide / 2.0 - (0.06 + inset) / r)
		out.append(Vector2(sin(a), cos(a)) * r)
	return out

static func _wedge_points(r0: float, r1: float, wide: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for y in [-0.5, 0.5]:
		for v in _slice(r0, r1, wide, 0.0):
			out.append(Vector3(v.x, y, v.y))
	return out

static func _wedge(r0: float, r1: float, wide: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# a soft upper edge in three steps, then the flat top
	var loops := []
	for l in [[-0.5, 0.0], [0.24, 0.0], [0.40, 0.06], [0.48, 0.16], [0.5, 0.28]]:
		var loop := []
		for v in _slice(r0, r1, wide, l[1]):
			loop.append(Vector3(v.x, l[0], v.y))
		loops.append(loop)
	var n: int = loops[0].size()
	for j in loops.size() - 1:
		for i in n:
			var a: Vector3 = loops[j][i]
			var b: Vector3 = loops[j][(i + 1) % n]
			var c: Vector3 = loops[j + 1][(i + 1) % n]
			var d: Vector3 = loops[j + 1][i]
			for v in [a, d, b, b, d, c]:
				st.add_vertex(v)
	# the hollow inner edge: fan the top out from strips between inner and outer arc
	var top: Array = loops[-1]
	for i in 8:
		var o0: Vector3 = top[i]
		var o1: Vector3 = top[i + 1]
		var q0: Vector3 = top[13 - i / 2]
		var q1: Vector3 = top[13 - (i + 1) / 2]
		for v in [o0, q0, o1] + ([o1, q0, q1] if q0 != q1 else []):
			st.add_vertex(v)
	st.index()
	st.generate_normals()
	return st.commit()

## Where the tiles of the turning rings are right now.
func _place() -> void:
	for t in tiles:
		if t.has("ring"):
			var a: float = t.a + turns[t.ring]
			t.x = sin(a) * t.r
			t.z = cos(a) * t.r

## Three fireflies, each with a lamp. The light on the floor is what counts.
func _fireflies(k: Kit) -> void:
	for i in 3:
		var n := Node3D.new()
		k.root.add_child(n)
		n.add_child(World.prop("tricks", "firefly", [Mats.YELLOW, Mats.EDGE, Mats.MINT][i]))
		var light := Node3D.new()
		n.add_child(light)
		var beam := k._mesh(Mats.tube(BEAM, 0.35, 4.6, 32), Mats.glow(Color(1.0, 0.93, 0.6, 0.10)), Transform3D(Basis(), Vector3(0, -3.2, 0)), light)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var spot := k._mesh(Mats.tube(BEAM, BEAM, 0.01, 40), Mats.glow(Color(1.0, 0.93, 0.55, 0.34)), Transform3D(Basis(), Vector3(0, -5.42, 0)), light)
		spot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		k.soft(n)
		k.overhead.append(beam)
		flies.append({"node": n, "light": light, "path": [], "p": Vector2(i * 9.0 - 9.0, -13.0)})

## One way over all the tiles, cut into three: every picture gets some light.
func _plan_flight() -> void:
	var order := range(COLS * ROWS)
	var along := randf() < 0.5
	order.sort_custom(func(a: int, b: int) -> bool:
		var u: Vector2i = Vector2i(a / COLS, a % COLS) if along else Vector2i(a % COLS, a / COLS)
		var v: Vector2i = Vector2i(b / COLS, b % COLS) if along else Vector2i(b % COLS, b / COLS)
		if u.x != v.x:
			return u.x < v.x
		return u.y < v.y if u.x % 2 == 0 else u.y > v.y)
	if randf() < 0.5:
		order.reverse()
	flight = 0.0
	var from := 0
	for i in 3:
		var n := 7 if i < 2 else 6
		flies[i].path = [flies[i].p] + order.slice(from, from + n).map(func(o): return Vector2(tiles[o].x, tiles[o].z))
		from += n

func _fly(dt: float) -> void:
	flight += dt
	for i in flies.size():
		var f: Dictionary = flies[i]
		if step == "show" and not f.path.is_empty():
			var u: float = clampf(flight / (show_time() - 0.3), 0.0, 1.0) * (f.path.size() - 1)
			var j: int = mini(int(u), f.path.size() - 2)
			f.p = f.path[j].lerp(f.path[j + 1], smoothstep(0.0, 1.0, u - j))
		else:
			f.p = f.p.lerp([Vector2(-15.6, -9.0), Vector2(15.6, -9.0), Vector2(15.6, 9.0)][i], minf(1.0, dt * 1.6))
		f.light.visible = step == "show"
		var to: Vector3 = Vector3(f.p.x, 5.5 + 0.25 * sin(clock * 3.0 + i * 2.0), f.p.y)
		var way: Vector3 = to - f.node.position
		f.node.position = to
		if Vector2(way.x, way.z).length() > 0.02:
			f.node.rotation.y = lerp_angle(f.node.rotation.y, atan2(way.x, way.z), minf(1.0, dt * 5.0))
	for t in tiles:
		if step != "show":
			continue
		var near := 99.0
		for f in flies:
			near = minf(near, f.p.distance_to(Vector2(t.x, t.z)))
		var bright := 1.0 - smoothstep(BEAM - 0.9, BEAM + 0.5, near)
		t.card.visible = bright > 0.05
		t.card.scale = Vector3(bright, 1, bright) if bright > 0.05 else Vector3.ONE

func show_time() -> float:
	return maxf(2.2, 4.0 - wave * 0.25) if layout != 2 else maxf(5.0, 7.4 - wave * 0.35)

func spawns(n: int) -> Array:
	var out := []
	if layout == 1:
		return Course.ring_spawns(n, 1.3, 9.6)
	for i in n:
		out.append({"pos": Vector3((i % 8 - 3.5) * 2.9, 1.3, (i / 8 - 1.5) * 4.2), "yaw": PI})
	out.shuffle()
	return out

func safe(kind: int) -> bool:
	return (kind == called) != avoid

func order_text() -> String:
	return ("Keep off the %s!" if avoid else "Stand on the %s!") % Symbols.NAMES[called]

func _set_boards(text: String, kind := -1) -> void:
	for b in boards:
		b[0].visible = kind >= 0
		b[2].visible = kind >= 0 and avoid
		if kind >= 0:
			b[0].material_override.albedo_texture = Symbols.texture(kind)
		b[1].visible = kind < 0
		b[1].text = text

func update(_t: float, dt: float, rnd) -> void:
	clock += dt
	if layout == 1:
		_turn(dt)
	elif layout == 2:
		_fly(dt)
	for t in tiles:
		var goal := 1.0 if step == "drop" and not safe(t.kind) else 0.0
		t.drop = move_toward(t.drop, goal, dt * (2.2 if goal > 0.0 else 1.4))
		t.node.position.y = (-0.5 if layout == 1 else 0.0) - 14.0 * t.drop * t.drop
		t.node.visible = t.drop < 0.98
	if rnd.phase != "play":
		return
	left -= dt
	if left > 0.0:
		if step == "call" and left < 3.0:
			hud_text = "%s  %d" % [order_text(), ceili(left)]
		return
	match step:
		"rest":
			step = "show"
			wave += 1
			kinds = mini(6, 1 + wave)
			left = show_time()
			_deal(rnd)
			for t in tiles:
				t.card.material_override = Mats.tex_mat(Symbols.texture(t.kind), 0.7)
				t.card.visible = layout != 2
			if layout == 2:
				_plan_flight()
			_set_boards("LOOK!")
			hud_text = "Remember the pictures!" if layout != 2 else "Look where the lamps shine!"
			hud_icon = null
			Sfx.play("whoosh")
		"show":
			step = "hide"
			left = 0.7
			for t in tiles:
				t.card.visible = false
				t.card.scale = Vector3.ONE
			_set_boards("?")
		"hide" when layout == 1:
			step = "turn"
			_wind_up()
			left = turn_len + 0.25
			hud_text = "Do not lose your picture!"
			_set_boards("ROUND!")
			Sfx.play("whoosh", null, 0.9, 0.0, 0.7)
		"hide", "turn":
			step = "call"
			called = tiles.pick_random().kind
			avoid = wave >= 3 and randf() < 0.4
			left = maxf(3.4, 5.6 - wave * 0.3)
			_set_boards("", called)
			hud_text = order_text()
			hud_icon = Symbols.texture(called)
			rnd.announce.emit(("NOT " if avoid else "") + Symbols.NAMES[called] + "!", Symbols.COLORS[called])
			Sfx.play("go", null, 0.7)
		"call":
			step = "drop"
			left = 2.0
			for t in tiles:
				t.card.visible = safe(t.kind)
				if not safe(t.kind):
					t.shape.set_deferred("disabled", true)
			hud_text = ""
			hud_icon = null
			Sfx.play("crack")
		"drop":
			step = "rest"
			left = 1.4
			for t in tiles:
				t.card.visible = false
				t.shape.set_deferred("disabled", false)
			_set_boards("NICE!")

## Both rings move on by whole tiles, one this way and one that way, further every time.
func _wind_up() -> void:
	var way := 1.0 if randf() < 0.5 else -1.0
	var more := mini(wave - 1, 3)
	for r in 2:
		turn_from[r] = turns[r]
		turn_to[r] = turns[r] + way * (1.0 if r == 0 else -1.0) * TAU / RINGS[r][0] * (1 + (randi() % 2 if wave > 1 else 0) if r == 0 else 2 + randi() % 2 + more)
	turn_len = 1.7 + 0.35 * more

func _turn(dt: float) -> void:
	if step == "turn":
		var u := smoothstep(0.0, 1.0, 1.0 - clampf((left - 0.25) / turn_len, 0.0, 1.0))
		for r in 2:
			turns[r] = lerpf(turn_from[r], turn_to[r], u)
	else:
		# from the fifth wave on they creep along while the tiles are being looked for
		creep = move_toward(creep, 0.16 if step == "call" and wave >= 5 else 0.0, dt * 0.3)
		turns[0] += creep * dt
		turns[1] -= creep * dt * 0.7
	_place()

## Deals the pictures so that each one appears about equally often; later waves have more kinds and fewer safe tiles.
func _deal(rnd) -> void:
	var order := range(6)
	order.shuffle()
	var cards := []
	for i in tiles.size():
		cards.append(order[i % kinds])
	cards.shuffle()
	for i in tiles.size():
		tiles[i].kind = cards[i]
	for c in rnd.contestants:
		if c.brain:
			# clear memories get rarer with every extra picture
			c.brain.memo.sure = randf() < clampf([0.78, 0.74, 0.72][layout] + 0.24 * c.brain.p.skill - 0.05 * kinds, 0.3, 0.98)
			c.brain.memo.erase("goal")
			c.brain.memo.react = randf_range(0.15, 0.9)

func bot_think(b, dt: float, _t: float, think: bool) -> Vector2:
	var p: Vector3 = b.c.global_position
	if step != "call" and step != "drop":
		if layout == 1:
			# strolling on the ring it is on, never over the dome
			if not (b.target is Vector2) or Vector2(b.target).length() < 3.6 or Vector2(p.x, p.z).distance_to(b.target) > 6.0:
				b.target = Vector2(p.x, p.z).normalized().rotated(randf_range(-0.5, 0.5)) * randf_range(3.8, 10.8)
				b.retarget_t = randf_range(2.0, 4.0)
			return b.idle_around(dt, {"x": [p.x - 2.0, p.x + 2.0], "z": [p.z - 2.0, p.z + 2.0]})
		return b.idle_around(dt, finish_area)
	b.memo.react = b.memo.get("react", 0.3) - dt
	if b.memo.react > 0.0:
		return Vector2.ZERO
	if not b.memo.has("goal"):
		var ok: Array = tiles.filter(func(t): return safe(t.kind))
		if not b.memo.get("sure", true):
			# not sure: follow the crowd or guess a neighbour
			ok = tiles.filter(func(t): return absf(t.x - p.x) < PITCH * 1.6 and absf(t.z - p.z) < PITCH * 1.6)
			ok = [ok.pick_random()]
		ok.sort_custom(func(x, y): return Vector2(x.x - p.x, x.z - p.z).length() < Vector2(y.x - p.x, y.z - p.z).length())
		b.memo.goal = ok[0]
		b.memo.off = Vector2(randf_range(-1.5, 1.5), randf_range(-1.5, 1.5))
	var g := Vector2(b.memo.goal.x, b.memo.goal.z) + Vector2(b.memo.off)
	if layout == 1 and _in_the_way(Vector2(p.x, p.z), g):
		var me := Vector2(p.x, p.z)
		var side := me.orthogonal().normalized()
		return (side * signf(side.dot(g - me) + 0.001) + me.normalized() * (0.5 if me.length() < DOME + 1.4 else 0.0)).normalized() * b.p.speed
	if think and b.c.grounded and Vector2(g.x - p.x, g.y - p.z).length() > 7.0 and randf() < 0.02:
		b.jump()
	return b.seek(g.x, g.y, b.p.speed)

## The dome between here and there.
func _in_the_way(me: Vector2, to: Vector2) -> bool:
	var way := to - me
	var k := clampf(-me.dot(way) / maxf(way.length_squared(), 0.01), 0.0, 1.0)
	return k > 0.0 and k < 1.0 and (me + way * k).length() < DOME + 0.7
