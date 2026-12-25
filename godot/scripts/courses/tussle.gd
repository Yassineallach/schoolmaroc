extends Course
## Team round: every tile you step on turns to your team's sign. The team with more tiles qualifies.
## Paint bells flip a whole patch at once.
## Layouts: one big floor, the same floor with two rolling paint rollers that work for whoever touched them last, and islands with
## golden tiles in the middle that count three.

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
## Golden Isles: tile rows and columns [first column, first row, last column, last row, golden]
const ISLES := [[0, 0, 4, 3, false], [10, 0, 14, 3, false], [0, 7, 4, 10, false], [10, 7, 14, 10, false], [0, 5, 3, 5, false], [11, 5, 14, 5, false],
	[6, 0, 8, 1, false], [6, 9, 8, 10, false], [6, 3, 8, 7, true], [5, 5, 9, 5, true]]
const GOLD_H := 0.9
const GOLD_WORTH := 3
var worth := PackedInt32Array()          # 0 where there is no tile
## Paint Rollers: { "team", "by" (who touched it last), "dry" (s until it can change hands), "looks", "signs", "body", "at" (Transform3D) }
var drums: Array = []
const DRUM_LONG := 3.5
const DRUM_R := 1.2
const LOOP := Vector2(12.2, 7.6)
var loop_s := PackedFloat32Array()       # length of the way round, up to every step

func _init() -> void:
	mode = "team"
	kill_y = -7.0
	sea_y = -11.0
	duration = 75.0
	custom_ai = true
	flyover = [Vector3(0, 28, 36), Vector3(28, 16, 6), Vector3(0, 13, -26), Vector3(-24, 11, 0), Vector3(0, 11, 24)]
	finish_area = {"x": [-12.0, 12.0], "z": [-9.0, 9.0]}

func arrange() -> void:
	worth.resize(COLS * ROWS)
	worth.fill(1)
	if layout == 1:
		freeze_until_go = true
		loop_s.append(0.0)
		for i in range(1, 241):
			loop_s.append(loop_s[-1] + _on_loop(i / 240.0).distance_to(_on_loop((i - 1) / 240.0)))
	elif layout == 2:
		worth.fill(0)
		for q in ISLES:
			for y in range(q[1], q[3] + 1):
				for x in range(q[0], q[2] + 1):
					worth[y * COLS + x] = GOLD_WORTH if q[4] else 1

func tile_pos(i: int) -> Vector3:
	return Vector3((i % COLS - (COLS - 1) / 2.0) * PITCH, GOLD_H if worth[i] > 1 else 0.0, (i / COLS - (ROWS - 1) / 2.0) * PITCH)

func build(k: Kit, _round) -> void:
	var n := COLS * ROWS
	owner_of.resize(n)
	owner_of.fill(-1)
	painted_by.resize(n)
	pop.resize(n)
	var w := COLS * PITCH
	var d := ROWS * PITCH
	if layout == 2:
		for q in ISLES:
			var mid := (tile_pos(q[1] * COLS + q[0]) + tile_pos(q[3] * COLS + q[2])) / 2.0
			var size := Vector3((q[2] - q[0] + 1) * PITCH, 1, (q[3] - q[1] + 1) * PITCH)
			var rim: Color = Mats.ORANGE if q[4] else Mats.PURPLE
			k.plat(mid - Vector3(0, 0.62, 0), size + Vector3(0.8, 0, 0.8), Color("4b3a78"), Color("4b3a78"), rim, "")
			k.wall(mid - Vector3(0, 0.5, 0), size, Color.WHITE, false)
			if q[2] - q[0] < 4 or q[3] > q[1]:
				k.pillar(Vector3(mid.x, 0, mid.z), 1.5, mid.y - 1.0, -22, rim)
	else:
		k.plat(Vector3(0, -0.62, 0), Vector3(w + 0.8, 1, d + 0.8), Color("4b3a78"), Color("4b3a78"), Mats.PURPLE, "")
		k.wall(Vector3(0, -0.5, 0), Vector3(w, 1, d), Color.WHITE, false)
	for s in [-1, 1]:
		if layout != 2:
			k.pillar(Vector3(s * 11, 0, 0), 2.0, -1, -22, Mats.PURPLE)
		k.bleachers(Vector3(0, -2, s * (d / 2 + 6)), 0.0 if s < 0 else PI, 24)
		k.balloon(Vector3(s * (w / 2 + 3), 8, -8), G.COLORS.team_a if s < 0 else G.COLORS.team_b)
		k.balloon(Vector3(s * (w / 2 + 3), 9, 8), G.COLORS.team_a if s < 0 else G.COLORS.team_b)
	base = _tiles(k, Mats.mat(Color("efeafd"), 0.55), Mats.rbox(Vector3(PITCH - 0.16, 0.3, PITCH - 0.16), 0.1), n)
	var gilt := _tiles(k, Mats.mat(Color("ffcf3f"), 0.4), base.mesh, worth.count(GOLD_WORTH)) if layout == 2 else null
	var g_no := 0
	for i in n:
		base.set_instance_transform(i, Transform3D(Basis() if worth[i] == 1 else Basis.from_scale(Vector3.ONE * 0.001), tile_pos(i) + Vector3(0, -0.15 if worth[i] else -4.0, 0)))
		if worth[i] > 1:
			gilt.set_instance_transform(g_no, Transform3D(Basis(), tile_pos(i) + Vector3(0, -0.15, 0)))
			g_no += 1
	for team in 2:
		signs.append(_tiles(k, Mats.tex_mat(_sign_tex(team), 0.6), _face_mesh(), n))
	_redraw_all()
	var at: Array = [Vector3(-13, 0, -7.8), Vector3(13, 0, 7.8), Vector3(-13, 0, 7.8), Vector3(13, 0, -7.8)]
	match layout:
		0:
			k.sweeper(Vector3.ZERO, 9.0, 0.55, Callable(), 0.95, 0.0, 2, 0.36, Mats.RED, 9.0)
		1:
			k.sweeper(Vector3.ZERO, 3.3, 0.55, Callable(), 1.2, 0.0, 2, 0.34, Mats.RED, 8.0)
			at = [Vector3(-18.2, 0, -13), Vector3(18.2, 0, 13), Vector3(-18.2, 0, 13), Vector3(18.2, 0, -13)]
			for i in 2:
				_drum(k, i)
		2:
			k.sweeper(Vector3(0, GOLD_H, 0), 3.9, 0.55, Callable(), 0.9, 0.0, 1, 0.32, Mats.RED, 6.0)
			at = [Vector3(0, 0, -11.7), Vector3(0, 0, 11.7), Vector3(-13, 0, -9.1), Vector3(13, 0, 9.1), Vector3(-13, 0, 9.1), Vector3(13, 0, -9.1)]
	for p in at:
		var g := Node3D.new()
		g.position = p
		k.root.add_child(g)
		k.toy("bell_post", Vector3.ZERO, Mats.PURPLE, g)
		var dome := SphereMesh.new()
		dome.radius = 0.62
		dome.height = 0.8
		dome.is_hemisphere = true
		var bell := k.toy("bell", Vector3(0, 1.5, 0), Color.WHITE, g)
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.28
		cyl.height = 1.5
		k._add_shape(k.statics, cyl, Transform3D(Basis(), p + Vector3(0, 0.75, 0)))
		k.solid([[dome, Transform3D(Basis(), Vector3(0, 1.5, 0))]], Transform3D(Basis(), p))
		bells.append({"pos": p, "node": bell, "cool": 0.0})

## The rollers go round and round on an oval. Where it is after this share of a lap, and after so many metres.
static func _on_loop(u: float) -> Vector2:
	return Vector2(cos(TAU * u) * LOOP.x, sin(TAU * u) * LOOP.y)

func _drum_at(no: int, t: float) -> Transform3D:
	var way := 3.3 * t + 0.008 * t * t
	var s := fposmod(way + loop_s[-1] * (0.25 + 0.5 * no), loop_s[-1])
	var i := loop_s.bsearch(s)
	var u := (i - 1 + (s - loop_s[i - 1]) / (loop_s[i] - loop_s[i - 1])) / 240.0 if i > 0 else 0.0
	var p := _on_loop(u)
	var out := Vector3(cos(TAU * u) * LOOP.y, 0, sin(TAU * u) * LOOP.x).normalized()
	return Transform3D(Basis(out, Vector3.UP, out.cross(Vector3.UP)) * Basis(Vector3.RIGHT, way / DRUM_R), Vector3(p.x, DRUM_R + 0.03, p.y))

func _drum(k: Kit, no: int) -> void:
	var g := Node3D.new()
	var q := {"team": -1, "by": null, "dry": 0.0, "looks": [], "signs": [], "at": _drum_at(no, 0.0)}
	for col in [Color("fff6e6"), G.COLORS.team_a, G.COLORS.team_b]:
		var look := World.prop("games", "drum", col)
		look.visible = q.looks.is_empty()
		g.add_child(look)
		q.looks.append(look)
	# the sign of the team on both ends
	for team in 2:
		var pair := Node3D.new()
		pair.visible = false
		g.add_child(pair)
		q.signs.append(pair)
		for s in [-1.0, 1.0]:
			var disc := k._mesh(Mats.tube(0.72, 0.72, 0.04, 28), Mats.mat(Color.WHITE, 0.5), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(s * 3.88, 0, 0)), pair)
			k.soft(disc)
			var pic := PlaneMesh.new()
			pic.size = Vector2(1.0, 1.0)
			k.soft(k._mesh(pic, Mats.tex_mat(_sign_tex(team), 0.6), Transform3D(Basis(Vector3.BACK, -s * PI / 2), Vector3(s * 3.905, 0, 0)), pair))
	var cyl := CylinderShape3D.new()
	cyl.radius = DRUM_R
	cyl.height = DRUM_LONG * 2.0
	var hub := CylinderShape3D.new()
	hub.radius = 1.0
	hub.height = 7.66
	var lie := Transform3D(Basis(Vector3.BACK, PI / 2), Vector3.ZERO)
	q.body = k.mover(g, [{"shape": cyl, "xf": lie}, {"shape": hub, "xf": lie}], func(t: float) -> Transform3D: return _drum_at(no, t))
	drums.append(q)

## Whoever touches a roller makes it work for the own team, until somebody from the other side does. It rolls colour onto every tile it crosses.
func _roll(dt: float, rnd) -> void:
	for q in drums:
		q.at = q.body.transform
		q.dry = maxf(0.0, q.dry - dt)
		var across: Vector3 = q.at.basis.x
		var along := across.cross(Vector3.UP)
		for c in rnd.contestants:
			if q.dry > 0.0 or c.hidden_out or c.team < 0 or c.team == q.team or c.state == "tumble":
				continue
			var off: Vector3 = c.global_position - q.at.origin
			if absf(off.dot(across)) < DRUM_LONG + 0.4 and absf(off.dot(along)) < DRUM_R + 0.65 and off.y < DRUM_R + 1.1:
				var lost: bool = q.team >= 0
				q.team = c.team
				q.by = c
				q.dry = 1.5
				for i in 3:
					q.looks[i].visible = i == c.team + 1
				for i in 2:
					q.signs[i].visible = i == c.team
				Sfx.play("splat", q.at.origin, 0.9)
				Fx.confetti(q.at.origin + Vector3(0, 1.4, 0), 14, 3.0)
				if c == rnd.watch:
					rnd.announce.emit("THE ROLLER IS OURS!", Mats.YELLOW)
					rnd.jolt("land", 0.5)
				elif lost and rnd.watch and rnd.watch.team != c.team:
					rnd.announce.emit("+THEY TOOK A ROLLER!", Mats.RED)
		if q.team >= 0:
			for i in 7:
				var j := tile_at(q.at.origin + across * (i - 3) * 1.12)
				if j >= 0:
					paint(j, q.by)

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
		var s := 0.0001 if owner_of[i] != team else (1.0 if worth[i] < 2 else 0.8) + pop[i] * 0.25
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
		if layout == 2:
			out.append({"pos": Vector3(side * (9.4 + (k / 2 % 4) * 2.3), 1.2, (-1.0 if k % 2 else 1.0) * (6.2 + (k / 8) * 5.4)), "yaw": PI / 2 if side < 0 else -PI / 2})
			continue
		out.append({"pos": Vector3(side * (10.5 + (k % 4) * 2.1), 1.2, (k / 4 - 1.5) * 3.4), "yaw": PI / 2 if side < 0 else -PI / 2})
	return out

func paint(i: int, c: Contestant) -> void:
	var team := c.team
	if owner_of[i] == team or worth[i] == 0:
		return
	if owner_of[i] >= 0:
		counts[owner_of[i]] -= worth[i]
	owner_of[i] = team
	counts[team] += worth[i]
	painted_by[i] = c
	c.score += worth[i]
	pop[i] = 1.0
	_redraw(i)

func tile_at(p: Vector3) -> int:
	var x := int(floor(p.x / PITCH + COLS / 2.0))
	var z := int(floor(p.z / PITCH + ROWS / 2.0))
	return z * COLS + x if x >= 0 and x < COLS and z >= 0 and z < ROWS and worth[z * COLS + x] > 0 else -1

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
	_roll(dt, rnd)
	for c in rnd.contestants:
		if c.hidden_out or c.team < 0 or not c.grounded:
			continue
		var p: Vector3 = c.global_position
		var i := tile_at(p)
		if i >= 0 and p.y < tile_pos(i).y + 1.4 and standing_on.get(c.cid, -1) != i:
			standing_on[c.cid] = i
			paint(i, c)
		for b in bells:
			if b.cool <= 0.0 and Vector2(p.x - b.pos.x, p.z - b.pos.z).length() < 1.15:
				b.cool = 12.0
				Sfx.play("ding", b.pos)
				for j in owner_of.size():
					if Vector2(tile_pos(j).x - b.pos.x, tile_pos(j).z - b.pos.z).length() < PITCH * 1.9:
						paint(j, c)

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	var p: Vector3 = b.c.global_position
	if b.c.team < 0:
		return Vector2.ZERO
	b.memo.hold = b.memo.get("hold", 0.0) - dt
	# a few of them run after a roller that works for the other side
	if not drums.is_empty():
		if b.memo.get("drum", -1) < 0 and think and randf() < 0.012 + 0.012 * b.p.skill:
			b.memo.drum = randi() % 2
			b.memo.tired = 7.0
		if b.memo.get("drum", -1) >= 0:
			var q: Dictionary = drums[b.memo.drum]
			b.memo.tired -= dt
			if q.team == b.c.team or b.memo.tired <= 0.0:
				b.memo.drum = -1
			else:
				var ahead: Vector3 = q.at.origin + q.at.basis.x.cross(Vector3.UP) * (1.2 + 0.25 * p.distance_to(q.at.origin))
				var dm: Vector2 = b.seek(ahead.x, ahead.z, b.p.speed)
				if think:
					b.hop(dm, t)
				return dm
	var goal: int = b.memo.get("tile", -1)
	if goal < 0 or b.memo.hold <= 0.0 or owner_of[goal] == b.c.team:
		var best := -1
		var cost := INF
		var fwd: Vector3 = b.c.facing()
		for i in owner_of.size():
			if worth[i] == 0 or owner_of[i] == b.c.team or i == standing_on.get(b.c.cid, -1):
				continue
			var to := tile_pos(i) - p
			to.y = 0.0
			var c: float = to.length() + randf() * (2.0 + 5.0 * (1.0 - b.p.skill)) - (1.6 if owner_of[i] >= 0 else 0.0) - 1.3 * (worth[i] - 1)
			if to.dot(fwd) < 0.0:
				c += 2.5
			if c < cost:
				cost = c
				best = i
		for bell in bells:
			if bell.cool <= 0.0 and randf() < 0.25 * b.p.skill and Vector2(bell.pos.x - p.x, bell.pos.z - p.z).length() < 8.0:
				best = maxi(best, 0) if tile_at(bell.pos) < 0 else tile_at(bell.pos)
		goal = best
		b.memo.tile = best
		b.memo.hold = randf_range(0.8, 1.8)
	if goal < 0:
		return b.idle_around(dt, finish_area)
	var g := tile_pos(goal)
	var m: Vector2 = b.seek(g.x, g.z, b.p.speed)
	if layout == 2 and think:
		b.hop(m, t)
		# up to the golden island
		var ahead := tile_at(p + Vector3(m.x, 0, m.y).normalized() * 1.5)
		if b.c.grounded and ahead >= 0 and tile_pos(ahead).y > p.y - 0.85 + 0.4:
			b.jump()
	elif think and m.length() > 0.2:
		var hz: Dictionary = b.hazard_check(p, m.normalized(), 8.0, t)
		if hz.t >= 0.0 and hz.t < 0.28 + (1.0 - b.p.skill) * 0.15:
			b.jump()
	return m
