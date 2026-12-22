class_name Mason
## Builds what only a drawn island has: terraces, stairs, water, houses, walls and a garden.

const K := Plot.HOUSE
const STONE := IslandBuilder.STONE
const WOOD := IslandBuilder.WOOD
const COURSES := 4  # rows of stone in a terrace wall

var _b: IslandBuilder
var _plot: Plot
var _h: float
var _kits: Dictionary
var _places: Dictionary
var _town: Dictionary
var _rng: RandomNumberGenerator


func _init(b: IslandBuilder, plot: Plot) -> void:
	_b = b
	_plot = plot
	_h = Atlas.SPOTS[plot.island].h


func build(root: Node3D, kits: Dictionary, places: Dictionary, town: Dictionary, rng: RandomNumberGenerator) -> void:
	_kits = kits
	_places = places
	_town = town
	_rng = rng
	var d := _plot.drawn
	for t: Dictionary in _plot.terraces:
		root.add_child(_top(t))
		_terrace(t)
		await _b._breathe()
	for s: Dictionary in d.stairs:
		_stairs(s, _plot.terraces[0].rise)
	root.add_child(_banks())
	root.add_child(_stream())
	await _b._breathe()
	root.add_child(_spout(d.spout))
	for c: Dictionary in d.crossings:
		_footbridge(c)
	for h: Dictionary in d.houses:
		_house(h)
		await _b._breathe()
	for g: Dictionary in d.gates:
		_gate(_at(g.at), g.turn)
	for line: Array in d.walls:
		_wall(line)
	for line: Array in d.fences:
		_fence(line)
	for b: Dictionary in d.beds:
		_bed(_at(b.at), b.turn)
	for s: Dictionary in d.stalls:
		_stall(_at(s.at), s.turn)


## From the drawing to the world, on the ground.
func _at(p: Vector2) -> Vector3:
	return _b._on(_plot.centre + p)


func _v(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


## Flat ground inside an outline, without the water.
static func cut(kit: MeshKit, edge: PackedVector2Array, water: PackedVector2Array, y: float) -> void:
	for part in Geometry2D.clip_polygons(edge, water):
		var tris := Geometry2D.triangulate_polygon(part)
		for k in range(0, tris.size(), 3):
			var a := part[tris[k]]
			var b := part[tris[k + 1]]
			var c := part[tris[k + 2]]
			if (c - a).cross(b - a) > 0:
				var swap := b
				b = c
				c = swap
			for p: Vector2 in [a, b, c]:
				kit.point(Vector3(p.x, y, p.y), Vector3.UP, Color.WHITE)


func _top(t: Dictionary) -> MeshInstance3D:
	var kit := MeshKit.new()
	cut(kit, t.edge, PackedVector2Array(), _h + t.rise)
	return kit.node(_b.mats[_plot.island].ground)


func _grey() -> Color:
	return STONE.darkened(_rng.randf_range(0.0, 0.2))


## Rows of blocks under the edge, and a flat stone on top of them.
func _terrace(t: Dictionary) -> void:
	var kit: MeshKit = _kits.dressed
	var edge: PackedVector2Array = t.edge
	var high: float = t.rise / COURSES
	for k in edge.size():
		var a := edge[k]
		var b := edge[(k + 1) % edge.size()]
		var long := a.distance_to(b)
		var way := (b - a) / maxf(long, 0.001)
		var n := maxi(1, roundi(long / 0.62))
		var turn := way.angle()
		for row in COURSES:
			for j in n + row % 2:
				var along := clampf((j + 0.5 - 0.5 * (row % 2)) / n, 0.0, 1.0)
				var wide := long / n * (0.55 if row % 2 and j in [0, n] else 1.0) - 0.03
				var out := _rng.randf_range(-0.03, 0.04)
				kit.box(_v(a + way * long * along, _h + row * high - 0.04) + _v(way.orthogonal() * out, 0), Vector3(wide, high - 0.02, 0.46), _grey(), turn)
		var caps := maxi(1, roundi(long / 0.95))
		for j in caps:
			var p := a + way * long * (j + 0.5) / caps
			if not _plot._on_steps(p, 0.1):
				kit.box(_v(p, _h + t.rise - 0.05), Vector3(long / caps - 0.02, 0.17, 0.56), STONE.lightened(_rng.randf_range(0.02, 0.14)), turn)


func _stairs(s: Dictionary, rise: float) -> void:
	var kit: MeshKit = _kits.dressed
	var foot: Vector2 = _plot.centre + s.foot
	var way: Vector2 = s.top - s.foot
	var steps := 7
	var turn := way.angle()
	for k in steps:
		var deep := way.length() / steps
		var p := foot + way * (k + 0.5) / steps
		kit.box(_v(p, _h - 0.05), Vector3(deep + 0.05, rise * (k + 1) / steps + 0.03, s.wide - 0.1), STONE.lightened(0.04 + 0.05 * (k % 2)), turn)
	for side: int in [-1, 1]:
		var out: Vector2 = way.normalized().orthogonal() * side * (s.wide / 2 + 0.1)
		for k in 3:
			var p := foot + way * (k + 0.5) / 3 + out
			kit.box(_v(p, _h - 0.05), Vector3(way.length() / 3 - 0.02, rise * (k + 1) / 3 + 0.22, 0.32), _grey(), turn)
		_post(_v(foot + out - way.normalized() * 0.12, _h), 0.62)


## A short pillar with a ball on it.
func _post(at: Vector3, tall: float) -> void:
	_kits.dressed.box(at - Vector3(0, 0.05, 0), Vector3(0.38, tall, 0.38), STONE.darkened(0.05))
	_kits.dressed.box(at + Vector3(0, tall - 0.05, 0), Vector3(0.48, 0.1, 0.48), STONE.lightened(0.1))
	_kits.dressed.lathe(at + Vector3(0, tall + 0.05, 0), [Vector2(0.08, 0), Vector2(0.17, 0.1), Vector2(0.17, 0.2), Vector2(0.0, 0.32)], STONE.lightened(0.05), 8)


## The earth below the grass on both sides of the stream, and stones along it.
func _banks() -> MeshInstance3D:
	var kit := MeshKit.new()
	var n := _plot.stream.size()
	for k in n - 1:
		for side: int in [-1, 1]:
			var a := Vector2(_plot.stream[k].x, _plot.stream[k].y) + _plot.across(k) * _plot.stream[k].z * side
			var b := Vector2(_plot.stream[k + 1].x, _plot.stream[k + 1].y) + _plot.across(k + 1) * _plot.stream[k + 1].z * side
			if a.distance_to(_plot.centre) > Atlas.rim(_plot.island, (a - _plot.centre).angle()) - 0.1:
				continue
			var quad: Array[Vector3] = [_v(a, _h), _v(b, _h), _v(b, _h - 0.5), _v(a, _h - 0.5)]
			if side < 0:
				quad.reverse()
			kit.quad(quad[0], quad[1], quad[2], quad[3], Color("8a7358"))
			if a.distance_to(_plot.centre) > Atlas.rim(_plot.island, (a - _plot.centre).angle()) - 0.3 or _plot.rise(a) > 0 or _rng.randf() < 0.3:
				continue
			var size := _rng.randf_range(0.09, 0.17)
			var out := _plot.across(k) * side * 0.04
			_b._put(_places, "Rock_Medium_2", _v(a + out, _h - size * 0.7), size, _rng.randf() * TAU)
	return kit.node(_b.mats[_plot.island].dressed)


## A strip of water through places [middle, half width towards one bank, falling, gone].
func _ribbon(rows: Array) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var far := 0.0
	for k in rows.size():
		var r: Array = rows[k]
		if k:
			far += (r[0] as Vector3).distance_to(rows[k - 1][0])
		for side: int in [-1, 1]:
			tool.set_uv(Vector2(side * 0.5 + 0.5, far))
			tool.set_uv2(Vector2(r[1].length() * 2, 0))
			tool.set_color(Color(r[2], r[3], 0))
			tool.add_vertex(r[0] + r[1] * side)
		if k:
			var v := k * 2
			for j: int in [v - 2, v - 1, v + 1, v - 2, v + 1, v]:
				tool.add_index(j)
	tool.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = tool.commit()
	m.material_override = _b.mats[_plot.island].water
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## The stream, and its fall over the rim into the clouds.
func _stream() -> MeshInstance3D:
	var rows: Array = []
	var last := _plot.stream.size() - 1
	for k in last + 1:
		var s := _plot.stream[k]
		if k == last:
			break
		rows.append([Vector3(s.x, _h - Plot.SUNK, s.y), _v(_plot.across(k) * (s.z + 0.05), 0), 0.0, 0.0])
	var end := Vector2(_plot.stream[last].x, _plot.stream[last].y) - _plot.centre
	var way := end.normalized()
	var lip := _plot.centre + way * Atlas.rim(_plot.island, end.angle())
	var wide := _v(_plot.across(last) * _plot.stream[last].z, 0)
	for drop: Array in [[-0.05, 0.0, 0.2, 0.0], [0.22, 0.1, 0.6, 0.0], [0.42, 0.45, 1.0, 0.0], [0.55, 1.2, 1.0, 0.0], [0.66, 3.0, 1.0, 0.12], [0.72, 5.5, 1.0, 0.5], [0.75, 8.5, 1.0, 1.0]]:
		rows.append([_v(lip + way * drop[0], _h - Plot.SUNK - drop[1]), wide * (1.0 - drop[1] * 0.03), drop[2], drop[3]])
	return _ribbon(rows)


## An arched mouth in the terrace wall that feeds the stream.
func _spout(p: Vector2) -> MeshInstance3D:
	var at := _v(_plot.centre + p, _h)
	var kit: MeshKit = _kits.dressed
	kit.box(at + Vector3(0, 0.38, 0.24), Vector3(0.62, 0.6, 0.06), Color("1c232b"))
	for k in 7:
		var a := PI * k / 6
		kit.box(at + Vector3(cos(a) * 0.44, 0.62 + sin(a) * 0.42, 0.24), Vector3(0.24, 0.24, 0.26), STONE.lightened(0.05 + 0.08 * (k % 2)), 0.0)
	kit.box(at + Vector3(0, 0.28, 0.32), Vector3(1.15, 0.16, 0.5), STONE.lightened(0.12))
	var rows: Array = []
	for drop: Array in [[0.24, 0.5, 0.0], [0.5, 0.49, 0.4], [0.62, 0.4, 1.0], [0.7, 0.1, 1.0], [0.74, -0.18, 1.0]]:
		rows.append([at + Vector3(0, drop[1], drop[0]), Vector3(-0.27, 0, 0), drop[2], 0.0])
	return _ribbon(rows)


func _footbridge(c: Dictionary) -> void:
	var kit: MeshKit = _kits.dressed
	var from: Vector2 = _plot.centre + c.from
	var way: Vector2 = c.to - c.from
	var n := 9
	for k in n:
		var t := (k + 0.5) / n
		var y := _h + Plot.arch(t)
		var p := from + way * t
		kit.box(_v(p, y - 0.24), Vector3(way.length() / n + 0.03, 0.25, c.wide), STONE.lightened(0.04 * (k % 2)), way.angle())
		for side: int in [-1, 1]:
			var out: Vector2 = way.normalized().orthogonal() * side * (c.wide / 2)
			kit.box(_v(p + out, y - 0.3), Vector3(way.length() / n - 0.015, 0.62, 0.2), _grey(), way.angle())
	for t: float in [0.0, 1.0]:
		for side: int in [-1, 1]:
			_post(_v(from + way * t + way.normalized().orthogonal() * side * (c.wide / 2 + 0.02), _h), 0.52)


## Adds a village piece to a house: "to" is in units of the kit, from the middle of its floor.
func _piece(id: String, at: Transform3D, to: Vector3, turn := 0.0, stretch := Vector3.ONE, tint := Color.WHITE) -> void:
	_town.get_or_add(id, []).append([at * Transform3D(Basis(Vector3.UP, turn).scaled_local(stretch), to), tint])


## Walls floor by floor, the upper ones reaching out a little, under a tiled roof.
## The door is in the gable that faces "turn".
func _house(h: Dictionary) -> void:
	var at := Transform3D(Basis(Vector3.UP, h.turn).scaled(Vector3.ONE * K), _at(h.at))
	var size: Vector2i = h.size
	var tint := Color(h.tint)
	var out := 0.0
	for level: int in h.floors.size():
		var style: String = h.floors[level]
		var y := 3.0 * level
		if level:
			out += 0.14
			for side: int in [-1, 1]:
				_kits.plank.box(at * Vector3(0, y - 0.12, side * (size.y + out)), Vector3((size.x + out) * 2 * K + 0.06, 0.12, 0.12), WOOD.darkened(0.45), -h.turn)
				_kits.plank.box(at * Vector3(side * (size.x + out), y - 0.12, 0), Vector3((size.y + out) * 2 * K + 0.06, 0.12, 0.12), WOOD.darkened(0.45), -h.turn + PI / 2)
		for side in 4:
			var n := size.x if side % 2 == 0 else size.y
			var away := (size.y if side % 2 == 0 else size.x) + out
			for j in n:
				var along := (-(n - 1) + 2 * j) * (n + out) / n
				_wall_piece(at, style, level == 0 and side == 0 and j == n - 1, side != 2 and (j + side + level) % 2 == 0, Basis(Vector3.UP, side * PI / 2) * Vector3(along, y, away), side * PI / 2, (n + out) / n, tint)
		if style != "brick":
			for x: int in [-1, 1]:
				for z: int in [-1, 1]:
					_piece("Corner_Exterior_Wood", at, Vector3(x * (size.x + out), y, z * (size.y + out)))
	var top: float = 3.0 * h.floors.size()
	var more := Vector3(1 + out / size.x, 1, 1 + out / size.y)
	_piece("Roof_RoundTiles_%dx%d" % [size.x * 2, size.y * 2], at, Vector3(0, top, 0), 0.0, more, Color(h.get("roof", "ffffff")))
	for side: int in [0, 1]:
		_piece("Roof_Front_Brick%d" % (size.x * 2), at, Vector3(0, top, (size.y + out) * (1 - 2 * side)), side * PI, Vector3(more.x, 1, 1), tint)
	if h.get("dormer", false):
		_piece("Roof_Dormer_RoundTile", at, Vector3(0.5, top + 0.75, -0.2), 0.0, Vector3.ONE, Color(h.get("roof", "ffffff")))
	if h.get("chimney", false):
		_piece("Prop_Chimney", at, Vector3(-1.2, top + 1.0, -0.8))
	_b._put(_places, "Bush_Common", at * Vector3(-size.x - 0.4, -0.1, size.y - 0.4), 0.36, _rng.randf() * TAU)
	_b._put(_places, "Flower_3_Group", at * Vector3(-size.x + 0.5, 0, size.y + 0.7), 0.26, _rng.randf() * TAU)


func _wall_piece(at: Transform3D, style: String, door: bool, window: bool, to: Vector3, turn: float, wide: float, tint: Color) -> void:
	var stretch := Vector3(wide, 1, 1)
	var stuff := "UnevenBrick" if style == "brick" else "Plaster"
	if door:
		_piece("Wall_UnevenBrick_Door_Round", at, to, turn, stretch)
		_piece("Door_1_Round", at, to + Basis(Vector3.UP, turn) * Vector3(-0.514, 0, 0), turn)
		_piece("DoorFrame_Round_WoodDark", at, to, turn)
	elif window:
		_piece("Wall_%s_Window_Wide_Round" % stuff, at, to, turn, stretch, tint)
		_piece("Window_Wide_Round1", at, to, turn)
		if style != "brick":
			_piece("WindowShutters_Wide_Round_Open", at, to, turn)
	else:
		_piece("Wall_Plaster_WoodGrid" if style == "timber" else "Wall_%s_Straight" % stuff, at, to, turn, stretch, tint)


## Two square towers and an arch over the way to the bridge.
func _gate(at: Vector3, turn: float) -> void:
	var stone: MeshKit = _kits.dressed
	var side := Vector3(0.95, 0, 0).rotated(Vector3.UP, turn)
	for x: int in [-1, 1]:
		_kits.brick.box(at + side * x - Vector3(0, 0.05, 0), Vector3(0.62, 2.5, 0.7), IslandBuilder.BRICK, -turn)
		stone.box(at + side * x - Vector3(0, 0.05, 0), Vector3(0.74, 0.3, 0.82), STONE.darkened(0.08), -turn)
		stone.box(at + side * x + Vector3(0, 2.42, 0), Vector3(0.78, 0.14, 0.86), STONE.lightened(0.08), -turn)
		_kits.slate.lathe(at + side * x + Vector3(0, 2.55, 0), [Vector2(0.6, 0), Vector2(0.03, 0.85)], IslandBuilder.SLATE, 4, false, PI / 4 - turn)
	for k in 9:
		var a := PI * k / 8
		stone.box(at + side * cos(a) * 0.72 + Vector3(0, 1.55 + sin(a) * 0.62, 0), Vector3(0.3, 0.3, 0.6), STONE.lightened(0.08 * (k % 2)), -turn)
	_kits.brick.box(at + Vector3(0, 2.38, 0), Vector3(1.3, 0.3, 0.5), IslandBuilder.BRICK, -turn)
	stone.box(at + Vector3(0, 2.66, 0), Vector3(1.3, 0.1, 0.62), STONE.lightened(0.08), -turn)


## A low wall that has lost a few stones.
func _wall(line: Array) -> void:
	var kit: MeshKit = _kits.dressed
	for k in line.size() - 1:
		var a: Vector2 = _plot.centre + line[k]
		var b: Vector2 = _plot.centre + line[k + 1]
		var way := b - a
		var n := maxi(1, roundi(way.length() / 0.55))
		for row in 3:
			for j in n:
				if row == 2 and _rng.randf() < 0.35:
					continue
				var p := a + way * (j + 0.5 + (0.25 if row % 2 else 0.0)) / n
				kit.box(_v(p, _h + row * 0.24 - 0.04), Vector3(way.length() / n - 0.025, 0.23, 0.34 - row * 0.02), _grey(), way.angle())


func _fence(line: Array) -> void:
	for k in line.size() - 1:
		var a: Vector2 = line[k]
		var way: Vector2 = line[k + 1] - a
		var n := maxi(1, roundi(way.length() / 0.8))
		var at := Transform3D(Basis(Vector3.UP, -way.angle()), Vector3.ZERO)
		for j in n:
			at.origin = _at(a + way * (j + 0.5) / n)
			_piece("Prop_WoodenFence_Single", at, Vector3.ZERO, 0.0, Vector3(way.length() / n / 2, 0.55, 0.55))


## A row of young plants in dug earth.
func _bed(at: Vector3, turn: float) -> void:
	_kits.dressed.box(at - Vector3(0, 0.04, 0), Vector3(1.5, 0.12, 0.42), Color("6e5038"), turn, 0.92)
	for k in 5:
		_b._put(_places, "Plant_1", at + Vector3((k - 2) * 0.29, 0.06, 0).rotated(Vector3.UP, -turn), _rng.randf_range(0.24, 0.32), k)


## A table under a striped cloth.
func _stall(at: Vector3, turn: float) -> void:
	var t := Transform3D(Basis(Vector3.UP, turn), at)
	var kit: MeshKit = _kits.plank
	kit.box(t * Vector3(0, 0.5, 0.1), Vector3(1.4, 0.07, 0.6), WOOD, -turn)
	for x: int in [-1, 1]:
		for z: int in [-1, 1]:
			var foot := t * Vector3(x * 0.72, 0, z * 0.42)
			kit.rod(foot, foot + Vector3(0, 1.72 if z < 0 else 1.42, 0), 0.04, WOOD.darkened(0.3))
	for k in 6:
		var x0 := -0.84 + k * 0.28
		var c := Color("c8463c") if k % 2 else Color("fff4de")
		var top: Array[Vector3] = [t * Vector3(x0, 1.76, -0.5), t * Vector3(x0 + 0.28, 1.76, -0.5), t * Vector3(x0 + 0.28, 1.42, 0.62), t * Vector3(x0, 1.42, 0.62)]
		kit.quad(top[0], top[1], top[2], top[3], c)
		kit.quad(top[3], top[2], top[1], top[0], c.darkened(0.2))
		var hem: Array[Vector3] = [top[3], top[2], top[2] - Vector3(0, 0.2, 0), top[3] - Vector3(0, 0.2, 0)]
		kit.quad(hem[0], hem[1], hem[2], hem[3], c)
		kit.quad(hem[3], hem[2], hem[1], hem[0], c)
	for k in 3:
		_b._put(_places, "Barrel" if k == 1 else "Crate_Wooden", t * Vector3((k - 1) * 0.42, 0.57, 0.12), 0.26, turn + k)
