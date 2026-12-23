class_name Splinters
extends Control
## Small bits that fly off the work: sparks of solder, slivers of glass and crumbs of wax.
## They are flat shapes in two tones, like everything else on the bench.

const MOST := 170  # more at once would cost frames and hide the pane

var _bits: Array[Dictionary] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	set_process(false)


func count() -> int:
	return _bits.size()


func clear() -> void:
	_bits.clear()
	queue_redraw()


## Short hot streaks that slow down and go out.
func sparks(at: Vector2, n: int, speed := 260.0, way := Vector2.ZERO) -> void:
	_throw(at, n, func() -> Dictionary:
		var to := Vector2.from_angle(randf() * TAU) if way == Vector2.ZERO else way.rotated(randf_range(-0.9, 0.9))
		return {"kind": "spark", "v": to * speed * randf_range(0.35, 1.0), "life": randf_range(0.18, 0.42), "r": randf_range(1.6, 2.8)})


## Glass that breaks out of its cell and drops off the bench.
func slivers(at: Vector2, n: int, colour: Color, spread: float) -> void:
	_throw(at, n, func() -> Dictionary:
		var side := Vector2.from_angle(randf() * TAU)
		return {"kind": "sliver", "p": at + side * spread * randf(), "v": side * randf_range(40, 150) + Vector2(0, -90),
				"life": randf_range(0.35, 0.6), "r": randf_range(0.10, 0.22) * spread * 2.0, "c": colour, "turn": randf() * TAU, "spin": randf_range(-9, 9)})


## Round crumbs, for wax and dust.
func crumbs(at: Vector2, n: int, colour: Color, speed := 170.0) -> void:
	_throw(at, n, func() -> Dictionary:
		var to := Vector2.from_angle(randf() * TAU)
		return {"kind": "crumb", "p": at + to * 26, "v": to * speed * randf_range(0.4, 1.0), "life": randf_range(0.25, 0.5), "r": randf_range(2.0, 4.5), "c": colour})


func _throw(at: Vector2, n: int, make: Callable) -> void:
	if Motion.still():
		return
	for _i in mini(n, MOST - _bits.size()):
		var b: Dictionary = make.call()
		b.merge({"p": at, "t": 0.0})
		_bits.append(b)
	set_process(not _bits.is_empty())


func _process(dt: float) -> void:
	var kept: Array[Dictionary] = []
	for b in _bits:
		b.t += dt
		if b.t >= b.life:
			continue
		if b.kind == "sliver":
			b.v.y += 900 * dt
			b.turn += b.spin * dt
		else:
			b.v *= exp(-dt * 6.0)
		b.p += b.v * dt
		kept.append(b)
	_bits = kept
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
			"crumb":
				draw_circle(b.p, b.r * minf(1.0, left * 1.8), b.c, true, -1, true)
