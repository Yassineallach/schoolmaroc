class_name Seal
extends Control
## Ruby wax with a leaded pane pressed into it, on the paper of a pane that is done.

const WAX := Color("a81f30")

var _by := 1.0


func _init() -> void:
	custom_minimum_size = Vector2(84, 84)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Comes down on the paper. "hit" is called as it touches.
func stamp(hit: Callable) -> void:
	modulate.a = 0.0
	var t := Motion.play(self, "stamp", func(k: float) -> void:
		modulate.a = minf(1.0, k if Motion.still() else k * 8.0)
		_size_to(1.0 if Motion.still() else lerpf(2.1, 0.92, k)))
	if t == null:
		hit.call()
		return
	t.tween_callback(hit)
	if not Motion.still():
		Motion.add(t, "stamped", func(k: float) -> void: _size_to(1.0 - 0.08 * (1.0 - k) + 0.1 * Motion.swing(k)))


func _size_to(by: float) -> void:
	_by = by
	queue_redraw()


func _draw() -> void:
	var r := minf(size.x, size.y) * 0.42
	draw_set_transform(size / 2, -0.12, Vector2.ONE * _by)
	for k in 3:
		draw_colored_polygon(_blob(r * (1.06 + 0.06 * k), Vector2(3, 5)), Color(0.05, 0.02, 0.1, 0.12))
	draw_colored_polygon(_blob(r * 1.1), WAX.darkened(0.55))
	for k in 4:
		draw_colored_polygon(_blob(r * (1.05 - 0.05 * k), Vector2(-0.5, -0.7) * k), WAX.darkened(0.22).lerp(WAX.lightened(0.16), k / 3.0))
	draw_arc(Vector2.ZERO, r * 0.95, PI * 0.95, PI * 1.6, 20, WAX.lightened(0.38), 3.5, true)
	draw_circle(Vector2.ZERO, r * 0.74, WAX.darkened(0.32), true, -1, true)
	draw_circle(Vector2(1.5, 2), r * 0.69, WAX.lightened(0.06), true, -1, true)
	var a := r * 0.36
	for part: Array in [[Vector2(1.2, 1.6), WAX.lightened(0.4)], [Vector2.ZERO, WAX.darkened(0.5)]]:
		var o: Vector2 = part[0]
		draw_rect(Rect2(o - Vector2(a, a), Vector2(a, a) * 2), part[1], false, 3)
		draw_line(o + Vector2(-a * 0.15, -a), o + Vector2(-a * 0.15, a), part[1], 3)
		draw_line(o + Vector2(-a, a * 0.2), o + Vector2(-a * 0.15, a * 0.2), part[1], 3)
		draw_line(o + Vector2(-a * 0.15, -a * 0.2), o + Vector2(a, -a * 0.2), part[1], 3)


## Wax runs a little further on some sides.
static func _blob(r: float, off := Vector2.ZERO) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 36:
		var a := k * TAU / 36
		out.append(off + Vector2.from_angle(a) * r * (1.0 + 0.045 * sin(a * 3.0 + 0.6) + 0.035 * sin(a * 7.0)))
	return out
