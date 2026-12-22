class_name Mason
## Builds what only a drawn island has: terraces, stairs, water, houses, walls and a garden.

const K := Plot.HOUSE
const STONE := IslandBuilder.STONE
const WOOD := IslandBuilder.WOOD
const SLATE := IslandBuilder.SLATE

var _b: IslandBuilder
var _plot: Plot
var _h: float
var _kits: Dictionary
var _places: Dictionary
var _town: Dictionary
var _rng: RandomNumberGenerator
var _water := SurfaceTool.new()
var _drops := 0  # corners of the water so far


func _init(b: IslandBuilder, plot: Plot) -> void:
	_b = b
	_plot = plot
	_h = Atlas.SPOTS[plot.island].h


func build(root: Node3D, kits: Dictionary, places: Dictionary, town: Dictionary, rng: RandomNumberGenerator) -> void:
	_kits = kits
	_places = places
	_town = town
	_rng = rng
	_water.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t: Dictionary in _plot.terraces:
		root.add_child(_top(t))
		if t.face == "rock":
			root.add_child(_crag(t))
		else:
			_terrace(t)
		await _b._breathe()
	for s: Dictionary in _plot.part("stairs"):
		_stairs(s)
	if not _plot.stream.is_empty():
		root.add_child(_banks())
		_stream()
		await _b._breathe()
	var one := {"spouts": _spout, "falls": _fall, "pools": _pool, "crossings": _footbridge, "houses": _house, "gates": _gate, "beds": _bed, "stalls": _stall,
			"fountains": _fountain, "arbours": _arbour, "orreries": _orrery, "lookouts": _lookout, "naves": _nave, "marks": _mark}
	for kind: String in one:
		for each: Dictionary in _plot.part(kind):
			one[kind].call(each)
			await _b._breathe()
	var along := {"walls": _wall, "fences": _fence, "hedges": _hedge, "pales": _pales, "cloisters": _cloister}
	for kind: String in along:
		for line: Array in _plot.part(kind):
			along[kind].call(line)
			await _b._breathe()
	if _drops:
		root.add_child(_pour())


func _mark(m: Dictionary) -> void:
	_b._mark(_kits, _places, _at(m.at), m.kind, _rng)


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
	var courses := maxi(2, roundi((t.rise - t.low) / 0.35))
	var high: float = (t.rise - t.low) / courses
	for k in edge.size():
		var a := edge[k]
		var b := edge[(k + 1) % edge.size()]
		var long := a.distance_to(b)
		var way := (b - a) / maxf(long, 0.001)
		var n := maxi(1, roundi(long / 0.62))
		var turn := way.angle()
		for row in courses:
			for j in n + row % 2:
				var along := clampf((j + 0.5 - 0.5 * (row % 2)) / n, 0.0, 1.0)
				var wide := long / n * (0.55 if row % 2 and j in [0, n] else 1.0) - 0.03
				var out := _rng.randf_range(-0.03, 0.04)
				kit.box(_v(a + way * long * along, _h + t.low + row * high - 0.04) + _v(way.orthogonal() * out, 0), Vector3(wide, high - 0.02, 0.46), _grey(), turn)
		var caps := maxi(1, roundi(long / 0.95))
		for j in caps:
			var p := a + way * long * (j + 0.5) / caps
			if not _plot._on_steps(p, 0.1):
				kit.box(_v(p, _h + t.rise - 0.05), Vector3(long / caps - 0.02, 0.17, 0.56), STONE.lightened(_rng.randf_range(0.02, 0.14)), turn)


## The bare rock under a terrace: a skin of ledges that bulges out below the grass.
func _crag(t: Dictionary) -> MeshInstance3D:
	var edge: PackedVector2Array = t.edge
	var line := PackedVector2Array()
	for k in edge.size():
		var n := maxi(1, roundi(edge[k].distance_to(edge[(k + 1) % edge.size()]) / 0.45))
		for j in n:
			line.append(edge[k].lerp(edge[(k + 1) % edge.size()], float(j) / n))
	var tall: float = t.rise - t.low
	var turning := 1.0 if Geometry2D.is_polygon_clockwise(edge) else -1.0
	var noise := FastNoiseLite.new()
	noise.seed = 70 + _plot.island
	noise.frequency = 0.45
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	var rows := 5
	var at: Array[Vector3] = []
	for row in rows + 1:
		var f := float(row) / rows
		for k in line.size():
			var way := (line[(k + 1) % line.size()] - line[k - 1]).normalized()
			var out := way.orthogonal() * -turning
			var y: float = _h + t.rise - f * tall - (0.15 if row == rows else 0.0)
			var bulge := 0.0 if row == 0 else 0.1 + 0.22 * f + 0.3 * noise.get_noise_3d(line[k].x * 1.6, y * 2.4, line[k].y * 1.6)
			at.append(_v(line[k] + out * maxf(0.0, bulge), y))
	var n := line.size()
	for row in rows:
		for k in n:
			var j := (k + 1) % n
			var corners := [row * n + k, row * n + j, (row + 1) * n + j, row * n + k, (row + 1) * n + j, (row + 1) * n + k]
			if turning < 0:
				corners.reverse()
			for c: int in corners:
				tool.add_vertex(at[c])
	tool.generate_normals()
	var island := _plot.island
	var id := "crag %s" % t.rise
	_b.mats[island][id] = _b.models.material("cliff", {"noise": _b.models.picture("noise"), "grass": _b.mats[island].cliff.get_shader_parameter("grass"),
			"top": _h + t.rise, "depth": tall * 2.6, "grown": 0.55})
	var m := MeshInstance3D.new()
	m.mesh = tool.commit()
	m.material_override = _b.mats[island][id]
	return m


func _stairs(s: Dictionary) -> void:
	var kit: MeshKit = _kits.dressed
	var foot: Vector2 = _plot.centre + s.foot
	var way: Vector2 = s.top - s.foot
	var low: float = _h + s.get("low", 0.0)
	var rise: float = s.high - s.get("low", 0.0)
	var steps := maxi(5, roundi(rise / 0.2))
	var turn := way.angle()
	for k in steps:
		var deep := way.length() / steps
		var p := foot + way * (k + 0.5) / steps
		kit.box(_v(p, low - 0.05), Vector3(deep + 0.05, rise * (k + 1) / steps + 0.03, s.wide - 0.1), STONE.lightened(0.04 + 0.05 * (k % 2)), turn)
	for side: int in [-1, 1]:
		var out: Vector2 = way.normalized().orthogonal() * side * (s.wide / 2 + 0.1)
		for k in 3:
			var p := foot + way * (k + 0.5) / 3 + out
			kit.box(_v(p, low - 0.05), Vector3(way.length() / 3 - 0.02, rise * (k + 1) / 3 + 0.22, 0.32), _grey(), turn)
		_post(_v(foot + out - way.normalized() * 0.12, low), 0.62)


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
func _ribbon(rows: Array) -> void:
	var far := 0.0
	for k in rows.size():
		var r: Array = rows[k]
		if k:
			far += (r[0] as Vector3).distance_to(rows[k - 1][0])
		for side: int in [-1, 1]:
			_water.set_uv(Vector2(side * 0.5 + 0.5, far))
			_water.set_uv2(Vector2(r[1].length() * 2, 0))
			_water.set_color(Color(r[2], r[3], 0))
			_water.add_vertex(r[0] + r[1] * side)
		if k:
			var v := _drops + k * 2
			for j: int in [v - 2, v - 1, v + 1, v - 2, v + 1, v]:
				_water.add_index(j)
	_drops += rows.size() * 2


## All the water of the island as one mesh.
func _pour() -> MeshInstance3D:
	_water.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = _water.commit()
	m.material_override = _b.mats[_plot.island].water
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## A round, still surface.
func _disc(at: Vector3, r: float) -> void:
	var rows: Array = []
	for k in 13:
		var z := -cos(PI * k / 12)
		rows.append([at + Vector3(0, 0, z * r), Vector3(-r * sqrt(maxf(0.0, 1.0 - z * z)) - 0.01, 0, 0), 0.0, 0.0])
	_ribbon(rows)


## The stream, and its fall over the rim into the clouds.
func _stream() -> void:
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
	_ribbon(rows)


## An arched mouth in the terrace wall that feeds the stream.
func _spout(s: Dictionary) -> void:
	var at := _v(_plot.centre + s.at, _h)
	var kit: MeshKit = _kits.dressed
	kit.box(at + Vector3(0, 0.38, 0.24), Vector3(0.62, 0.6, 0.06), Color("1c232b"))
	for k in 7:
		var a := PI * k / 6
		kit.box(at + Vector3(cos(a) * 0.44, 0.62 + sin(a) * 0.42, 0.24), Vector3(0.24, 0.24, 0.26), STONE.lightened(0.05 + 0.08 * (k % 2)), 0.0)
	kit.box(at + Vector3(0, 0.28, 0.32), Vector3(1.15, 0.16, 0.5), STONE.lightened(0.12))
	var rows: Array = []
	for drop: Array in [[0.24, 0.5, 0.0], [0.5, 0.49, 0.4], [0.62, 0.4, 1.0], [0.7, 0.1, 1.0], [0.74, -0.18, 1.0]]:
		rows.append([at + Vector3(0, drop[1], drop[0]), Vector3(-0.27, 0, 0), drop[2], 0.0])
	_ribbon(rows)


## Water that comes out between two rocks on a cliff and drops to the ground below. "way" points out of the rock.
func _fall(f: Dictionary) -> void:
	var at: Vector2 = _plot.centre + f.at
	var way: Vector2 = f.way.normalized()
	var across := _v(way.orthogonal() * f.wide / 2, 0)
	var rows: Array = []
	for drop: Array in [[-1.3, 0.05, 0.0, 0.15], [-0.7, 0.05, 0.1, 0.8], [0.0, 0.03, 0.5, 1.0], [0.3, -0.15, 1.0, 1.0], [0.42, -0.6, 1.0, 1.0]]:
		rows.append([_v(at + way * drop[0], _h + f.high + drop[1]), across * drop[3], drop[2], 0.0])
	rows.append([_v(at + way * 0.55, _h - Plot.SUNK), across * 1.1, 1.0, 0.0])
	_ribbon(rows)
	for side: int in [-1, 1]:
		var out := way.orthogonal() * side
		_b._put(_places, "Rock_Medium_3", _v(at + out * (f.wide / 2 + 0.3) - way * 0.2, _h + f.high - 0.35), 0.36, side)
		_b._put(_places, "Rock_Medium_1", _v(at + out * (f.wide / 2 + 0.05) - way * 1.2, _h + f.high - 0.15), 0.22, side * 2.0)
		_b._put(_places, "Rock_Medium_2", _v(at + out * (f.wide / 2 + 0.45) + way * 0.6, _h - 0.25), 0.34, side * 3.0)


func _pool(p: Dictionary) -> void:
	var at := _at(p.at)
	var n := roundi(TAU * p.r / 0.55)
	for k in n:
		var a := TAU * k / n
		_kits.dressed.box(at + Vector3(cos(a), 0, sin(a)) * p.r - Vector3(0, 0.05, 0), Vector3(0.36, 0.24, TAU * p.r / n - 0.03), _grey().lightened(0.1), a)
	_disc(at + Vector3(0, 0.07, 0), p.r - 0.12)


## A basin with a bowl above it that runs over.
func _fountain(f: Dictionary) -> void:
	var at := _at(f.at)
	var kit: MeshKit = _kits.dressed
	kit.lathe(at, [Vector2(1.34, -0.05), Vector2(1.34, 0.1), Vector2(1.2, 0.14), Vector2(1.16, 0.42), Vector2(1.28, 0.48), Vector2(1.28, 0.6), Vector2(1.02, 0.6), Vector2(1.0, 0.3)], STONE.darkened(0.04), 12, false)
	kit.lathe(at, [Vector2(0.3, 0.2), Vector2(0.3, 0.6), Vector2(0.15, 0.7), Vector2(0.13, 1.2), Vector2(0.6, 1.42), Vector2(0.62, 1.52), Vector2(0.5, 1.5), Vector2(0.1, 1.4)], STONE.lightened(0.08), 12)
	kit.lathe(at, [Vector2(0.12, 1.4), Vector2(0.09, 1.75), Vector2(0.18, 1.85), Vector2(0.16, 2.0), Vector2(0.0, 2.15)], STONE.lightened(0.14), 8)
	_disc(at + Vector3(0, 0.47, 0), 1.01)
	for k in 6:
		var out := Vector3(cos(TAU * k / 6 + 0.3), 0, sin(TAU * k / 6 + 0.3))
		var side := out.cross(Vector3.UP) * 0.13
		var rows: Array = []
		for drop: Array in [[0.5, 1.55], [0.66, 1.53], [0.76, 1.3], [0.82, 0.9], [0.85, 0.46]]:
			rows.append([at + out * drop[0] + Vector3(0, drop[1], 0), side, 1.0, 0.0])
		_ribbon(rows)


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
func _gate(g: Dictionary) -> void:
	var at := _at(g.at)
	var turn: float = g.turn
	if g.get("style", "") == "logs":
		_log_gate(at, turn)
		return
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


func _log_gate(at: Vector3, turn: float) -> void:
	var kit: MeshKit = _kits.plank
	var side := Vector3(0.95, 0, 0).rotated(Vector3.UP, turn)
	for x: int in [-1, 1]:
		kit.lathe(at + side * x, [Vector2(0.24, -0.05), Vector2(0.2, 3.1), Vector2(0.0, 3.5)], WOOD.darkened(0.25), 8)
		kit.rod(at + side * x * 1.25 + Vector3(0, 1.7, 0), at + side * x * 0.4 + Vector3(0, 2.6, 0), 0.07, WOOD.darkened(0.35))
	kit.rod(at - side * 1.45 + Vector3(0, 2.62, 0), at + side * 1.45 + Vector3(0, 2.62, 0), 0.13, WOOD.darkened(0.2), 8)
	kit.box(at + Vector3(0, 1.95, 0), Vector3(1.0, 0.46, 0.09), WOOD, -turn)
	for x: float in [-0.35, 0.35]:
		kit.rod(at + side * x + Vector3(0, 2.35, 0), at + side * x + Vector3(0, 2.6, 0), 0.025, WOOD.darkened(0.5), 5)


## Pointed logs side by side, tied together by a rail.
func _pales(line: Array) -> void:
	var kit: MeshKit = _kits.plank
	for k in line.size() - 1:
		var way: Vector2 = line[k + 1] - line[k]
		var n := maxi(1, roundi(way.length() / 0.3))
		for j in n:
			var tall := _rng.randf_range(1.45, 1.8)
			kit.lathe(_at(line[k] + way * (j + 0.5) / n), [Vector2(0.155, -0.15), Vector2(0.14, tall), Vector2(0.0, tall + 0.26)], WOOD.darkened(_rng.randf_range(0.05, 0.35)), 6, true, _rng.randf())
		var inside := _v(-(line[k] + way / 2).normalized() * 0.18, 1.05)
		kit.rod(_at(line[k]) + inside, _at(line[k + 1]) + inside, 0.06, WOOD.darkened(0.45))


## Clipped bushes in a row, with roses among them.
func _hedge(line: Array) -> void:
	for k in line.size() - 1:
		var way: Vector2 = line[k + 1] - line[k]
		var n := maxi(1, roundi(way.length() / 0.52))
		for j in n + int(k == line.size() - 2):
			_b._put(_places, "Bush_Common_Flowers" if j % 4 == 2 else "Bush_Common", _at(line[k] + way * j / n) - Vector3(0, 0.08, 0), 0.42, _rng.randf() * TAU, Vector3(1, 1.1, 1))


## Roses that climb over a way.
func _arbour(a: Dictionary) -> void:
	var at := _at(a.at)
	var kit: MeshKit = _kits.plank
	var side := Vector3(0.95, 0, 0).rotated(Vector3.UP, a.turn)
	var deep := Vector3(0, 0, 0.32).rotated(Vector3.UP, a.turn)
	for z: int in [-1, 1]:
		var last := at + side + deep * z
		for k in 9:
			var t := PI * k / 8
			var next := at + side * cos(t) + deep * z + Vector3(0, 1.55 + sin(t) * 0.85, 0)
			kit.rod(last, next, 0.05, Color("fff4e4"))
			last = next
		kit.rod(last, at - side + deep * z, 0.05, Color("fff4e4"))
	for k in 7:
		var t := PI * k / 6
		var on := at + side * cos(t) + Vector3(0, 1.55 + sin(t) * 0.85, 0)
		kit.rod(on - deep, on + deep, 0.035, Color("fff4e4"))
		_b._put(_places, "Bush_Common_Flowers", on - Vector3(0, 0.2, 0), 0.26, k * 1.7)
	for x: int in [-1, 1]:
		_b._put(_places, "Bush_Common_Flowers", at + side * x * 1.05 - Vector3(0, 0.05, 0), 0.36, x)
		_b._put(_places, "Bush_Common_Flowers", at + side * x + Vector3(0, 0.75, 0), 0.24, x + 2.0)


## Brass rings around a sun, with four planets.
func _orrery(o: Dictionary) -> void:
	var at := _at(o.at)
	var kit: MeshKit = _kits.dressed
	var gold := IslandBuilder.BRASS
	kit.lathe(at, [Vector2(0.95, -0.05), Vector2(0.95, 0.18), Vector2(0.75, 0.18), Vector2(0.75, 0.36), Vector2(0.4, 0.5), Vector2(0.32, 0.95), Vector2(0.44, 1.05), Vector2(0.44, 1.14), Vector2(0.0, 1.14)], STONE, 8, false, PI / 8)
	var sun := at + Vector3(0, 2.55, 0)
	kit.rod(at + Vector3(0, 1.1, 0), sun, 0.06, gold.darkened(0.2), 8)
	_kits.light.lathe(sun, _ball(0.3), Color.WHITE, 12)
	for ring: Array in [[1.35, 0.25, 0.0, "7fc4e8"], [1.12, 1.25, 0.9, "e8764a"], [0.9, 0.75, 2.4, "9fd07a"], [0.62, 0.35, 1.6, "f0e0b8"]]:
		var tilt := Basis(Vector3.UP, ring[2]) * Basis(Vector3.RIGHT, ring[1])
		for k in 24:
			kit.rod(sun + tilt * Vector3(cos(TAU * k / 24), 0, sin(TAU * k / 24)) * ring[0], sun + tilt * Vector3(cos(TAU * (k + 1) / 24), 0, sin(TAU * (k + 1) / 24)) * ring[0], 0.045, gold, 5)
		kit.lathe(sun + tilt * Vector3(cos(ring[2] + 1.0), 0, sin(ring[2] + 1.0)) * ring[0], _ball(0.15), Color(ring[3]), 9)


func _ball(r: float) -> Array:
	return range(7).map(func(k: int) -> Vector2: return Vector2(sin(PI * k / 6), -cos(PI * k / 6)) * r)


## A roofed platform on four legs, with a ladder.
func _lookout(l: Dictionary) -> void:
	var t := Transform3D(Basis(Vector3.UP, l.turn), _at(l.at))
	var kit: MeshKit = _kits.plank
	var dark := WOOD.darkened(0.3)
	for x: int in [-1, 1]:
		for z: int in [-1, 1]:
			kit.rod(t * Vector3(x * 0.95, -0.05, z * 0.95), t * Vector3(x * 0.72, 4.7, z * 0.72), 0.1, dark, 8)
			kit.rod(t * Vector3(x * 0.92, 0.5, z * 0.92), t * Vector3(-x * 0.8, 2.7, z * 0.82), 0.05, dark)
		for y: float in [3.45, 3.8]:
			kit.rod(t * Vector3(x * 0.95, y, -0.95), t * Vector3(x * 0.95, y, 0.95), 0.05, WOOD)
			kit.rod(t * Vector3(-0.95, y, x * 0.95), t * Vector3(0.95 if x < 0 else 0.2, y, x * 0.95), 0.05, WOOD)
		kit.rod(t * Vector3(0.35 + x * 0.22, 0, 1.45), t * Vector3(0.35 + x * 0.22, 3.6, 0.98), 0.04, WOOD)
	for k in 6:
		kit.box(t * Vector3(-0.95 + k * 0.38, 2.95, 0), Vector3(0.36, 0.12, 2.2), WOOD.darkened(0.12 * (k % 2)), -l.turn)
	for k in 9:
		var y := 0.3 + k * 0.34
		var z := lerpf(1.45, 0.98, y / 3.6)
		kit.rod(t * Vector3(0.13, y, z), t * Vector3(0.57, y, z), 0.03, WOOD.lightened(0.1), 5)
	_kits.slate.lathe(t.origin, [Vector2(1.5, 4.5), Vector2(0.8, 5.15), Vector2(0.04, 5.9)], Color("d98a6a"), 4, false, PI / 4 - l.turn)


## The other side of a thin quad, a little apart: the ink outline cannot tell corners that coincide.
func _under(kit: MeshKit, q: Array[Vector3], gap: float, c: Color) -> void:
	var low := Vector3(0, gap, 0)
	kit.quad(q[3] - low, q[2] - low, q[1] - low, q[0] - low, c)


## Two slopes of slate over a line, from its middle outwards.
func _ridge(from: Vector3, to: Vector3, half: float, tall: float) -> void:
	var out := (to - from).cross(Vector3.UP).normalized() * half
	var up := Vector3(0, tall, 0)
	for side: int in [-1, 1]:
		var slope: Array[Vector3] = [from + out * side, to + out * side, to + up, from + up]
		if side > 0:
			slope.reverse()
		_kits.slate.quad(slope[0], slope[1], slope[2], slope[3], SLATE)
		_under(_kits.slate, slope, 0.09, SLATE.darkened(0.4))
	_kits.dressed.rod(from + up, to + up, 0.08, STONE)


## The church behind a great window, running away from the camera.
func _nave(n: Dictionary) -> void:
	var at := _at(n.at)
	var wide: float = n.wide
	var back := Vector3(0, 0, -n.long)
	var tall := 3.5
	_kits.brick.box(at + back / 2 - Vector3(0, 0.05, 0), Vector3(wide * 2, tall, n.long), IslandBuilder.BRICK)
	_kits.dressed.box(at + back / 2 - Vector3(0, 0.05, 0), Vector3(wide * 2 + 0.2, 0.4, n.long + 0.2), STONE.darkened(0.1))
	_kits.dressed.box(at + back / 2 + Vector3(0, tall - 0.15, 0), Vector3(wide * 2 + 0.2, 0.18, n.long + 0.2), STONE.lightened(0.08))
	var up := Vector3(0, tall, 0)
	_ridge(at + up + Vector3(0, -0.1, 0.1), at + back + up + Vector3(0, -0.1, -0.25), wide + 0.32, 2.5)
	_kits.brick.tri(at + back + up + Vector3(wide, 0, 0), at + back + up + Vector3(0, 2.3, 0), at + back + up - Vector3(wide, 0, 0), IslandBuilder.BRICK)
	var bays := roundi(n.long / 1.5)
	for side: int in [-1, 1]:
		for k in bays + 1:
			var foot: Vector3 = at + back * k / bays + Vector3(side * (wide + 0.18), -0.05, 0)
			_kits.dressed.box(foot, Vector3(0.5, 2.4, 0.34), STONE.darkened(0.03))
			_kits.dressed.box(foot + Vector3(-side * 0.08, 2.4, 0), Vector3(0.34, 0.7, 0.3), STONE.lightened(0.05), 0.0, 0.6)
			if k < bays:
				var mid: Vector3 = at + back * (k + 0.5) / bays + Vector3(side * wide, 1.0, 0)
				_kits.dressed.box(mid, Vector3(0.16, 1.75, 0.66), STONE)
				_kits.light.box(mid + Vector3(side * 0.05, 0.12, 0), Vector3(0.14, 1.45, 0.42), Color.WHITE)
	for x: int in [-1, 0, 1]:
		var foot := at + back + Vector3(x * wide * 0.5, 1.0 if x else 1.2, 0)
		_kits.dressed.box(foot, Vector3(0.72, 1.7 if x else 2.6, 0.2), STONE)
		_kits.light.box(foot + Vector3(0, 0.14, -0.05), Vector3(0.46, 1.4 if x else 2.3, 0.18), Color.WHITE)
	var spire := at + back * 0.62 + Vector3(0, tall + 2.0, 0)
	_kits.dressed.lathe(spire, [Vector2(0.5, 0), Vector2(0.45, 1.1), Vector2(0.58, 1.15), Vector2(0.58, 1.28)], STONE, 8, false)
	_kits.slate.lathe(spire, [Vector2(0.62, 1.25), Vector2(0.22, 2.6), Vector2(0.03, 4.0)], SLATE, 8, false)


## A roofed row of arches.
func _cloister(line: Array) -> void:
	var kit: MeshKit = _kits.dressed
	for k in line.size() - 1:
		var from := _at(line[k])
		var way := _at(line[k + 1]) - from
		var n := maxi(1, roundi(way.length() / 1.25))
		var turn := Vector2(way.x, way.z).angle()
		var bay := way.length() / n
		for j in n + 1:
			var foot := from + way * j / n
			kit.lathe(foot, [Vector2(0.24, -0.05), Vector2(0.24, 0.16), Vector2(0.12, 0.26), Vector2(0.11, 1.35), Vector2(0.24, 1.52)], STONE.lightened(0.06), 8)
			if j == n:
				break
			for a in 5:
				var t := PI * (a + 0.5) / 5
				kit.box(foot + way.normalized() * (bay / 2 - cos(t) * bay * 0.42) + Vector3(0, 1.42 + sin(t) * 0.42, 0), Vector3(bay * 0.27, 0.3, 0.36), STONE.lightened(0.08 * (a % 2)), turn)
		kit.box(from + way / 2 + Vector3(0, 2.05, 0), Vector3(way.length() + 0.4, 0.2, 0.44), STONE.darkened(0.05), turn)
		_ridge(from - way.normalized() * 0.35 + Vector3(0, 2.12, 0), from + way + way.normalized() * 0.35 + Vector3(0, 2.12, 0), 0.75, 0.6)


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
				if _b.atlas.island_at(p) < 0:
					continue
				kit.box(_v(p, _b.atlas.height(p) + row * 0.24 - 0.04), Vector3(way.length() / n - 0.025, 0.23, 0.34 - row * 0.02), _grey(), way.angle())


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
func _bed(b: Dictionary) -> void:
	var at := _at(b.at)
	var turn: float = b.turn
	_kits.dressed.box(at - Vector3(0, 0.04, 0), Vector3(1.5, 0.12, 0.42), Color("6e5038"), turn, 0.92)
	for k in 5:
		_b._put(_places, "Plant_1", at + Vector3((k - 2) * 0.29, 0.06, 0).rotated(Vector3.UP, -turn), _rng.randf_range(0.24, 0.32), k)


## A table under a striped cloth.
func _stall(s: Dictionary) -> void:
	var at := _at(s.at)
	var turn: float = s.turn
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
		_kits.cloth.quad(top[0], top[1], top[2], top[3], c)
		_under(_kits.cloth, top, 0.04, c.darkened(0.2))
		var hem: Array[Vector3] = [top[3], top[2], top[2] - Vector3(0, 0.2, 0), top[3] - Vector3(0, 0.2, 0)]
		_kits.cloth.quad(hem[0], hem[1], hem[2], hem[3], c)
	for k in 3:
		_b._put(_places, "Barrel" if k == 1 else "Crate_Wooden", t * Vector3((k - 1) * 0.42, 0.57, 0.12), 0.26, turn + k)
