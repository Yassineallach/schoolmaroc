extends Course
## Race: weighted seesaws, sliding platform rows, sliding walls with a moving gap, crumbling tiles.

const ROWS := [-71.0, -79.0, -87.0]
const AMP := 5.5
const OMEGA := 0.75
const WALL_Z := [-106.0, -114.0, -122.0, -130.0]
const EDGES := [-66.0, -73.6, -81.6, -89.6]

## Rows of crumbling tiles: three, a solid island to breathe on, then three more.
const TILE_Z := [-142.0, -146.0, -150.0, -158.9, -162.6, -166.2]
const SHAKE := 0.95
const GONE := 1.5

var tiles: Array = []
var seesaws: Array = []

static func row_x(k: int, side: int, t: float) -> float:
	return side * AMP * sin(OMEGA * t + k * 1.9)

static func wall_c(i: int, t: float) -> float:
	return 4.6 * sin(0.85 * t + i * 1.7)

static func nearest_side(k: int, x: float, t: float) -> int:
	return -1 if absf(row_x(k, -1, t) - x) < absf(row_x(k, 1, t) - x) else 1

func _init() -> void:
	mode = "race"
	kill_y = -8.0
	sea_y = -12.0
	finish_z = -172.0
	finish_min_y = -1.5
	time_limit = 160.0
	flyover = [Vector3(0, 12, -190), Vector3(-14, 14, -140), Vector3(12, 14, -95), Vector3(-10, 12, -45), Vector3(0, 8, 16)]
	checkpoints = [
		{"test": func(p: Vector3) -> bool: return p.z < -57 and p.y > -2, "spawn": {"x": [-6, 6], "y": 1.2, "z": [-58, -63]}},
		{"test": func(p: Vector3) -> bool: return p.z < -93 and p.y > -2, "spawn": {"x": [-6, 6], "y": 1.2, "z": [-94, -98]}},
		{"test": func(p: Vector3) -> bool: return p.z < -139 and p.y > -2, "spawn": {"x": [-7, 7], "y": 1.2, "z": [-135, -138]}},
		{"test": func(p: Vector3) -> bool: return p.z < -152.5 and p.y > -2, "spawn": {"x": [-7, 7], "y": 1.2, "z": [-153.5, -155.5]}},
	]
	_nav()

func build(k: Kit, _round) -> void:
	start_area(k, 24, 18, 0)
	# seesaws: rigid bodies that only rotate around x, with a self-levelling spring
	for x in [-5.0, 5.0]:
		for z in [-17.0, -33.0, -49.0]:
			var b := RigidBody3D.new()
			b.mass = 4.0
			b.collision_layer = Kit.L_OBST
			b.collision_mask = Kit.L_CHAR
			b.can_sleep = false
			b.axis_lock_linear_x = true
			b.axis_lock_linear_y = true
			b.axis_lock_linear_z = true
			b.axis_lock_angular_y = true
			b.axis_lock_angular_z = true
			b.gravity_scale = 0.0
			b.angular_damp = 1.5
			var pm := PhysicsMaterial.new()
			pm.friction = 0.7
			b.physics_material_override = pm
			b.position = Vector3(x, -0.3, z)
			var mi := MeshInstance3D.new()
			mi.mesh = Mats.rbox(Vector3(5, 0.6, 13), 0.2)
			mi.material_override = Mats.tex_mat(Mats.stripe_tex(Mats.YELLOW, Color("fff3b8"), 6, true), 0.45)
			b.add_child(mi)
			k._add_shape(b, k._box(Vector3(5, 0.6, 13)), Transform3D.IDENTITY)
			k.root.add_child(b)
			seesaws.append(b)
			var ful := CylinderMesh.new()
			ful.top_radius = 0.7
			ful.bottom_radius = 0.7
			ful.height = 4.6
			ful.radial_segments = 3
			k._mesh(ful, Mats.mat(Mats.ORANGE), Transform3D(Basis(Vector3.FORWARD, PI / 2) * Basis(Vector3.UP, PI), Vector3(x, -1.1, z)))
			k.pillar(Vector3(x, 0, z), 0.8, -1.4, -22, Mats.ORANGE)
		for z in [-25.0, -41.0]:
			k.plat(Vector3(x, -0.6, z), Vector3(5, 1.2, 2.4), Color("e9e1ff"), Color("d4c6ff"), Mats.PURPLE)
	k.plat(Vector3(0, -0.5, -61), Vector3(16, 1, 10), Color("d8ffef"), Color("b5f5dc"), Mats.MINT)

	# sliding platform rows
	for kk in ROWS.size():
		for side in [-1, 1]:
			var g := Node3D.new()
			var col := Mats.BLUE if side > 0 else Mats.PURPLE
			k._mesh(Mats.rbox(Vector3(5, 1, 5), 0.3), Mats.tex_mat(Mats.pad_tex(col, Color.WHITE), 0.45), Transform3D.IDENTITY, g)
			var cone := CylinderMesh.new()
			cone.top_radius = 1.8
			cone.bottom_radius = 0.0
			cone.height = 2.0
			cone.radial_segments = 4
			k._mesh(cone, Mats.mat(col), Transform3D(Basis(Vector3.UP, PI / 4), Vector3(0, -1.4, 0)), g)
			var z: float = ROWS[kk]
			var kk2: int = kk
			var sd: int = side
			k.mover(g, [{"shape": k._box(Vector3(5, 1, 5))}], func(t: float) -> Transform3D: return Transform3D(Basis(), Vector3(row_x(kk2, sd, t), -0.5, z)))
	k.plat(Vector3(0, -0.5, -96), Vector3(16, 1, 8), Color("ffe3f1"), Color("ffc9e3"))

	# sliding walls
	k.plat(Vector3(0, -0.5, -120), Vector3(20, 1, 40), Color("d8ecff"), Color("bcdcff"), Mats.BLUE, "stripe")
	for i in WALL_Z.size():
		var g := Node3D.new()
		var wm := Mats.tex_mat(Mats.stripe_tex(Mats.RED if i % 2 else Mats.PURPLE, Color.WHITE, 6, true), 0.4)
		var cols := []
		for s in [-1, 1]:
			var xf := Transform3D(Basis(), Vector3(s * 8.6, 1.5, 0))
			k._mesh(Mats.rbox(Vector3(14, 3, 1.2), 0.3), wm, xf, g)
			cols.append({"shape": k._box(Vector3(14, 3, 1.2)), "xf": xf})
		var z: float = WALL_Z[i]
		var ii: int = i
		k.mover(g, cols, func(t: float) -> Transform3D: return Transform3D(Basis(), Vector3(wall_c(ii, t), 0, z)))
	for s in [-1, 1]:
		k.wall(Vector3(s * 10.4, 1.5, -120), Vector3(0.8, 3, 40), Mats.PURPLE, true, 0.35)

	# crumbling tiles
	var tile_mesh := Mats.rbox(Vector3(3.6, 1, 3.6), 0.25)
	k.plat(Vector3(0, -0.5, -154.5), Vector3(20, 1, 5), Color("d8ffef"), Color("b5f5dc"), Mats.MINT)
	k.pillar(Vector3(0, 0, -154.5), 1.0, -1, -22, Mats.MINT)
	for r in TILE_Z.size():
		for ci in 5:
			var x := -8.0 + ci * 4
			var z: float = TILE_Z[r]
			var m := Mats.toy()
			m.albedo_color = Color("ffd23f") if (r + ci) % 2 else Color("ffb347")
			m.roughness = 0.45
			var tile := {"x": x, "z": z, "y": -0.5, "state": "idle", "t": 0.0, "base": m.albedo_color, "mat": m}
			var g := Node3D.new()
			k._mesh(tile_mesh, m, Transform3D.IDENTITY, g)
			var mv := k.mover(g, [{"shape": k._box(Vector3(3.6, 1, 3.6))}], func(_t: float) -> Transform3D: return Transform3D(Basis(), tile_pos(tile)))
			mv.set_meta("tile", tile)
			tile.node = mv
			tiles.append(tile)
	finish_zone(k, -168, 0, 24, 20, -172)

static func tile_pos(tile: Dictionary) -> Vector3:
	var y: float = tile.y
	var x: float = tile.x
	var tt: float = tile.t
	match tile.state:
		"shake":
			x += sin(tt * 60) * 0.06
		"fall":
			y -= 6 * tt * tt
		"gone":
			y -= 30
		"rise":
			y -= (1.0 - minf(1.0, tt / 0.6)) * 6
	return Vector3(x, y, tile.z)

func on_tile(tile, _c) -> void:
	if tile.state == "idle":
		tile.state = "shake"
		tile.t = 0.0

func update(_t: float, dt: float, _round) -> void:
	for b in seesaws:
		var a: float = b.rotation.x
		var w: float = b.angular_velocity.x
		var torque := -a * 260.0 - w * 40.0
		if absf(a) > 0.22:
			torque -= signf(a) * (absf(a) - 0.22) * 4000.0
		b.apply_torque(Vector3(torque, 0, 0))
	for tile in tiles:
		tile.t += dt
		match tile.state:
			"shake":
				tile.mat.albedo_color = tile.base.lerp(Color("ff4d6d"), minf(1.0, tile.t / SHAKE))
				if tile.t > SHAKE:
					tile.state = "fall"
					tile.t = 0.0
			"fall":
				if tile.t > 1.0:
					tile.state = "gone"
					tile.t = 0.0
					tile.node.visible = false
			"gone":
				if tile.t > GONE:
					tile.state = "rise"
					tile.t = 0.0
					tile.mat.albedo_color = tile.base
					tile.node.visible = true
			"rise":
				if tile.t >= 0.6:
					tile.state = "idle"

func _nav() -> void:
	var row_nodes := []
	for kk in ROWS.size():
		var k2: int = kk
		row_nodes.append({
			"pf": func(_t: float, b) -> Vector3: return Vector3(b.c.global_position.x, 0, EDGES[k2] + 0.5),
			"wait": func(b, t: float) -> bool:
				var x: float = b.c.global_position.x
				var side := nearest_side(k2, x, t + 0.85)
				return absf(row_x(k2, side, t + 0.85) - x) > 1.5 - b.p.skill * 0.4,
			"wait_dist": 1.4, "jump": true, "jump_dist": 0.55, "speed": 0.85,
		})
		var z: float = ROWS[kk]
		row_nodes.append({
			"pf": func(t: float, b) -> Vector3: return Vector3(row_x(k2, nearest_side(k2, b.c.global_position.x, t), t), 0, z - 0.3),
			"reach": 0.4, "speed": 0.6,
		})
	row_nodes.append({
		"pf": func(_t: float, b) -> Vector3: return Vector3(b.c.global_position.x, 0, EDGES[3] + 0.5),
		"wait": func(b, t: float) -> bool: return absf(row_x(2, nearest_side(2, b.c.global_position.x, t), t + 0.3)) > 6.0,
		"wait_dist": 1.4, "jump": true, "jump_dist": 0.55, "speed": 0.85,
	})
	var wall_nodes := []
	for i in WALL_Z.size():
		var ii: int = i
		var z: float = WALL_Z[i]
		wall_nodes.append({"pf": func(t: float, _b) -> Vector3: return Vector3(wall_c(ii, t + 0.35), 0, z + 2.2), "reach": 0.3})
		wall_nodes.append({"pf": func(t: float, _b) -> Vector3: return Vector3(wall_c(ii, t + 0.15), 0, z - 0.9), "reach": 0.5})
	var lane := func(x: float) -> Array:
		return [{"p": Vector3(x, 0, -10), "w": 1.2}, {"p": Vector3(x, 0, -25), "w": 1.2}, {"p": Vector3(x, 0, -41), "w": 1.2}, {"p": Vector3(x, 0, -57), "w": 1.2}]
	nav = [{"p": Vector3(0, 0, -6), "w": 7}, {"choose": [lane.call(-5.0), lane.call(5.0)]}, {"p": Vector3(0, 0, -62), "w": 4}]
	nav.append_array(row_nodes)
	nav.append_array([{"p": Vector3(0, 0, -96), "w": 4}, {"p": Vector3(0, 0, -101), "w": 3}])
	nav.append_array(wall_nodes)
	nav.append_array([
		{"p": Vector3(0, 0, -137), "w": 5},
		_edge(0, -139.2), _row(0), _row(1), _row(2),
		{"p": Vector3(0, 0, -154), "w": 6},
		_edge(3, -156.2), _row(3), _row(4), _row(5),
		{"p": Vector3(0, 0, -174), "w": 5, "final": true},
		{"p": Vector3(0, 0, -180), "w": 7},
	])

## The tile of a row a bot should head for: whole, close by and with whole ones behind it.
func _pick(r: int, x: float) -> Dictionary:
	var best: Dictionary = tiles[r * 5]
	var cost := INF
	for ci in 5:
		var tile: Dictionary = tiles[r * 5 + ci]
		var k := absf(tile.x - x) * 0.8
		if tile.state != "idle":
			k += 4.0 if tile.state == "shake" and tile.t < 0.35 else 14.0
		if r % 3 < 2 and tiles[(r + 1) * 5 + ci].state in ["fall", "gone"]:
			k += 3.0
		if k < cost:
			cost = k
			best = tile
	return best

func _row(r: int) -> Dictionary:
	return {"pf": func(_t: float, b) -> Vector3: return Vector3(_pick(r, b.c.global_position.x).x, 0, TILE_Z[r]), "reach": 0.9}

## Bots wait on solid ground until there is a whole tile in front of them.
func _edge(r: int, z: float) -> Dictionary:
	return {
		"pf": func(_t: float, b) -> Vector3: return Vector3(_pick(r, b.c.global_position.x).x, 0, z),
		"wait": func(b, _t: float) -> bool: return _pick(r, b.c.global_position.x).state != "idle" and randf() > b.p.mistake * 0.2,
		"wait_dist": 1.0, "reach": 0.6,
	}
