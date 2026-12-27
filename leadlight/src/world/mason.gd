class_name Mason
## Builds what only a drawn island has: terraces, stairs, water, houses, walls and a garden.

const K := Plot.HOUSE
const STONE := IslandBuilder.STONE
const WOOD := IslandBuilder.WOOD
const SLATE := IslandBuilder.SLATE
const ICE := Color("a4dcf2")
const SNOW := Color("f4f9ff")
const CLAY := Color("e2a27c")
const LEAD := Color("5e6875")

var _b: IslandBuilder
var _plot: Plot
var _h: float
var _kits: Dictionary
var _root: Node3D
var _places: Dictionary
var _town: Dictionary
var _rng: RandomNumberGenerator
var _water := SurfaceTool.new()
var _rocks := MeshKit.new()  # crags and what leans against the island
var _grass := MeshKit.new()  # on top of them
var _drops := 0  # corners of the water so far
var _built := 0  # houses of the Old Town so far
var _kind := 1.0  # of water: 0.75 is molten glass


func _init(b: IslandBuilder, plot: Plot) -> void:
	_b = b
	_plot = plot
	_h = Atlas.SPOTS[plot.island].h


func build(root: Node3D, kits: Dictionary, places: Dictionary, town: Dictionary, rng: RandomNumberGenerator) -> void:
	_kits = kits
	_root = root
	_places = places
	_town = town
	_rng = rng
	_water.begin(Mesh.PRIMITIVE_TRIANGLES)
	_kind = 0.75 if Isles.look(_plot.island).has("molten") else 1.0
	for t: Dictionary in _plot.terraces:
		if t.face == "tor":
			cut(_grass, t.edge, PackedVector2Array(), _h + t.rise)
			_tor(t)
			await _b._breathe()
			continue
		root.add_child(_top(t))
		if t.face == "rock":
			root.add_child(_crag(t))
		elif t.face == "white":
			_white(t)
		elif t.face == "cliff":
			_tor(t)
		else:
			_terrace(t)
		await _b._breathe()
	for s: Dictionary in _plot.part("stairs"):
		_stairs(s)
	if not _plot.stream.is_empty():
		root.add_child(_banks())
		_stream()
		await _b._breathe()
	for shore in _plot.rinks:
		_lake(shore, true)
	for shore in _plot.lakes:
		_lake(shore)
		await _b._breathe()
	var one := {"spouts": _spout, "falls": _fall, "pools": _pool, "crossings": _footbridge, "houses": _house, "gates": _gate, "beds": _bed, "stalls": _stall,
			"fountains": _fountain, "arbours": _arbour, "orreries": _orrery, "lookouts": _lookout, "naves": _nave, "marks": _mark,
			"moats": _moat, "basins": _basin, "piers": _pier, "boats": _boat, "toadhouses": _toadhouse, "henges": _henge, "compasses": _compass,
			"wheels": _wheel, "halls": _hall, "forges": _forge, "cranes": _crane, "scaffolds": _scaffold, "garlands": _garland, "tents": _tent, "carousels": _carousel, "ferris": _ferris,
			"mounds": _mound, "huts": _hut, "turrets": _turret, "arches": _arch, "aqueducts": _aqueduct, "ferries": _ferry, "sluices": _sluice, "waders": _wader,
			"icefalls": _icefall, "igloos": _igloo, "auroras": _aurora, "ships": _ship, "castles": _castle,
			"mosaics": _mosaic, "dunes": _dune, "crucibles": _crucible, "ribs": _rib, "screens": _screen, "rosettes": _rosette, "easels": _easel,
			"villas": _villa, "rocks": _outpost, "slabs": _slabs, "islets": _islets, "vistas": _vistas, "rubble": _rubble, "shafts": _shafts, "moorings": _mooring}
	for kind: String in one:
		for each: Dictionary in _plot.part(kind):
			one[kind].call(each)
			await _b._breathe()
	if _plot.island < _b.atlas.bridges.size() and StoneBridge.rests(_b.atlas, _plot.island):
		_islets(StoneBridge.rock(_b.atlas, _plot.island))
	var along := {"walls": _wall, "parapets": _parapet, "yards": _yard, "fences": _fence, "hedges": _hedge, "pales": _pales, "cloisters": _cloister, "rails": _rail, "ramparts": _rampart, "drifts": _drift}
	for kind: String in along:
		for line: Array in _plot.part(kind):
			along[kind].call(line)
			await _b._breathe()
	if not _rocks.is_empty():
		await _b._aside(func() -> void:
			_rocks.fold()
			_b._measure(_plot.island, _rocks.corners()))
		root.add_child(_grass.node(_b.mats[_plot.island].ground, false))
		root.add_child(_rocks.node(_rock()))
	if _drops:
		root.add_child(_pour())


## What "make" builds becomes a part of its own that moves about "pivot".
func _apart(pivot: Transform3D, how: Dictionary, make: Callable) -> void:
	_b.apart(pivot, how, func(kits: Dictionary, places: Dictionary) -> void:
		var was := [_kits, _places]
		_kits = kits
		_places = places
		make.call()
		_kits = was[0]
		_places = was[1])


func _mark(m: Dictionary) -> void:
	_b._mark(_kits, _places, _at(m.at), m.kind, _rng, Town.on(_plot.island))


## From the drawing to the world, on the ground.
func _at(p: Vector2) -> Vector3:
	return _b._on(_plot.centre + p)


func _v(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


## Flat ground inside an outline, without the water.
static func cut(kit: MeshKit, edge: PackedVector2Array, water: PackedVector2Array, y: float) -> void:
	var parts := Geometry2D.clip_polygons(edge, water)
	if not water.is_empty() and parts.any(func(p: PackedVector2Array) -> bool: return Geometry2D.is_polygon_clockwise(p)):
		# A stream that ends in a lake is a hole, which triangles can't have. So the ground is cut in two along it.
		var x := (water[0].x + water[-1].x) / 2
		for side: int in [-1, 1]:
			var half := PackedVector2Array([Vector2(x, -9999), Vector2(x + 9999 * side, -9999), Vector2(x + 9999 * side, 9999), Vector2(x, 9999)])
			for piece in Geometry2D.intersect_polygons(edge, half):
				cut(kit, piece, water, y)
		return
	for part in parts:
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


## A white wall round a terrace, open where a stair arrives.
func _white(t: Dictionary) -> void:
	_built += 1
	var made := Arcade.new(_kits, _plot.island * 1000 + _built)
	var edge: PackedVector2Array = t.edge
	var turning := 1.0 if Geometry2D.is_polygon_clockwise(edge) else -1.0
	for k in edge.size():
		var a := edge[k]
		var b := edge[(k + 1) % edge.size()]
		var out := (b - a).normalized().orthogonal() * -turning
		# The wall runs along the x of its frame, which must look out along z.
		if Vector2(out.y, -out.x).dot(b - a) < 0:
			var swap := a
			a = b
			b = swap
		var long := a.distance_to(b)
		if long < 0.02:
			continue
		var way := (b - a) / long
		var cuts: Array = [[0.0, long]]
		for s: Dictionary in _plot.part("stairs"):
			var top: Vector2 = _plot.centre + s.top
			if absf(s.high - t.rise) < 0.01 and top.distance_to(Geometry2D.get_closest_point_to_segment(top, a, b)) < 0.3:
				var x := (top - a).dot(way)
				cuts = [[0.0, x - s.wide / 2 - 0.28], [x + s.wide / 2 + 0.28, long]]
		for c: Array in cuts:
			if c[1] - c[0] < 0.05:
				continue
			var inside: Vector2 = a + way * (c[0] + c[1]) / 2 - out * 0.6
			var high: bool = _plot.rise(inside) > t.rise + 0.1
			var tall: float = t.rise - t.low
			made.wall(Transform3D(Basis(_v(way, 0), Vector3.UP, _v(out, 0)), _v(a + way * c[0], _h + t.low)), c[1] - c[0], tall, tall, not high, out.y < -0.5 or _at_rim(a, b))
		if a.distance_to(_plot.centre) < Atlas.rim(_plot.island, (a - _plot.centre).angle()) - 0.5 and _plot.rise(a - out * 0.3 + way * 0.3) < t.rise + 0.1:
			made.pillar(_v(a - out * 0.12, _h + t.rise), false)


func _at_rim(a: Vector2, b: Vector2) -> bool:
	var mid := (a + b) / 2 - _plot.centre
	return mid.length() > Atlas.rim(_plot.island, mid.angle()) - 0.6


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
	for k in range(0, n, 4):
		var out := (line[(k + 1) % n] - line[k - 1]).normalized().orthogonal() * -turning
		if not _plot._on_steps(line[k], -0.9) and line[k].distance_to(_plot.centre) < Atlas.rim(_plot.island, (line[k] - _plot.centre).angle()) - 0.45:
			_b.clad(_places, line[k] - out * 0.12, out, _h + t.rise - 0.04, tall + 0.5, _rng.randf_range(2.2, 3.0), 1.1, _rng, true)
	var m := MeshInstance3D.new()
	m.mesh = tool.commit()
	m.material_override = _rock()
	return m


## The rock of crags and islets.
func _rock() -> ShaderMaterial:
	return _b.mats[_plot.island].crags


## The sides of a crag that nobody climbs, or of a green hill: walls of broken blocks, each course standing out a little from the one above.
func _tor(t: Dictionary) -> void:
	var edge: PackedVector2Array = t.edge
	var n := edge.size()
	var turning := 1.0 if Geometry2D.is_polygon_clockwise(edge) else -1.0
	var rows := maxi(2, roundi((t.rise - t.low) / 1.15))
	var foot := PackedFloat32Array()
	var out := PackedVector2Array()
	for k in n:
		out.append((edge[(k + 1) % n] - edge[k - 1]).normalized().orthogonal() * -turning)
		var off := edge[k] - _plot.centre
		# At the rim it goes on down the cliff.
		foot.append(-2.4 if off.length() > Atlas.rim(_plot.island, off.angle()) - 0.8 else t.low - 0.15)
	var hill: bool = t.face == "cliff"
	var flat: Array = Array(edge).map(func(p: Vector2) -> bool: return _by_fall(p, 0.9) or (hill and _by_stair(p, 1.5)))
	var rings: Array = []  # a wall between each two, and a ledge between the walls
	var far := PackedFloat32Array()
	far.resize(n)
	var ys := PackedFloat32Array()
	ys.resize(n)
	ys.fill(t.rise)
	for row in rows:
		var high: Array[Vector3] = []
		var low: Array[Vector3] = []
		var step := 0.0
		for k in n:
			if row == 0:
				step = 0.0
			elif k % 2 == 0:
				step = _rng.randf_range(-0.3, 0.55)
			far[k] = 0.04 if flat[k] else clampf(far[k] + step, 0.03, 0.25 + 0.65 * row / rows)
			high.append(_v(edge[k] + out[k] * far[k], _h + ys[k]))
			if not flat[k]:
				far[k] += _rng.randf_range(0.0, 0.07)
			var f := float(row + 1) / rows
			ys[k] = lerpf(t.rise, foot[k], f) + (_rng.randf_range(-0.34, 0.34) if row < rows - 1 else 0.0)
			low.append(_v(edge[k] + out[k] * far[k], _h + ys[k]))
		rings.append(high)
		rings.append(low)
	var tiers := maxi(1, roundi((t.rise - t.low) / 4.4))
	for k in range(0, n, 2):
		# Behind water and beside steps the rock only just stands out of the wall.
		var shy: bool = flat[k]
		var broad := _broad(edge, k, out[k])
		for tier in tiers + (1 if foot[k] < -1.0 else 0):
			var high: float = (t.rise - t.low) / tiers
			_b.clad(_places, edge[k] + out[k] * (-0.26 if shy else 0.2 * tier - 0.1), out[k], _h + t.rise - high * tier + (_rng.randf_range(-0.05, 0.35) if tier == 0 and not shy else 0.0), high + (0.4 if hill else 0.9), minf(broad, _rng.randf_range(1.7, 2.6) if hill else _rng.randf_range(2.9, 4.0)), 1.0 if shy else _rng.randf_range(1.2, 1.9), _rng, true)
	# Fallen blocks at its foot.
	for k in range(0, n, 2):
		if foot[k] > -1.0 and not (hill and (_by_stair(edge[k], 0.6) or _by_fall(edge[k], 0.5))) and _rng.randf() < 0.75:
			var size := _rng.randf_range(0.16, 0.4)
			_b._put(_places, "Rock_Medium_%d" % _rng.randi_range(1, 3), _v(edge[k] + out[k] * (far[k] - 0.1), _h + t.low - size * 0.5), size, k * 1.7)
	_skin(_rocks, rings, turning > 0, (t.rise - t.low) * 1.9)


## How wide a slab may stand at a corner before its ends hang in the air.
func _broad(edge: PackedVector2Array, k: int, out: Vector2) -> float:
	var broad := 9.0
	for j in range(k - 4, k + 5):
		var off := edge[posmod(j, edge.size())] - edge[k]
		if -off.dot(out) > 0.55:
			broad = minf(broad, maxf(1.3, 2.0 * absf(off.dot(out.orthogonal()))))
	return broad


func _by_stair(p: Vector2, gap: float) -> bool:
	return _plot.part("stairs").any(func(s: Dictionary) -> bool: return p.distance_to(_plot.centre + s.top) < s.wide / 2 + gap)


func _by_fall(p: Vector2, gap: float) -> bool:
	return _plot.part("falls").any(func(f: Dictionary) -> bool: return p.distance_to(_plot.centre + f.at) < f.wide / 2 + gap)


## Closes the space between each ring of corners and the next one. "deep" is what the rock's paint counts as its depth.
static func _skin(kit: MeshKit, rings: Array, clockwise: bool, deep: float) -> void:
	var top: float = rings[0][0].y
	for r in rings.size() - 1:
		var a: Array[Vector3] = rings[r]
		var b: Array[Vector3] = rings[r + 1]
		for k in a.size():
			var j := (k + 1) % a.size()
			var quad: Array[Vector3] = [a[k], a[j], b[j], b[k]]
			if not clockwise:
				quad.reverse()
			for c: Array in [[0, 1, 2], [0, 2, 3]]:
				if not quad[c[0]].is_equal_approx(quad[c[1]]) and not quad[c[1]].is_equal_approx(quad[c[2]]) and not quad[c[0]].is_equal_approx(quad[c[2]]):
					var n := (quad[c[2]] - quad[c[0]]).cross(quad[c[1]] - quad[c[0]]).normalized()
					for v: int in c:
						kit.point(quad[v], n, Color.WHITE, Vector2(top - quad[v].y, deep))


## Small islands of one height beside the large one. They bob, unless they are "still" and lean against it.
func _islets(g: Dictionary) -> void:
	var top: float = _h - g.drop
	var still: bool = g.get("still", false)
	var grass := _grass if still else MeshKit.new()
	var rock := _rocks if still else MeshKit.new()
	var places := _places if still else {}
	var middle := Vector2.ZERO
	for o: Dictionary in g.each:
		middle += o.at / g.each.size()
	var pivot := _v(_plot.centre + middle, top)
	var from := pivot if still else Vector3.ZERO
	for o: Dictionary in g.each:
		var at := from + _v(o.at - middle, 0)
		_lump(o, at, grass, rock, places)
	if still:
		return
	var own: Dictionary = _b.mats[_plot.island]
	var root := Moving.new(Transform3D(Basis.IDENTITY, pivot), {"kind": "rock", "size": 0.012, "bob": 0.22, "phase": middle.x})
	_far_off(root, {"grass": grass, "rocks": rock}, places, true)
	_root.add_child(root)


## Adds the meshes and models of islands that float free. Their rock casts no shadow, and their trees only if "shady".
func _far_off(root: Node3D, kits: Dictionary, places: Dictionary, shady: bool) -> void:
	var own: Dictionary = _b.mats[_plot.island]
	for id: String in kits:
		if kits[id].is_empty():
			continue
		var m: MeshInstance3D = kits[id].node(own.ground, false) if id == "grass" else kits[id].node(_rock() if id == "rocks" else own[id])
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(m)
	for id: String in places:
		var list: Array[Transform3D] = []
		list.assign(places[id])
		root.add_child(_b.models.many(id, list, own, shady))


## Islands that nobody can reach, far below or beyond, which fade into the haze. The "ruins" on them are those of Gothic.
func _vistas(g: Dictionary) -> void:
	var kits := {"grass": MeshKit.new(), "rocks": MeshKit.new()}
	for id: String in ["dressed", "slate", "brick", "glass", "light"]:
		kits[id] = MeshKit.new()
	var places := {}
	for o: Dictionary in g.each:
		var at := _v(_plot.centre + o.at, _h - o.drop)
		_lump(o, at, kits.grass, kits.rocks, places)
		for v: Dictionary in o.get("ruins", []):
			Gothic.new(kits, 40 + int(o.r * 10)).build(v, Transform3D(Basis(Vector3.UP, v.turn), at + _v(v.at * o.r, v.get("up", 0.0) - 0.1)))
	_far_off(_root, kits, places, false)


## One small island with its rock, its grass and its trees.
func _lump(o: Dictionary, at: Vector3, grass: MeshKit, rock: MeshKit, places: Dictionary) -> void:
	var n := maxi(8, roundi(o.r * 5.5))
	var long: float = o.r * o.get("deep", 1.5)
	var shares := PackedFloat32Array()
	for k in n:
		shares.append(_rng.randf_range(0.8, 1.12))
	var rings: Array = []
	var rows := 5
	for row in rows:
		var high: Array[Vector3] = []
		var low: Array[Vector3] = []
		for k in n:
			var way: Vector2 = Vector2.from_angle(TAU * k / n) * o.r * shares[k]
			var f0 := float(row) / rows
			var f1 := float(row + 1) / rows
			high.append(at + _v(way * (1.0 - pow(f0, 1.4)) * (1.0 if row == 0 else 0.98), -long * f0))
			var tip := row == rows - 1
			low.append(at + _v(way * (0.0 if tip else (1.0 - pow(f0, 1.4)) * _rng.randf_range(0.86, 1.0)), -long * (f1 + (0.0 if tip else _rng.randf_range(-0.05, 0.05)))))
		rings.append(high)
		rings.append(low)
	_skin(rock, rings, false, 5.0)
	var round_ := maxi(5, roundi(o.r * 3.0))
	for k in round_:
		var way := Vector2.from_angle(TAU * (k + _rng.randf_range(-0.2, 0.2)) / round_)
		_b.clad(places, Vector2(at.x, at.z) + way * o.r * 0.86, way, at.y - 0.06, o.r * _rng.randf_range(0.8, 1.3), TAU * o.r / round_ * 1.25, _rng.randf_range(0.6, 1.0), _rng)
	for k in n:
		grass.tri(at, rings[0][k], rings[0][(k + 1) % n], Color.WHITE)
	for t: Array in o.get("trees", []):
		var id: String = {"pine": "Pine_5", "tree": "CommonTree_5", "twisted": "TwistedTree_1", "bush": "Bush_Common"}[t[0]]
		_b._put(places, id, at + _v(t[1] * o.r, -0.05), t[2] * {"bush": 0.62, "twisted": 0.2}.get(t[0], 0.42), _rng.randf() * TAU)


## Broken rock that floats round the rim: "n" pieces from one angle to another, as steps of 96.
func _rubble(g: Dictionary) -> void:
	var pivot := Transform3D(Basis.IDENTITY, _v(_plot.centre, _h))
	_apart(pivot, {"kind": "rock", "size": 0.012, "bob": 0.2, "phase": g.from, "shade": false}, func() -> void:
		for k: int in g.n:
			var a: float = TAU * (g.from + (g.to - g.from) * (k + _rng.randf()) / g.n) / 96
			var out: float = Atlas.rim(_plot.island, a) + _rng.randf_range(1.0, 4.4)
			var size := _rng.randf_range(0.1, 0.24) * (2.0 if k % 4 == 0 else 1.0)
			_b._put(_places, "Rock_Medium_2", _v(_plot.centre + Vector2.from_angle(a) * out, _h - _rng.randf_range(0.4, 4.6)), size, _rng.randf() * TAU, Vector3(1, _rng.randf_range(0.9, 1.7), 1)))


## Beams of light that slant down from the sun: where each meets the ground, and how wide it is.
func _shafts(g: Dictionary) -> void:
	var way := Vector3(-0.42, 0.86, -0.3).normalized()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: Vector3 in g.each:
		var on := _b.atlas.height(_plot.centre + Vector2(s.x, s.y))
		var foot := _v(_plot.centre + Vector2(s.x, s.y), on if on > -INF else _h - 9.0) - way * 5.0
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			tool.set_normal(way)
			tool.set_uv(c)
			tool.set_uv2(Vector2(s.z, 0))
			tool.add_vertex(foot + way * c.y * 26.0)
	var m := MeshInstance3D.new()
	m.mesh = tool.commit()
	m.extra_cull_margin = 4.0
	m.material_override = _b.models.material("shaft", {"much": 0.09})
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_to_group("shafts")
	_root.add_child(m)


func _stairs(s: Dictionary) -> void:
	var kit: MeshKit = _kits.dressed
	var foot: Vector2 = _plot.centre + s.foot
	if s.get("white", false):
		_built += 1
		Arcade.new(_kits, _plot.island * 1000 + _built).stairs(_v(foot, _h + s.get("low", 0.0)), _v(_plot.centre + s.top, _h + s.high), s.wide)
		return
	if s.get("wild", false):
		_wild_stairs(s)
		return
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


## Worn slabs that climb between boulders and flowers.
func _wild_stairs(s: Dictionary) -> void:
	var foot: Vector2 = _plot.centre + s.foot
	var way: Vector2 = s.top - s.foot
	var low: float = _h + s.get("low", 0.0)
	var rise: float = s.high - s.get("low", 0.0)
	var steps := maxi(5, roundi(rise / 0.24))
	var turn := way.angle()
	var across := way.normalized().orthogonal()
	for k in steps:
		var deep := way.length() / steps
		var p := foot + way * (k + 0.5) / steps
		var high := rise * (k + 1) / steps
		_kits.dressed.box(_v(p, low - 0.05), Vector3(deep + 0.05, high - 0.04, s.wide - 0.1), STONE.darkened(0.22), turn)
		var front: Array[Vector2] = [Vector2(0.5, 0.5), Vector2(-0.5, 0.5), Vector2(-0.5, 0.17), Vector2(-0.5, -0.17), Vector2(-0.5, -0.5), Vector2(0.5, -0.5)]
		for j in range(1, 5):
			front[j] += Vector2(sin(k * 7.3 + j * 2.9) * 0.11, sin(k * 3.1 + j * 5.7) * 0.05 if j in [2, 3] else 0.0)
		_kits.dressed.prism(_v(p + across * _rng.randf_range(-0.06, 0.06) - way.normalized() * 0.05, low + high - 0.09), front, Vector3(deep + 0.12, 0.12, s.wide + _rng.randf_range(-0.14, 0.12)),
				STONE.lerp(Color("a9b58a"), _rng.randf_range(0.0, 0.35)).lightened(_rng.randf_range(0.0, 0.1)), turn + _rng.randf_range(-0.03, 0.03))
	for side: int in [-1, 1]:
		var n := roundi(way.length() / 0.62)
		for k in n + 1:
			var f := clampf(float(k) / n, 0.0, 1.0)
			var size := _rng.randf_range(0.36, 0.52)
			var p: Vector2 = foot + way * f + across * side * (s.wide / 2 + size * 0.62)
			var at := _v(p, low + rise * f)
			# The boulders carry each other, down to the ground.
			for j in range(0, ceili((rise * f + 0.2) / 0.6)):
				_places.get_or_add("Story_Stone_%d" % _rng.randi_range(1, 3), []).append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(1.15, 1.05, 1.15) * size), at - Vector3(0, 0.24 + j * 0.6, 0)))
			if k % 2 == (side + 1) / 2:
				_b._put(_places, ["Fern_1", "Flower_3_Group", "Flower_4_Group"][_rng.randi() % 3], at + _v(across * side * 0.3, 0.05), 0.12 if _rng.randf() < 0.3 else 0.3, _rng.randf() * TAU)


## A wooden stage at the rim, and the balloon boat that is moored beside it.
func _mooring(m: Dictionary) -> void:
	var out: Vector2 = m.to - m.from
	var side := out.normalized().orthogonal() * -signf(m.boat.x - m.to.x)
	_pier(m)
	for k: int in [-1, 1]:
		var edge: Vector2 = _plot.centre + m.to - out * 0.12 + side * m.wide * 0.4 * k
		_kits.plank.rod(_v(edge, _h - 0.1), _v(edge - out * 0.55, _h - 1.7), 0.08, WOOD.darkened(0.35))
	var post := _v(_plot.centre + m.to - out.normalized() * 0.1 - side * m.wide * 0.5, _h)
	_kits.plank.rod(post, post + Vector3(0, 1.5, 0), 0.07, WOOD.darkened(0.3))
	_kits.light.box(post + Vector3(0, 1.45, 0), Vector3(0.2, 0.28, 0.2), Color.WHITE)
	_kits.dressed.box(post + Vector3(0, 1.73, 0), Vector3(0.34, 0.16, 0.34), Color("4a4652"), 0.0, 0.1)
	var t := Transform3D(Basis(Vector3.UP, m.turn).scaled(Vector3.ONE * 1.3), _v(_plot.centre + m.boat, _h - 0.9))
	var bow := t * Vector3(0, 0.4, -1.0)
	var sag := (post + bow) / 2 + Vector3(0, 0.25, 0)
	_kits.cloth.rod(post + Vector3(0, 1.1, 0), sag, 0.025, Color("6b4a35"), 4)
	_kits.cloth.rod(sag, bow, 0.025, Color("6b4a35"), 4)
	_apart(t.orthonormalized(), {"kind": "rock", "size": 0.03, "bob": 0.1, "phase": 1.0}, _balloon_boat.bind(m, t))


func _balloon_boat(m: Dictionary, t: Transform3D) -> void:
	_hull({"paint": "3f7fb8", "turn": m.turn}, t)
	var mid := t.origin + Vector3(0, 2.35, 0)
	var r := 1.25
	var line: Array = []
	for k in 9:
		var a := PI * k / 8
		line.append(Vector2(sin(a) * r * (0.86 if k < 4 else 1.0), -cos(a) * r * 1.02 + r))
	line[0].x = 0.24
	_striped(mid, line, 16, Color("d9483c"), Color("fff0d2"))
	_kits.plank.lathe(mid + Vector3(0, -0.12, 0), [Vector2(0.27, 0), Vector2(0.27, 0.14)], WOOD.darkened(0.2), 10)
	_kits.light.box(mid - Vector3(0, 0.42, 0), Vector3(0.16, 0.2, 0.16), Color.WHITE)
	for x: int in [-1, 1]:
		for z: int in [-1, 1]:
			_kits.cloth.rod(t * Vector3(x * 0.34, 0.36, z * 0.75), mid + (t.basis * Vector3(x * 0.72, 0, z * 0.62)).normalized() * r * 0.8 + Vector3(0, 0.55, 0), 0.018, Color("6b4a35"), 4)
	for x: int in [-1, 1]:
		_kits.cloth.lathe(t * Vector3(x * 0.52, 0.02, 0.25), [Vector2(0.0, -0.16), Vector2(0.13, -0.1), Vector2(0.15, 0.08), Vector2(0.0, 0.2)], Color("d9b06a"), 8)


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
			if _plot.lakes.any(func(shore: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(b, shore)):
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
			_water.set_color(Color(r[2], r[3], r[4] if r.size() > 4 else 0.0, r[5] if r.size() > 5 else _kind))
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
		rows.append([at + Vector3(0, 0, z * r), Vector3(-r * sqrt(maxf(0.0, 1.0 - z * z)) - 0.01, 0, 0), 0.0, 0.0, 1.0])
	_ribbon(rows)


## The stream, and its fall over the rim into the clouds.
func _stream() -> void:
	var rows: Array = []
	var last := _plot.stream.size() - 1
	for k in last + 1:
		var s := _plot.stream[k]
		if k == last and not _plot.inland():
			break
		# It comes level with the lake it runs into.
		var up := smoothstep(last - 6, last - 2, k) * (Plot.SUNK + 0.04) if _plot.inland() else 0.0
		rows.append([Vector3(s.x, _h - Plot.SUNK + up, s.y), _v(_plot.across(k) * (s.z + 0.05), 0), 0.0, 0.0])
	if _plot.inland():
		_ribbon(rows)
		return
	var end := Vector2(_plot.stream[last].x, _plot.stream[last].y) - _plot.centre
	var way := end.normalized()
	var lip := _plot.centre + way * Atlas.rim(_plot.island, end.angle())
	var wide := _v(_plot.across(last) * _plot.stream[last].z, 0)
	for drop: Array in [[-0.05, 0.0, 0.2, 0.0], [0.22, 0.1, 0.6, 0.0], [0.42, 0.45, 1.0, 0.0], [0.55, 1.2, 1.0, 0.0], [0.66, 3.0, 1.0, 0.12], [0.72, 5.5, 1.0, 0.5], [0.75, 8.5, 1.0, 1.0]]:
		rows.append([_v(lip + way * drop[0], _h - Plot.SUNK - drop[1]), wide * (1.0 - drop[1] * 0.03), drop[2], drop[3]])
	_ribbon(rows)


## An arched mouth in the terrace wall that feeds the stream.
func _spout(s: Dictionary) -> void:
	var up: float = s.get("high", 0.0)  # of the mouth over the water
	var at := _v(_plot.centre + s.at, _h + s.get("low", 0.0) + up)
	var kit: MeshKit = _kits.dressed
	kit.box(at + Vector3(0, 0.38, 0.24), Vector3(0.62, 0.6, 0.06), Color("1c232b"))
	for k in 7:
		var a := PI * k / 6
		kit.box(at + Vector3(cos(a) * 0.44, 0.62 + sin(a) * 0.42, 0.24), Vector3(0.24, 0.24, 0.26), STONE.lightened(0.05 + 0.08 * (k % 2)), 0.0)
	kit.box(at + Vector3(0, 0.28, 0.32), Vector3(1.15, 0.16, 0.5), STONE.lightened(0.12))
	var rows: Array = []
	for drop: Array in [[0.24, 0.5, 0.0], [0.5, 0.49, 0.4], [0.62, 0.4, 1.0], [0.7, 0.1, 1.0], [0.74 + up * 0.12, -0.18 - up, 1.0]]:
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
	var low: float = f.get("low", 0.0)
	if f.has("lean"):
		rows.append([_v(at + way * lerpf(0.5, f.lean, 0.6), _h + f.high * 0.45), across, 1.0, 0.0])
	rows.append([_v(at + way * f.get("lean", 0.55), _h + low - (0.0 if low > 0 else Plot.SUNK)), across * 1.1, 1.0, 0.0])
	_ribbon(rows)
	for side: int in [-1, 1]:
		var out := way.orthogonal() * side
		_b._put(_places, "Rock_Medium_3", _v(at + out * (f.wide / 2 + 0.3) - way * 0.2, _h + f.high - 0.35), 0.36, side)
		_b._put(_places, "Rock_Medium_1", _v(at + out * (f.wide / 2 + 0.05) - way * 1.2, _h + f.high - 0.15), 0.22, side * 2.0)
		_b._put(_places, "Rock_Medium_2", _v(at + out * (f.wide / 2 + 0.45) + way * 0.6, _h + low - 0.25), 0.34, side * 3.0)


func _pool(p: Dictionary) -> void:
	var at := _at(p.at)
	var n := roundi(TAU * p.r / 0.55)
	for k in n:
		var a := TAU * k / n
		_kits.dressed.box(at + Vector3(cos(a), 0, sin(a)) * p.r - Vector3(0, 0.05, 0), Vector3(0.36, 0.24, TAU * p.r / n - 0.03), _grey().lightened(0.1), a)
	_disc(at + Vector3(0, 0.07, 0), p.r - 0.12)
	for k in 4:
		if not p.has("hot") and _kind == 1.0:
			_lily(at + Vector3(cos(k * 1.9), 0, sin(k * 1.9)) * p.r * (0.35 + 0.1 * k))
	if p.has("hot"):
		for k in 2:
			_b.steam(_kits.puff, at + Vector3(cos(k * 2.8), 0.1, sin(k * 2.8)) * p.r * 0.45, p.r * 0.42)


func _lily(at: Vector3) -> void:
	var r := _rng.randf_range(0.13, 0.22)
	_kits.dressed.lathe(at, [Vector2(r, 0.09), Vector2(0.0, 0.1)], Color("8fd06a"), 8)
	if _rng.randf() < 0.5:
		_kits.cloth.lathe(at + Vector3(0.05, 0.1, 0), [Vector2(0.03, 0.0), Vector2(0.09, 0.08), Vector2(0.0, 0.05)], Color("ffc0d8"), 6)


## A ring of water between two rings of stones.
func _moat(m: Dictionary) -> void:
	var at := _at(m.at)
	for side: int in [-1, 1]:
		var r: float = m.r + side * m.wide / 2
		var n := roundi(TAU * r / 0.75)
		for k in n:
			var a := TAU * k / n
			var p: Vector2 = _plot.centre + m.at + Vector2.from_angle(a) * r
			if not _plot._on_steps(p, 0.1):
				_kits.dressed.box(_v(p, _h - 0.05), Vector3(0.36, 0.24, TAU * r / n - 0.03), _grey().lightened(0.08), a)
	var rows: Array = []
	for k in 49:
		var out := Vector3(cos(TAU * k / 48), 0, sin(TAU * k / 48))
		rows.append([at + out * m.r + Vector3(0, 0.07, 0), out * (m.wide / 2 - 0.1), 0.0, 0.0])
	_ribbon(rows)
	for k in 9:
		_lily(at + Vector3(cos(k * 0.71), 0, sin(k * 0.71)) * (m.r + _rng.randf_range(-0.2, 0.2) * m.wide))


## A long pool with straight sides.
func _basin(b: Dictionary) -> void:
	var at := _at(b.at)
	var half: Vector2 = b.size / 2
	for side in 4:
		var long := half.x if side % 2 else half.y
		var away := half.y if side % 2 else half.x
		var out := Vector3.RIGHT.rotated(Vector3.UP, PI / 2 * side)
		var along := out.cross(Vector3.UP)
		var n := roundi(long * 2 / 0.8)
		for k in n:
			_kits.dressed.box(at + out * away + along * (-long + (k + 0.5) * long * 2 / n) - Vector3(0, 0.05, 0), Vector3(0.42, 0.27, long * 2 / n - 0.02), _grey().lightened(0.1), PI / 2 * side)
		_post(at + out * away + along * long * (1 if side % 2 else -1), 0.4)
	_ribbon([[at + Vector3(0, 0.08, -half.y + 0.15), Vector3(-half.x + 0.15, 0, 0), 0.0, 0.0, 1.0], [at + Vector3(0, 0.08, half.y - 0.15), Vector3(-half.x + 0.15, 0, 0), 0.0, 0.0, 1.0]])
	for k in 8:
		_lily(at + Vector3(_rng.randf_range(-0.7, 0.7) * half.x, 0, _rng.randf_range(-0.8, 0.8) * half.y))


## A deck of planks on posts that reaches out over the water.
func _pier(p: Dictionary) -> void:
	var kit: MeshKit = _kits.plank
	var from: Vector2 = _plot.centre + p.from
	var way: Vector2 = p.to - p.from
	var n := roundi(way.length() / 0.3)
	for k in n:
		kit.box(_v(from + way * (k + 0.5) / n, _h + Plot.DECK - 0.1), Vector3(way.length() / n - 0.02, 0.1, p.wide + _rng.randf_range(-0.08, 0.08)), WOOD.darkened(_rng.randf() * 0.25), way.angle())
	var posts := maxi(2, roundi(way.length() / 1.3))
	for k in posts + 1:
		for side: int in [-1, 1]:
			var foot := _v(from + way * k / posts + way.normalized().orthogonal() * side * p.wide * 0.52, _h)
			kit.lathe(foot, [Vector2(0.09, -0.4), Vector2(0.09, 0.5), Vector2(0.0, 0.58)], WOOD.darkened(0.35), 7)


## A rowing boat, or a small sailing boat if it has a "sail" colour. It floats where it is put.
func _boat(b: Dictionary) -> void:
	var t := Transform3D(Basis(Vector3.UP, b.turn), _v(_plot.centre + b.at, _h - Plot.SUNK))
	_apart(t, {"kind": "rock", "size": 0.05, "bob": 0.025, "phase": t.origin.x + t.origin.z}, _hull.bind(b, t))


func _hull(b: Dictionary, t: Transform3D) -> void:
	var kit: MeshKit = _kits.plank
	var paint := Color(b.get("paint", "d9694a"))
	var ribs: Array = []
	for k in 8:
		var f := k / 7.0 * 2.0 - 1.0
		var wide := 0.46 * sqrt(maxf(0.02, 1.0 - pow(absf(f), 2.6)))
		var lift := 0.3 + 0.16 * f * f
		ribs.append([Vector3(wide, lift, f * 1.15), Vector3(wide * 0.55, -0.08, f * 0.95)])
	for k in 7:
		var a: Array = ribs[k]
		var c: Array = ribs[k + 1]
		for side: int in [-1, 1]:
			var m := Vector3(side, 1, 1)
			var outer: Array[Vector3] = [t * (a[1] * m), t * (c[1] * m), t * (c[0] * m), t * (a[0] * m)]
			var inner: Array[Vector3] = [t * (a[1] * m * 0.86 + Vector3(0, 0.05, 0)), t * (c[1] * m * 0.86 + Vector3(0, 0.05, 0)), t * (c[0] * m * Vector3(0.86, 1, 0.97)), t * (a[0] * m * Vector3(0.86, 1, 0.97))]
			if side < 0:
				outer.reverse()
			else:
				inner.reverse()
			_kits.cloth.quad(outer[0], outer[1], outer[2], outer[3], paint)
			kit.quad(inner[0], inner[1], inner[2], inner[3], WOOD.darkened(0.1))
			kit.rod(t * (a[0] * m), t * (c[0] * m), 0.045, WOOD.lightened(0.1), 5)
		var bed: Array[Vector3] = [t * (a[1] * 0.86 + Vector3(0, 0.05, 0)), t * (c[1] * 0.86 + Vector3(0, 0.05, 0)), t * (c[1] * Vector3(-0.86, 0.86, 0.86) + Vector3(0, 0.05, 0)), t * (a[1] * Vector3(-0.86, 0.86, 0.86) + Vector3(0, 0.05, 0))]
		bed.reverse()
		kit.quad(bed[0], bed[1], bed[2], bed[3], WOOD.darkened(0.2))
	for z: float in [-0.4, 0.35]:
		kit.box(t * Vector3(0, 0.2, z), Vector3(0.78, 0.05, 0.2), WOOD, -b.turn)
	if b.has("sail"):
		kit.rod(t * Vector3(0, 0, 0.2), t * Vector3(0, 2.6, 0.2), 0.05, WOOD.darkened(0.2))
		kit.rod(t * Vector3(0, 0.62, 0.15), t * Vector3(0, 0.62, -1.1), 0.035, WOOD.darkened(0.2))
		var sail: Array[Vector3] = [t * Vector3(0.03, 0.7, 0.12), t * Vector3(0.03, 2.5, 0.12), t * Vector3(0.03, 0.7, -1.05)]
		_kits.cloth.tri(sail[0], sail[1], sail[2], Color(b.sail))
		var off := t.basis * Vector3(0.07, 0, 0)
		_kits.cloth.tri(sail[2] - off, sail[1] - off, sail[0] - off, Color(b.sail))


## A house in a toadstool.
func _toadhouse(h: Dictionary) -> void:
	var at := _at(h.at)
	var r: float = h.r
	var stem: Array = [Vector2(1.0, -0.05), Vector2(0.92, 0.3), Vector2(0.8, 1.0), Vector2(0.74, 1.7)].map(func(p: Vector2) -> Vector2: return p * r)
	_kits.cloth.lathe(at, stem, Color("fff0d6"), 14)
	var red := Color(h.get("cap", "d8432f"))
	var cap: Array = [Vector2(0.7, 1.62), Vector2(1.5, 1.42), Vector2(1.62, 1.52), Vector2(1.5, 1.95), Vector2(1.15, 2.4), Vector2(0.62, 2.72), Vector2(0.0, 2.84)].map(func(p: Vector2) -> Vector2: return p * r)
	_kits.dressed.lathe(at, cap.slice(0, 2), Color("ffe6c4"), 16)
	_kits.cloth.lathe(at, cap.slice(1), red, 16)
	for k in 9:
		var low := k < 5
		var a := (k * 3.0 + 1.5 if low else (k - 5) * 4.0 + 2.5) * TAU / 16
		var place := (Vector3(1.3, 2.175, 0) if low else Vector3(0.87, 2.56, 0)).rotated(Vector3.UP, -a) * r
		var out := (Vector3(0.79, 0.61, 0) if low else Vector3(0.52, 0.86, 0)).rotated(Vector3.UP, -a)
		_spot(at + place, out, (_rng.randf_range(0.17, 0.24) if low else 0.16) * r)
	var t := Transform3D(Basis(Vector3.UP, h.turn), at)
	var turn: float = -h.turn
	_kits.dressed.box(t * Vector3(0, -0.02, 0.86 * r), Vector3(0.66, 1.02, 0.24) * r, STONE.darkened(0.05), turn, 0.9)
	_kits.plank.box(t * Vector3(0, 0, 0.92 * r), Vector3(0.46, 0.86, 0.2) * r, WOOD.darkened(0.1), turn, 0.92)
	_kits.dressed.rod(t * (Vector3(0.13, 0.42, 1.0) * r), t * (Vector3(0.13, 0.42, 1.06) * r), 0.03, IslandBuilder.BRASS, 6)
	for side: int in [-1, 1]:
		var w := Transform3D(Basis(Vector3.UP, h.turn + side * 1.0), at)
		_kits.plank.box(w * (Vector3(0, 0.78, 0.76) * r), Vector3(0.44, 0.46, 0.16) * r, WOOD.darkened(0.3), turn - side * 1.0)
		_kits.light.box(w * (Vector3(0, 0.84, 0.8) * r), Vector3(0.32, 0.34, 0.14) * r, Color.WHITE, turn - side * 1.0)
	_kits.brick.box(t * (Vector3(-0.7, 2.2, -0.4) * r), Vector3(0.3, 0.85, 0.3) * r, IslandBuilder.BRICK, turn)
	_kits.dressed.box(t * (Vector3(-0.7, 3.02, -0.4) * r), Vector3(0.38, 0.1, 0.38) * r, STONE, turn)


## A white spot that lies flat on a toadstool's cap.
func _spot(at: Vector3, out: Vector3, r: float) -> void:
	var u := out.cross(Vector3.UP).normalized()
	var v := u.cross(out)
	for k in 9:
		var a := u * cos(TAU * k / 9) + v * sin(TAU * k / 9)
		var b := u * cos(TAU * (k + 1) / 9) + v * sin(TAU * (k + 1) / 9)
		_kits.cloth.tri(at + out * 0.07, at + a * r + out * 0.02, at + b * r + out * 0.02, Color("fff8ea"))


## Tall stones in a ring, every second pair with a stone across.
func _henge(g: Dictionary) -> void:
	var kit: MeshKit = _kits.dressed
	if g.get("great", false):
		_megaliths(g)
		return
	for k: int in g.n:
		var a: float = TAU * (k + 0.5) / g.n
		var tall := 2.3 if k % 4 < 2 else _rng.randf_range(1.5, 2.4)
		var foot := _at(g.at + Vector2.from_angle(a) * g.r)
		kit.box(foot - Vector3(0, 0.1, 0), Vector3(0.42, tall * 0.6, 0.78), STONE.darkened(_rng.randf_range(0.08, 0.2)), a, 0.94)
		kit.box(foot + Vector3(0, tall * 0.6 - 0.12, 0), Vector3(0.38, tall * 0.4 + 0.02, 0.7), STONE.darkened(_rng.randf_range(0.04, 0.14)), a, 0.9)
		if k % 4 == 0:
			var mid := _at(g.at + Vector2.from_angle(TAU * (k + 1.0) / g.n) * g.r * cos(PI / g.n))
			kit.box(mid + Vector3(0, 2.18, 0), Vector3(0.5, 0.36, TAU * g.r / g.n + 0.85), STONE.darkened(0.04), TAU * (k + 1.0) / g.n)
	kit.lathe(_at(g.at), [Vector2(0.85, -0.05), Vector2(0.8, 0.34), Vector2(0.0, 0.4)], STONE.darkened(0.06), 9, MeshKit.fine)


## The same as huge rough blocks, chipped at the top and overgrown.
func _megaliths(g: Dictionary) -> void:
	var stones := Plot.stones_of(g)
	for k: int in g.n:
		var a: float = (stones[k] - g.at).angle()
		var foot := _at(stones[k]) - Vector3(0, 0.12, 0)
		var tall: float = [3.5, 2.7, 3.1][k % 3] * g.get("tall", 1.0)
		_places.get_or_add("Story_Block_%d" % (1 + k % 3), []).append(Transform3D(Basis(Vector3.UP, -a + _rng.randf_range(-0.3, 0.3)).scaled_local(Vector3(3.7, tall, 3.6)), foot))
		for j in 3:
			_b._put(_places, "Bush_Common", foot + Vector3(cos(a + 2.1 * j), 0.1, sin(a + 2.1 * j)) * 1.35, _rng.randf_range(0.25, 0.42), a + j)
	_paving(g.at)


## Rings of old flagstones, broken towards the outside.
func _paving(at: Vector2) -> void:
	var kit: MeshKit = _kits.dressed
	for r: Array in [[1.2, 0.5, 9, 0.0], [1.85, 0.42, 14, 0.05], [2.6, 0.7, 15, 0.28]]:
		for k: int in r[2]:
			if _rng.randf() < r[3]:
				continue
			var a: float = TAU * (k + 0.5) / r[2]
			var size := Vector3(TAU * r[0] / r[2] - 0.06, 0.16, r[1] - 0.05)
			kit.box(_at(at + Vector2.from_angle(a) * r[0]) - Vector3(0, 0.1 + _rng.randf() * 0.03, 0), size, Color.WHITE.darkened(_rng.randf_range(0.0, 0.14)), a + PI / 2)


## Great blocks that fell over in a ring.
func _slabs(g: Dictionary) -> void:
	for s: Vector3 in _plot.ring_of(g):
		_places.get_or_add("Story_Stone_%d" % _rng.randi_range(1, 2), []).append(Transform3D(
				Basis.from_euler(Vector3(_rng.randf_range(-0.12, 0.12), _rng.randf() * TAU, _rng.randf_range(-0.12, 0.12))).scaled_local(Vector3(s.z, s.z * _rng.randf_range(0.7, 0.95), s.z)), _at(Vector2(s.x, s.y) - _plot.centre) - Vector3(0, 0.12, 0)))


## An eight-pointed star let into a square, its long points to the four winds.
func _compass(c: Dictionary) -> void:
	var at := _at(c.at) + Vector3(0, 0.035, 0)
	for k in 16:
		var a := -PI / 2 + TAU * k / 16
		if k % 2:
			continue
		var long: float = c.r * (1.0 if k % 4 == 0 else 0.62)
		var tip := at + Vector3(cos(a), 0, sin(a)) * long
		for side: int in [-1, 1]:
			var hip: Vector3 = at + Vector3(cos(a + side * PI / 8), 0, sin(a + side * PI / 8)) * c.r * 0.3
			var paint := (Color("d9694a") if k == 0 else Color("3f7f9a")) if k % 4 == 0 else Color("e9c46a")
			if side < 0:
				_kits.cloth.tri(at, hip, tip, paint)
			else:
				_kits.cloth.tri(at, tip, hip, paint.lightened(0.35))


## A basin with a bowl above it that runs over.
func _fountain(f: Dictionary) -> void:
	var at := _at(f.at)
	var kit: MeshKit = _kits.dressed
	kit.lathe(at, [Vector2(1.34, -0.05), Vector2(1.34, 0.1), Vector2(1.2, 0.14), Vector2(1.16, 0.42), Vector2(1.28, 0.48), Vector2(1.28, 0.6), Vector2(1.02, 0.6), Vector2(1.0, 0.3)], STONE.darkened(0.04), 12, MeshKit.fine)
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
	if c.get("flat", false):
		_pier(c)
		return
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


## Every house of the Old Town draws its own luck, so that one more does not change the others.
func _clay() -> Town:
	_built += 1
	return Town.new(_kits, _plot.island * 1000 + _built)


func _villa(v: Dictionary) -> void:
	_raise(v, _v(_plot.centre + v.at, _h + v.get("rise", 0.0)) if v.get("over", false) else _at(v.at))


func _raise(v: Dictionary, at: Vector3) -> void:
	if v.get("over", false):
		_footing(v, at)
	if v.has("style"):
		_built += 1
		Gothic.new(_kits, _plot.island * 1000 + _built).build(v, Transform3D(Basis(Vector3.UP, v.turn), at))
	elif v.get("round", false):
		_clay().tower(at, v.span.x / 2 - 0.1, v.tall, v.turn, v.tall > 3.4)
	else:
		_clay().house(Transform3D(Basis(Vector3.UP, v.turn), at), v.span, v.tall, v.get("timber", false), v.get("door", true))


func _yard(line: Array) -> void:
	for k in line.size() - 1:
		_clay().yard(_at(line[k]), _at(line[k + 1]))


## Masonry under a building that leans out over the rim, and rock under that.
func _footing(v: Dictionary, at: Vector3) -> void:
	var t := Transform3D(Basis(Vector3.UP, v.turn), at)
	var kit: MeshKit = _kits.dressed
	if v.get("round", false):
		var r: float = v.span.x / 2
		kit.lathe(at - Vector3(0, 3.0, 0), [Vector2(r * 0.7, 0), Vector2(r * 1.02, 1.6), Vector2(r * 1.06, 3.0)], STONE.darkened(0.16), 14)
	else:
		kit.box(at - Vector3(0, 2.0, 0), Vector3(v.span.x * 0.88, 2.0, v.span.y * 0.88), STONE.darkened(0.16), -v.turn, 1.12)
		kit.box(at - Vector3(0, 0.32, 0), Vector3(v.span.x + 0.1, 0.24, v.span.y + 0.1), STONE.darkened(0.04), -v.turn)
	for side in 4:
		var way := Basis(Vector3.UP, side * PI / 2) * Vector3(0, 0, 1)
		var far: float = (v.span.y if side % 2 == 0 else v.span.x) * 0.36
		var foot := t * (way * far)
		var out := t.basis * way
		_b.clad(_places, Vector2(foot.x, foot.z), Vector2(out.x, out.z), at.y - 1.2, 3.4, (v.span.x if side % 2 == 0 else v.span.y) * 1.15, 1.3, _rng)


## A low wall of big blocks along the rim, with a pier at each end.
func _parapet(line: Array) -> void:
	var kit: MeshKit = _kits.dressed
	for k in line.size():
		var here := _at(line[k])
		if k == 0 or k == line.size() - 1:
			kit.box(here - Vector3(0, 0.1, 0), Vector3(0.56, 0.95, 0.56), _grey(), k * 1.3)
			kit.box(here + Vector3(0, 0.84, 0), Vector3(0.68, 0.14, 0.68), _grey().lightened(0.08), k * 1.3)
			if Gothic.on(_plot.island):
				Gothic.new(_kits, k).lantern(here + Vector3(0, 0.98, 0))
		if k == 0:
			continue
		var from := _at(line[k - 1])
		var way := here - from
		var turn := atan2(way.z, way.x)
		var long := way.length()
		for row in 2:
			for half in 2:
				var share := 0.5 + 0.12 * (1 if row else -1)
				var wide := long * (share if half == 0 else 1.0 - share)
				var mid := from + way / long * (wide / 2 if half == 0 else long - wide / 2)
				kit.box(mid + Vector3(0, row * 0.29 - 0.08, 0), Vector3(wide - 0.03, 0.28, 0.4 - row * 0.03), _grey(), turn)
		kit.box((from + here) / 2 + Vector3(0, 0.5, 0), Vector3(long + 0.04, 0.11, 0.46), _grey().lightened(0.08), turn)


## A rock beside the island that carries houses.
func _outpost(o: Dictionary) -> void:
	_islets({"drop": o.drop, "still": true, "each": [{"at": o.at, "r": o.r, "deep": 1.1}]})
	for v: Dictionary in o.villas:
		_raise(v, _v(_plot.centre + v.at, _h - o.drop - 0.04))


## Walls floor by floor, the upper ones reaching out a little, under a tiled roof.
## The door is in the gable that faces "turn".
func _house(h: Dictionary) -> void:
	if Town.on(_plot.island):
		var floors: Array = h.floors
		_clay().house(Transform3D(Basis(Vector3.UP, h.turn), _at(h.at)), Plot.half(h) * 2, 0.75 + 1.05 * floors.size(), "timber" in floors)
		return
	var at := Transform3D(Basis(Vector3.UP, h.turn).scaled(Vector3.ONE * K), _at(h.at))
	var size: Vector2i = h.size
	var tint := Color(h.tint).lerp(Color("fffaf0"), 0.55)
	var roof := CLAY.lerp(Color(h.get("roof", "ffffff")), 0.3)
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
	_piece("Roof_RoundTiles_%dx%d" % [size.x * 2, size.y * 2], at, Vector3(0, top, 0), 0.0, more, roof)
	for side: int in [0, 1]:
		_piece("Roof_Front_Brick%d" % (size.x * 2), at, Vector3(0, top, (size.y + out) * (1 - 2 * side)), side * PI, Vector3(more.x, 1, 1), tint)
	if h.get("dormer", false):
		_piece("Roof_Dormer_RoundTile", at, Vector3(0.5, top + 0.75, -0.2), 0.0, Vector3.ONE, roof)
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
	if Town.on(_plot.island):
		_clay().gate(Transform3D(Basis(Vector3.UP, turn), at))
		return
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
			_b._put(_places, "Bush_Common_Flowers" if j % 4 == 2 or Isles.LIST[_plot.island].look != "rose" else "Bush_Common", _at(line[k] + way * j / n) - Vector3(0, 0.08, 0), 0.42, _rng.randf() * TAU, Vector3(1, 1.1, 1))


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
	kit.lathe(at, [Vector2(0.95, -0.05), Vector2(0.95, 0.18), Vector2(0.75, 0.18), Vector2(0.75, 0.36), Vector2(0.4, 0.5), Vector2(0.32, 0.95), Vector2(0.44, 1.05), Vector2(0.44, 1.14), Vector2(0.0, 1.14)], STONE, 8, MeshKit.fine, PI / 8)
	var sun := at + Vector3(0, 2.55, 0)
	kit.rod(at + Vector3(0, 1.1, 0), sun, 0.06, gold.darkened(0.2), 8)
	_kits.light.lathe(sun, _ball(0.3), Color.WHITE, 12)
	for ring: Array in [[1.35, 0.25, 0.0, "7fc4e8"], [1.12, 1.25, 0.9, "e8764a"], [0.9, 0.75, 2.4, "9fd07a"], [0.62, 0.35, 1.6, "f0e0b8"]]:
		var tilt := Basis(Vector3.UP, ring[2]) * Basis(Vector3.RIGHT, ring[1])
		_apart(Transform3D(tilt, sun), {"kind": "turn", "axis": Vector3.UP, "speed": 0.75 / ring[0]}, func() -> void:
			for k in 24:
				_kits.dressed.rod(sun + tilt * Vector3(cos(TAU * k / 24), 0, sin(TAU * k / 24)) * ring[0], sun + tilt * Vector3(cos(TAU * (k + 1) / 24), 0, sin(TAU * (k + 1) / 24)) * ring[0], 0.045, gold, 5)
			_kits.dressed.lathe(sun + tilt * Vector3(cos(ring[2] + 1.0), 0, sin(ring[2] + 1.0)) * ring[0], _ball(0.15), Color(ring[3]), 9))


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


## Still water with an uneven shore of mud and stones.
func _lake(shore: PackedVector2Array, frozen := false) -> void:
	var low := INF
	var high := -INF
	for p in shore:
		low = minf(low, p.y)
		high = maxf(high, p.y)
	var bank := SNOW if Isles.look(_plot.island).get("snow", false) else Color("a08a66")
	var rows: Array = []
	for k in 25:
		var z := lerpf(low + 0.02, high - 0.02, 0.5 - 0.5 * cos(PI * k / 24))
		var from := INF
		var to := -INF
		for j in shore.size():
			var a := shore[j]
			var b := shore[(j + 1) % shore.size()]
			if (a.y - z) * (b.y - z) <= 0 and not is_equal_approx(a.y, b.y):
				var x := lerpf(a.x, b.x, (z - a.y) / (b.y - a.y))
				from = minf(from, x)
				to = maxf(to, x)
		rows.append([Vector3((from + to) / 2, _h + 0.05, z), Vector3(-(to - from) / 2 - 0.02, 0, 0), 0.0, 0.0, 1.0, 0.0 if frozen else 1.0])
	_ribbon(rows)
	var way := -1.0 if Geometry2D.is_polygon_clockwise(shore) else 1.0
	var n := shore.size()
	for k in n:
		var a := shore[k]
		var b := shore[(k + 1) % n]
		if [a, b, (a + b) / 2].any(func(p: Vector2) -> bool: return Geometry2D.is_point_in_polygon(p, _plot.water)):
			continue
		var out_a := (b - shore[k - 1]).normalized().orthogonal() * way
		var out_b := (shore[(k + 2) % n] - a).normalized().orthogonal() * way
		for strip: Array in [[-0.14, 0.03, 0.05, 0.12], [0.05, 0.12, 0.34, -0.02]]:
			var q: Array[Vector3] = [_v(a + out_a * strip[0], _h + strip[1]), _v(b + out_b * strip[0], _h + strip[1]), _v(b + out_b * strip[2], _h + strip[3]), _v(a + out_a * strip[2], _h + strip[3])]
			if (q[2] - q[0]).cross(q[1] - q[0]).y < 0:
				q.reverse()
			_kits.dressed.quad(q[0], q[1], q[2], q[3], bank)
		if _rng.randf() < 0.4 and not _plot._on_steps(a, 0.0):
			var size := _rng.randf_range(0.1, 0.2)
			_b._put(_places, "Rock_Medium_2", _v(a + out_a * 0.12, _h - size * 0.5), size, _rng.randf() * TAU)
	var mid := Vector2.ZERO
	for p in shore:
		mid += p / n
	for k in 0 if frozen else n / 7:
		_lily(_v(mid.lerp(shore[_rng.randi() % n], _rng.randf_range(0.35, 0.88)), _h - 0.02))


func _wader(w: Dictionary) -> void:
	_b.live_heron(_kits, Transform3D(Basis(Vector3.UP, w.turn).scaled(Vector3.ONE * w.size), _v(_plot.centre + w.at, _h - 0.05)))


func _turret(t: Dictionary) -> void:
	_b._tower(_kits, _at(t.at), t.r, t.tall)


## A grassy mound with a round door that looks along "turn".
func _mound(m: Dictionary) -> void:
	var at := _at(m.at)
	var r: float = m.r
	var high: float = m.high
	var side: Array = []
	for k in 8:
		var a := PI / 2 * k / 7
		side.append(Vector2(cos(a) * r, sin(a) * high - (0.06 if k == 0 else 0.0)))
	_grass.lathe(at, side, Color.WHITE, 26)
	var t := Transform3D(Basis(Vector3.UP, m.turn), at)
	var out := t.basis.z
	var face := t * Vector3(0, 0, r * 0.93)
	_kits.dressed.box(t * Vector3(0, -0.05, r * 0.62), Vector3(2.1, 1.75, r * 0.6), STONE.darkened(0.1), -m.turn, 0.9)
	_kits.dressed.torus(face + Vector3(0, 0.78, 0), t.basis.x * 0.8, Vector3.UP * 0.8, 0.16, STONE.lightened(0.1), 16)
	_kits.plank.rod(face + Vector3(0, 0.78, 0) - out * 0.12, face + Vector3(0, 0.78, 0) + out * 0.06, 0.74, WOOD.darkened(0.2), 16)
	_round(_kits.plank, face + Vector3(0, 0.78, 0) + out * 0.06, out, 0.74, Color(m.get("door", "4f8a6a")).lightened(0.25), 16)
	_kits.dressed.rod(face + Vector3(0, 0.78, 0), face + Vector3(0, 0.78, 0) + out * 0.14, 0.07, IslandBuilder.BRASS, 8)
	for x: int in [-1, 1]:
		var eye := Transform3D(Basis(Vector3.UP, m.turn + x * 0.62), at)
		var spot := eye * Vector3(0, high * 0.42, r * 0.9)
		_kits.dressed.torus(spot, eye.basis.x * 0.3, Vector3.UP * 0.3, 0.08, STONE.lightened(0.1), 12)
		_kits.light.rod(spot - eye.basis.z * 0.3, spot, 0.29, Color.WHITE, 12)
		_round(_kits.light, spot, eye.basis.z, 0.29, Color.WHITE, 12)
	var top := t * Vector3(-r * 0.3, high * 0.9, -r * 0.2)
	_kits.brick.lathe(top, [Vector2(0.26, -0.3), Vector2(0.22, 0.65)], IslandBuilder.BRICK, 8)
	_kits.dressed.lathe(top + Vector3(0, 0.6, 0), [Vector2(0.24, 0), Vector2(0.32, 0.08), Vector2(0.32, 0.16), Vector2(0.0, 0.16)], STONE, 8)
	for k in 7:
		var a := _rng.randf() * TAU
		var up := _rng.randf_range(0.5, 1.3)
		var on := at + Vector3(cos(a) * cos(up) * r, sin(up) * high - 0.06, sin(a) * cos(up) * r)
		_b._put(_places, ["Flower_3_Group", "Grass_Common_Short", "Clover_1"][k % 3], on, 0.35 if k % 3 == 0 else 0.8, a)


## A crooked hut on stilts with a thatched roof.
func _hut(h: Dictionary) -> void:
	var up: float = h.get("high", 0.9)
	var straight := Transform3D(Basis(Vector3.UP, h.turn), _at(h.at))
	var t := straight * Transform3D(Basis(Vector3.BACK, h.get("lean", 0.1)), Vector3(0, up, 0))
	var kit: MeshKit = _kits.plank
	var half: float = h.span.x / 2 - 0.15
	for x: int in [-1, 1]:
		for z: int in [-1, 1]:
			kit.rod(straight * Vector3(x * half * 1.05, -0.05, z * half * 1.05), t * Vector3(x * half * 0.92, 0.1, z * half * 0.92), 0.1, WOOD.darkened(0.35))
			kit.rod(t * Vector3(x * half * 0.86, 0, z * half * 0.86), t * Vector3(x * half * 0.86, 1.5, z * half * 0.86), 0.09, WOOD.darkened(0.35))
	for k in 6:
		var x := -half + half * 2 * (k + 0.5) / 6
		_slab(kit, t * Vector3(x, 0, -half), t * Vector3(x, 0, half * 1.18), t.basis.x * (half / 6 - 0.012), 0.1, WOOD.lightened(0.08 * (k % 2)))
	var wall := half * 0.84
	for side in 4:
		var s := t * Transform3D(Basis(Vector3.UP, PI / 2 * side), Vector3.ZERO)
		for k in 5:
			var x := -wall + wall * 2 * (k + 0.5) / 5
			_slab(kit, s * Vector3(x, 0.04, wall), s * Vector3(x, 1.5, wall), s.basis.x * (wall / 5 - 0.008), 0.08, Color(h.get("paint", "b98a5e")).darkened(0.1 * ((k + side) % 2)))
		if side == 0:
			_slab(kit, s * Vector3(0.1, 0.05, wall + 0.05), s * Vector3(0.1, 1.15, wall + 0.05), s.basis.x * 0.3, 0.08, WOOD.darkened(0.35))
			_kits.dressed.rod(s * Vector3(0.28, 0.6, wall + 0.05), s * Vector3(0.28, 0.6, wall + 0.14), 0.035, IslandBuilder.BRASS)
		else:
			_slab(kit, s * Vector3(0, 0.55, wall + 0.03), s * Vector3(0, 1.1, wall + 0.03), s.basis.x * 0.3, 0.08, WOOD.darkened(0.35))
			_slab(_kits.light, s * Vector3(0, 0.62, wall + 0.05), s * Vector3(0, 1.03, wall + 0.05), s.basis.x * 0.22, 0.09, Color.WHITE)
	var straw := Color("ecdca0")
	var tip := t * Vector3(0.1, 2.75, 0)
	for side in 4:
		var s := t * Transform3D(Basis(Vector3.UP, PI / 2 * side), Vector3.ZERO)
		var a := s * Vector3(-half * 1.35, 1.32, half * 1.35)
		var b := s * Vector3(half * 1.35, 1.32, half * 1.35)
		for k in 4:
			var from := a.lerp(b, k / 4.0)
			var to := a.lerp(b, (k + 1) / 4.0)
			var mid := from.lerp(to, 0.5) - t.basis.y * 0.16
			var under := t.basis.y * -0.12
			_kits.cloth.tri(from, tip, mid, straw)
			_kits.cloth.tri(mid, tip, to, straw.darkened(0.1))
			_kits.cloth.tri(mid + under, tip + under * 2, from + under, straw.darkened(0.55))
			_kits.cloth.tri(to + under, tip + under * 2, mid + under, straw.darkened(0.55))
	for k in 4:
		var f := (k + 0.5) / 4
		_slab(kit, straight * Vector3(-0.22, up * f, half + 0.75 - 0.5 * f), straight * Vector3(0.42, up * f, half + 0.75 - 0.5 * f), straight.basis.z * 0.11, 0.06, WOOD.lightened(0.1))


## A natural arch of rock that one can walk under.
func _arch(a: Dictionary) -> void:
	var t := Transform3D(Basis(Vector3.UP, a.turn), _at(a.at))
	var path: Array = []
	for p: Vector3 in [Vector3(-2.2, -0.2, 0), Vector3(-2.1, 1.3, 0.1), Vector3(-1.7, 2.6, 0), Vector3(-0.7, 3.4, -0.1), Vector3(0.6, 3.5, 0), Vector3(1.6, 2.8, 0.1), Vector3(2.0, 1.4, 0), Vector3(2.2, -0.2, 0)]:
		path.append(t * p)
	_kits.dressed.tube(path, [1.0, 0.78, 0.7, 0.55, 0.62, 0.68, 0.74, 0.98], STONE.darkened(0.12), 8)
	for spot: Array in [[Vector3(-1.9, 2.9, 0.1), 0.3], [Vector3(1.8, 3.0, 0), 0.34], [Vector3(-2.7, -0.1, 0.6), 0.4], [Vector3(2.6, -0.1, -0.5), 0.44], [Vector3(0.2, 3.7, 0), 0.24]]:
		_b._put(_places, "Rock_Medium_1", t * spot[0], spot[1], spot[1] * 20)
	_b._put(_places, "Bush_Common_Flowers", t * Vector3(-0.8, 3.75, 0), 0.3, 1.0)
	_b._put(_places, "Fern_1", t * Vector3(0.9, 3.85, 0.1), 0.1, 2.0)


## Tall arches that once carried water. The bays in "gone" have fallen.
func _aqueduct(q: Dictionary) -> void:
	var kit: MeshKit = _kits.dressed
	var feet := _plot.piers_of(q)
	var way: Vector2 = (feet[1] - feet[0]).normalized()
	var bay := feet[0].distance_to(feet[1])
	var turn := way.angle()
	var gone: Array = q.get("gone", [])
	for k in feet.size():
		var last: bool = (k == 0 or k - 1 in gone) and (k == feet.size() - 1 or k in gone)
		var foot := _v(feet[k], _b.atlas.height(feet[k]))
		var rows := 4 if last else 7
		kit.box(foot - Vector3(0, 0.1, 0), Vector3(1.0, 0.4, 1.0), STONE.darkened(0.12), turn)
		for row in rows:
			kit.box(foot + Vector3(0, 0.26 + row * 0.36, 0), Vector3(0.74, 0.35, 0.74) * (1.0 - 0.012 * (row % 2)), _grey(), turn + (0.06 * _rng.randf_range(-1, 1) if last else 0.0))
		if k == feet.size() - 1 or k in gone:
			continue
		var top := foot.y + 0.26 + 7 * 0.36
		for a in 7:
			var f := PI * (a + 0.5) / 7
			var p := feet[k].lerp(feet[k + 1], 0.5) - way * cos(f) * (bay / 2 - 0.3)
			kit.box(_v(p, top - 0.35 + sin(f) * 0.85), Vector3(0.5, 0.42, 0.72), STONE.lightened(0.08 * (a % 2)), turn)
		for j in 4:
			var p := feet[k].lerp(feet[k + 1], (j + 0.5) / 4)
			kit.box(_v(p, top + 0.72), Vector3(bay / 4 - 0.02, 0.3, 0.9), _grey(), turn)
			for side: int in [-1, 1]:
				if _rng.randf() < 0.85:
					kit.box(_v(p + way.orthogonal() * side * 0.36, top + 1.0), Vector3(bay / 4 - 0.03, 0.28, 0.2), _grey().lightened(0.06), turn)
		if k % 2 == 0:
			_b._put(_places, "Fern_1", _v(feet[k].lerp(feet[k + 1], 0.3), top + 1.0), 0.09, k)


## A raft that is pulled along a rope from bank to bank.
func _ferry(f: Dictionary) -> void:
	var kit: MeshKit = _kits.plank
	var from := _at(f.from)
	var to := _at(f.to)
	for foot: Vector3 in [from, to]:
		kit.lathe(foot, [Vector2(0.17, -0.1), Vector2(0.14, 1.5), Vector2(0.2, 1.56), Vector2(0.0, 1.75)], WOOD.darkened(0.3), 8)
	var rope := Color("e0cda0")
	for k in 8:
		var a := from.lerp(to, k / 8.0) + Vector3(0, 1.4 - sin(PI * k / 8) * 0.22, 0)
		var b := from.lerp(to, (k + 1) / 8.0) + Vector3(0, 1.4 - sin(PI * (k + 1) / 8) * 0.22, 0)
		kit.rod(a, b, 0.035, rope, 5)
	var way := (to - from).normalized()
	var side := way.cross(Vector3.UP).normalized()
	# The raft goes as far as the water lets it.
	var ends: Array[float] = []
	for k in 101:
		var on := from.lerp(to, k / 100.0)
		if [-1.25, 1.25].all(func(d: float) -> bool: return _plot.wet(Vector2(on.x + way.x * d, on.z + way.z * d))):
			ends.append(k / 100.0)
	var mid := from.lerp(to, (ends[0] + ends[-1]) / 2)
	mid.y = _h - Plot.SUNK + 0.06
	_apart(Transform3D(Basis.IDENTITY, mid), {"kind": "travel", "speed": 0.35, "way": way * from.distance_to(to) * (ends[-1] - ends[0])}, _raft.bind(mid, way, side))


func _raft(mid: Vector3, way: Vector3, side: Vector3) -> void:
	var kit: MeshKit = _kits.plank
	for k in 7:
		var on := mid + way * (k - 3) * 0.32
		_slab(kit, on - side * 0.95, on + side * 0.95, way * 0.15, 0.16, WOOD.lightened(0.1 * (k % 2)))
	for x: int in [-1, 1]:
		var edge := mid + side * 0.88 * x
		for z: int in [-1, 1]:
			kit.rod(edge + way * z * 0.95, edge + way * z * 0.95 + Vector3(0, 0.8, 0), 0.055, WOOD.darkened(0.25))
		kit.rod(edge - way + Vector3(0, 0.72, 0), edge + way + Vector3(0, 0.72, 0), 0.045, WOOD.darkened(0.1))
	_b._put(_places, "Crate_Wooden", mid + side * 0.45 + Vector3(0, 0.12, 0), 0.5, 0.4)
	_b._put(_places, "Barrel", mid - side * 0.4 + way * 0.5 + Vector3(0, 0.08, 0), 0.5, 0.0)


## A wooden gate in a frame that holds water back. "high" is the ground it stands on.
func _sluice(s: Dictionary) -> void:
	var t := Transform3D(Basis(Vector3.UP, s.turn), _v(_plot.centre + s.at, _h + s.high))
	var half: float = s.wide / 2 + 0.3
	for x: int in [-1, 1]:
		_kits.dressed.box(t * Vector3(x * half, -0.1, 0), Vector3(0.4, 1.7, 0.5), _grey(), -s.turn)
		_kits.dressed.box(t * Vector3(x * half, 1.58, 0), Vector3(0.52, 0.14, 0.62), STONE.lightened(0.1), -s.turn)
	_kits.plank.box(t * Vector3(0, 1.32, 0), Vector3(half * 2, 0.24, 0.3), WOOD.darkened(0.3), -s.turn)
	for k in 4:
		var x := lerpf(-half + 0.3, half - 0.3, k / 3.0)
		_slab(_kits.plank, t * Vector3(x, 0.35, 0), t * Vector3(x, 1.3, 0), t.basis.x * (half / 4 - 0.03), 0.1, WOOD.lightened(0.08 * (k % 2)))
	_kits.dressed.torus(t * Vector3(0, 1.9, 0.12), t.basis.x * 0.34, Vector3.UP * 0.34, 0.05, Color("59626c"), 12, 5)
	for k in 3:
		var out := (t.basis.x * cos(PI * k / 3) + Vector3.UP * sin(PI * k / 3)) * 0.34
		_kits.dressed.rod(t * Vector3(0, 1.9, 0.12) - out, t * Vector3(0, 1.9, 0.12) + out, 0.03, Color("59626c"), 5)
	_kits.dressed.rod(t * Vector3(0, 1.4, 0.05), t * Vector3(0, 1.9, 0.05), 0.05, Color("59626c"))


## A wall of snow blocks to hide behind.
func _drift(line: Array) -> void:
	for k in line.size() - 1:
		var way: Vector2 = line[k + 1] - line[k]
		var n := maxi(1, roundi(way.length() / 0.62))
		for j in n:
			var foot := _at(line[k] + way * (j + 0.5) / n)
			var wide := way.length() / n - 0.03
			for row in 3 if j % 2 else 2:
				_kits.cloth.box(foot + Vector3(0, row * 0.38 - 0.05, 0), Vector3(wide, 0.38, 0.55 - row * 0.05), SNOW.darkened(0.05 * ((j + row) % 2)), way.angle())


## A waterfall that froze on a cliff. "way" points out of the rock.
func _icefall(f: Dictionary) -> void:
	var at: Vector2 = _plot.centre + f.at
	var way: Vector2 = f.way.normalized()
	var side := way.orthogonal()
	var kit: MeshKit = _kits.cloth
	var foot := _b.atlas.height(at + way * 0.8)
	var top: float = _h + f.high
	var n := roundi(f.wide / 0.34)
	for k in n:
		var on: Vector2 = at + side * ((k + 0.5) / n - 0.5) * f.wide
		var r := _rng.randf_range(0.2, 0.3)
		var short := k % 3 == 1
		var low := lerpf(foot, top, _rng.randf_range(0.25, 0.5)) if short else foot - 0.1
		var out := _rng.randf_range(0.3, 0.5)
		kit.tube([_v(on - way * 0.7, top + 0.02), _v(on - way * 0.1, top + 0.1), _v(on + way * out * 0.6, top - 0.25), _v(on + way * out * 0.8, lerpf(low, top, 0.45)), _v(on + way * out, low)],
				[r * 0.5, r, r * 0.9, r * 0.7, 0.0 if short else r * 1.4], [ICE, ICE.lightened(0.35), ICE.darkened(0.12)][k % 3], 7)
		if not short:
			kit.lathe(_v(on + way * (out + 0.15), foot), [Vector2(r * 1.9, -0.05), Vector2(r * 1.5, r * 0.8), Vector2(0.0, r * 1.2)], ICE.lightened(0.5), 8)


## A round house of snow blocks. Its door looks along "turn".
func _igloo(g: Dictionary) -> void:
	var t := Transform3D(Basis(Vector3.UP, g.turn), _at(g.at))
	var r: float = g.r
	var kit: MeshKit = _kits.cloth
	var n := 14
	for row in 5:
		var a := PI / 2 * row / 5
		var b := PI / 2 * (row + 1) / 5
		for k in n:
			var from := TAU * (k + 0.5 * (row % 2)) / n
			var to := from + TAU / n
			var spot := func(turn: float, up: float) -> Vector3: return t * Vector3(cos(turn) * cos(up) * r, sin(up) * r * 0.92, sin(turn) * cos(up) * r)
			kit.quad(spot.call(from, a), spot.call(to, a), spot.call(to, b), spot.call(from, b), SNOW.darkened([0.0, 0.07, 0.13][(k * 2 + row) % 3]))
	kit.rod(t * Vector3(0, 0.05, 0), t * Vector3(0, 0.05, r + 0.62), 0.74, SNOW.darkened(0.06), 12)
	kit.torus(t * Vector3(0, 0.05, r + 0.62), t.basis.x * 0.66, Vector3.UP * 0.66, 0.15, SNOW, 16, 6)
	_round(_kits.light, t * Vector3(0, 0.05, r + 0.64), t.basis.z, 0.6, Color.WHITE)


## Northern lights: a curtain that hangs in the sky.
func _aurora(a: Dictionary) -> void:
	var veil := SurfaceTool.new()
	veil.begin(Mesh.PRIMITIVE_TRIANGLES)
	var way: Vector2 = a.to - a.from
	var side := way.normalized().orthogonal()
	var n := 40
	for k in n + 1:
		var f := float(k) / n
		var p: Vector2 = _plot.centre + a.from + way * f + side * (sin(f * 9.0) * 1.3 + sin(f * 17.0 + 1.0) * 0.5)
		var fade := sin(PI * f) * (0.75 + 0.25 * sin(k * 1.7))
		var high: float = _h + a.high + sin(f * 6.0) * 0.6
		for step: Array in [[0.0, Color(0.35, 1.0, 0.65, 0.0)], [0.35, Color(0.35, 1.0, 0.65, 0.8)], [1.8, Color(0.3, 0.8, 0.95, 0.5)], [4.2, Color(0.75, 0.4, 1.0, 0.0)]]:
			var c: Color = step[1]
			c.a *= fade
			veil.set_color(c)
			veil.set_uv(Vector2(f, step[0]))
			veil.add_vertex(_v(p, high + step[0]))
		if k:
			for row in 3:
				var v := k * 4 + row
				for j: int in [v - 4, v, v + 1, v - 4, v + 1, v - 3]:
					veil.add_index(j)
	var m := MeshInstance3D.new()
	m.mesh = veil.commit()
	m.material_override = _b.mats[_plot.island].aurora
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(m)


## A ship with two masts, stuck in the ice.
func _ship(s: Dictionary) -> void:
	var t := Transform3D(Basis(Vector3.UP, s.turn) * Basis(Vector3.BACK, 0.09), _v(_plot.centre + s.at, _h - 0.1))
	var hull: MeshKit = _kits.cloth
	var wood: MeshKit = _kits.plank
	var paint := Color(s.get("paint", "8e4632"))
	var ribs: Array = []
	for k in 11:
		var f := k / 5.0 - 1.0
		var wide := 1.3 * pow(maxf(0.0, 1.0 - pow(maxf(f, 0.0), 2.2)), 0.7) * (1.0 - 0.3 * maxf(-f, 0.0))
		var rail := 1.55 + 0.75 * f * f
		ribs.append([Vector3(wide * 0.45, 0, f * 3.3), Vector3(wide * 0.95, 0.75, f * 3.5), Vector3(wide, rail - 0.35, f * 3.65), Vector3(wide * 1.02, rail, f * 3.7)])
	for k in 10:
		for side: int in [-1, 1]:
			var m := Vector3(side, 1, 1)
			for row in 3:
				var q: Array[Vector3] = [t * (ribs[k][row] * m), t * (ribs[k + 1][row] * m), t * (ribs[k + 1][row + 1] * m), t * (ribs[k][row + 1] * m)]
				if side < 0:
					q.reverse()
				hull.quad(q[0], q[1], q[2], q[3], [paint.darkened(0.25), paint, Color("f0dcae")][row])
				if row == 2:
					var gap := t.basis.x * -0.09 * side
					wood.quad(q[3] + gap, q[2] + gap, q[1] + gap, q[0] + gap, WOOD.darkened(0.2))
			wood.rod(t * (ribs[k][3] * m), t * (ribs[k + 1][3] * m), 0.07, WOOD.darkened(0.25), 6)
		var y := Vector3(1, 0, 1)
		var deck: Array[Vector3] = []
		for spot: Vector3 in [ribs[k][2] * y, ribs[k + 1][2] * y, ribs[k + 1][2] * Vector3(-1, 0, 1), ribs[k][2] * Vector3(-1, 0, 1)]:
			deck.append(t * (spot + Vector3(0, 1.22, 0)))
		wood.quad(deck[0], deck[1], deck[2], deck[3], WOOD.lightened(0.1 * (k % 2)))
	var back: Array[Vector3] = []
	for spot: Vector3 in [Vector3(-0.42, 0, -3.32), Vector3(0.42, 0, -3.32), Vector3(0.92, 2.3, -3.7), Vector3(-0.92, 2.3, -3.7)]:
		back.append(t * spot)
	hull.quad(back[0], back[1], back[2], back[3], paint)
	for x: float in [-0.4, 0.4]:
		_kits.light.box(t * Vector3(x, 1.25, -3.62), Vector3(0.42, 0.5, 0.3), Color.WHITE, -s.turn)
	wood.box(t * Vector3(0, 1.2, -2.5), Vector3(1.5, 0.95, 1.5), WOOD, -s.turn)
	wood.rod(t * Vector3(0, 2.0, 3.3), t * Vector3(0, 2.9, 5.0), 0.08, WOOD.darkened(0.2))
	for mast: Array in [[1.1, 6.6], [-1.2, 5.6]]:
		var z: float = mast[0]
		var tall: float = mast[1]
		wood.rod(t * Vector3(0, 1.1, z), t * Vector3(0, tall, z), 0.11, WOOD.darkened(0.25), 8)
		for yard: Array in [[0.55, 1.7], [0.82, 1.15]]:
			var on := Vector3(0, tall * yard[0] + 0.4, z + 0.13)
			var half: float = yard[1]
			wood.rod(t * (on - Vector3(half, 0, 0)), t * (on + Vector3(half, 0, 0)), 0.06, WOOD.darkened(0.25))
			var furled: Array = []
			for k in 7:
				furled.append(t * (on + Vector3(half * (k - 3) / 3.2, -0.12 - 0.05 * (k % 2), 0.04)))
			hull.tube(furled, [0.03, 0.13, 0.19, 0.15, 0.19, 0.13, 0.03], Color("fff4da"), 8)
		for x: int in [-1, 1]:
			for lean: float in [-0.5, 0.5]:
				wood.rod(t * Vector3(x * 1.25, 1.6, z + lean), t * Vector3(0, tall * 0.8, z), 0.025, Color("4a3a30"), 4)
		_flag(t * Vector3(0, tall - 0.1, z), 0.5, Color("d9483c"))
	for k in 9:
		var f := TAU * k / 9 + 0.2
		hull.tube([t * Vector3(cos(f) * 1.1, -0.2, sin(f) * 3.3), t * Vector3(cos(f) * 1.6, 0.45 + 0.2 * (k % 3), sin(f) * 4.1)], [0.42, 0.0], ICE.lightened(0.2 * (k % 2)), 5)


## A castle cut from ice, with its gate towards "turn".
func _castle(c: Dictionary) -> void:
	var t := Transform3D(Basis(Vector3.UP, c.turn), _at(c.at))
	var kit: MeshKit = _kits.cloth
	for tower: Array in [[-2.2, 0.35, 0.6, 2.5], [2.2, 0.35, 0.6, 2.9], [-1.15, -0.25, 0.62, 4.0], [1.15, -0.25, 0.62, 3.6], [0.0, -0.55, 0.85, 5.0]]:
		var foot := t * Vector3(tower[0], -0.05, tower[1])
		var r: float = tower[2]
		var tall: float = tower[3]
		kit.lathe(foot, [Vector2(r, 0.0), Vector2(r * 0.88, tall), Vector2(r * 1.14, tall + 0.16), Vector2(r * 1.14, tall + 0.36)], ICE.lightened(0.15), 6, false, c.turn)
		kit.lathe(foot, [Vector2(r * 1.2, tall + 0.34), Vector2(0.0, tall + 0.36 + r * 2.4)], Color("6fbfe4"), 6, false, c.turn)
		kit.lathe(foot, [Vector2(r * 0.62, tall + 0.42 + r * 1.12), Vector2(0.0, tall + 0.44 + r * 2.4)], SNOW, 6, false, c.turn)
		_kits.light.box(foot + t.basis.z * r * 0.74 + Vector3(0, tall * 0.68, 0), Vector3(0.22, 0.5, 0.16), Color.WHITE, -c.turn)
	for x: int in [-1, 1]:
		for k in 3:
			kit.box(t * Vector3(x * (0.78 + k * 0.36), -0.05, 0.42), Vector3(0.38, 1.55 if k % 2 else 1.8, 0.45), ICE.lightened(0.3 if k % 2 else 0.05), -c.turn)
	kit.box(t * Vector3(0, 1.5, 0.42), Vector3(1.5, 0.5, 0.5), ICE.lightened(0.3), -c.turn)
	kit.torus(t * Vector3(0, 0.75, 0.62), t.basis.x * 0.6, Vector3.UP * 0.7, 0.13, SNOW, 16, 6, 0.5)
	_kits.light.box(t * Vector3(0, 0.0, 0.42), Vector3(1.0, 1.3, 0.3), Color.WHITE, -c.turn, 0.8)


## A flat piece with any number of corners that looks towards "out".
func _face(kit: MeshKit, corners: Array, out: Vector3, c: Color) -> void:
	var q := corners.duplicate()
	if (q[2] - q[0]).cross(q[1] - q[0]).dot(out) < 0:
		q.reverse()
	for k in range(1, q.size() - 1):
		kit.tri(q[0], q[k], q[k + 1], c)


## A round floor of coloured glass between leads.
func _mosaic(m: Dictionary) -> void:
	var at := _at(m.at)
	var r: float = m.r
	_kits.dressed.lathe(at, [Vector2(r + 0.3, -0.05), Vector2(r + 0.3, 0.05), Vector2(r + 0.04, 0.05)], STONE.lightened(0.05), 32)
	_kits.dressed.lathe(at, [Vector2(r + 0.05, 0.02), Vector2(0.0, 0.02)], LEAD, 32)
	var turn: float = m.get("turn", 0.0)
	for ring: Array in [[0.0, 0.17, 8, 1], [0.2, 0.5, 8, 0], [0.53, 0.76, 16, 2], [0.79, 0.99, 24, 4]]:
		var n: int = ring[2]
		for k in n:
			var a: float = TAU * k / n + turn
			var b: float = TAU * (k + 1) / n + turn
			var gap: float = 0.03 / maxf(0.15, ring[1])
			var corners: Array = []
			var far: float = ring[1] * r
			for spot: Array in [[a + gap * 1.4, ring[0] * r], [a + gap, far], [(a + b) / 2, far * (1.03 if ring[2] < 16 else 1.0)], [b - gap, far], [b - gap * 1.4, ring[0] * r]]:
				corners.append(at + Vector3(cos(spot[0]) * spot[1], 0.045, sin(spot[0]) * spot[1]))
			_face(_kits.steam, corners, Vector3.UP, _b.glass(ring[3] + (k % 2 if n > 8 else k % 4 * 2)).lightened(0.12))


## Drifted sand with its crest off the middle.
func _dune(d: Dictionary) -> void:
	var at := _at(d.at) - Vector3(0, 0.04, 0)
	var r: float = d.r
	var lean := Vector3(cos(d.turn), 0, sin(d.turn)) * r * 0.36
	const RINGS := 8
	const N := 24
	var rows: Array = []
	for j in RINGS + 1:
		var f := 1.0 - float(j) / RINGS
		var slope: float = d.high * 0.5 * PI * sin(PI * minf(f * 1.1, 1.0)) / r
		var row: Array = []
		for k in N:
			var a := TAU * k / N
			var out := Vector3(cos(a), 0, sin(a))
			var tall: float = d.high * (0.5 + 0.5 * cos(PI * f))
			row.append([at + out * r * f * (1.0 + 0.09 * sin(a * 2 + d.turn)) + lean * (1.0 - f) + Vector3(0, tall, 0), (out * slope + Vector3.UP).normalized()])
		rows.append(row)
	for j in RINGS:
		for k in N:
			for c: Array in [[j, k], [j, k + 1], [j + 1, k + 1], [j, k], [j + 1, k + 1], [j + 1, k]]:
				var v: Array = rows[c[0]][c[1] % N]
				_grass.point(v[0], v[1], Color.WHITE)


## An iron pot that hangs between two posts and pours molten glass into a basin in front of it.
func _crucible(c: Dictionary) -> void:
	var t := Transform3D(Basis(Vector3.UP, c.turn), _at(c.at))
	var kit: MeshKit = _kits.dressed
	kit.box(t.origin - Vector3(0, 0.05, 0), Vector3(2.5, 0.2, 1.5), STONE.darkened(0.15), -c.turn)
	for x: int in [-1, 1]:
		for z: int in [-1, 1]:
			_kits.plank.rod(t * Vector3(x * 1.05, 0.1, z * 0.6), t * Vector3(x * 1.05, 2.5, 0), 0.1, WOOD.darkened(0.3))
	kit.rod(t * Vector3(-1.3, 2.4, 0), t * Vector3(1.3, 2.4, 0), 0.09, LEAD, 8)
	var way := Vector3(0, cos(1.05), sin(1.05))
	var pot: Array = []
	for f: float in [-0.95, -0.9, -0.55, 0.1, 0.62, 0.66]:
		pot.append(t * (Vector3(0, 2.3, 0) + way * f))
	kit.tube(pot, [0.0, 0.42, 0.68, 0.78, 0.8, 0.62], LEAD, 14)
	_round(_kits.light, pot[5] + t.basis * way * -0.02, t.basis * way, 0.64, Color.WHITE)
	var was := _kind
	_kind = 0.75
	var rows: Array = []
	for drop: Array in [[0.42, 2.42], [0.86, 2.3], [1.2, 1.85], [1.4, 1.1], [1.5, 0.2]]:
		rows.append([t * Vector3(0, drop[1], drop[0]), t.basis.x * -0.24, 1.0, 0.0])
	_ribbon(rows)
	var middle: Vector2 = c.at + Vector2(0, 1.55).rotated(-c.turn)
	_pool({"at": middle, "r": 1.0})
	_kind = was


## A bare stone rib over the way, with a disc of glass under its point.
func _rib(g: Dictionary) -> void:
	var t := Transform3D(Basis(Vector3.UP, g.turn), _at(g.at))
	var kit: MeshKit = _kits.dressed
	var half: float = g.half
	var spring: float = g.high * 0.42
	for x: int in [-1, 1]:
		var path: Array = [t * Vector3(x * half, 0.5, 0), t * Vector3(x * half, spring, 0)]
		for k in range(1, 9):
			var a := deg_to_rad(60.0) * k / 8
			path.append(t * Vector3(x * half * (2.0 * cos(a) - 1.0), spring + (g.high - spring) * sin(a) / sin(deg_to_rad(60.0)), 0))
		kit.tube(path, [0.26, 0.24, 0.23, 0.22, 0.21, 0.2, 0.2, 0.2, 0.2, 0.2], STONE.lightened(0.08), 8)
		kit.box(t * Vector3(x * half, -0.05, 0), Vector3(0.95, 0.3, 0.95), STONE.darkened(0.08), -g.turn)
		kit.box(t * Vector3(x * half, 0.25, 0), Vector3(0.72, 0.4, 0.72), STONE, -g.turn, 0.85)
		kit.box(t * Vector3(x * half, spring - 0.1, 0), Vector3(0.66, 0.24, 0.66), STONE.lightened(0.14), -g.turn)
		kit.lathe(t * Vector3(x * (half + 0.12), spring + 0.12, 0), [Vector2(0.2, 0), Vector2(0.17, 0.9), Vector2(0.27, 0.95), Vector2(0.0, 1.7)], STONE.lightened(0.05), 4, false, PI / 4 - g.turn)
	var hub := t * Vector3(0, g.high - 1.05, 0)
	kit.torus(hub, t.basis.x * 0.52, Vector3.UP * 0.52, 0.09, STONE.lightened(0.14), 18, 6)
	for z: int in [-1, 1]:
		for k in 6:
			var a := TAU * k / 6
			var b := TAU * (k + 1) / 6
			_face(_kits.steam, [hub + t.basis.z * z * 0.03, hub + (t.basis.x * cos(a) + Vector3.UP * sin(a)) * 0.5, hub + (t.basis.x * cos(b) + Vector3.UP * sin(b)) * 0.5], t.basis.z * z, _b.glass(k + int(g.get("shade", 0))))


## Leaded panes in a frame, seen from both sides. "x" is half its width, and it stands on "foot".
func _leaded(foot: Vector3, x: Vector3, tall: float, cols: int, rows: int, shade: int) -> void:
	var out := x.cross(Vector3.UP).normalized()
	var up := Vector3(0, tall, 0)
	for edge: Array in [[-x, -x + up], [x, x + up], [-x, x], [-x + up, x + up]]:
		_kits.dressed.rod(foot + edge[0], foot + edge[1], 0.055, LEAD, 6)
	for c in cols:
		for r in rows:
			var a := x * (2.0 * (c + 0.06) / cols - 1.0)
			var b := x * (2.0 * (c + 0.94) / cols - 1.0)
			var low := up * ((r + 0.04) / rows)
			var high := up * ((r + 0.96) / rows)
			var tone: Color = _b.glass(shade + c * 3 + r * 2 + (c * r) % 2)
			for side: int in [-1, 1]:
				var gap := out * side * 0.02
				_face(_kits.steam, [foot + a + low + gap, foot + b + low + gap, foot + b + high + gap, foot + a + high + gap], out * side, tone)
	for c in range(1, cols):
		var on := foot + x * (2.0 * c / cols - 1.0)
		_kits.dressed.rod(on, on + up, 0.03, LEAD, 5)
	for r in range(1, rows):
		_kits.dressed.rod(foot - x + up * r / rows, foot + x + up * r / rows, 0.03, LEAD, 5)


## A folding screen of leaded glass.
func _screen(s: Dictionary) -> void:
	var t := Transform3D(Basis(Vector3.UP, s.turn), _at(s.at))
	var n: int = s.get("n", 5)
	for k in n:
		var a := t * Vector3(s.span.x * (float(k) / n - 0.5), 0.12, s.span.y * (0.35 if k % 2 else -0.35))
		var b := t * Vector3(s.span.x * (float(k + 1) / n - 0.5), 0.12, s.span.y * (-0.35 if k % 2 else 0.35))
		_leaded((a + b) / 2, (b - a) / 2 * 0.97, 2.3 + 0.3 * (1 - absi(k * 2 - n + 1) / float(n)), 2, 4, k * 2 + int(s.get("shade", 0)))


## A great round window that is still being glazed, in a cage of poles.
func _rosette(w: Dictionary) -> void:
	var t := Transform3D(Basis(Vector3.UP, w.turn), _at(w.at))
	var kit: MeshKit = _kits.dressed
	var r: float = w.r
	var hub := t * Vector3(0, r + 0.75, 0)
	var x := t.basis.x
	var out := t.basis.z
	kit.box(t.origin - Vector3(0, 0.05, 0), Vector3(r * 1.5, 0.5, 1.0), STONE.darkened(0.08), -w.turn)
	kit.box(t.origin + Vector3(0, 0.45, 0), Vector3(r * 1.0, 0.45, 0.7), STONE, -w.turn)
	kit.torus(hub, x * r, Vector3.UP * r, 0.24, STONE.lightened(0.1), 36, 8)
	kit.torus(hub, x * r * 0.3, Vector3.UP * r * 0.3, 0.12, STONE.lightened(0.14), 18, 6)
	for k in 12:
		var a := TAU * k / 12
		var b := TAU * (k + 1) / 12
		var ray := x * cos(a) + Vector3.UP * sin(a)
		kit.rod(hub + ray * r * 0.3, hub + ray * r, 0.085, STONE.lightened(0.06), 6)
		for ring: Array in [[0.33, 0.62, 0], [0.65, 0.97, 3]]:
			if k in w.gone and ring[2]:
				continue
			for z: int in [-1, 1]:
				var corners: Array = []
				for spot: Array in [[a, ring[0]], [a, ring[1]], [(a + b) / 2, ring[1]], [b, ring[1]], [b, ring[0]]]:
					corners.append(hub + (x * cos(spot[0]) + Vector3.UP * sin(spot[0])) * r * spot[1] + out * z * 0.03)
				_face(_kits.steam, corners, out * z, _b.glass(ring[2] + k % 3 * 2 + ring[2] * (k % 2)))
		kit.rod(hub + ray * r * 0.635, hub + (x * cos(b) + Vector3.UP * sin(b)) * r * 0.635, 0.04, LEAD, 5)
	for z: int in [-1, 1]:
		_round(_kits.light, hub + out * z * 0.03, out * z, r * 0.29, Color.WHITE)
	var wood: MeshKit = _kits.plank
	var tall := r * 2 + 1.5
	for side: int in [-1, 1]:
		for z: float in [-0.75, 0.75]:
			wood.rod(t * Vector3(side * (r + 0.55), -0.05, z), t * Vector3(side * (r + 0.55), tall, z), 0.07, WOOD.darkened(0.2))
		for level: float in [0.36, 0.72]:
			_slab(wood, t * Vector3(side * (r + 1.0), tall * level, 0), t * Vector3(side * (r * 0.9 if level > 0.5 else r + 0.2), tall * level, 0), out * 0.75, 0.08, WOOD.lightened(0.08))
			wood.rod(t * Vector3(side * (r + 0.55), tall * level + 0.55, 0.75), t * Vector3(side * (r + 0.55), tall * level + 0.55, -0.75), 0.04, WOOD)
	for z: float in [-0.75, 0.75]:
		wood.rod(t * Vector3(-r - 0.75, tall - 0.15, z), t * Vector3(r + 0.75, tall - 0.15, z), 0.07, WOOD.darkened(0.1))
	for step in 9:
		wood.rod(t * Vector3(r + 0.8, step * 0.33 + 0.2, 0.95 - step * 0.02), t * Vector3(r + 1.25, step * 0.33 + 0.2, 0.95 - step * 0.02), 0.035, WOOD.lightened(0.1))
	for side: float in [0.8, 1.25]:
		wood.rod(t * Vector3(r + side, -0.05, 1.0), t * Vector3(r + side, 3.3, 0.76), 0.045, WOOD.lightened(0.1))


## A drawing board on legs, with the plan of a window pinned to it.
func _easel(e: Dictionary) -> void:
	var t := Transform3D(Basis(Vector3.UP, e.turn), _at(e.at))
	var wood: MeshKit = _kits.plank
	var half: float = e.span.x / 2 - 0.15
	var tall := half * 1.5
	for x: int in [-1, 1]:
		wood.rod(t * Vector3(x * half * 0.8, -0.05, 0.62), t * Vector3(x * half * 0.55, tall + 1.2, -0.35), 0.09, WOOD.darkened(0.25))
	wood.rod(t * Vector3(0, -0.05, -0.75), t * Vector3(0, tall + 1.0, -0.4), 0.09, WOOD.darkened(0.35))
	var board := t * Transform3D(Basis(Vector3.RIGHT, -0.28), Vector3(0, 0.75, 0.48))
	var up := board.basis.y
	_slab(wood, board * Vector3(-half, tall / 2, 0), board * Vector3(half, tall / 2, 0), up * tall / 2, 0.12, WOOD.lightened(0.1))
	wood.rod(board * Vector3(-half, -0.02, 0.14), board * Vector3(half, -0.02, 0.14), 0.08, WOOD.darkened(0.2))
	var sheet := func(x: float, y: float, z := 0.075) -> Vector3: return board * Vector3(x * half, y * tall, z)
	_face(_kits.steam, [sheet.call(-0.92, 0.07), sheet.call(0.92, 0.07), sheet.call(0.92, 0.94), sheet.call(-0.92, 0.94)], board.basis.z, Color("efe2c4"))
	var last: Vector3
	for k in 15:
		var v := 1.0 - absf(k / 7.0 - 1.0)
		var on: Vector3 = sheet.call(-0.12 + IslandBuilder.arch(v) * (-0.42 if k < 7 else 0.42), 0.14 + v * 0.72, 0.09)
		if k:
			_kits.dressed.rod(last, on, 0.022, Color("38445a"), 4)
		last = on
	_kits.dressed.rod(sheet.call(-0.54, 0.14, 0.09), sheet.call(0.3, 0.14, 0.09), 0.022, Color("38445a"), 4)
	for k in 9:
		var x := -0.46 + 0.24 * (k % 3)
		var y := 0.18 + 0.155 * (k / 3)
		_face(_kits.steam, [sheet.call(x, y, 0.085), sheet.call(x + 0.2, y, 0.085), sheet.call(x + 0.2, y + 0.13, 0.085), sheet.call(x, y + 0.13, 0.085)], board.basis.z, _b.glass(k * 2 + k / 3) if k != 5 else Color("efe2c4"))
	for k in 4:
		_kits.dressed.rod(sheet.call(0.42, 0.3 + k * 0.13, 0.09), sheet.call(0.8 - 0.1 * (k % 2), 0.3 + k * 0.13, 0.09), 0.018, Color("38445a"), 4)


## A board from "a" to "b". "side" is half its width as a vector.
func _slab(kit: MeshKit, a: Vector3, b: Vector3, side: Vector3, thick: float, c: Color) -> void:
	var up := (b - a).cross(side).normalized() * thick / 2
	var along := b - a
	var mid := (a + b) / 2
	for face: Array in [[up, side, along / 2], [side, along / 2, up], [along / 2, up, side]]:
		for way: int in [-1, 1]:
			var at: Vector3 = mid + face[0] * way
			var q: Array[Vector3] = [at - face[1] - face[2], at + face[1] - face[2], at + face[1] + face[2], at - face[1] + face[2]]
			if (q[2] - q[0]).cross(q[1] - q[0]).dot(face[0] * way) < 0:
				q.reverse()
			kit.quad(q[0], q[1], q[2], q[3], c)


## Turned like a lathe, but every segment has the other colour.
func _striped(at: Vector3, outline: Array, n: int, a: Color, b: Color) -> void:
	for k in n:
		var from := Vector3(cos(TAU * k / n), 0, sin(TAU * k / n))
		var to := Vector3(cos(TAU * (k + 1) / n), 0, sin(TAU * (k + 1) / n))
		for j in outline.size() - 1:
			var low: Vector2 = outline[j]
			var high: Vector2 = outline[j + 1]
			_kits.cloth.quad(at + from * low.x + Vector3(0, low.y, 0), at + to * low.x + Vector3(0, low.y, 0), at + to * high.x + Vector3(0, high.y, 0), at + from * high.x + Vector3(0, high.y, 0), a if k % 2 else b)


func _flag(at: Vector3, tall: float, c: Color) -> void:
	_kits.plank.rod(at, at + Vector3(0, tall, 0), 0.035, WOOD.darkened(0.2), 5)
	var top := at + Vector3(0.03, tall - 0.03, 0)
	for k in 6:
		for z: int in [-1, 1]:
			var gap := Vector3(0, 0, 0.012 * z)
			var q: Array = []
			for c1: Vector2 in [Vector2(k, 0), Vector2(k + 1, 0), Vector2(k + 1, 1), Vector2(k, 1)]:
				q.append([top + gap + Vector3(c1.x * 0.11, -0.3 * c1.y - 0.05 * c1.x * (0.2 - c1.y * 0.2), 0), c1.x * 0.11])
			for j: int in [0, 1, 2, 0, 2, 3] if z > 0 else [2, 1, 0, 3, 2, 0]:
				_kits.flag.point(q[j][0], Vector3(0, 0, z), c, Vector2(q[j][1], at.x * 3.0))


## A wooden wheel that turns about the x of "t", with boards between its two rims.
func _drum(t: Transform3D, r: float, wide: float, boards: int) -> void:
	var kit: MeshKit = _kits.plank
	for x: int in [-1, 1]:
		var hub := t * Vector3(x * wide / 2, 0, 0)
		kit.torus(hub, t.basis.y * r, t.basis.z * r, 0.07, WOOD.darkened(0.15), 16, 5)
		for k in 4:
			var out := (t.basis.y * cos(PI * k / 4) + t.basis.z * sin(PI * k / 4)) * r
			kit.rod(hub - out, hub + out, 0.05, WOOD.darkened(0.25))
	kit.rod(t * Vector3(-wide / 2 - 0.35, 0, 0), t * Vector3(wide / 2 + 0.35, 0, 0), 0.11, WOOD.darkened(0.4), 8)
	for k in boards:
		var out := t.basis.y * cos(TAU * k / boards) + t.basis.z * sin(TAU * k / boards)
		_slab(kit, t * Vector3(-wide / 2, 0, 0) + out * r, t * Vector3(wide / 2, 0, 0) + out * r, out * 0.2, 0.05, WOOD.lightened(0.05 * (k % 2)))


## A mill wheel in the stream. Its axle rests on two trestles.
func _wheel(w: Dictionary) -> void:
	var t := Transform3D(Basis(Vector3.UP, w.turn), _v(_plot.centre + w.at, _h + w.r * 0.78))
	# It turns the way the stream runs.
	var speed := 0.7
	if not _plot.stream.is_empty():
		var near := 0
		for k in _plot.stream.size():
			var on := Vector2(_plot.stream[k].x, _plot.stream[k].y)
			if on.distance_to(_plot.centre + w.at) < Vector2(_plot.stream[near].x, _plot.stream[near].y).distance_to(_plot.centre + w.at):
				near = k
		speed *= signf(_v(_plot.across(near).orthogonal(), 0).dot(t.basis.z))
	_apart(t, {"kind": "turn", "axis": Vector3.RIGHT, "speed": speed}, _drum.bind(t, w.r, 0.7, 12))
	for x: int in [-1, 1]:
		for z: int in [-1, 1]:
			_kits.plank.rod(t * Vector3(x * 0.62, 0, 0), t * Vector3(x * 0.66, -w.r * 0.78 - 0.3, z * 0.5), 0.08, WOOD.darkened(0.35))


## A market hall: a slate roof on pillars, with tables of goods below and a clock on top.
func _hall(h: Dictionary) -> void:
	var t := Transform3D(Basis(Vector3.UP, h.turn), _at(h.at))
	var kit: MeshKit = _kits.dressed
	var turn: float = -h.turn
	var half: Vector2 = h.span / 2
	kit.box(t.origin - Vector3(0, 0.05, 0), Vector3(half.x * 2, 0.22, half.y * 2), STONE.darkened(0.05), turn)
	var n := roundi(half.x * 2 / 1.5)
	for z: int in [-1, 1]:
		for k in n + 1:
			var foot := t * Vector3(lerpf(-half.x + 0.3, half.x - 0.3, float(k) / n), 0.15, z * (half.y - 0.3))
			kit.lathe(foot, [Vector2(0.24, 0), Vector2(0.24, 0.2), Vector2(0.15, 0.3), Vector2(0.14, 1.8), Vector2(0.26, 2.0)], STONE.lightened(0.08), 8)
		_kits.plank.box(t * Vector3(0, 2.12, z * (half.y - 0.3)), Vector3(half.x * 2, 0.24, 0.3), WOOD.darkened(0.2), turn)
	for x: int in [-1, 1]:
		_kits.plank.box(t * Vector3(x * (half.x - 0.3), 2.12, 0), Vector3(0.3, 0.24, half.y * 2 - 0.4), WOOD.darkened(0.2), turn)
	var front := t * Vector3(-half.x - 0.08, 2.3, 0)
	var back := t * Vector3(half.x + 0.08, 2.3, 0)
	_ridge(front, back, half.y + 0.3, 1.35)
	for end: Array in [[-1, half.x - 0.05], [1, half.x - 0.05]]:
		var x: float = end[0] * end[1]
		var q: Array[Vector3] = [t * Vector3(x, 2.3, -half.y * end[0]), t * Vector3(x, 3.6, 0), t * Vector3(x, 2.3, half.y * end[0])]
		_kits.brick.tri(q[2], q[1], q[0], IslandBuilder.BRICK)
	for k in n:
		var at := t * Vector3(lerpf(-half.x + 0.3, half.x - 0.3, (k + 0.5) / n), 0.17, half.y * 0.35)
		_kits.plank.box(at, Vector3(1.05, 0.55, 0.6), WOOD.darkened(0.1 * (k % 2)), turn)
		for j in 5:
			_kits.cloth.lathe(at + Vector3((j - 2) * 0.19, 0.6, 0.12 * (j % 2)).rotated(Vector3.UP, h.turn), [Vector2(0.0, -0.07), Vector2(0.1, 0.0), Vector2(0.08, 0.1), Vector2(0.0, 0.14)], [Color("e8412e"), Color("f0b43c"), Color("7fb84a"), Color("b8479a")][(j + k) % 4], 6)
	var top := t * Vector3(0, 3.3, 0)
	_kits.brick.box(top, Vector3(0.95, 1.5, 0.95), IslandBuilder.BRICK, turn)
	kit.box(top + Vector3(0, 1.46, 0), Vector3(1.12, 0.12, 1.12), STONE.lightened(0.1), turn)
	_kits.slate.lathe(top + Vector3(0, 1.56, 0), [Vector2(0.86, 0), Vector2(0.4, 0.7), Vector2(0.03, 1.5)], SLATE, 4, false, PI / 4 + turn)
	var face := t * Vector3(0, 4.25, 0.49)
	var out := t.basis.z
	kit.rod(face - out * 0.05, face + out * 0.03, 0.4, IslandBuilder.BRASS, 14)
	_round(_kits.cloth, face + out * 0.035, out, 0.34, Color("fff8ea"))
	_slab(_kits.dressed, face + out * 0.06, face + out * 0.06 + Vector3(0, 0.26, 0), t.basis.x * 0.02, 0.02, Color("20262e"))
	_slab(_kits.dressed, face + out * 0.06, face + out * 0.06 + t.basis.x * 0.18, Vector3(0, 0.02, 0), 0.02, Color("20262e"))


## A flat disc that faces "out".
func _round(kit: MeshKit, at: Vector3, out: Vector3, r: float, c: Color, n := 14) -> void:
	var u := out.cross(Vector3.UP if absf(out.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := u.cross(out)
	for k in n:
		kit.tri(at, at + (u * cos(TAU * k / n) + v * sin(TAU * k / n)) * r, at + (u * cos(TAU * (k + 1) / n) + v * sin(TAU * (k + 1) / n)) * r, c)


## An open smithy with a fire under a wide chimney.
func _forge(f: Dictionary) -> void:
	var t := Transform3D(Basis(Vector3.UP, f.turn), _at(f.at))
	var turn: float = -f.turn
	var half: Vector2 = f.span / 2
	_kits.dressed.box(t.origin - Vector3(0, 0.05, 0), Vector3(half.x * 2, 0.14, half.y * 2), STONE.darkened(0.15), turn)
	_kits.brick.box(t * Vector3(0, 0, -half.y + 0.15), Vector3(half.x * 2, 2.1, 0.3), IslandBuilder.BRICK, turn)
	for x: int in [-1, 1]:
		_kits.brick.box(t * Vector3(x * (half.x - 0.15), 0, -half.y * 0.45), Vector3(0.3, 2.1, half.y * 1.1), IslandBuilder.BRICK, turn)
		_kits.plank.rod(t * Vector3(x * (half.x - 0.15), 0, half.y - 0.15), t * Vector3(x * (half.x - 0.15), 2.05, half.y - 0.15), 0.1, WOOD.darkened(0.3))
	_ridge(t * Vector3(-half.x - 0.08, 2.05, 0), t * Vector3(half.x + 0.08, 2.05, 0), half.y + 0.25, 1.0)
	_kits.dressed.box(t * Vector3(-0.5, 0, -half.y + 0.75), Vector3(1.25, 0.75, 0.9), STONE.darkened(0.2), turn)
	_kits.light.box(t * Vector3(-0.5, 0.74, -half.y + 0.75), Vector3(0.85, 0.16, 0.6), Color.WHITE, turn, 0.7)
	_kits.light.box(t * Vector3(-0.5, 0.86, -half.y + 0.75), Vector3(0.4, 0.4, 0.3), Color.WHITE, turn + 0.5, 0.3)
	_kits.brick.box(t * Vector3(-0.5, 1.6, -half.y + 0.45), Vector3(0.9, 2.9, 0.8), IslandBuilder.BRICK, turn, 0.8)
	_kits.dressed.box(t * Vector3(-0.5, 4.45, -half.y + 0.45), Vector3(0.92, 0.16, 0.84), STONE.lightened(0.05), turn)
	_kits.light.box(t * Vector3(-0.5, 4.56, -half.y + 0.45), Vector3(0.4, 0.1, 0.35), Color.WHITE, turn)
	_b._prop(_kits, _places, {"kind": "anvil", "at": _plot.centre + f.at + Vector2(0.6, 0.35).rotated(turn), "size": 0.9, "turn": f.turn + 0.3}, _plot.island, _rng)


## A crane of beams with a wheel to walk in. A block of stone hangs from it.
func _crane(c: Dictionary) -> void:
	var t := Transform3D(Basis(Vector3.UP, c.turn), _at(c.at))
	var kit: MeshKit = _kits.plank
	var dark := WOOD.darkened(0.25)
	kit.rod(t * Vector3(0, -0.05, 0), t * Vector3(0, 4.6, 0), 0.17, dark, 8)
	for k in 4:
		var out := Vector3(cos(PI / 2 * k + PI / 4), 0, sin(PI / 2 * k + PI / 4)) * 1.15
		kit.rod(t * out, t * Vector3(0, 1.7, 0), 0.09, dark)
		kit.rod(t * out, t * -out, 0.09, dark)
	kit.rod(t * Vector3(-1.1, 3.4, 0), t * Vector3(3.0, 5.6, 0), 0.13, WOOD, 8)
	kit.rod(t * Vector3(0, 2.6, 0), t * Vector3(1.5, 4.75, 0), 0.08, dark)
	_drum(Transform3D(t.basis.rotated(Vector3.UP, PI / 2), t * Vector3(-0.75, 1.2, 0)), 1.0, 0.6, 10)
	var tip := t * Vector3(3.0, 5.55, 0)
	var hook := t * Vector3(3.0, 2.5, 0)
	kit.rod(t * Vector3(-0.75, 2.2, 0), t * Vector3(-1.0, 3.45, 0), 0.03, Color("d8c398"), 5)
	kit.rod(t * Vector3(-1.0, 3.5, 0), tip, 0.03, Color("d8c398"), 5)
	_apart(Transform3D(t.basis, tip), {"kind": "rock", "size": 0.045, "phase": t.origin.x}, func() -> void:
		_kits.plank.rod(tip, hook, 0.03, Color("d8c398"), 5)
		_kits.dressed.box(hook - Vector3(0, 0.85, 0), Vector3(0.75, 0.5, 0.55), STONE.lightened(0.1), 0.4)
		for x: int in [-1, 1]:
			_kits.plank.rod(hook, hook + Vector3(x * 0.33, -0.36, 0).rotated(Vector3.UP, -0.4), 0.025, Color("d8c398"), 5))


## A round tower that is still being built, in a cage of poles and planks.
func _scaffold(s: Dictionary) -> void:
	var at := _at(s.at)
	var r: float = s.r
	var tall: float = s.tall
	_kits.dressed.lathe(at, [Vector2(r * 1.15, -0.05), Vector2(r * 1.15, 0.3), Vector2(r, 0.4)], STONE.darkened(0.1), 14)
	_kits.brick.lathe(at, [Vector2(r, 0.3), Vector2(r * 0.96, tall)], IslandBuilder.BRICK, 14)
	_kits.brick.lathe(at, [Vector2(r * 0.96, tall), Vector2(r * 0.7, tall)], IslandBuilder.BRICK.darkened(0.2), 14)
	_kits.dressed.lathe(at, [Vector2(r * 0.7, tall), Vector2(r * 0.7, tall - 0.6), Vector2(0.0, tall - 0.6)], Color("3a3f48"), 14)
	for k in 9:
		var a := TAU * k / 14
		for row in [2, 2, 3, 3, 2, 1, 1, 0, 1][k]:
			_kits.dressed.box(at + Vector3(cos(a) * r * 0.83, tall + row * 0.26, sin(a) * r * 0.83), Vector3(r * 0.27, 0.25, r * 0.4), _grey().lightened(0.1), a)
	var kit: MeshKit = _kits.plank
	var far := r + 0.65
	for k in 8:
		var a := Vector3(cos(TAU * k / 8), 0, sin(TAU * k / 8)) * far
		var b := Vector3(cos(TAU * (k + 1) / 8), 0, sin(TAU * (k + 1) / 8)) * far
		kit.rod(at + a, at + a + Vector3(0, tall + 0.9, 0), 0.06, WOOD.darkened(0.2))
		for level in 2:
			var y := tall * (0.45 if level == 0 else 0.85)
			_slab(kit, at + a * 0.86 + Vector3(0, y, 0), at + b * 0.86 + Vector3(0, y, 0), a.lerp(b, 0.5).normalized() * 0.24, 0.07, WOOD.lightened(0.05 * ((k + level) % 2)))
			kit.rod(at + a + Vector3(0, y + 0.5, 0), at + b + Vector3(0, y + 0.5, 0), 0.04, WOOD)
		if k % 2 == 0:
			kit.rod(at + a, at + b + Vector3(0, tall * 0.45, 0), 0.04, WOOD.darkened(0.1))


## A line between two poles, with lanterns or little flags on it.
func _garland(g: Dictionary) -> void:
	var from := _at(g.from)
	var to := _at(g.to)
	var tall: float = g.get("high", 3.2)
	var colours := [Color("e8583c"), Color("f2bf45"), Color("4aa39a"), Color("d76a9c"), Color("5f7fd0")]
	for foot: Vector3 in [from, to]:
		_kits.plank.lathe(foot, [Vector2(0.12, -0.05), Vector2(0.07, 0.3), Vector2(0.045, tall + 0.1)], WOOD.darkened(0.1), 7)
		_kits.dressed.lathe(foot + Vector3(0, tall + 0.08, 0), [Vector2(0.05, 0), Vector2(0.11, 0.1), Vector2(0.0, 0.24)], IslandBuilder.BRASS, 7)
	var n := roundi(from.distance_to(to) / (0.95 if g.kind == "lamps" else 0.42))
	var line := func(f: float) -> Vector3: return from.lerp(to, f) + Vector3(0, tall - sin(PI * f) * from.distance_to(to) * 0.09, 0)
	for k in n:
		_kits.dressed.rod(line.call(float(k) / n), line.call((k + 1.0) / n), 0.018, Color("4a4038"), 4)
		var on: Vector3 = line.call((k + 0.5) / n)
		if g.kind == "lamps":
			var c: Color = [Color("e8583c"), Color("ffd27a"), Color("f2923c"), Color("fff0d0")][k % 4]
			_kits.light.lathe(on - Vector3(0, 0.42, 0), [Vector2(0.09, 0.0), Vector2(0.19, 0.12), Vector2(0.19, 0.24), Vector2(0.09, 0.36)], c.lightened(0.45), 8)
			for y: float in [-0.46, -0.08]:
				_kits.dressed.lathe(on + Vector3(0, y, 0), [Vector2(0.0, 0.0), Vector2(0.11, 0.0), Vector2(0.11, 0.06), Vector2(0.0, 0.07)], c.darkened(0.45), 8)
		else:
			var way := (to - from).normalized() * 0.15
			var out := way.cross(Vector3.UP).normalized() * 0.025
			var tip := on - Vector3(0, 0.38, 0)
			for side: int in [-1, 1]:
				# Only the tip is away from the line and flutters.
				for c: Array in [[on - way, 0.0], [on + way, 0.0], [tip, 0.5]] if side > 0 else [[on + way, 0.0], [on - way, 0.0], [tip, 0.5]]:
					_kits.flag.point(c[0] + out * side, out.normalized() * side, colours[k % 5], Vector2(c[1], k * 0.9))


## A round striped tent. Its door looks along "turn".
func _tent(e: Dictionary) -> void:
	var at := _at(e.at)
	var r: float = e.r
	var a := Color(e.cloth)
	var b := Color("fff4de")
	var wall := r * 0.35 + 0.95
	_striped(at, [Vector2(r, -0.05), Vector2(r * 0.95, wall)], 14, a, b)
	_striped(at, [Vector2(r * 1.14, wall - 0.3), Vector2(r * 1.12, wall), Vector2(r * 0.5, wall + r * 0.62), Vector2(0.05, wall + r * 1.25)], 14, b, a)
	_kits.cloth.lathe(at, [Vector2(r * 0.95, wall - 0.1), Vector2(r * 1.13, wall - 0.29)], a.darkened(0.35), 14)
	var t := Transform3D(Basis(Vector3.UP, e.turn), at)
	_kits.dressed.box(t * Vector3(0, -0.02, r * 0.9), Vector3(0.75, wall * 0.78, 0.3), Color("2a2530"), -e.turn, 0.6)
	for x: int in [-1, 1]:
		_kits.cloth.box(t * Vector3(x * 0.42, 0, r * 0.94), Vector3(0.2, wall * 0.8, 0.26), a.lightened(0.15), -e.turn + x * 0.2, 0.6)
	_flag(at + Vector3(0, wall + r * 1.22, 0), 0.8, a)


## Horses on poles under a striped roof.
func _carousel(c: Dictionary) -> void:
	var at := _at(c.at)
	var stone: MeshKit = _kits.dressed
	stone.lathe(at, [Vector2(2.25, -0.05), Vector2(2.25, 0.22), Vector2(2.1, 0.3), Vector2(0.0, 0.3)], Color("d76a5c"), 16)
	var turning := {"kind": "turn", "axis": Vector3.UP, "speed": -0.45}
	_apart(Transform3D(Basis.IDENTITY, at), turning, func() -> void:
		_striped(at, [Vector2(0.6, 0.3), Vector2(0.5, 2.7)], 8, Color("f2cf6a"), Color("fff4de"))
		_striped(at, [Vector2(2.45, 2.45), Vector2(2.42, 2.85), Vector2(1.2, 3.55), Vector2(0.05, 4.3)], 16, Color("4aa39a"), Color("fff4de"))
		_kits.cloth.lathe(at, [Vector2(0.5, 2.7), Vector2(2.43, 2.46)], Color("b8893c"), 16)
		_flag(at + Vector3(0, 4.25, 0), 0.8, Color("e8583c")))
	for first in 2:  # every other horse goes up while the rest go down
		_apart(Transform3D(Basis.IDENTITY, at), turning.merged({"bob": 0.16, "beat": PI * first}), _horses.bind(at, first))


func _horses(at: Vector3, first: int) -> void:
	for k: int in [first, first + 2, first + 4]:
		var a := TAU * k / 6 + 0.2
		var t := Transform3D(Basis(Vector3.UP, -a), at + Vector3(cos(a), 0, sin(a)) * 1.6 + Vector3(0, 1.0 + 0.22 * (k % 2), 0))
		_kits.cloth.rod(Vector3(t.origin.x, at.y + 0.3, t.origin.z), Vector3(t.origin.x, at.y + 2.6, t.origin.z), 0.035, IslandBuilder.BRASS, 6)
		var coat: Color = [Color("fff8ea"), Color("8a6a52"), Color("3f4a5a")][k % 3]
		var kit: MeshKit = _kits.cloth
		kit.rod(t * Vector3(0, 0, -0.34), t * Vector3(0, 0.02, 0.3), 0.16, coat, 8)
		_round(kit, t * Vector3(0, 0, -0.34), -t.basis.z, 0.16, coat, 8)
		kit.rod(t * Vector3(0, 0.02, 0.26), t * Vector3(0, 0.42, 0.44), 0.1, coat, 7)
		_slab(kit, t * Vector3(0, 0.42, 0.38), t * Vector3(0, 0.3, 0.68), t.basis.x * 0.07, 0.15, coat)
		_slab(kit, t * Vector3(0, 0.12, 0.2), t * Vector3(0, 0.52, 0.34), t.basis.x * 0.04, 0.12, coat.darkened(0.4))
		_slab(kit, t * Vector3(0, 0.05, -0.38), t * Vector3(0, -0.25, -0.5), t.basis.x * 0.05, 0.09, coat.darkened(0.4))
		_slab(kit, t * Vector3(0, 0.16, -0.12), t * Vector3(0, 0.16, 0.12), t.basis.x * 0.15, 0.08, [Color("e8583c"), Color("5f7fd0"), Color("f2bf45")][k % 3])
		for x: int in [-1, 1]:
			for z: int in [-1, 1]:
				kit.rod(t * Vector3(x * 0.09, -0.05, z * 0.24), t * Vector3(x * 0.09, -0.42, z * 0.38), 0.04, coat, 5)


## A big wheel with eight cabins. It faces "turn".
func _ferris(f: Dictionary) -> void:
	var r: float = f.r
	var mid := r + 1.15
	var t := Transform3D(Basis(Vector3.UP, f.turn), _at(f.at))
	var kit: MeshKit = _kits.plank
	var paint := Color("fff4de")
	for z: int in [-1, 1]:
		for x: int in [-1, 1]:
			_kits.cloth.rod(t * Vector3(x * r * 0.62, -0.05, z * 0.75), t * Vector3(0, mid, z * 0.55), 0.1, Color("d95f4a"), 8)
		_kits.cloth.rod(t * Vector3(-r * 0.36, mid * 0.42, z * 0.67), t * Vector3(r * 0.36, mid * 0.42, z * 0.67), 0.06, Color("d95f4a"))
	kit.rod(t * Vector3(0, mid, -0.7), t * Vector3(0, mid, 0.7), 0.16, WOOD.darkened(0.3), 8)
	_round(_kits.dressed, t * Vector3(0, mid, 0.71), t.basis.z, 0.32, IslandBuilder.BRASS)
	var hub := Transform3D(t.basis, t * Vector3(0, mid, 0))
	const SPEED := 0.16
	_apart(hub, {"kind": "turn", "axis": Vector3.BACK, "speed": SPEED}, func() -> void:
		for z: int in [-1, 1]:
			_kits.cloth.torus(hub * Vector3(0, 0, z * 0.36), t.basis.x * r, t.basis.y * r, 0.06, paint, 24, 5)
			_kits.cloth.torus(hub * Vector3(0, 0, z * 0.36), t.basis.x * r * 0.6, t.basis.y * r * 0.6, 0.04, paint, 16, 5)
			for k in 8:
				_kits.cloth.rod(hub * Vector3(0, 0, z * 0.36), hub * Vector3(cos(TAU * k / 8 + 0.2) * r, sin(TAU * k / 8 + 0.2) * r, z * 0.36), 0.045, paint, 5))
	for k in 8:
		var c: Color = [Color("e8583c"), Color("f2bf45"), Color("4aa39a"), Color("5f7fd0")][k % 4]
		# A cabin stays upright on its way round.
		_apart(hub, {"kind": "orbit", "speed": SPEED, "phase": TAU * k / 8 + 0.2, "shade": false, "u": t.basis.x * r, "v": t.basis.y * r}, func() -> void:
			var pin := hub.origin
			_kits.cloth.rod(pin - t.basis.z * 0.4, pin + t.basis.z * 0.4, 0.05, WOOD.darkened(0.2))
			_kits.cloth.lathe(pin - Vector3(0, 0.92, 0), [Vector2(0.0, 0.0), Vector2(0.24, 0.02), Vector2(0.36, 0.2), Vector2(0.36, 0.4)], c, 8)
			_kits.cloth.lathe(pin - Vector3(0, 0.12, 0), [Vector2(0.42, 0.0), Vector2(0.2, 0.16), Vector2(0.0, 0.22)], c.lightened(0.2), 8)
			for j in 4:
				var post := Vector3(cos(PI / 2 * j + PI / 4), 0, sin(PI / 2 * j + PI / 4)) * 0.32
				_kits.cloth.rod(pin + post - Vector3(0, 0.55, 0), pin + post - Vector3(0, 0.1, 0), 0.025, paint, 4))
	kit.box(t.origin - Vector3(0, 0.05, 0), Vector3(r * 1.5, 0.22, 1.7), WOOD.darkened(0.15), -f.turn)


## Iron railings with pointed bars between square posts.
func _rail(line: Array) -> void:
	var iron := Color("46505c")
	var kit: MeshKit = _kits.dressed
	for k in line.size() - 1:
		var a: Vector2 = line[k]
		var way: Vector2 = line[k + 1] - a
		var n := maxi(1, roundi(way.length() / 1.6))
		for j in n + 1:
			if j < n or k == line.size() - 2:
				var foot := _at(a + way * j / n)
				kit.box(foot - Vector3(0, 0.05, 0), Vector3(0.24, 1.5, 0.24), iron, way.angle())
				kit.lathe(foot + Vector3(0, 1.43, 0), [Vector2(0.06, 0), Vector2(0.13, 0.1), Vector2(0.0, 0.25)], IslandBuilder.BRASS, 7)
			if j == n:
				break
			var from := _at(a + way * j / n)
			var to := _at(a + way * (j + 1.0) / n)
			for y: float in [0.2, 1.08]:
				kit.rod(from + Vector3(0, y, 0), to + Vector3(0, y, 0), 0.035, iron, 5)
			for b in 5:
				var at := from.lerp(to, (b + 1.0) / 6)
				kit.rod(at + Vector3(0, 0.05, 0), at + Vector3(0, 1.25, 0), 0.025, iron, 4)
				kit.lathe(at + Vector3(0, 1.22, 0), [Vector2(0.055, 0), Vector2(0.0, 0.17)], iron.lightened(0.15), 4)


## A town wall as tall as a man, with teeth.
func _rampart(line: Array) -> void:
	var kit: MeshKit = _kits.dressed
	for k in line.size() - 1:
		var a: Vector2 = _plot.centre + line[k]
		var way: Vector2 = line[k + 1] - line[k]
		var n := maxi(1, roundi(way.length() / 0.8))
		var turn := way.angle()
		for row in 4:
			for j in n + row % 2:
				var along := clampf((j + 0.5 - 0.5 * (row % 2)) / n, 0.0, 1.0)
				var p := a + way * along
				kit.box(_v(p, _b.atlas.height(p) + row * 0.42 - 0.05), Vector3(way.length() / n * (0.55 if row % 2 and j in [0, n] else 1.0) - 0.03, 0.4, 0.5), _grey(), turn)
		for j in n:
			var p := a + way * (j + 0.5) / n
			kit.box(_v(p, _b.atlas.height(p) + 1.62), Vector3(way.length() / n + 0.01, 0.14, 0.64), STONE.lightened(0.08), turn)
			if j % 2 == 0:
				kit.box(_v(p, _b.atlas.height(p) + 1.75), Vector3(way.length() / n * 0.8, 0.42, 0.42), _grey(), turn)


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
		var c := Color(s.get("cloth", "c8463c")) if k % 2 else Color("fff4de")
		var top: Array[Vector3] = [t * Vector3(x0, 1.76, -0.5), t * Vector3(x0 + 0.28, 1.76, -0.5), t * Vector3(x0 + 0.28, 1.42, 0.62), t * Vector3(x0, 1.42, 0.62)]
		_kits.cloth.quad(top[0], top[1], top[2], top[3], c)
		_under(_kits.cloth, top, 0.04, c.darkened(0.2))
		var hem: Array[Vector3] = [top[3], top[2], top[2] - Vector3(0, 0.2, 0), top[3] - Vector3(0, 0.2, 0)]
		_kits.cloth.quad(hem[0], hem[1], hem[2], hem[3], c)
	for k in 3:
		_b._put(_places, "Barrel" if k == 1 else "Crate_Wooden", t * Vector3((k - 1) * 0.42, 0.57, 0.12), 0.26, turn + k)
