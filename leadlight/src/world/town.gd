class_name Town
## Builds the Old Town: white plaster under clay tiles, round towers with timber galleries, garden walls and gates.
## Everything goes into the kits of an island, so a whole town is drawn at once.

const LIME := Color("f4f2ee")
const TILES: Array[Color] = [Color("d6a87c"), Color("c79468"), Color("e0b88c"), Color("b98460"), Color("cf9c70"), Color("b08460"), Color("a8a474")]
const TIMBER := Color("a08a6c")
const PAINTS: Array[Color] = [Color("4f86a8"), Color("5d8f86"), Color("7c93b8"), Color("8a9c5c")]  # doors and shutters
const GLASS: Array[Color] = [Color("e8483f"), Color("3f8fe0"), Color("f2b53c"), Color("49b36a"), Color("a267d8")]
const STONE := IslandBuilder.STONE
const PITCH := 0.62

var _kits: Dictionary
var _rng := RandomNumberGenerator.new()


## Whether an island is built this way.
static func on(island: int) -> bool:
	return Quarters.OF.has(island)


func _init(kits: Dictionary, luck: int) -> void:
	_kits = kits
	_rng.seed = luck


## A flat outline that faces "out", whichever way round its corners come.
func _face(kit: MeshKit, corners: Array, out: Vector3, colour: Color) -> void:
	var c := corners
	if ((c[2] - c[0]) as Vector3).cross(c[1] - c[0]).dot(out) < 0.0:
		c = corners.duplicate()
		c.reverse()
	for k in range(1, c.size() - 1):
		kit.tri(c[0], c[k], c[k + 1], colour)


func _tile() -> Color:
	return TILES[_rng.randi() % TILES.size()].lightened(_rng.randf() * 0.1).darkened(_rng.randf() * 0.1)


## Rows of half round tiles between an eave and the edge above it. Each corner pair runs the same way.
func _tiles(low_a: Vector3, low_b: Vector3, high_a: Vector3, high_b: Vector3, rows: int, wide := 0.27) -> void:
	var kit: MeshKit = _kits.clay
	var up := (low_b - low_a).cross((high_a + high_b) / 2 - (low_a + low_b) / 2).normalized()
	if up.y < 0:
		up = -up
	var cols := maxi(1, roundi(low_a.distance_to(low_b) / wide))
	var side := PackedFloat32Array([0.0, 0.26, 0.74, 1.0])
	var bend := PackedFloat32Array([0.0, 0.12, 0.12, 0.0])
	for col in cols:
		var hue := _tile()
		var slip := _rng.randf_range(-0.03, 0.05)
		for row in rows:
			var c := hue.lerp(_tile(), 0.45)
			var f0 := maxf(0.0, float(row) / rows - (0.05 if row else slip * 0.5))
			var f1 := float(row + 1) / rows
			var low: Array[Vector3] = []
			var high: Array[Vector3] = []
			for k in 4:
				var x := (col + side[k]) / cols
				var from := low_a.lerp(low_b, x)
				var to := high_a.lerp(high_b, x)
				low.append(from.lerp(to, f0) + up * (bend[k] + 0.045))
				high.append(from.lerp(to, f1) + up * bend[k] * 0.8)
			for k in 3:
				_face(kit, [low[k], low[k + 1], high[k + 1], high[k]], up, [c.darkened(0.16), c.lightened(0.04), c.darkened(0.3)][k])
			_face(kit, [low[0], low[1], low[2], low[3]], (low_a - high_a), c.darkened(0.35))


## Two slopes of tiles over a rectangle, with the ridge along its x.
func _gable(at: Transform3D, wide: float, deep: float, y: float, over := Vector2(0.2, 0.28), rows := 3) -> float:
	var half := deep / 2 + over.y
	var rise := deep / 2 * PITCH
	var end := wide / 2 + over.x
	var eave := y - over.y * PITCH
	var plank: MeshKit = _kits.plank
	for s: int in [-1, 1]:
		var a := at * Vector3(-end, eave, s * half)
		var b := at * Vector3(end, eave, s * half)
		var c := at * Vector3(-end, y + rise, 0)
		var d := at * Vector3(end, y + rise, 0)
		_tiles(a, b, c, d, rows)
		var under := at.basis * Vector3(0, -0.06, 0)
		_face(plank, [a + under, b + under, d + under, c + under], at.basis * Vector3(0, -1, s * 0.5), TIMBER.darkened(0.45))
		_face(plank, [a + under, b + under, d + under, c + under], at.basis * Vector3(0, 1, s * 0.5), TIMBER)
		for x: int in [-1, 1]:
			var foot := at * Vector3(x * end, eave - 0.1, s * half)
			var top := at * Vector3(x * end, y + rise - 0.1, 0)
			_face(plank, [foot, foot + Vector3(0, 0.15, 0), top + Vector3(0, 0.15, 0), top], at.basis * Vector3(x, 0, 0), TIMBER)
	var n := maxi(2, roundi(end * 2 / 0.42))
	for k in n:
		var from := at * Vector3(lerpf(-end, end, float(k) / n) - 0.02, y + rise + 0.05, 0)
		var to := at * Vector3(lerpf(-end, end, float(k + 1) / n) + 0.02, y + rise + 0.03, 0)
		(_kits.clay as MeshKit).rod(from, to, 0.1, _tile(), 6)
	return rise


## A round-headed slab that stands out from a wall. "at" is the middle of its foot, facing +z.
func _arched(kit: MeshKit, at: Transform3D, wide: float, tall: float, deep: float, colour: Color) -> void:
	var r := wide / 2
	var edge: Array[Vector3] = [Vector3(-r, 0, 0), Vector3(r, 0, 0)]
	for k in 7:
		var a := PI * k / 6
		edge.append(Vector3(cos(a) * r, tall - r + sin(a) * r, 0))
	var front: Array = edge.map(func(p: Vector3) -> Vector3: return at * (p + Vector3(0, 0, deep)))
	_face(kit, front, at.basis.z, colour)
	var mid := at * Vector3(0, tall / 2, 0)
	for k in edge.size():
		var a: Vector3 = at * edge[k]
		var b: Vector3 = at * edge[(k + 1) % edge.size()]
		_face(kit, [a, b, front[(k + 1) % edge.size()], front[k]], (a + b) / 2 - mid, colour.darkened(0.08))


func _box(kit: MeshKit, at: Transform3D, foot: Vector3, size: Vector3, colour: Color, taper := 1.0) -> void:
	kit.box(at * foot, size, colour, -at.basis.get_euler().y, taper)


func _door(at: Transform3D, paint: Color, big := 1.0) -> void:
	_arched(_kits.dressed, at, 0.84 * big, 1.32 * big, 0.07, STONE.lightened(0.05))
	_arched(_kits.plank, at, 0.6 * big, 1.16 * big, 0.1, paint)
	_box(_kits.dressed, at, Vector3(0, -0.06, 0.16), Vector3(0.95 * big, 0.12, 0.36), STONE)
	_box(_kits.light, at, Vector3(0.58 * big, 1.02, 0.04), Vector3(0.13, 0.2, 0.13), Color.WHITE)


## A small window in stone. Some have shutters, and a few are leadlights.
func _window(at: Transform3D, paint: Color, shutters: bool) -> void:
	var tall := 0.52
	if _rng.randf() < 0.16:
		_arched(_kits.dressed, at.translated(Vector3(0, -0.08, 0)), 0.56, 0.86, 0.07, STONE.lightened(0.05))
		for row in 3:
			for col: int in [-1, 1]:
				_box(_kits.cloth, at, Vector3(col * 0.095, row * 0.2, 0.05), Vector3(0.17, 0.18, 0.05), GLASS[_rng.randi() % GLASS.size()])
		return
	_box(_kits.dressed, at, Vector3(0, -0.07, 0.02), Vector3(0.46, tall + 0.15, 0.08), STONE.lightened(0.05))
	_box(_kits.dressed, at, Vector3(0, -0.11, 0.06), Vector3(0.56, 0.07, 0.16), STONE)
	if _rng.randf() < 0.55:
		_box(_kits.light, at, Vector3(0, 0, 0.045), Vector3(0.27, tall, 0.06), Color.WHITE)
	else:
		_box(_kits.cloth, at, Vector3(0, 0, 0.045), Vector3(0.27, tall, 0.06), Color("4a5670"))
	_box(_kits.plank, at, Vector3(0, 0, 0.07), Vector3(0.03, tall, 0.04), TIMBER.darkened(0.3))
	if shutters:
		for s: int in [-1, 1]:
			_box(_kits.plank, at, Vector3(s * 0.36, -0.03, 0.03), Vector3(0.22, tall + 0.06, 0.05), paint)


## A house with its door towards +z. "span" is the ground it covers, "tall" the height of its walls.
func house(at: Transform3D, span: Vector2, tall: float, timbered := false, door := true) -> void:
	var paint := PAINTS[_rng.randi() % PAINTS.size()]
	var lime := LIME.lerp([Color("f8ecdc"), Color("e4e8f0"), Color("fbf8f2")][_rng.randi() % 3], 0.5)
	var long := span.x >= span.y
	# The ridge follows the longer side.
	var own := at if long else at * Transform3D(Basis(Vector3.UP, PI / 2), Vector3.ZERO)
	var size := span if long else Vector2(span.y, span.x)
	var body := size - Vector2(0.16, 0.16)
	var low := tall - 1.0 if timbered else tall
	_box(_kits.lime, own, Vector3(0, -0.1, 0), Vector3(body.x, low + 0.1, body.y), lime)
	_box(_kits.dressed, own, Vector3(0, -0.12, 0), Vector3(body.x + 0.1, 0.34, body.y + 0.1), STONE.darkened(0.08))
	var up := body
	if timbered:
		up = body + Vector2(0.24, 0.24)
		_box(_kits.plank, own, Vector3(0, low, 0), Vector3(up.x, 1.0, up.y), TIMBER.lightened(0.16))
		for x: int in [-1, 1]:
			for z: int in [-1, 1]:
				_box(_kits.plank, own, Vector3(x * up.x / 2, low - 0.02, z * up.y / 2), Vector3(0.13, 1.02, 0.13), TIMBER.darkened(0.2))
		for z: int in [-1, 1]:
			for y: float in [low - 0.04, low + 0.42]:
				_box(_kits.plank, own, Vector3(0, y, z * up.y / 2), Vector3(up.x, 0.09, 0.1), TIMBER.darkened(0.2))
	else:
		for x: int in [-1, 1]:
			for z: int in [-1, 1]:
				for k in floori((low - 0.55) / 0.62) + 1:
					_box(_kits.dressed, own, Vector3(x * (body.x / 2 - 0.07), 0.24 + k * 0.62, z * (body.y / 2 - 0.07)), Vector3(0.2, 0.26, 0.2) if k % 2 else Vector3(0.28, 0.24, 0.24), STONE.lightened(0.02 + 0.06 * (k % 2)))
	var rise := _gable(own, up.x, up.y, tall, Vector2(0.2, 0.28), 3 if size.y < 3.2 else 4)
	for x: int in [-1, 1]:
		var gable: Array = [own * Vector3(x * up.x / 2, tall, -up.y / 2), own * Vector3(x * up.x / 2, tall, up.y / 2), own * Vector3(x * up.x / 2, tall + up.y / 2 * PITCH, 0)]
		_face(_kits.plank if timbered else _kits.lime, gable, own.basis.x * x, TIMBER.lightened(0.16) if timbered else lime)
		if not timbered and up.y > 1.9:
			_window(own * Transform3D(Basis(Vector3.UP, x * PI / 2), Vector3(x * up.x / 2, tall - 0.12, 0)), paint, false)
	_windows(at, span - Vector2(0.16, 0.16), low, tall, 0.12 if timbered else 0.0, paint, door)
	if door:
		_door(at * Transform3D(Basis.IDENTITY, Vector3(0, 0, span.y / 2 - 0.08)), paint)
	var stack := Vector3((_rng.randf_range(0.2, 0.34) * body.x) * (1 if _rng.randf() < 0.5 else -1), tall + rise * 0.3, -body.y * 0.2)
	_box(_kits.lime, own, stack, Vector3(0.36, rise * 0.7 + 0.55, 0.36), lime)
	_gable(own * Transform3D(Basis.IDENTITY, stack), 0.38, 0.38, rise * 0.7 + 0.62, Vector2(0.06, 0.08), 1)


func _windows(at: Transform3D, body: Vector2, low: float, tall: float, out: float, paint: Color, door: bool) -> void:
	var shutters := _rng.randf() < 0.45
	for side in 4:
		var wide := body.x if side % 2 == 0 else body.y
		var away := (body.y if side % 2 == 0 else body.x) / 2
		var n := maxi(1, floori(wide / 1.0))
		var level := 0
		while 0.62 + level * 1.15 + 0.55 < tall:
			var y := 0.62 + level * 1.15
			for k in n:
				var x := (float(k) + 0.5 - n / 2.0) * wide / n
				if side == 0 and level == 0 and door and absf(x) < 0.75:
					continue
				if _rng.randf() < (0.5 if side == 2 else 0.2):
					continue
				var turn := Basis(Vector3.UP, side * PI / 2)
				_window(at * Transform3D(turn, turn * Vector3(x, y, away + (out if y > low - 0.4 else 0.0))), paint, shutters)
			level += 1


## Tiles laid round a cone, fewer towards the top.
func _cone(at: Vector3, r: float, y: float, rise: float, rows: int) -> void:
	for row in rows:
		var r0 := r * (1.0 - float(row) / rows)
		var r1 := r * (1.0 - (row + 1.0) / rows)
		var n := maxi(6, roundi(TAU * r0 / 0.3))
		for k in n:
			var a := Vector3(cos(TAU * k / n), 0, sin(TAU * k / n))
			var b := Vector3(cos(TAU * (k + 1) / n), 0, sin(TAU * (k + 1) / n))
			var foot := at + Vector3(0, y + rise * row / rows - 0.03, 0)
			var top := at + Vector3(0, y + rise * (row + 1) / rows, 0)
			_tiles(foot + a * r0 * 1.03, foot + b * r0 * 1.03, top + a * r1, top + b * r1, 1, 9.0)


## A round white tower. With a gallery it wears a wider storey of timber under its roof.
func tower(at: Vector3, r: float, tall: float, turn := 0.0, gallery := true) -> void:
	var cloth: MeshKit = _kits.lime
	var kit: MeshKit = _kits.dressed
	kit.lathe(at, [Vector2(r * 1.16, -0.1), Vector2(r * 1.14, 0.3), Vector2(r * 1.02, 0.42)], STONE.darkened(0.08), 16)
	cloth.lathe(at, [Vector2(r * 1.03, 0.3), Vector2(r * 0.97, tall * 0.4), Vector2(r * 0.93, tall)], LIME, 16)
	kit.lathe(at, [Vector2(r * 0.95, tall * 0.5), Vector2(r * 1.03, tall * 0.5 + 0.06), Vector2(r * 1.03, tall * 0.5 + 0.16), Vector2(r * 0.95, tall * 0.5 + 0.22)], STONE, 16)
	var face := Transform3D(Basis(Vector3.UP, turn), at)
	_door(face * Transform3D(Basis.IDENTITY, Vector3(0, 0, r * 1.02 - 0.06)), PAINTS[_rng.randi() % PAINTS.size()])
	var level := 0
	while 1.9 + level * 1.25 < tall - (1.5 if gallery else 0.7):
		for side: float in [-0.9, 0.0, 0.9]:
			if absf(side) < 0.1 == (level % 2 == 0):
				continue
			var way := Basis(Vector3.UP, side)
			_window(face * Transform3D(way, way * Vector3(0, 1.7 + level * 1.25, r * 0.95)), PAINTS[0], false)
		level += 1
	var eave := r + 0.3
	if gallery:
		var plank: MeshKit = _kits.plank
		var foot := tall - 0.95
		var out := r * 1.26
		plank.lathe(at, [Vector2(r * 0.9, foot), Vector2(out, foot + 0.02), Vector2(out, tall)], TIMBER.lightened(0.1), 12, false)
		for k in 12:
			var way := Vector3(cos(TAU * k / 12), 0, sin(TAU * k / 12))
			plank.rod(at + way * r * 0.94 + Vector3(0, foot - 0.42, 0), at + way * out * 0.98 + Vector3(0, foot + 0.03, 0), 0.05, TIMBER.darkened(0.3), 4)
			plank.rod(at + way * out + Vector3(0, foot, 0), at + way * out + Vector3(0, tall, 0), 0.055, TIMBER.darkened(0.25), 4)
			if k % 2:
				var a := TAU * (k + 0.5) / 12
				var mid := out * cos(PI / 12)
				_kits.light.box(at + Vector3(cos(a) * mid, foot + 0.38, sin(a) * mid), Vector3(0.05, 0.32, 0.26), Color.WHITE, a)
		eave = out + 0.26
	var rise := eave * 0.92
	_kits.plank.lathe(at, [Vector2(eave, tall - 0.12), Vector2(0.1, tall - 0.06)], TIMBER.darkened(0.45), 12)
	_kits.plank.lathe(at, [Vector2(eave * 0.98, tall - 0.12), Vector2(0.05, tall + rise - 0.2)], TIMBER, 12)
	_cone(at, eave, tall - 0.1, rise, 4 if r > 0.8 else 3)
	kit.lathe(at + Vector3(0, tall - 0.1 + rise, 0), [Vector2(0.12, -0.12), Vector2(0.09, 0.02), Vector2(0.03, 0.1), Vector2(0.03, 0.5)], IslandBuilder.BRASS, 8)
	kit.lathe(at + Vector3(0, tall + rise + 0.45, 0), [Vector2(0.0, -0.11), Vector2(0.1, 0.0), Vector2(0.0, 0.11)], IslandBuilder.BRASS, 8)


## A low white wall under tiles, with a pier at each end. The two points lie on the ground.
func yard(a: Vector3, b: Vector3) -> void:
	var way := b - a
	var turn := -atan2(way.z, way.x)
	var at := Transform3D(Basis(Vector3.UP, turn), (a + b) / 2 - Vector3(0, absf(way.y) / 2, 0))
	var long := Vector2(way.x, way.z).length()
	_box(_kits.lime, at, Vector3(0, -0.1, 0), Vector3(long, 0.86, 0.22), LIME)
	_box(_kits.dressed, at, Vector3(0, -0.12, 0), Vector3(long, 0.28, 0.3), STONE.darkened(0.06))
	_gable(at, long, 0.24, 0.78, Vector2(-0.12, 0.12), 1)
	for s: int in [-1, 1]:
		_box(_kits.lime, at, Vector3(s * long / 2, -0.1, 0), Vector3(0.38, 1.2, 0.38), LIME)
		_gable(at * Transform3D(Basis.IDENTITY, Vector3(s * long / 2, 0, 0)), 0.4, 0.4, 1.12, Vector2(0.09, 0.1), 1)


## A white gate over a way that runs along z.
func gate(at: Transform3D) -> void:
	var half := 0.7
	var spring := 1.65
	var side := 0.52
	var top := 2.75
	for s: int in [-1, 1]:
		_box(_kits.lime, at, Vector3(s * (half + side / 2), -0.1, 0), Vector3(side, top + 0.1, 0.62), LIME)
		_box(_kits.dressed, at, Vector3(s * (half + side / 2), -0.12, 0), Vector3(side + 0.1, 0.36, 0.72), STONE.darkened(0.06))
		_box(_kits.light, at, Vector3(s * (half + side / 2), 1.45, 0.36), Vector3(0.14, 0.22, 0.14), Color.WHITE)
	const N := 8
	for k in N:
		var a := PI * k / N
		var b := PI * (k + 1) / N
		var p := Vector3(cos(a) * half, spring + sin(a) * half, 0)
		var q := Vector3(cos(b) * half, spring + sin(b) * half, 0)
		for z: int in [-1, 1]:
			var deep := Vector3(0, 0, z * 0.31)
			_face(_kits.lime, [at * (p + deep), at * (q + deep), at * (Vector3(q.x, top, 0) + deep), at * (Vector3(p.x, top, 0) + deep)], at.basis.z * z, LIME)
			var mid := (a + b) / 2
			var stone := Transform3D(Basis(Vector3.BACK, mid - PI / 2), Vector3(cos(mid) * (half + 0.09), spring + sin(mid) * (half + 0.09), z * 0.32))
			var c := STONE.lightened(0.07 * (k % 2))
			var corners: Array = [Vector3(-0.15, -0.09, 0.02 * z), Vector3(0.15, -0.09, 0.02 * z), Vector3(0.17, 0.11, 0.02 * z), Vector3(-0.17, 0.11, 0.02 * z)].map(func(v: Vector3) -> Vector3: return at * (stone * v))
			_face(_kits.dressed, corners, at.basis.z * z, c)
		_face(_kits.dressed, [at * (p + Vector3(0, 0, 0.31)), at * (q + Vector3(0, 0, 0.31)), at * (q - Vector3(0, 0, 0.31)), at * (p - Vector3(0, 0, 0.31))], at.basis * Vector3(-p.x, spring - p.y, 0), STONE.darkened(0.1))
	_gable(at, (half + side) * 2, 0.62, top, Vector2(0.14, 0.2), 2)
	for x: int in [-1, 1]:
		_face(_kits.lime, [at * Vector3(x * (half + side), top, -0.31), at * Vector3(x * (half + side), top, 0.31), at * Vector3(x * (half + side), top + 0.31 * PITCH, 0)], at.basis.x * x, LIME)
