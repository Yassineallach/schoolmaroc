extends Course
## Memory: the tiles show pictures, hide them, then one picture is called. Every other tile drops.

const COLS := 5
const ROWS := 4
const PITCH := 5.4
const TILE := 5.1

var tiles: Array = []        # { "x", "z", "kind", "node", "card", "shape", "drop" }
var boards: Array = []       # [picture material, label]
var step := "rest"
var left := 1.2
var wave := 0
var kinds := 2
var called := -1
## Later waves sometimes ask for the opposite: every picture is safe except the one shown.
var avoid := false

func _init() -> void:
	mode = "survival"
	kill_y = -7.0
	sea_y = -11.0
	duration = 170.0
	custom_ai = true
	flyover = [Vector3(0, 26, 34), Vector3(24, 16, 4), Vector3(0, 12, -22), Vector3(-18, 10, 0), Vector3(0, 11, 20)]

func build(k: Kit, _round) -> void:
	for i in COLS * ROWS:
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
		k._mesh(Mats.rbox(Vector3(TILE, 1, TILE), 0.3), Mats.mat(Color("8f7bea") if (i + i / COLS) % 2 else Color("a693f2"), 0.5), Transform3D.IDENTITY, node)
		var q := PlaneMesh.new()
		q.size = Vector2(TILE - 0.9, TILE - 0.9)
		var card := k._mesh(q, null, Transform3D(Basis(), Vector3(0, 0.515, 0)), node)
		card.visible = false
		tiles.append({"x": x, "z": z, "kind": 0, "node": node, "card": card, "shape": shape, "drop": 0.0})
	# picture boards on all four sides
	var hw := COLS * PITCH / 2 + 5.0
	var hd := ROWS * PITCH / 2 + 5.0
	for b in [[Vector3(0, 6, -hd), 0.0], [Vector3(0, 6, hd), PI], [Vector3(-hw, 6, 0), PI / 2], [Vector3(hw, 6, 0), -PI / 2]]:
		var g := Node3D.new()
		g.transform = Transform3D(Basis(Vector3.UP, b[1]), b[0])
		k.root.add_child(g)
		k._mesh(Mats.rbox(Vector3(7.6, 5.6, 0.6), 0.4), Mats.mat(Mats.YELLOW), Transform3D.IDENTITY, g)
		k._mesh(Mats.rbox(Vector3(6.8, 4.8, 0.3), 0.2), Mats.mat(Color("2a1f4d")), Transform3D(Basis(), Vector3(0, 0, 0.25)), g)
		var pic_mesh := QuadMesh.new()
		pic_mesh.size = Vector2(4.2, 4.2)
		var pic_mat := StandardMaterial3D.new()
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

func spawns(n: int) -> Array:
	var out := []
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
	for t in tiles:
		var goal := 1.0 if step == "drop" and not safe(t.kind) else 0.0
		t.drop = move_toward(t.drop, goal, dt * (2.2 if goal > 0.0 else 1.4))
		t.node.position.y = -14.0 * t.drop * t.drop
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
			left = maxf(2.2, 4.0 - wave * 0.25)
			_deal(rnd)
			for t in tiles:
				t.card.material_override = Mats.tex_mat(Symbols.texture(t.kind), 0.7)
				t.card.visible = true
			_set_boards("LOOK!")
			hud_text = "Remember the pictures!"
			hud_icon = null
			Sfx.play("whoosh")
		"show":
			step = "hide"
			left = 0.7
			for t in tiles:
				t.card.visible = false
			_set_boards("?")
		"hide":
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
			c.brain.memo.sure = randf() < clampf(0.78 + 0.24 * c.brain.p.skill - 0.05 * kinds, 0.3, 0.98)
			c.brain.memo.erase("goal")
			c.brain.memo.react = randf_range(0.15, 0.9)

func bot_think(b, dt: float, _t: float, think: bool) -> Vector2:
	var p: Vector3 = b.c.global_position
	if step != "call" and step != "drop":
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
		b.memo.goal = Vector2(ok[0].x, ok[0].z) + Vector2(randf_range(-1.5, 1.5), randf_range(-1.5, 1.5))
	var g: Vector2 = b.memo.goal
	if think and b.c.grounded and Vector2(g.x - p.x, g.y - p.z).length() > 7.0 and randf() < 0.02:
		b.jump()
	return b.seek(g.x, g.y, b.p.speed)
