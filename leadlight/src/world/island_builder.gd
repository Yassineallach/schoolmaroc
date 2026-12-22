class_name IslandBuilder
## Turns the atlas into meshes.

const STONE := Color("d6cab4")
const BRICK := Color("eadcc8")
const WOOD := Color("d6bd9c")
const SLATE := Color("d5dde2")
## Too flat, too small or too low down for a shadow that anyone would miss.
const NO_SHADOW: Array[String] = ["Pebble", "RockPath", "Fern", "Plant", "Flower", "Prop_Vine", "Window", "Door", "Bucket"]
const RIM := 96  # steps around the edge of an island

var atlas: Atlas
var models := Models.new()
var mats: Array[Dictionary] = []  # materials of each island by name


func _init(a: Atlas) -> void:
	atlas = a


func land(i: int) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + i
	mats.append(models.set_for(i))
	var root := Node3D.new()
	root.add_child(_ground(i))
	root.add_child(_cliff(i))
	# Brick, dressed stone and slate are built here, the rest comes from the model kits.
	var kits := {"brick": MeshKit.new(), "dressed": MeshKit.new(), "slate": MeshKit.new()}
	var places := {}  # model -> transforms
	for id: String in Levels.by_island[i]:
		_altar(kits, places, _v(atlas.altars[id], _h(i)), rng)
	for p: Dictionary in atlas.scenery[i]:
		_prop(kits, places, p, i, rng)
	_window_frame(kits, places, i)
	_path(places, i, rng)
	_boulders(places, i, rng)
	if i == 0:
		_workshop(places, _v(Atlas.SPOTS[0].at + Atlas.HUT, 0))
	for id: String in kits:
		if not kits[id].is_empty():
			root.add_child(kits[id].node(mats[i][id]))
	for id: String in places:
		var list: Array[Transform3D] = []
		list.assign(places[id])
		root.add_child(models.many(id, list, mats[i], not NO_SHADOW.any(func(n: String) -> bool: return id.begins_with(n))))
	_scatter(root, i, rng)
	return root


func _v(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


func _h(i: int) -> float:
	return Atlas.SPOTS[i].h


func _put(places: Dictionary, id: String, at: Vector3, size: float, turn := 0.0, stretch := Vector3.ONE) -> void:
	places.get_or_add(id, []).append(Transform3D(Basis(Vector3.UP, turn).scaled_local(stretch * size), at))


## Ways between the bridges, the middle and the great window, as [from, to].
func _ways(i: int) -> Array:
	var hub: Vector2 = Atlas.SPOTS[i].at
	var out: Array = [[hub, atlas.windows[i] + Vector2(0, 1.5)]]
	if i > 0:
		out.append([atlas.bridges[i - 1][1], hub])
	if i < atlas.bridges.size():
		out.append([atlas.bridges[i][0], hub])
	return out


## A disc whose last ring bends down over the edge.
func _ground(i: int) -> MeshInstance3D:
	var centre: Vector2 = Atlas.SPOTS[i].at
	var h := _h(i)
	var kit := MeshKit.new()
	var ring := func(s: int, step: int) -> Array:
		var a := TAU * s / RIM
		var edge := Atlas.rim(i, a)
		var out := Vector2.from_angle(a)
		var up: Vector3 = [Vector3.UP, Vector3.UP, Vector3(out.x * 0.5, 0.86, out.y * 0.5), Vector3(out.x, 0.3, out.y).normalized()][step]
		return [_v(centre + out * [0.0, edge - 0.45, edge - 0.12, edge + 0.04][step], h - [0.0, 0.0, 0.07, 0.3][step]), up]
	for s in RIM:
		for step in 3:
			var a: Array = ring.call(s, step)
			var b: Array = ring.call(s + 1, step)
			var c: Array = ring.call(s + 1, step + 1)
			var d: Array = ring.call(s, step + 1)
			for v: Array in ([a, c, b, a, d, c] if step else [a, d, c]):
				kit.point(v[0], v[1], Color.WHITE)
	var season: Dictionary = Models.SEASONS[i]
	mats[i].ground = models.material("ground", {"noise": models.picture("noise"), "low": Color(season.ground[0]), "high": Color(season.ground[1]), 
			"worn_map": _worn_map(i), "area": Vector3(centre.x - Atlas.SPOTS[i].r * 1.2, centre.y - Atlas.SPOTS[i].r * 1.2, Atlas.SPOTS[i].r * 2.4)})
	return kit.node(mats[i].ground)


## How far each spot is from a path or an altar, from -1 to 1, as a small grey picture.
func _worn_map(i: int) -> ImageTexture:
	var side := 64
	var span: float = Atlas.SPOTS[i].r * 2.4
	var corner: Vector2 = Atlas.SPOTS[i].at - Vector2(span, span) / 2
	var ways := _ways(i)
	var bytes := PackedByteArray()
	bytes.resize(side * side)
	for y in side:
		for x in side:
			var p := corner + Vector2(x + 0.5, y + 0.5) * span / side
			var near := 1.0
			for w: Array in ways:
				near = minf(near, p.distance_to(Geometry2D.get_closest_point_to_segment(p, w[0], w[1])) - 0.85)
			for id: String in Levels.by_island[i]:
				near = minf(near, p.distance_to(atlas.altars[id]) - 0.75)
			bytes[y * side + x] = int(clampf(near * 0.5 + 0.5, 0, 1) * 255)
	return ImageTexture.create_from_image(Image.create_from_data(side, side, false, Image.FORMAT_L8, bytes))


## The underside narrows to a ragged point, in ledges.
func _cliff(i: int) -> MeshInstance3D:
	var centre: Vector2 = Atlas.SPOTS[i].at
	var h := _h(i)
	var depth: float = Atlas.SPOTS[i].r * 1.05
	var levels := 16
	var noise := FastNoiseLite.new()
	noise.seed = 40 + i
	noise.frequency = 0.16
	noise.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	noise.fractal_octaves = 3
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for l in levels + 1:
		var f := float(l) / levels
		for s in RIM:
			var a := TAU * s / RIM
			var out := Vector2.from_angle(a)
			var edge := Atlas.rim(i, a)
			var wide := edge * (1.0 - pow(f, 1.5)) + 0.05
			var y := h - 0.12 - depth * f * (1.0 + 0.16 * sin(a * 3 + i))
			var n := noise.get_noise_3d(out.x * edge * 1.1, y * 1.7, out.y * edge * 1.1)
			wide *= 1.0 + n * 0.2 * minf(1.0, f * 6)
			if l < 3:
				wide = minf(wide, edge - 0.02 * l)
			tool.add_vertex(_v(centre + out * wide, y))
	for l in levels:
		for s in RIM:
			var t := (s + 1) % RIM
			for k: int in [l * RIM + s, (l + 1) * RIM + t, l * RIM + t, l * RIM + s, (l + 1) * RIM + s, (l + 1) * RIM + t]:
				tool.add_index(k)
	tool.generate_normals()
	mats[i].cliff = models.material("cliff", {"noise": models.picture("noise"),
			"grass": Color(Models.SEASONS[i].ground[0]).lerp(Color(Models.SEASONS[i].ground[1]), 0.35), "top": h, "depth": depth})
	mats[i].cliff.next_pass = models.material("ink", {"own_normals": 1.0})
	var m := MeshInstance3D.new()
	m.mesh = tool.commit()
	m.material_override = mats[i].cliff
	return m


## Boulders that stick out of the cliff just below the grass.
func _boulders(places: Dictionary, i: int, rng: RandomNumberGenerator) -> void:
	var count := int(Atlas.SPOTS[i].r * 2.4)
	for k in count:
		var a := TAU * (k + rng.randf_range(-0.3, 0.3)) / count
		var at: Vector2 = Atlas.SPOTS[i].at + Vector2.from_angle(a) * (Atlas.rim(i, a) - rng.randf_range(0.5, 0.9))
		var size := rng.randf_range(0.55, 1.0)
		var tall := size * rng.randf_range(1.0, 1.7)
		# The rocks are two units tall, and their tops stay below the grass.
		_put(places, "Rock_Medium_%d" % rng.randi_range(1, 3), _v(at, _h(i) - rng.randf_range(0.7, 2.6) - tall * 2), size, rng.randf() * TAU, Vector3(1, tall / size, 1))


func _path(places: Dictionary, i: int, rng: RandomNumberGenerator) -> void:
	var laid: Array[Vector2] = []
	for w: Array in _ways(i):
		var steps := int((w[0] as Vector2).distance_to(w[1]) / 0.95)
		for k in steps + 1:
			var p: Vector2 = (w[0] as Vector2).lerp(w[1], float(k) / maxi(1, steps)) + Vector2(rng.randf_range(-0.12, 0.12), rng.randf_range(-0.12, 0.12))
			if laid.any(func(q: Vector2) -> bool: return p.distance_to(q) < 0.85):
				continue
			laid.append(p)
			_put(places, "RockPath_Round_Small_%d" % rng.randi_range(1, 3), _v(p, _h(i) - 0.01), rng.randf_range(0.95, 1.1), rng.randf() * TAU)


func _altar(kits: Dictionary, places: Dictionary, at: Vector3, rng: RandomNumberGenerator) -> void:
	var kit: MeshKit = kits.dressed
	kit.lathe(at, [Vector2(0.78, -0.05), Vector2(0.78, 0.09), Vector2(0.73, 0.14), Vector2(0.55, 0.14)], STONE.darkened(0.12), 8, false, PI / 8)
	kit.lathe(at, [Vector2(0.58, 0.14), Vector2(0.58, 0.22), Vector2(0.4, 0.32), Vector2(0.34, 0.6), Vector2(0.48, 0.74), Vector2(0.48, 0.78)], STONE, 8, false, PI / 8)
	kit.box(at + Vector3(0, 0.76, -0.02), Vector3(1.0, 0.13, 0.74), STONE.lightened(0.15))
	for k in 3:
		var a := rng.randf() * TAU
		_put(places, "Pebble_Round_%d" % [1, 3][k % 2], at + Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.85, 1.1), rng.randf_range(0.5, 0.9), a)


func _prop(kits: Dictionary, places: Dictionary, p: Dictionary, i: int, rng: RandomNumberGenerator) -> void:
	var at := _v(p.at, _h(i))
	var s: float = p.size
	var dressed: MeshKit = kits.dressed
	match p.kind:
		"tree":
			if i in [1, 3, 5] and rng.randf() < 0.5:
				_put(places, "TwistedTree_%d" % [1, 3][rng.randi() % 2], at, s * 0.23, p.turn)
			else:
				_put(places, "CommonTree_%d" % [1, 2, 3, 5][rng.randi() % 4], at, s * 0.42, p.turn)
			_put(places, "Plant_1", at + Vector3(0.4, 0, 0.3).rotated(Vector3.UP, p.turn), 0.4, p.turn)
			_put(places, "Bush_Common", at + Vector3(-0.55, -0.05, 0.1).rotated(Vector3.UP, p.turn), 0.36, p.turn)
		"pine":
			_put(places, "Pine_%d" % [1, 2, 3, 5][rng.randi() % 4], at, s * 0.42, p.turn)
		"bush":
			_put(places, "Bush_Common_Flowers" if i == 0 else "Bush_Common", at, s * 0.62, p.turn)
		"rose":
			_put(places, "Bush_Common_Flowers", at, s * 0.68, p.turn)
			_put(places, "Flower_4_Group" if rng.randf() < 0.5 else "Flower_3_Group", at + Vector3(0.7, 0, 0.5).rotated(Vector3.UP, p.turn), s * 0.42, p.turn)
		"rock":
			_put(places, "Rock_Medium_%d" % rng.randi_range(1, 3), at, s * 0.36, p.turn)
			_put(places, "Fern_1", at + Vector3(0.5, 0, 0.35).rotated(Vector3.UP, p.turn), 0.1, p.turn)
		"crag":
			_put(places, "Rock_Medium_1", at, s * 0.52, p.turn, Vector3(1, rng.randf_range(1.5, 2.6), 1))
			_put(places, "Rock_Medium_3", at + Vector3(0.7, 0, 0.3).rotated(Vector3.UP, p.turn), s * 0.32, p.turn + 1, Vector3(1, 1.5, 1))
		"column":
			var tall := rng.randf_range(0.7, 2.6)
			var shaft := [Vector2(0.42, -0.05), Vector2(0.42, 0.16), Vector2(0.34, 0.2), Vector2(0.36, 0.27), Vector2(0.27, 0.34), Vector2(0.25, 0.3 + tall)]
			if tall > 1.8:
				shaft.append_array([Vector2(0.3, 0.34 + tall), Vector2(0.4, 0.5 + tall)])
				dressed.box(at + Vector3(0, 0.5 + tall, 0), Vector3(0.84, 0.13, 0.84), STONE.lightened(0.08), p.turn)
			else:
				shaft.append(Vector2(0.0, 0.42 + tall))
				var lying := at + Vector3(0.75, 0.2, 0.5).rotated(Vector3.UP, p.turn)
				dressed.rod(lying, lying + Vector3(0.75, 0.02, -0.2).rotated(Vector3.UP, p.turn), 0.24, STONE.darkened(0.08), 12)
			dressed.lathe(at, shaft, STONE, 14)
		"spire":
			_tower(kits, at, 1.0, 5.4)


## A round tower with a slate roof.
func _tower(kits: Dictionary, at: Vector3, r: float, tall: float) -> void:
	kits.dressed.lathe(at, [Vector2(r * 1.25, -0.05), Vector2(r * 1.25, 0.25), Vector2(r * 1.05, 0.4)], STONE.darkened(0.1), 16)
	kits.brick.lathe(at, [Vector2(r, 0.3), Vector2(r * 0.86, tall)], BRICK, 16)
	kits.dressed.lathe(at, [Vector2(r * 0.86, tall * 0.55), Vector2(r * 0.98, tall * 0.57), Vector2(r * 0.98, tall * 0.6), Vector2(r * 0.86, tall * 0.62)], STONE, 16)
	kits.dressed.lathe(at, [Vector2(r * 0.86, tall - 0.15), Vector2(r * 1.05, tall + 0.05), Vector2(r * 1.05, tall + 0.22), Vector2(r * 0.8, tall + 0.22)], STONE.lightened(0.08), 16)
	kits.slate.lathe(at, [Vector2(r * 1.2, tall + 0.12), Vector2(r * 0.72, tall + 1.0), Vector2(r * 0.34, tall + 2.0), Vector2(0.03, tall + 3.1)], SLATE, 16)
	for k in 3:
		var y := 1.1 + k * (tall - 1.6) / 3
		var out := lerpf(r, r * 0.86, y / tall) - 0.02
		kits.dressed.box(at + Vector3(0, y - 0.1, out), Vector3(0.44, 0.98, 0.1), STONE)
		kits.dressed.box(at + Vector3(0, y, out + 0.035), Vector3(0.24, 0.72, 0.08), Color("20262e"))


## The glazier's workshop, put together from wall, door, window and roof pieces.
func _workshop(places: Dictionary, at: Vector3) -> void:
	var k := 0.46
	var walls := [["Wall_UnevenBrick_Door_Round", 1, 0], ["Wall_UnevenBrick_Window_Wide_Round", -1, 0], ["Wall_UnevenBrick_Straight", 1, 1],
			["Wall_UnevenBrick_Window_Wide_Round", -1, 1], ["Wall_UnevenBrick_Straight", 1, 2], ["Wall_UnevenBrick_Straight", -1, 2],
			["Wall_UnevenBrick_Window_Wide_Round", 1, 3], ["Wall_UnevenBrick_Straight", -1, 3]]
	for w: Array in walls:
		var turn: float = w[2] * PI / 2
		var spot := at + (Basis(Vector3.UP, turn) * Vector3(w[1], 0, 2)) * k
		_put(places, w[0], spot, k, turn)
		if "Window" in w[0]:
			_put(places, "Window_Wide_Round1", spot, k, turn)
		if "Door" in w[0]:
			_put(places, "Door_1_Round", spot + Vector3(-0.514, 0, 0) * k, k, turn)
			_put(places, "DoorFrame_Round_Brick", spot, k, turn)
	_put(places, "Roof_RoundTiles_4x4", at + Vector3(0, 3.0, 0) * k, k)
	_put(places, "Roof_Front_Brick4", at + Vector3(0, 3.0, 2) * k, k)
	_put(places, "Prop_Chimney", at + Vector3(1.2, 4.0, -0.8) * k, k)
	_put(places, "Barrel", at + Vector3(1.45, 0, 1.35), 0.62)
	_put(places, "Crate_Wooden", at + Vector3(1.6, 0.04, 0.6), 0.45, 0.4)
	_put(places, "Bucket_Wooden_1", at + Vector3(0.95, 0, 1.6), 0.7)
	_put(places, "Bench", at + Vector3(-0.6, 0, 1.45), 0.4)


## Half width of a pointed arch at height v (0 to 1).
static func arch(v: float) -> float:
	return 1.0 if v < 0.55 else sqrt(maxf(0.0, 1.0 - pow((v - 0.55) / 0.45, 1.7)))


static func window_size(i: int) -> Vector2:
	return Vector2(1.7, 4.4) if i == 0 else (Vector2(2.6, 6.4) if i == 5 else Vector2(2.0, 5.0))


## Two rows of dressed stones around the glass, between buttresses.
func _window_frame(kits: Dictionary, places: Dictionary, i: int) -> void:
	var kit: MeshKit = kits.dressed
	var at := _v(atlas.windows[i], _h(i))
	var s := window_size(i)
	kit.box(at + Vector3(0, -0.05, 0.1), Vector3(s.x * 2 + 2.3, 0.22, 1.7), STONE.darkened(0.12))
	kit.box(at + Vector3(0, 0.17, 0), Vector3(s.x * 2 + 1.5, 0.2, 1.15), STONE)
	for row: Array in [[0.0, 0.16, 0.2, 0.0], [0.13, 0.5, 0.36, 1.0], [0.46, 0.6, 0.44, 0.0]]:
		var n := 40
		var last: Array[Vector2] = []
		for k in n + 1:  # up the left side and down the right
			var v := 1.0 - absf(k * 2.0 / n - 1.0)
			var x := arch(v) * (-1 if k * 2 < n else 1)
			var inner := Vector2(x * (s.x + row[0]), 0.35 + v * (s.y + row[0]))
			var outer := Vector2(x * (s.x + row[1]), 0.35 + v * (s.y + row[1] * 1.15))
			if not last.is_empty():
				var f := Vector3(0, 0, row[2])
				var i0 := at + Vector3(last[0].x, last[0].y, 0)
				var o0 := at + Vector3(last[1].x, last[1].y, 0)
				var i1 := at + Vector3(inner.x, inner.y, 0)
				var o1 := at + Vector3(outer.x, outer.y, 0)
				var c := STONE.lightened(0.1).darkened(0.16 * (k / 2 % 2) * row[3])
				kit.quad(i0 + f, o0 + f, o1 + f, i1 + f, c)
				kit.quad(o0 - f, i0 - f, i1 - f, o1 - f, c)
				kit.quad(o0 + f, o0 - f, o1 - f, o1 + f, c.darkened(0.1))
				kit.quad(i0 - f, i0 + f, i1 + f, i1 - f, c.darkened(0.15))
			last = [inner, outer]
	kit.box(at + Vector3(0, 0.35 + s.y + 0.1, 0), Vector3(0.42, 0.72, 1.0), STONE.lightened(0.15))
	for x: int in [-1, 1]:
		var foot := at + Vector3(x * (s.x + 0.72), 0.1, 0)
		kits.brick.box(foot, Vector3(0.62, s.y * 0.42, 1.0), BRICK)
		kit.box(foot + Vector3(0, s.y * 0.42, 0), Vector3(0.74, 0.12, 1.12), STONE.lightened(0.05))
		kits.brick.box(foot + Vector3(-x * 0.03, s.y * 0.42 + 0.12, 0), Vector3(0.5, s.y * 0.26, 0.78), BRICK)
		kits.slate.box(foot + Vector3(-x * 0.03, s.y * 0.68 + 0.12, 0), Vector3(0.62, 0.42, 0.9), SLATE, 0.0, 0.15)
	var side := -1 if i % 2 else 1
	_put(places, "Prop_Vine5", at + Vector3(side * (s.x + 0.75), s.y * 0.72, 0.56), 0.42)
	_put(places, "Prop_Vine2", at + Vector3(-side * (s.x + 0.72), s.y * 0.44, 0.58), 0.55)
	if i == 5:
		for x: int in [-1, 1]:
			_tower(kits, at + Vector3(x * (s.x + 2.0), 0, -0.4), 0.85, 6.4)
			kits.brick.box(at + Vector3(x * (s.x + 1.1), 0, -0.4), Vector3(1.2, 3.6, 0.5), BRICK)
			for k in 2:
				kit.box(at + Vector3(x * (s.x + 0.85 + k * 0.55), 3.6, -0.4), Vector3(0.32, 0.34, 0.6), STONE)
	elif i == 4:
		var base := at + Vector3(0, 0, -5.2)
		kits.brick.lathe(base, [Vector2(1.75, -0.05), Vector2(1.7, 1.5)], BRICK, 24)
		kit.lathe(base, [Vector2(1.7, 1.42), Vector2(1.86, 1.52), Vector2(1.86, 1.66), Vector2(1.6, 1.66)], STONE.lightened(0.08), 24)
		var dome: Array = []
		for k in 9:
			dome.append(Vector2(cos(PI / 2 * k / 8) * 1.66, 1.66 + sin(PI / 2 * k / 8) * 1.55))
		kits.slate.lathe(base, dome, Color("b9d6d2"), 24)
		kit.lathe(base, [Vector2(0.16, 3.15), Vector2(0.2, 3.3), Vector2(0.05, 3.7), Vector2(0.0, 3.75)], Color("e8c069"), 10)


## Grass, flowers and pebbles between everything else. They cast no shadow and vanish far away.
func _scatter(root: Node3D, i: int, rng: RandomNumberGenerator) -> void:
	var r: float = Atlas.SPOTS[i].r
	var kinds := [["Grass_Common_Short", 3.4, 0.32, 0.5], ["Grass_Wispy_Short", 0.8, 0.3, 0.46], ["Clover_1", 0.3, 0.25, 0.4],
			["Flower_3_Group" if i % 2 else "Flower_4_Group", [0.35, 0.6, 0.12, 0.2, 0.3, 0.35][i], 0.24, 0.36], ["Pebble_Round_1", 0.3, 0.5, 1.0],
			["Mushroom_Common", [0.05, 0.0, 0.12, 0.12, 0.1, 0.05][i], 0.3, 0.5]]
	var ways := _ways(i)
	for kind: Array in kinds:
		var places: Array[Transform3D] = []
		for _k in int(r * r * kind[1]):
			var a := rng.randf() * TAU
			var p: Vector2 = Atlas.SPOTS[i].at + Vector2.from_angle(a) * sqrt(rng.randf()) * (Atlas.rim(i, a) - 0.25)
			var free := p.distance_to(atlas.windows[i]) > 2.0 or p.y < atlas.windows[i].y - 1.2
			for w: Array in ways:
				free = free and p.distance_to(Geometry2D.get_closest_point_to_segment(p, w[0], w[1])) > 0.95
			for id: String in Levels.by_island[i]:
				free = free and p.distance_to(atlas.altars[id]) > 0.95
			if i == 0:
				free = free and p.distance_to(Atlas.SPOTS[0].at + Atlas.HUT) > 1.6
			if free:
				places.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(kind[2], kind[3])), _v(p, _h(i) - 0.02)))
		if places.is_empty():
			continue
		var m := models.many(kind[0], places, mats[i], false)
		m.visibility_range_end = 46
		m.add_to_group("scatter")
		root.add_child(m)


## Steps get closer towards the top, where the arch turns fastest.
static func _rise(t: int, steps: int) -> float:
	return float(t) / steps if steps < 8 else sin(PI / 2 * t / steps)


## Outlines of the shards in a great window, one per visible pane, as [low, high]
## pairs of (x, y) corners in window space.
static func shards(i: int, steps := 5) -> Array:
	var rows: Array = {5: [2, 2, 1], 10: [3, 3, 3, 1], 15: [4, 4, 4, 2, 1]}[Levels.visible_ids(i).size()]
	var s := window_size(i)
	var out: Array = []
	for r in rows.size():
		var v0 := float(r) / rows.size()
		var v1 := float(r + 1) / rows.size()
		for k in rows[r]:
			var shard := PackedVector2Array()
			for t in steps + 1:
				var v := lerpf(v0, v1, _rise(t, steps))
				shard.append(Vector2((lerpf(-1, 1, float(k) / rows[r])) * arch(v) * s.x, 0.35 + v * s.y))
			for t in range(steps, -1, -1):
				var v := lerpf(v0, v1, _rise(t, steps))
				shard.append(Vector2((lerpf(-1, 1, float(k + 1) / rows[r])) * arch(v) * s.x, 0.35 + v * s.y))
			out.append(shard)
	return out


func bridge(b: int) -> Node3D:
	var planks := MeshKit.new()
	var ropes := MeshKit.new()
	var from: Vector2 = atlas.bridges[b][0]
	var to: Vector2 = atlas.bridges[b][1]
	var dir := (to - from).normalized()
	var turn := dir.angle()
	var rng := RandomNumberGenerator.new()
	rng.seed = 30 + b
	var n := int(from.distance_to(to) / 0.42)
	var posts: Array = [[], []]
	for k in n + 1:
		var p := from.lerp(to, float(k) / n)
		var y := atlas.bridge_height(b, p)
		planks.box(_v(p, y - 0.14), Vector3(0.36, 0.11, Atlas.BRIDGE_WIDTH + rng.randf_range(-0.12, 0.12)), WOOD.darkened(rng.randf() * 0.28), turn + rng.randf_range(-0.03, 0.03))
		if k % 5 == 0 or k == n:
			for side in 2:
				var at := _v(p + dir.orthogonal() * (side * 2 - 1) * Atlas.BRIDGE_WIDTH * 0.47, y)
				planks.lathe(at, [Vector2(0.075, -0.35), Vector2(0.065, 0.82), Vector2(0.09, 0.84), Vector2(0.09, 0.9), Vector2(0.0, 0.98)], WOOD.darkened(0.3), 8)
				posts[side].append(at)
	for side: Array in posts:
		for k in side.size() - 1:
			for lift: float in [0.42, 0.76]:
				var last: Vector3 = side[k] + Vector3(0, lift, 0)
				for t in range(1, 7):
					var next: Vector3 = (side[k] as Vector3).lerp(side[k + 1], t / 6.0) + Vector3(0, lift - sin(PI * t / 6.0) * 0.13, 0)
					ropes.rod(last, next, 0.028, Color("d8bd8c"), 5)
					last = next
		for k in side.size() - 1:  # beams that carry the planks
			planks.rod(side[k] + Vector3(0, -0.2, 0), side[k + 1] + Vector3(0, -0.2, 0), 0.09, WOOD.darkened(0.35))
	var root := Node3D.new()
	root.add_child(planks.node(mats[b].plank))
	var rope := ropes.node(mats[b].dressed)
	rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(rope)
	return root


func set_wind(k: float) -> void:
	for island in mats:
		for id: String in Models.LEAVES:
			island[id].set_shader_parameter("wind", k)
			if island[id].next_pass:
				island[id].next_pass.set_shader_parameter("wind", k)


func glazier() -> Node3D:
	var root := Node3D.new()
	var body: Node3D = load("res://assets/models/glazier.glb").instantiate()
	var skin := models.material("prop", {"skin": models.picture("glazier"), "painted": 0.0, "tint": Color(1.6, 1.5, 1.45), "steps": 4.0, "glow": 0.08})
	skin.next_pass = models.material("ink", {"own_normals": 1.0})
	for m: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		m.material_override = skin
	body.scale = Vector3.ONE * 0.7
	root.add_child(body)
	return root


static func glow_material() -> StandardMaterial3D:
	var m := MeshKit.material()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Light that falls on the ground and the marker above the next altar.
static func beam_material() -> StandardMaterial3D:
	var m := glow_material()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.no_depth_test = false
	m.disable_fog = true
	return m
