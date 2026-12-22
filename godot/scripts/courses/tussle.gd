extends Course
## Team round: every tile you step on turns to your team's sign. The team with more tiles qualifies.
## Paint bells flip a whole patch at once.

const COLS := 15
const ROWS := 11
const PITCH := 2.6

var owner_of := PackedInt32Array()
var painted_by: Array = []
var counts := [0, 0]
var signs: Array = []        # per team: MultiMesh of the picture tiles
var base: MultiMesh
var pop := PackedFloat32Array()
var standing_on := {}        # contestant id -> tile, a tile only flips when somebody steps onto it
var bells: Array = []        # { "pos", "node", "cool" }

func _init() -> void:
	mode = "team"
	kill_y = -7.0
	sea_y = -11.0
	duration = 75.0
	custom_ai = true
	flyover = [Vector3(0, 28, 36), Vector3(28, 16, 6), Vector3(0, 13, -26), Vector3(-24, 11, 0), Vector3(0, 11, 24)]
	finish_area = {"x": [-12.0, 12.0], "z": [-9.0, 9.0]}

func tile_pos(i: int) -> Vector3:
	return Vector3((i % COLS - (COLS - 1) / 2.0) * PITCH, 0, (i / COLS - (ROWS - 1) / 2.0) * PITCH)

func build(k: Kit, _round) -> void:
	var n := COLS * ROWS
	owner_of.resize(n)
	owner_of.fill(-1)
	painted_by.resize(n)
	pop.resize(n)
	var w := COLS * PITCH
	var d := ROWS * PITCH
	k.plat(Vector3(0, -0.62, 0), Vector3(w + 0.8, 1, d + 0.8), Color("4b3a78"), Color("4b3a78"), Mats.PURPLE, "")
	k.wall(Vector3(0, -0.5, 0), Vector3(w, 1, d), Color.WHITE, false)
	for s in [-1, 1]:
		k.pillar(Vector3(s * 11, 0, 0), 2.0, -1, -22, Mats.PURPLE)
		k.bleachers(Vector3(0, -2, s * (d / 2 + 6)), 0.0 if s < 0 else PI, 24)
		k.balloon(Vector3(s * (w / 2 + 3), 8, -8), G.COLORS.team_a if s < 0 else G.COLORS.team_b)
		k.balloon(Vector3(s * (w / 2 + 3), 9, 8), G.COLORS.team_a if s < 0 else G.COLORS.team_b)
	base = _tiles(k, Mats.mat(Color("efeafd"), 0.55), Mats.rbox(Vector3(PITCH - 0.16, 0.3, PITCH - 0.16), 0.1), n)
	for i in n:
		base.set_instance_transform(i, Transform3D(Basis(), tile_pos(i) + Vector3(0, -0.15, 0)))
	for team in 2:
		signs.append(_tiles(k, Mats.tex_mat(_sign_tex(team), 0.6), _face_mesh(), n))
	_redraw_all()
	k.sweeper(Vector3.ZERO, 9.0, 0.55, Callable(), 0.95, 0.0, 2, 0.36, Mats.RED, 9.0)
	for p in [Vector3(-13, 0, -7.8), Vector3(13, 0, 7.8), Vector3(-13, 0, 7.8), Vector3(13, 0, -7.8)]:
		var g := Node3D.new()
		g.position = p
		k.root.add_child(g)
		var post := CylinderMesh.new()
		post.top_radius = 0.16
		post.bottom_radius = 0.3
		post.height = 1.5
		k._mesh(post, Mats.mat(Mats.PURPLE), Transform3D(Basis(), Vector3(0, 0.75, 0)), g)
		var dome := SphereMesh.new()
		dome.radius = 0.62
		dome.height = 0.8
		dome.is_hemisphere = true
		var bell := k._mesh(dome, Mats.mat(Mats.YELLOW, 0.25, 0.3), Transform3D(Basis(), Vector3(0, 1.5, 0)), g)
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.28
		cyl.height = 1.5
		k._add_shape(k.statics, cyl, Transform3D(Basis(), p + Vector3(0, 0.75, 0)))
		k.solid([[dome, Transform3D(Basis(), Vector3(0, 1.5, 0))]], Transform3D(Basis(), p))
		bells.append({"pos": p, "node": bell, "cool": 0.0})

func _tiles(k: Kit, m: Material, mesh: Mesh, n: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = n
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	k.root.add_child(mi)
	return mm

func _face_mesh() -> Mesh:
	var q := PlaneMesh.new()
	q.size = Vector2(PITCH - 0.3, PITCH - 0.3)
	return q

## Team 0: triangle on orange. Team 1: circle on blue. The sign works without seeing the colour.
static func _sign_tex(team: int) -> ImageTexture:
	var img := Image.create(96, 96, false, Image.FORMAT_RGBA8)
	var bg: Color = G.COLORS.team_a if team == 0 else G.COLORS.team_b
	for y in 96:
		for x in 96:
			var hit := Symbols.inside(3 if team == 0 else 2, (x / 48.0 - 1.0) * 1.7, (y / 48.0 - 1.0) * 1.7)
			img.set_pixel(x, y, Color.WHITE if hit else bg)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _redraw(i: int) -> void:
	for team in 2:
		var s := 0.0001 if owner_of[i] != team else 1.0 + pop[i] * 0.25
		signs[team].set_instance_transform(i, Transform3D(Basis().scaled(Vector3(s, 1, s)), tile_pos(i) + Vector3(0, 0.02 + pop[i] * 0.05, 0)))

func _redraw_all() -> void:
	for i in owner_of.size():
		_redraw(i)

## Two halves of the floor, one per team.
func spawns(n: int) -> Array:
	var out := []
	for i in n:
		var side := -1.0 if i % 2 == 0 else 1.0
		var k := i / 2
		out.append({"pos": Vector3(side * (10.5 + (k % 4) * 2.1), 1.2, (k / 4 - 1.5) * 3.4), "yaw": PI / 2 if side < 0 else -PI / 2})
	return out

func paint(i: int, c: Contestant) -> void:
	var team := c.team
	if owner_of[i] == team:
		return
	if owner_of[i] >= 0:
		counts[owner_of[i]] -= 1
	owner_of[i] = team
	counts[team] += 1
	painted_by[i] = c
	c.score += 1
	pop[i] = 1.0
	_redraw(i)

func tile_at(p: Vector3) -> int:
	var x := int(floor(p.x / PITCH + COLS / 2.0))
	var z := int(floor(p.z / PITCH + ROWS / 2.0))
	return z * COLS + x if x >= 0 and x < COLS and z >= 0 and z < ROWS else -1

func update(_t: float, dt: float, rnd) -> void:
	for i in pop.size():
		if pop[i] > 0.0:
			pop[i] = maxf(0.0, pop[i] - dt * 4.0)
			_redraw(i)
	for b in bells:
		b.cool = maxf(0.0, b.cool - dt)
		b.node.scale = Vector3.ONE * (0.6 if b.cool > 0.0 else 1.0)
		b.node.rotation.z = sin(b.cool * 22.0) * 0.4 * clampf(b.cool - 10.0, 0.0, 1.0)
	if rnd.phase != "play":
		return
	for c in rnd.contestants:
		if c.hidden_out or c.team < 0 or not c.grounded:
			continue
		var p: Vector3 = c.global_position
		var i := tile_at(p)
		if i >= 0 and p.y < 1.4 and standing_on.get(c.cid, -1) != i:
			standing_on[c.cid] = i
			paint(i, c)
		for b in bells:
			if b.cool <= 0.0 and Vector2(p.x - b.pos.x, p.z - b.pos.z).length() < 1.15:
				b.cool = 12.0
				Sfx.play("ding", b.pos)
				for j in owner_of.size():
					if tile_pos(j).distance_to(b.pos) < PITCH * 1.9:
						paint(j, c)

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	var p: Vector3 = b.c.global_position
	if b.c.team < 0:
		return Vector2.ZERO
	b.memo.hold = b.memo.get("hold", 0.0) - dt
	var goal: int = b.memo.get("tile", -1)
	if goal < 0 or b.memo.hold <= 0.0 or owner_of[goal] == b.c.team:
		var best := -1
		var cost := INF
		var fwd: Vector3 = b.c.facing()
		for i in owner_of.size():
			if owner_of[i] == b.c.team or i == standing_on.get(b.c.cid, -1):
				continue
			var to := tile_pos(i) - p
			to.y = 0.0
			var c: float = to.length() + randf() * (2.0 + 5.0 * (1.0 - b.p.skill)) - (1.6 if owner_of[i] >= 0 else 0.0)
			if to.dot(fwd) < 0.0:
				c += 2.5
			if c < cost:
				cost = c
				best = i
		for bell in bells:
			if bell.cool <= 0.0 and randf() < 0.25 * b.p.skill and Vector2(bell.pos.x - p.x, bell.pos.z - p.z).length() < 8.0:
				best = tile_at(bell.pos)
		goal = best
		b.memo.tile = best
		b.memo.hold = randf_range(0.8, 1.8)
	if goal < 0:
		return b.idle_around(dt, finish_area)
	var g := tile_pos(goal)
	var m: Vector2 = b.seek(g.x, g.z, b.p.speed)
	if think and m.length() > 0.2:
		var hz: Dictionary = b.hazard_check(p, m.normalized(), 8.0, t)
		if hz.t >= 0.0 and hz.t < 0.28 + (1.0 - b.p.skill) * 0.15:
			b.jump()
	return m
