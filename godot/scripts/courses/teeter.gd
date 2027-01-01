extends Course
## Race: weighted seesaws, sliding platform rows, sliding walls with a moving gap, crumbling tiles.
## Every layout has all four, in another order and in other shapes; Crumble Corner and Tilt Town are laid with Track.

var rows := [-71.0, -79.0, -87.0]
var row_y := 0.0
var amp := 5.5
var omega := 0.75
var wall_z := [-106.0, -114.0, -122.0, -130.0]
var wall_w := 0.85
var edges := [-66.0, -73.6, -81.6, -89.6]
## Rows of crumbling tiles: three, a solid island to breathe on, then three more. A row can have holes.
var tile_z := [-142.0, -146.0, -150.0, -158.9, -162.6, -166.2]
const SHAKE := 0.95
const GONE := 1.5

var tiles: Array = []             # five for each row, {} where there is a hole
var seesaws: Array = []

func row_x(k: int, side: int, t: float) -> float:
	return side * amp * sin(omega * t + k * 1.9)

func wall_c(i: int, t: float) -> float:
	return 4.6 * sin(wall_w * t + i * 1.7)

func nearest_side(k: int, x: float, t: float) -> int:
	return -1 if absf(row_x(k, -1, t) - x) < absf(row_x(k, 1, t) - x) else 1

func arrange() -> void:
	mode = "race"
	kill_y = -8.0
	sea_y = -12.0
	finish_z = -172.0
	finish_min_y = -1.5
	time_limit = 180.0
	flyover = [Vector3(0, 12, -190), Vector3(-14, 14, -140), Vector3(12, 14, -95), Vector3(-10, 12, -45), Vector3(0, 8, 16)]
	checkpoints = [
		{"test": func(p: Vector3) -> bool: return p.z < -57 and p.y > -2, "spawn": {"x": [-6, 6], "y": 1.2, "z": [-58, -63]}},
		{"test": func(p: Vector3) -> bool: return p.z < -93 and p.y > -2, "spawn": {"x": [-6, 6], "y": 1.2, "z": [-94, -98]}},
		{"test": func(p: Vector3) -> bool: return p.z < -139 and p.y > -2, "spawn": {"x": [-7, 7], "y": 1.2, "z": [-135, -138]}},
		{"test": func(p: Vector3) -> bool: return p.z < -152.5 and p.y > -2, "spawn": {"x": [-7, 7], "y": 1.2, "z": [-153.5, -155.5]}},
	]
	_nav()

func build(k: Kit, _round) -> void:
	if layout > 0:
		rows = []
		wall_z = []
		tile_z = []
		if layout == 1:
			return _crumble_corner(k)
		return _tilt_town(k)
	start_area(k, 24, 18, 0)
	# seesaws: rigid bodies that only rotate around x, with a self-levelling spring
	for x in [-5.0, 5.0]:
		for z in [-17.0, -33.0, -49.0]:
			_seesaw(k, x, z)
		for z in [-25.0, -41.0]:
			k.plat(Vector3(x, -0.6, z), Vector3(5, 1.2, 2.4), Color("e9e1ff"), Color("d4c6ff"), Mats.PURPLE)
	k.plat(Vector3(0, -0.5, -61), Vector3(16, 1, 10), Color("d8ffef"), Color("b5f5dc"), Mats.MINT)

	# sliding platform rows
	for i in rows.size():
		_slider(k, i)
	k.plat(Vector3(0, -0.5, -96), Vector3(16, 1, 8), Color("ffe3f1"), Color("ffc9e3"))

	# sliding walls
	k.plat(Vector3(0, -0.5, -120), Vector3(20, 1, 40), Color("d8ecff"), Color("bcdcff"), Mats.BLUE, "stripe")
	for i in wall_z.size():
		_slide_wall(k, i)
	for s in [-1, 1]:
		k.wall(Vector3(s * 10.4, 1.5, -120), Vector3(0.8, 3, 40), Mats.PURPLE, true, 0.35)

	# crumbling tiles
	k.plat(Vector3(0, -0.5, -154.5), Vector3(20, 1, 5), Color("d8ffef"), Color("b5f5dc"), Mats.MINT)
	k.pillar(Vector3(0, 0, -154.5), 1.0, -1, -22, Mats.MINT)
	for r in tile_z.size():
		_tile_row(k, r)
	# the ground itself moves: a deck in waves, more seesaws, lifts, and the turning tables behind them
	var tr := Track.new(k, self, Vector3(0, 0, -168))
	Stretch.wave(tr, 7)
	nav.append({"choose": _lay_seesaws(k, tr, [-6.4, 0.0, 6.4])})
	Stretch.lifts(tr)
	Stretch.discs(tr, 4)
	tr.finish()

func _seesaw(k: Kit, x: float, z: float, y := 0.0) -> void:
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
	b.position = Vector3(x, y - 0.3, z)
	b.add_child(World.prop("giants", "seesaw"))
	k._add_shape(b, k._box(Vector3(5, 0.6, 13)), Transform3D.IDENTITY)
	k.root.add_child(b)
	seesaws.append(b)
	var stand := World.prop("giants", "seesaw_stand")
	stand.position = Vector3(x, y - 1.46, z)
	k.root.add_child(stand)
	k.pillar(Vector3(x, 0, z), 0.8, y - 2.1, -22, Mats.ORANGE)

func _slider(k: Kit, kk: int) -> void:
	var y := row_y
	for side in [-1, 1]:
		var g := Node3D.new()
		var col := Mats.BLUE if side > 0 else Mats.PURPLE
		k._mesh(Mats.rbox(Vector3(5, 1, 5), 0.3), Mats.relief("studs", col, 0.45), Transform3D.IDENTITY, g)
		var cone := CylinderMesh.new()
		cone.top_radius = 1.8
		cone.bottom_radius = 0.0
		cone.height = 2.0
		cone.radial_segments = 4
		k._mesh(cone, Mats.mat(col), Transform3D(Basis(Vector3.UP, PI / 4), Vector3(0, -1.4, 0)), g)
		var z: float = rows[kk]
		var kk2: int = kk
		var sd: int = side
		k.mover(g, [{"shape": k._box(Vector3(5, 1, 5))}], func(t: float) -> Transform3D: return Transform3D(Basis(), Vector3(row_x(kk, sd, t), y - 0.5, z)))

func _slide_wall(k: Kit, i: int, y := 0.0) -> void:
	var g := Node3D.new()
	var cols := []
	for s in [-1, 1]:
		var xf := Transform3D(Basis(), Vector3(s * 8.6, 1.5, 0))
		k.toy("slide_wall", xf.origin, Mats.RED if i % 2 else Mats.PURPLE, g)
		cols.append({"shape": k._box(Vector3(14, 3, 1.2)), "xf": xf})
	var z: float = wall_z[i]
	k.mover(g, cols, func(t: float) -> Transform3D: return Transform3D(Basis(), Vector3(wall_c(i, t), y, z)))

## A row of five crumbling tiles; "x" in the plan is a tile, anything else a hole.
func _tile_row(k: Kit, r: int, plan := "xxxxx", y := 0.0) -> void:
	var tile_mesh := Mats.rbox(Vector3(3.9, 1, 3.9), 0.25)
	for ci in 5:
		if plan[ci] != "x":
			tiles.append({})
			continue
		var m := Mats.toy()
		m.albedo_color = Color("ffd23f") if (r + ci) % 2 else Color("ffb347")
		m.roughness = 0.45
		var tile := {"x": -8.0 + ci * 4, "z": tile_z[r], "y": y - 0.5, "state": "idle", "t": 0.0, "base": m.albedo_color, "mat": m}
		var g := Node3D.new()
		k._mesh(tile_mesh, m, Transform3D.IDENTITY, g)
		var mv := k.mover(g, [{"shape": k._box(Vector3(3.9, 1, 3.9))}], func(_t: float) -> Transform3D: return Transform3D(Basis(), tile_pos(tile)))
		mv.set_meta("tile", tile)
		tile.node = mv
		tiles.append(tile)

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
		if tile.is_empty():
			continue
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

## Wait at the edge for a platform, step on it, and so on.
func _slider_nodes(y := 0.0) -> Array:
	var out := []
	for k2: int in rows.size():
		out.append({
			"pf": func(_t: float, b) -> Vector3: return Vector3(b.c.global_position.x, y, edges[k2] + 0.5),
			"wait": func(b, t: float) -> bool:
				var x: float = b.c.global_position.x
				var side := nearest_side(k2, x, t + 0.85)
				return absf(row_x(k2, side, t + 0.85) - x) > 1.5 - b.p.skill * 0.4,
			"wait_dist": 1.4, "jump": true, "jump_dist": 0.55, "speed": 0.85,
		})
		out.append({
			"pf": func(t: float, b) -> Vector3: return Vector3(row_x(k2, nearest_side(k2, b.c.global_position.x, t), t), y, rows[k2] - 0.3),
			"reach": 0.4, "speed": 0.6,
		})
	var last: int = rows.size() - 1
	out.append({
		"pf": func(_t: float, b) -> Vector3: return Vector3(b.c.global_position.x, y, edges[last + 1] + 0.5),
		"wait": func(b, t: float) -> bool: return absf(row_x(last, nearest_side(last, b.c.global_position.x, t), t + 0.3)) > 6.0,
		"wait_dist": 1.4, "jump": true, "jump_dist": 0.55, "speed": 0.85,
	})
	return out

func _wall_nodes(i: int, y := 0.0) -> Array:
	return [
		{"pf": func(t: float, _b) -> Vector3: return Vector3(wall_c(i, t + 0.35), y, wall_z[i] + 2.2), "reach": 0.3},
		{"pf": func(t: float, _b) -> Vector3: return Vector3(wall_c(i, t + 0.15), y, wall_z[i] - 0.9), "reach": 0.5}]

func _nav() -> void:
	var lane := func(x: float) -> Array:
		return [{"p": Vector3(x, 0, -10), "w": 1.2}, {"p": Vector3(x, 0, -25), "w": 1.2}, {"p": Vector3(x, 0, -41), "w": 1.2}, {"p": Vector3(x, 0, -57), "w": 1.2}]
	nav = [{"p": Vector3(0, 0, -6), "w": 7}, {"choose": [lane.call(-5.0), lane.call(5.0)]}, {"p": Vector3(0, 0, -62), "w": 4}]
	nav.append_array(_slider_nodes())
	nav.append_array([{"p": Vector3(0, 0, -96), "w": 4}, {"p": Vector3(0, 0, -101), "w": 3}])
	for i in wall_z.size():
		nav.append_array(_wall_nodes(i))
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
	var best := {}
	var cost := INF
	for ci in 5:
		var tile: Dictionary = tiles[r * 5 + ci]
		if tile.is_empty():
			continue
		var k := absf(tile.x - x) * 0.8
		if tile.state != "idle":
			k += 4.0 if tile.state == "shake" and tile.t < 0.35 else 14.0
		if r + 1 < tile_z.size() and tile_z[r] - tile_z[r + 1] < 4.5 and tiles[(r + 1) * 5 + ci].get("state", "") in ["fall", "gone"]:
			k += 3.0
		if k < cost:
			cost = k
			best = tile
	return best

func _row(r: int, y := 0.0) -> Dictionary:
	return {"pf": func(_t: float, b) -> Vector3: return Vector3(_pick(r, b.c.global_position.x).x, y, tile_z[r]), "reach": 0.9}

## Bots wait on solid ground until there is a whole tile in front of them.
func _edge(r: int, z: float, y := 0.0) -> Dictionary:
	return {
		"pf": func(_t: float, b) -> Vector3: return Vector3(_pick(r, b.c.global_position.x).x, y, z),
		"wait": func(b, _t: float) -> bool: return _pick(r, b.c.global_position.x).state != "idle" and randf() > b.p.mistake * 0.2,
		"wait_dist": 1.0, "reach": 0.6,
	}

# ---------------------------------------------------------------- the other two layouts

func _lay_tiles(k: Kit, tr: Track, plans: Array) -> void:
	var first := tile_z.size()
	nav.append(_edge(first, tr.z + 1.3, tr.y))
	for i in plans.size():
		tile_z.append(tr.z - 2.1 - i * 4.0)
		_tile_row(k, first + i, plans[i], tr.y)
		nav.append(_row(first + i, tr.y))
	tr.z -= plans.size() * 4.0 + 0.2

func _lay_sliders(k: Kit, tr: Track, n: int) -> void:
	row_y = tr.y
	edges = [tr.z]
	for i in n:
		rows.append(tr.z - 5.0 - i * 8.0)
		_slider(k, i)
		edges.append(rows[i] - 2.6)
	nav.append_array(_slider_nodes(tr.y))
	tr.z = rows[-1] - 5.0

func _lay_walls(k: Kit, tr: Track, n: int, tint: String) -> void:
	var first := wall_z.size()
	var long := n * 8.0 + 4.0
	for i in n:
		wall_z.append(tr.z - 7.0 - i * 8.0)
		_slide_wall(k, first + i, tr.y)
		nav.append_array(_wall_nodes(first + i, tr.y))
	var mid := tr.plate(long, 20, tint, 0.0, "stripe")
	for s in [-1, 1]:
		k.wall(Vector3(s * 10.4, tr.y + 1.5, mid), Vector3(0.8, 3, long), Mats.PURPLE, true, 0.35)

## Seesaws side by side at these places, 13 m long, with a hop at both ends.
func _lay_seesaws(k: Kit, tr: Track, xs: Array) -> Array:
	var ways := []
	for x in xs:
		_seesaw(k, x, tr.z - 6.8, tr.y)
		ways.append([{"p": Vector3(x, tr.y, tr.z + 0.6), "w": 1.0}, {"p": Vector3(x, tr.y, tr.z - 13.4), "w": 1.0}])
	tr.z -= 13.6
	return ways

## Walls first, then crumbling tiles with holes on both sides of the seesaws, and two quick platforms.
func _crumble_corner(k: Kit) -> void:
	omega = 0.9
	wall_w = 1.0
	var tr := Track.new(k, self)
	_lay_walls(k, tr, 3, "blue")
	tr.save(6.0)
	tr.plate(3.0, 20, "mint")
	_lay_tiles(k, tr, ["xxxxx", "xx.xx", ".xxx.", "xxxxx"])
	tr.save(7.0)
	tr.plate(6.0, 18, "pink")
	nav.append({"choose": _lay_seesaws(k, tr, [-6.4, 0.0, 6.4])})
	tr.plate(3.0, 18, "lilac")
	nav.append({"choose": _lay_seesaws(k, tr, [-3.4, 3.4])})
	tr.plate(3.0, 18, "lilac")
	nav.append({"choose": _lay_seesaws(k, tr, [-6.4, 0.0, 6.4])})
	tr.save(7.0)
	tr.plate(5.0, 20, "gold")
	_lay_tiles(k, tr, [".xxx.", "x.x.x", "xx.xx"])
	tr.save(6.0)
	tr.plate(8.0, 18, "mint")
	tr.go(3.0, 5.0)
	_lay_sliders(k, tr, 2)
	Stretch.lifts(tr, "pink")
	Stretch.wave(tr, 6, [Mats.ORANGE, Mats.EDGE, Mats.PURPLE])
	Stretch.discs(tr, 3)
	tr.finish()

## Platforms first, then seesaws with a sliding wall at the end of each pair, and tiles with holes right before the finish.
func _tilt_town(k: Kit) -> void:
	amp = 4.6
	omega = 0.95
	var tr := Track.new(k, self)
	_lay_sliders(k, tr, 3)
	tr.save(6.0)
	tr.plate(8.0, 18, "pink")
	for i in 3:
		nav.append({"choose": _lay_seesaws(k, tr, [[-4.8, 4.8], [-7.0, 0.0, 7.0], [-4.8, 4.8]][i])})
		if i == 1:
			tr.save(6.0)
		_lay_walls(k, tr, 1, ["blue", "mint", "lilac"][i])
	tr.save(7.0)
	tr.plate(6.0, 20, "gold")
	_lay_tiles(k, tr, ["xx.xx", ".xxx.", "x.x.x"])
	tr.save(7.0)
	tr.plate(5.0, 20, "mint")
	_lay_tiles(k, tr, ["x.x.x", ".x.x.", "xxxxx"])
	Stretch.wave(tr, 8, [Mats.MINT, Mats.BLUE, Mats.YELLOW], 1.0)
	Stretch.belts(tr, 4)
	_lay_walls(k, tr, 3, "blue")
	tr.finish()
