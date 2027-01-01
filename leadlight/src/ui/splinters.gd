class_name Splinters
extends Control
## Small bits that fly off the work: sparks of solder, slivers and glints of glass, crumbs of wax.
## They are flat shapes in two tones, like everything else on the bench.

const MOST := 170  # more at once would cost frames and hide the pane

var _bits: Array[Dictionary] = []
var _spare: Array[Dictionary] = []  # bits that are done, to be thrown again


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	set_process(count() > 0)  # a node starts to process as it enters the tree


func count() -> int:
	return _bits.size()


func clear() -> void:
	_spare.append_array(_bits)
	_bits.clear()
	queue_redraw()


## Short hot streaks that slow down and go out.
func sparks(at: Vector2, n: int, speed := 260.0, way := Vector2.ZERO) -> void:
	for b in _take(n):
		var to := Vector2.from_angle(randf() * TAU) if way == Vector2.ZERO else way.rotated(randf_range(-0.9, 0.9))
		_send(b, "spark", at, to * speed * randf_range(0.35, 1.0), randf_range(0.18, 0.42), randf_range(1.6, 2.8))


## Glass that breaks out of its cell and drops off the bench.
func slivers(at: Vector2, n: int, colour: Color, spread: float) -> void:
	for b in _take(n):
		var side := Vector2.from_angle(randf() * TAU)
		_send(b, "sliver", at + side * spread * randf(), side * randf_range(40, 150) + Vector2(0, -90), randf_range(0.35, 0.6), randf_range(0.10, 0.22) * spread * 2.0, colour)
		b.turn = randf() * TAU
		b.spin = randf_range(-9, 9)


## Round crumbs, for wax and dust.
func crumbs(at: Vector2, n: int, colour: Color, speed := 170.0) -> void:
	for b in _take(n):
		var to := Vector2.from_angle(randf() * TAU)
		_send(b, "crumb", at + to * 26, to * speed * randf_range(0.4, 1.0), randf_range(0.25, 0.5), randf_range(2.0, 4.5), colour)


## Chips of light that rise from glass and turn as they go, so that they flash. "area" is the size
## of what they come off.
func glints(at: Vector2, n: int, colour: Color, area: float) -> void:
	for b in _take(n):
		var side := Vector2.from_angle(randf() * TAU)
		_send(b, "glint", at + side * area * 0.45 * sqrt(randf()), side * area * randf_range(0.5, 1.5) + Vector2(0, -area * 1.1), randf_range(0.4, 0.75), area * randf_range(0.07, 0.14), colour)
		b.turn = randf() * PI
		b.spin = randf_range(5, 11)


func _take(n: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if Motion.still():
		return out
	for _i in mini(n, MOST - _bits.size()):
		out.append({} if _spare.is_empty() else _spare.pop_back())
	_bits.append_array(out)
	set_process(not _bits.is_empty())
	return out


func _send(b: Dictionary, kind: String, at: Vector2, v: Vector2, life: float, r: float, colour := Color.WHITE) -> void:
	b.kind = kind
	b.p = at
	b.v = v
	b.t = 0.0
	b.life = life
	b.r = r
	b.c = colour
	b.turn = 0.0
	b.spin = 0.0


func _process(dt: float) -> void:
	for k in range(_bits.size() - 1, -1, -1):
		var b := _bits[k]
		b.t += dt
		if b.t >= b.life:
			_spare.append(b)
			_bits[k] = _bits[-1]
			_bits.pop_back()
			continue
		b.turn += b.spin * dt
		match b.kind:
			"sliver":
				b.v.y += 900 * dt
			"glint":
				b.v *= exp(-dt * 3.4)
			_:
				b.v *= exp(-dt * 6.0)
		b.p += b.v * dt
	set_process(not _bits.is_empty())
	queue_redraw()


func _draw() -> void:
	for b in _bits:
		var left: float = 1.0 - b.t / b.life
		match b.kind:
			"spark":
				var tail: Vector2 = b.p - b.v * 0.045
				draw_line(tail, b.p, Color("ff8a2a", left), b.r * 1.9, true)
				draw_line(tail.lerp(b.p, 0.4), b.p, Color("fff0c4", minf(1.0, left * 1.6)), b.r, true)
			"sliver":
				var u: Vector2 = Vector2.from_angle(b.turn) * b.r * minf(1.0, left * 2.5)
				var v := u.orthogonal()
				var c: Color = b.c
				draw_colored_polygon(PackedVector2Array([b.p + u * 1.2, b.p + v * 0.6, b.p - u * 0.8 - v * 0.2]), c)
				draw_colored_polygon(PackedVector2Array([b.p + u * 1.2, b.p - u * 0.8 - v * 0.2, b.p - v * 0.7]), c.lightened(0.35))
			"glint":
				# A small lozenge, as in an old window. Seen from its edge it is dark, face on it flashes.
				var face: float = absf(cos(b.turn))
				var tall: float = b.r * minf(1.0, left * 2.2) * minf(1.0, b.t * 12.0)
				var wide := tall * (0.2 + 0.5 * face)
				var c: Color = (b.c as Color).lerp(Color("fff6dc"), 0.25 + 0.65 * face)
				c.a = minf(1.0, left * 2.0)
				if tall > 0.4:
					draw_colored_polygon(PackedVector2Array([b.p + Vector2(0, -tall), b.p + Vector2(wide, 0), b.p + Vector2(0, tall), b.p + Vector2(-wide, 0)]), c)
			"crumb":
				draw_circle(b.p, b.r * minf(1.0, left * 1.8), b.c, true, -1, true)
