class_name GlassStrip
extends Control
## The panes of an island as a strip of glass, one cell for each that is restored. A wedge
## marks how many the next bridge takes.

const HIGH := 26.0

var _have := 0
var _all := 1
var _need := 0  # 0 once the bridge stands
var _tint := 0
var _fall := 1.0  # how far the last glass has come down
var _glass: Control


static func make(island: int, have: int, all: int, need: int) -> GlassStrip:
	var s := GlassStrip.new()
	s._have = have
	s._all = all
	s._need = need
	s._tint = island
	s.custom_minimum_size = Vector2(10, HIGH + 16)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s._glass = Kit.glass_layer(s, s._draw_glass)
	return s


## The newest glass waits above the strip, then drops into its place.
func hold() -> void:
	if not Motion.still():
		_drop(0.0)


func set_in(hit: Callable) -> void:
	var t := Motion.play(self, "set_in", _drop)
	if t:
		t.tween_callback(hit)
	else:
		hit.call()


func _drop(k: float) -> void:
	_fall = k
	_glass.queue_redraw()


func _cell(i: int) -> Rect2:
	var wide := (size.x - 4) / _all
	return Rect2(2 + i * wide, 2, wide, HIGH - 4)


## Where the newest glass lies, for what flies off it.
func newest() -> Vector2:
	return _cell(maxi(0, _have - 1)).get_center()


func _draw() -> void:
	draw_rect(Rect2(0, 0, size.x, HIGH), Kit.LEAD)
	for i in _all:
		draw_rect(_cell(i).grow(-1.5), Color("56636c"))
	draw_line(Vector2(1, 1), Vector2(size.x - 1, 1), Kit.LEAD_SHINE, 1.6)
	if _need > _have and _need <= _all:
		var x := _cell(_need - 1).end.x
		draw_colored_polygon(PackedVector2Array([Vector2(x, HIGH + 2), Vector2(x + 7, HIGH + 13), Vector2(x - 7, HIGH + 13)]), Kit.INK)


func _draw_glass() -> void:
	for i in _have:
		var r := _cell(i).grow(-1.5)
		if i == _have - 1 and _fall < 1.0:
			if _fall <= 0.0:
				continue
			r = r.grow(3.0 * (1.0 - _fall))
			r.position.y -= 46.0 * (1.0 - _fall)
		_glass.draw_rect(r, Kit.glass_code((i * 3 + _tint) % Kit.GLASSES))
