class_name StoneBridge
## Bridges of stone to and from the towns and the night islands: round arches there, pointed ones here.
## Long ones rest on a pier with a bay on either side. Points are (along, up, aside) in metres from where the bridge starts.

const INNER := 1.24  # from the middle to the rail
const RAIL := 0.26
const EDGE := INNER + RAIL
const FOOT := 1.35  # how far the stone reaches in from either end before the first arch
const DEEP := 4.4  # from the deck to the rock under the pier
const BAY := 0.66  # how far a bay reaches out
const MOSAIC: Array[Color] = [Color("5a9ad8"), Color("fff8ea"), Color("ee8a58"), Color("fff8ea"), Color("62c0b6"), Color("fff8ea")]
const LEAD := Color("4a4652")

var lanterns: Array[Vector3] = []
var kits := {}

var _b: int
var _atlas: Atlas
var _at: Transform3D
var _long: float
var _night: bool
var _pale: Color
var _rng := RandomNumberGenerator.new()


static func on(b: int) -> bool:
	return Quarters.OF.has(b) or Quarters.OF.has(b + 1)


## Whether a bridge has a pier in its middle, and a rock for it to stand on.
static func rests(atlas: Atlas, b: int) -> bool:
	return on(b) and atlas.bridges[b][0].distance_to(atlas.bridges[b][1]) > 8.6


## The rock under the pier, as Mason builds one. "drop" is how far it lies below the island.
static func rock(atlas: Atlas, b: int) -> Dictionary:
	var mid: Vector2 = (atlas.bridges[b][0] + atlas.bridges[b][1]) / 2
	return {"drop": Atlas.SPOTS[b].h - atlas.bridge_height(b, mid) + DEEP, "still": true, "each": [{"at": mid - Atlas.SPOTS[b].at, "r": 2.7, "deep": 1.2}]}


## Where its lanterns light the ground: [where, how wide, how strong].
static func lights(atlas: Atlas, b: int) -> Array:
	var out: Array = []
	if on(b) and (Gothic.on(b) or Gothic.on(b + 1)):
		var from: Vector2 = atlas.bridges[b][0]
		var to: Vector2 = atlas.bridges[b][1]
		var way := (to - from).normalized()
		for end: Vector2 in [from + way * 0.45, to - way * 0.45]:
			for side: int in [-1, 1]:
				out.append([end + way.orthogonal() * side * (INNER + RAIL / 2 + 0.1), 2.6, 0.6])
	return out


func _init(atlas: Atlas, b: int) -> void:
	_atlas = atlas
	_b = b
	_rng.seed = 500 + b
	var from: Vector2 = atlas.bridges[b][0]
	var to: Vector2 = atlas.bridges[b][1]
	_long = from.distance_to(to)
	_at = Transform3D(Basis(Vector3.UP, -(to - from).angle()), Vector3(from.x, 0, from.y))
	_night = Gothic.on(b) or Gothic.on(b + 1)
	_pale = Gothic.PALE if _night else Town.LIME
	for id: String in ["dressed", "light"] + (["glass"] if _night else ["lime"]):
		kits[id] = MeshKit.new()
	_build()


## The stones that were just built rise together when the bridge is laid, "x" metres along it.
func _done(x: float) -> void:
	for kit: MeshKit in kits.values():
		kit.stamp(clampf(x / _long, 0.0, 1.0))


func _deck(x: float) -> float:
	return _atlas.bridge_height(_b, _atlas.bridges[_b][0].lerp(_atlas.bridges[_b][1], x / _long)) - 0.02


func _stone(shade := 0.0) -> Color:
	var c := _pale if _night else IslandBuilder.STONE.lerp(Color("f2f2f4"), 0.55)
	return c.darkened(shade + _rng.randf() * 0.14)


## A block between two points of the plan that follows the slope of the deck. "low" and "high" are measured from it.
func _block(a: Vector2, b: Vector2, thick: float, low: float, high: float, colour: Color, kit := "dressed") -> void:
	var to: MeshKit = kits[kit]
	var way := (b - a).normalized()
	var side := way.orthogonal() * thick / 2
	var plan := [a - side, b - side, b + side, a + side]
	var heights := [_deck(a.x), _deck(b.x), _deck(b.x), _deck(a.x)]
	var under: Array = []
	var over: Array = []
	for k in 4:
		under.append(_at * Vector3(plan[k].x, heights[k] + low, plan[k].y))
		over.append(_at * Vector3(plan[k].x, heights[k] + high, plan[k].y))
	to.face(over, Vector3.UP, colour.lightened(0.04))
	for k in 4:
		var n := (k + 1) % 4
		var out: Vector2 = [-way.orthogonal(), way, way.orthogonal(), -way][k]
		to.face([under[k], under[n], over[n], over[k]], _at.basis * Vector3(out.x, 0, out.y), colour.darkened(0.05 * (k % 2)))


func _build() -> void:
	var mid := _long / 2
	var bays := rests(_atlas, _b)
	_pave(bays)
	if bays:
		_span(FOOT, mid - 1.0)
		_span(mid + 1.0, _long - FOOT)
		_pier(mid)
		_wheel(mid)
	else:
		_span(FOOT, _long - FOOT)
	for x: float in [FOOT, _long - FOOT]:
		_abut(x)
	for side: int in [-1, 1]:
		var z := side * (INNER + RAIL / 2)
		if bays:
			var out := z + side * BAY
			var line: Array[Vector2] = [Vector2(0.45, z), Vector2(mid - 1.35, z), Vector2(mid - 0.75, out), Vector2(mid + 0.75, out), Vector2(mid + 1.35, z), Vector2(_long - 0.45, z)]
			for k in line.size() - 1:
				_rail(line[k], line[k + 1], k in [0, 4])
			for k in [1, 4]:
				_post(line[k], 0.36, 0.86, "")
			for k in [2, 3]:
				_post(line[k], 0.38, 0.92, "lantern" if (k == 2) == (side > 0) else "tip")
		else:
			_rail(Vector2(0.45, z), Vector2(mid, z), true)
			_rail(Vector2(mid, z), Vector2(_long - 0.45, z), true)
			_post(Vector2(mid, z), 0.36, 0.92, "tip")
		for x: float in [0.45, _long - 0.45]:
			_post(Vector2(x, z + side * 0.1), 0.5, 1.12, "lantern")


## Flagstones in rows, with the joints of one row beside those of the next.
func _pave(bays: bool) -> void:
	var rows := roundi(_long / 0.56)
	for row in rows:
		var x0 := _long * row / rows
		var x1 := _long * (row + 1) / rows
		_block(Vector2(x0, 0), Vector2(x1, 0), INNER * 2, -0.3, -0.05, LEAD.lerp(_pale, 0.25))
		var cuts: Array[float] = [-INNER]
		while cuts[-1] < INNER - 0.9:
			cuts.append(cuts[-1] + _rng.randf_range(0.5, 0.85))
		cuts.append(INNER)
		for k in cuts.size() - 1:
			_block(Vector2(x0 + 0.02, (cuts[k] + cuts[k + 1]) / 2), Vector2(x1 - 0.02, (cuts[k] + cuts[k + 1]) / 2), cuts[k + 1] - cuts[k] - 0.04, -0.1, _rng.randf_range(-0.012, 0.008), _stone(0.1))
		_done((x0 + x1) / 2)
	if bays:
		var mid := _long / 2
		for side: int in [-1, 1]:
			for part: Array in [[-1.35, -0.75, 0.5], [-0.75, 0.0, 1.0], [0.0, 0.75, 1.0], [0.75, 1.35, 0.5]]:
				var wide: float = BAY * part[2] + 0.06
				_block(Vector2(mid + part[0] + 0.02, side * (INNER + wide / 2)), Vector2(mid + part[1] - 0.02, side * (INNER + wide / 2)), wide, -0.2, 0.0, _stone(0.1))
		_done(mid)


## How high an arch stands at "u", from -1 at one foot to 1 at the other, as a share of half its width.
func _bend(u: float) -> float:
	if not _night:
		return sqrt(maxf(0.0, 1.0 - u * u)) * 0.92
	const TALL := 1.2
	const R := (1.0 + TALL * TALL) / 2
	return sqrt(maxf(0.0, R * R - pow(absf(u) - 1.0 + R, 2)))


## The wall over one arch, its underside, and the stones round its edge.
func _span(x0: float, x1: float) -> void:
	var half := (x1 - x0) / 2
	var mid := (x0 + x1) / 2
	var crown := minf(_deck(x0), minf(_deck(x1), _deck(mid))) - 0.75
	var spring := crown - half * _bend(0.0)
	var n := maxi(7, roundi(half * 3.4)) * 2 + 1
	var wall: MeshKit = kits.dressed if _night else kits.lime
	for k in n:
		# Even steps along the curve, so that the stones at the foot are as large as those at the top.
		var u0 := -cos(PI * k / n)
		var u1 := -cos(PI * (k + 1) / n)
		var a := Vector2(mid + half * u0, spring + half * _bend(u0))
		var b := Vector2(mid + half * u1, spring + half * _bend(u1))
		var hue := _stone(0.05) if _night else Town.LIME.darkened(_rng.randf() * 0.04)
		var out := Vector2(b.y - a.y, a.x - b.x).normalized() * -1.0
		wall.face([_at * Vector3(a.x, a.y, -EDGE), _at * Vector3(b.x, b.y, -EDGE), _at * Vector3(b.x, b.y, EDGE), _at * Vector3(a.x, a.y, EDGE)], _at.basis * Vector3(-out.x, -out.y, 0), hue.darkened(0.12))
		for s: int in [-1, 1]:
			var z := s * EDGE
			wall.face([_at * Vector3(a.x, a.y, z), _at * Vector3(b.x, b.y, z), _at * Vector3(b.x, _deck(b.x) - 0.16, z), _at * Vector3(a.x, _deck(a.x) - 0.16, z)], _at.basis.z * s, hue)
			var high := 0.36 if k % 2 else 0.28
			var proud := s * (EDGE + 0.07)
			var ring: Array = [Vector2(a.x, a.y), Vector2(b.x, b.y), b + out * high, a + out * high].map(func(p: Vector2) -> Vector3: return _at * Vector3(p.x, p.y, proud))
			var tone := _stone(0.0 if k % 2 else 0.12)
			kits.dressed.face(ring, _at.basis.z * s, tone)
			kits.dressed.face([ring[3], ring[2], ring[2] - _at.basis.z * s * 0.1, ring[3] - _at.basis.z * s * 0.1], _at.basis * Vector3(out.x, out.y, 0), tone.lightened(0.06))
			kits.dressed.face([ring[0], ring[1], ring[1] - _at.basis.z * s * 0.1, ring[0] - _at.basis.z * s * 0.1], _at.basis * Vector3(-out.x, -out.y, 0), tone.darkened(0.1))
		_done((a.x + b.x) / 2)


## The end of the bridge, which goes down into the rock of the island.
func _abut(x: float) -> void:
	var end := 0.0 if x < _long / 2 else _long
	var kit: MeshKit = kits.dressed
	var y := minf(_deck(x), _deck(end))
	_block(Vector2(minf(x, end), 0), Vector2(maxf(x, end), 0), EDGE * 2, -0.75, -0.16, _stone(0.05))
	for row in 5:
		var low := y - 0.16 - 0.62 * (row + 1)
		var out := 0.05 * (row % 2)
		var from := lerpf(end, x, -0.1)
		kit.box(_at * Vector3((from + x) / 2, low, 0), Vector3(absf(x - from) + out, 0.62, EDGE * 2 + 0.06 + out), _stone(0.08), -_at.basis.get_euler().y)
	_done(x)


## A pier with a pointed nose on either side. It carries the bays and stands on a rock.
func _pier(mid: float) -> void:
	var kit: MeshKit = kits.dressed
	var turn := -_at.basis.get_euler().y
	var wide := EDGE + BAY
	var plan := [Vector2(-1.35, -EDGE), Vector2(-0.75, -wide), Vector2(0.75, -wide), Vector2(1.35, -EDGE), Vector2(1.35, EDGE), Vector2(0.75, wide), Vector2(-0.75, wide), Vector2(-1.35, EDGE)]
	var top := _deck(mid) - 0.2
	var foot := top - DEEP + 0.1
	# From the rock up: a footing, the shaft, and a corbel that widens to the bays.
	for part: Array in [[0.0, 0.5, 0.94, 0.88, 0.14], [0.5, 2.9, 0.76, 0.76, 0.04], [2.9, 3.1, 0.84, 0.84, 0.0], [3.1, 3.8, 0.76, 1.0, 0.08], [3.8, DEEP - 0.1, 1.03, 1.03, 0.0]]:
		var rows := maxi(1, roundi((part[1] - part[0]) / 0.6))
		for row in rows:
			var low: float = lerpf(part[0], part[1], float(row) / rows)
			var high: float = lerpf(part[0], part[1], (row + 1.0) / rows)
			var from: float = lerpf(part[2], part[3], float(row) / rows)
			var to: float = lerpf(part[2], part[3], (row + 1.0) / rows)
			kit.prism(_at * Vector3(mid, foot + low, 0), plan, Vector3(from, high - low, from), _stone(part[4]), turn, to / from)
	if _night:
		for side: int in [-1, 1]:
			var wall := Transform3D(_at.basis * Basis(Vector3.UP, 0.0 if side > 0 else PI), _at * Vector3(mid, foot + 0.9, side * (wide * 0.76 - 0.03)))
			var gothic := Gothic.new({"dressed": kit, "slate": kit, "light": kits.light, "glass": kits.glass}, _b)
			gothic._glaze(wall, 0, 0.26, 0.0, 1.2, 0.05, true)
			gothic._ring(wall, 0, 0.26, 0.0, 1.2, 0.0, 0.12, 0.22)
	_done(mid)


## A round picture in the deck: a window lit from below at night, and a mosaic in the towns.
func _wheel(mid: float) -> void:
	var glass: MeshKit = kits.glass if _night else kits.lime
	const N := 12
	var spot := func(r: float, k: float, lift: float) -> Vector3:
		var p := Vector2.from_angle(TAU * k / N) * r
		return _at * Vector3(mid + p.x, _deck(mid + p.x) + lift, p.y)
	for k in N:
		kits.dressed.face([spot.call(1.12, k, 0.02), spot.call(1.12, k + 1, 0.02), spot.call(0.94, k + 1, 0.035), spot.call(0.94, k, 0.035)], Vector3.UP, _stone(0.02 if k % 2 else 0.16))
		kits.dressed.face([Vector3(spot.call(0.95, k, 0.022)), spot.call(0.95, k + 1, 0.022), spot.call(0.0, 0, 0.022)], Vector3.UP, LEAD if _night else Color("e4dccb"))
		for ring: Array in [[0.9, 0.64, 0], [0.59, 0.3, 1]]:
			var hue: Color = Gothic.PANES[(k * 3 + ring[2] * 2 + _b) % Gothic.PANES.size()] if _night else MOSAIC[(k + ring[2]) % MOSAIC.size()]
			var gap: float = 0.03 / ring[0]
			glass.face([spot.call(ring[0], k + gap, 0.03), spot.call(ring[0], k + 1 - gap, 0.03), spot.call(ring[1], k + 1 - gap * 2, 0.03), spot.call(ring[1], k + gap * 2, 0.03)], Vector3.UP, hue)
		glass.face([spot.call(0.25, k, 0.03), spot.call(0.25, k + 1, 0.03), spot.call(0.0, 0, 0.03)], Vector3.UP, Gothic.PANES[1] if _night else MOSAIC[2])
	_done(mid)


## The rail between two posts. Those of the night islands are pierced, and some stretches of them are gone.
func _rail(a: Vector2, b: Vector2, wears: bool) -> void:
	var n := maxi(1, roundi(a.distance_to(b) / 0.52))
	var gone := _rng.randi_range(1, n - 3) if _night and wears and n > 4 and _rng.randf() < 0.6 else -9
	for k in n:
		var p := a.lerp(b, float(k) / n)
		var q := a.lerp(b, (k + 1.0) / n)
		var mid := (p + q) / 2
		_block(p, q, RAIL + 0.1, -0.3, -0.02, _stone(0.06))
		if not _night:
			_block(p, q, RAIL, -0.02, 0.52, Town.LIME.darkened(_rng.randf() * 0.03), "lime")
			_block(p, q, RAIL + 0.12, 0.52, 0.64, _stone())
		elif k == gone or k == gone + 1:
			_block(p.lerp(q, 0.1), q.lerp(p, 0.1), RAIL, -0.02, _rng.randf_range(0.08, 0.3), _stone(0.05))
		else:
			_block(p, q, RAIL, -0.02, 0.16, _stone(0.04))
			_block(p.lerp(q, 0.34), p.lerp(q, 0.66), 0.13, 0.16, 0.6, _stone())
			_arches(p, q)
			_block(p, q, RAIL + 0.08, 0.6, 0.72, _stone())
		_done(mid.x)


## Two halves of a pointed opening on either side of a bar.
func _arches(p: Vector2, q: Vector2) -> void:
	var side := (q - p).normalized().orthogonal()
	for s: int in [-1, 1]:
		var off := side * s * 0.055
		for turn: bool in [false, true]:
			var bar := p.lerp(q, 0.66 if turn else 0.34) + off
			var far := (q if turn else p) + off
			var corners: Array = []
			for c: Array in [[bar, 0.38], [bar, 0.61], [far, 0.61]]:
				corners.append(_at * Vector3(c[0].x, _deck(c[0].x) + c[1], c[0].y))
			kits.dressed.face(corners, _at.basis * Vector3(side.x, 0, side.y) * s, _stone(0.05))


## A post of the rail, with a lantern or a stone tip on it.
func _post(p: Vector2, wide: float, tall: float, crown: String) -> void:
	var kit: MeshKit = kits.dressed
	var turn := -_at.basis.get_euler().y
	var foot := _at * Vector3(p.x, _deck(p.x) - 0.35, p.y)
	kit.box(foot, Vector3(wide + 0.12, 0.55, wide + 0.12), _stone(0.1), turn)
	(kit if _night else kits.lime).box(foot, Vector3(wide, tall + 0.35, wide), _stone() if _night else Town.LIME, turn)
	var top := foot + Vector3(0, tall + 0.35, 0)
	kit.box(top, Vector3(wide + 0.14, 0.12, wide + 0.14), _stone().lightened(0.08), turn)
	top.y += 0.12
	match crown:
		"lantern":
			kit.box(top, Vector3(0.36, 0.07, 0.36), LEAD, turn)
			kits.light.box(top + Vector3(0, 0.07, 0), Vector3(0.24, 0.34, 0.24), Color.WHITE, turn)
			for x: int in [-1, 1]:
				for z: int in [-1, 1]:
					kit.box(top + _at.basis * Vector3(x * 0.13, 0.07, z * 0.13), Vector3(0.045, 0.34, 0.045), LEAD, turn)
			kit.box(top + Vector3(0, 0.41, 0), Vector3(0.44, 0.24, 0.44), LEAD.lerp(IslandBuilder.SLATE, 0.5) if _night else Town.TILES[3], turn, 0.12)
			lanterns.append(top)
		"tip":
			if _night:
				kit.box(top, Vector3(wide * 0.62, 0.7, wide * 0.62), _stone(), turn, 0.1)
			else:
				kit.lathe(top, [Vector2(0.09, 0), Vector2(0.08, 0.06), Vector2(0.17, 0.2), Vector2(0.13, 0.33), Vector2(0.0, 0.38)], _stone(), 8)
	_done(p.x)


## Hangs the bridge up in the materials of an island. They are its own, for its stones move and its lanterns light it.
func node(mats: Dictionary, sky: Dictionary) -> Node3D:
	var root := Node3D.new()
	var glow := _glow() if sky.has("lamps") else {}
	if sky.has("lamps"):
		glow.lamps = sky.lamps
	for id: String in kits:
		var m: ShaderMaterial = Models.like(mats[id])
		m.set_shader_parameter("moves", 5)
		m.set_shader_parameter("lamps", 0.0)
		for key: String in glow if id not in ["light", "glass"] else {}:
			m.set_shader_parameter(key, glow[key])
		mats["span_" + id] = m
		if not kits[id].is_empty():
			root.add_child((kits[id] as MeshKit).node(m))
	return root


## The light of the lanterns, painted as the map of an island is.
func _glow() -> Dictionary:
	const SIDE := 64
	var width := _long + 6.0
	var mid := _at * Vector3(_long / 2, 0, 0)
	var corner := Vector2(mid.x, mid.z) - Vector2(width, width) / 2
	var bytes := PackedByteArray()
	bytes.resize(SIDE * SIDE * 4)
	for y in SIDE:
		for x in SIDE:
			var p := corner + Vector2(x + 0.5, y + 0.5) * width / SIDE
			var k := 0.0
			for l in lanterns:
				k += 0.5 * (1.0 - smoothstep(0.1, 1.0, p.distance_to(Vector2(l.x, l.z)) / 1.9))
			bytes[(y * SIDE + x) * 4 + 3] = int(minf(k, 1.0) * 255)
	return {"worn_map": ImageTexture.create_from_image(Image.create_from_data(SIDE, SIDE, false, Image.FORMAT_RGBA8, bytes)),
			"area": Vector3(corner.x, corner.y, width), "ground": _deck(_long / 2)}
