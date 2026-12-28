class_name Ferry
extends Node3D
## The lost ferry: a hull under a long striped balloon, with lanterns along its rail. It comes out of the
## clouds at the ending and stays moored at the last island. Its bow points along +z.

const WOOD := IslandBuilder.WOOD
const PAINT := Color("4d8fc4")  # like the balloon boat that brought the glazier
const CREAM := Color("fff0d2")
const RED := Color("e2604c")
const COATS: Array[Color] = [Color("c23545"), Color("2f63bd"), Color("e59b2b"), Color("2f9460"), Color("7f4fb0"), Color("dc7d9e"), Color("f0e6d2")]
const DECK := 0.95
## Its way from the clouds to the mooring, seen from there: beside the camera's view of the ending, away from it, and up.
const WAY: Array[Vector3] = [Vector3(48, 95, 12), Vector3(34, 48, 7), Vector3(15, 4, 1), Vector3.ZERO]
const RIGHT := Vector3(0.92, 0, -0.39)
const AWAY := Vector3(-0.39, 0, -0.92)

var _dock: Transform3D
var _kits := {}
var _way := 1.0  # 0 out in the clouds, 1 at its mooring
var _lights: MultiMeshInstance3D
var _spots: Array[Vector3] = []


## "ashore" are places on the island that its passengers go to.
func _init(mats: Dictionary, dock: Transform3D, ashore: Array[Vector3]) -> void:
	_dock = dock
	_spots = ashore
	for id: String in ["plank", "cloth", "light", "dressed"]:
		_kits[id] = MeshKit.new()
	_hull()
	_house()
	_people()
	_balloon()
	for id: String in _kits:
		_kits[id].fold()
		add_child(_kits[id].node(mats[id]))
	_lights = _make_lights()
	add_child(_lights)
	sail(1.0)


func sail(k: float) -> void:
	_way = k
	_float(0.0)


## The passengers go ashore, each with a lantern. Everyone is on the way at some time between 0 and 1.
func land(k: float) -> void:
	_lights.visible = k > 0 and k < 1
	if not _lights.visible:
		return
	var back := global_transform.affine_inverse()
	for n in _spots.size():
		var t := smoothstep(0.0, 1.0, clampf((k - 0.6 * n / _spots.size()) / 0.32, 0.0, 1.0))
		var from := to_global(Vector3(1.1 if n % 2 else -1.1, 1.8, 2.6 - 5.0 * fmod(n * 0.618, 1.0)))
		var at := from.lerp(_spots[n], t) + Vector3(0, sin(PI * t) * (1.6 + n % 3), 0)
		_lights.multimesh.set_instance_transform(n, Transform3D(Basis.IDENTITY, back * at))
		var lit := smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.96, 1.0, k))
		_lights.multimesh.set_instance_color(n, Color(1.5, 1.0, 0.48) * lit)


func _process(_dt: float) -> void:
	_float(0.0 if Motion.still() else Moving.clock)


func _float(t: float) -> void:
	var ends := WAY.map(func(p: Vector3) -> Vector3: return _dock.origin + RIGHT * p.x + AWAY * p.y + Vector3(0, p.z, 0))
	var at := (ends[0] as Vector3).bezier_interpolate(ends[1], ends[2], ends[3], _way)
	var to := (ends[0] as Vector3).bezier_derivative(ends[1], ends[2], ends[3], minf(_way, 0.99))
	var heading := lerp_angle(atan2(to.x, to.z), _dock.basis.get_euler().y, smoothstep(0.75, 1.0, _way))
	var lean := Basis(Vector3.BACK, sin(t * 0.6) * 0.02) * Basis(Vector3.RIGHT, sin(t * 0.5) * 0.012)
	transform = Transform3D(Basis(Vector3.UP, heading) * lean, at + Vector3(0, sin(t * 0.8) * 0.12, 0))


func _hull() -> void:
	var ribs: Array = []
	for k in 13:
		var f := k / 6.0 - 1.0
		var wide := 1.45 * pow(maxf(0.0, 1.0 - pow(absf(f), 2.6)), 0.55)
		var rail := 1.5 + 0.65 * f * f
		ribs.append([Vector3(wide * 0.3, -0.1 + 0.4 * f * f, f * 3.6), Vector3(wide * 0.9, 0.55 + 0.3 * f * f, f * 4.0), Vector3(wide, rail - 0.3, f * 4.3), Vector3(wide * 1.03, rail, f * 4.4)])
	for k in 12:
		for side: int in [-1, 1]:
			var m := Vector3(side, 1, 1)
			for row in 3:
				var out := Vector3(side, -0.4 if row == 0 else 0.0, 0)
				_kits.cloth.face([ribs[k][row] * m, ribs[k + 1][row] * m, ribs[k + 1][row + 1] * m, ribs[k][row + 1] * m], out, [PAINT.darkened(0.25), PAINT, CREAM][row])
				if row > 0:
					var inside := Vector3(0.93 * side, 1, 0.98)
					_kits.plank.face([ribs[k][row] * inside, ribs[k + 1][row] * inside, ribs[k + 1][row + 1] * inside, ribs[k][row + 1] * inside], -out, WOOD)
			_kits.plank.rod(ribs[k][3] * m, ribs[k + 1][3] * m, 0.07, WOOD.darkened(0.2), 6)
			if k % 2 and k > 0:
				_lantern(ribs[k][3] * m + Vector3(0, 0.08, 0))
		_kits.cloth.face([ribs[k][0], ribs[k + 1][0], ribs[k + 1][0] * Vector3(-1, 1, 1), ribs[k][0] * Vector3(-1, 1, 1)], Vector3.DOWN, PAINT.darkened(0.35))
		var a: float = ribs[k][2].x * 0.95
		var b: float = ribs[k + 1][2].x * 0.95
		_kits.plank.face([Vector3(a, DECK, ribs[k][2].z), Vector3(b, DECK, ribs[k + 1][2].z), Vector3(-b, DECK, ribs[k + 1][2].z), Vector3(-a, DECK, ribs[k][2].z)], Vector3.UP, WOOD.lightened(0.1 * (k % 2)))
	# The bell that everybody listens for hangs over the bow.
	for x: int in [-1, 1]:
		_kits.plank.rod(Vector3(x * 0.42, DECK, 3.3), Vector3(x * 0.3, 2.75, 3.3), 0.05, WOOD.darkened(0.25))
	_kits.plank.rod(Vector3(-0.42, 2.72, 3.3), Vector3(0.42, 2.72, 3.3), 0.06, WOOD.darkened(0.25))
	_kits.dressed.lathe(Vector3(0, 2.15, 3.3), [Vector2(0.3, 0.0), Vector2(0.22, 0.1), Vector2(0.18, 0.32), Vector2(0.08, 0.44), Vector2(0.0, 0.46)], Color("e0a83e"), 12)


func _lantern(at: Vector3) -> void:
	_kits.light.box(at, Vector3(0.24, 0.32, 0.24), Color.WHITE)
	_kits.dressed.box(at + Vector3(0, 0.32, 0), Vector3(0.36, 0.14, 0.36), Color("4a4652"), 0.0, 0.1)


## The wheelhouse at the stern.
func _house() -> void:
	_kits.plank.box(Vector3(0, DECK, -2.6), Vector3(1.5, 1.35, 1.5), WOOD.lightened(0.05))
	_kits.dressed.box(Vector3(0, DECK + 1.35, -2.6), Vector3(1.9, 0.16, 1.9), PAINT.darkened(0.15))
	for x: int in [-1, 1]:
		_kits.light.box(Vector3(x * 0.74, DECK + 0.5, -2.6), Vector3(0.12, 0.55, 0.7), Color.WHITE)
	_kits.light.box(Vector3(0, DECK + 0.5, -1.87), Vector3(0.7, 0.55, 0.12), Color.WHITE)


func _people() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 76
	for k in 18:
		var side := -1 if k % 2 else 1
		var at := Vector3(side * rng.randf_range(0.45, 0.95), DECK, -1.4 + 4.1 * (k / 17.0))
		var tall := rng.randf_range(0.8, 1.1)
		_kits.cloth.lathe(at, [Vector2(0.24, 0.0), Vector2(0.2, 0.55), Vector2(0.15, 0.95), Vector2(0.05, 1.05)].map(func(p: Vector2) -> Vector2: return p * tall), COATS[k % COATS.size()], 8)
		var head: Array = []
		for j in 6:
			head.append(Vector2(sin(PI * j / 5) * 0.15, 0.15 - cos(PI * j / 5) * 0.15))
		_kits.cloth.lathe(at + Vector3(0, tall, 0), head, [Color("f0c8a0"), Color("b8794e"), Color("7a4a30")][k % 3], 8)
		_kits.cloth.lathe(at + Vector3(0, tall + 0.19, 0), [Vector2(0.17, 0.0), Vector2(0.12, 0.13), Vector2(0.0, 0.16)], COATS[(k * 3 + 2) % COATS.size()].darkened(0.2), 8)


func _balloon() -> void:
	const MID := Vector3(0, 6.1, 0)
	const LONG := 5.6
	const WIDE := 2.15
	const GORES := 16
	const ROWS := 14
	var spot := func(j: int, k: int) -> Vector3:
		var a := PI * j / ROWS
		var r := pow(sin(a), 0.8) * WIDE
		return Vector3(cos(TAU * k / GORES) * r, sin(TAU * k / GORES) * r, -cos(a) * LONG)
	for j in ROWS:
		for k in GORES:
			var c := RED if k % 2 else CREAM
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0)]:
				var p: Vector3 = spot.call(j + corner.x, k + corner.y)
				var n := Vector3(p.x / (WIDE * WIDE), p.y / (WIDE * WIDE), p.z / (LONG * LONG)).normalized()
				_kits.cloth.point(MID + p, n, c, Vector2(p.z, p.x))
	for z: float in [-2.6, -0.9, 0.9, 2.6]:
		for x: int in [-1, 1]:
			_kits.plank.rod(Vector3(x * 1.3, 1.6, z), MID + Vector3(x * WIDE * 0.86, -WIDE * 0.36, z), 0.03, Color("6b4a35"), 4)
	for x: int in [-1, 1]:
		_kits.cloth.quad(MID + Vector3(x * 0.03, 0.2, -4.4), MID + Vector3(x * 0.03, 0.4, -6.3), MID + Vector3(x * 0.03, 2.2, -6.5), MID + Vector3(x * 0.03, 1.4, -4.6), PAINT)
		_kits.cloth.quad(MID + Vector3(x * 0.03, 1.4, -4.6), MID + Vector3(x * 0.03, 2.2, -6.5), MID + Vector3(x * 0.03, 0.4, -6.3), MID + Vector3(x * 0.03, 0.2, -4.4), PAINT)


func _make_lights() -> MultiMeshInstance3D:
	var quad := Show._light(1.35)
	(quad.material as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = quad
	many.instance_count = _spots.size()
	var out := MultiMeshInstance3D.new()
	out.multimesh = many
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.custom_aabb = AABB(Vector3(-60, -30, -60), Vector3(120, 60, 120))
	out.visible = false
	return out
