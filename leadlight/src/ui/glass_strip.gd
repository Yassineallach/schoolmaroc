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
var _shine := 1.0  # how far the light of the newest glass has died down
var _run := 1.0  # how far light has run along the strip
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
		Motion.add(t, "shine", func(k: float) -> void:
			_shine = k
			_glass.queue_redraw())
	else:
		hit.call()


## Whether the newest glass takes the strip to its mark, or to its end.
func has_reached() -> bool:
	return _have == _all or _have == _need


## Light runs along all the glass, and the wedge over the bridge lights up.
func parade() -> void:
	Motion.play(self, "parade", func(k: float) -> void:
		_run = k
		queue_redraw()
		_glass.queue_redraw())


func _drop(k: float) -> void:
	_fall = k
	_glass.queue_redraw()


func _cell(i: int) -> Rect2:
	var wide := (size.x - 4) / _all
	return Rect2(2 + i * wide, 2, wide, HIGH - 4)


func newest_light() -> Color:
	return Kit.glass(((_have - 1) * 3 + _tint) % Kit.GLASSES).lightened(0.3)


## Where the newest glass lies, for what flies off it.
func newest() -> Vector2:
	return _cell(maxi(0, _have - 1)).get_center()


func _draw() -> void:
	draw_rect(Rect2(0, 0, size.x, HIGH), Kit.LEAD)
	for i in _all:
		draw_rect(_cell(i).grow(-1.5), Color("56636c"))
	draw_line(Vector2(1, 1), Vector2(size.x - 1, 1), Kit.LEAD_SHINE, 1.6)
	var met := _run < 1.0 and _need == _have
	if (_need > _have or met) and _need <= _all:
		var x := _cell(_need - 1).end.x
		var by := 1.0 + 1.1 * sin(PI * minf(1.0, _run * 1.3)) if met else 1.0
		var c := Color(Kit.AMBER_DOWN, 1.0 - smoothstep(0.7, 1.0, _run)) if met else Kit.INK
		draw_colored_polygon(PackedVector2Array([Vector2(x, HIGH + 2), Vector2(x + 7 * by, HIGH + 2 + 11 * by), Vector2(x - 7 * by, HIGH + 2 + 11 * by)]), c)


func _draw_glass() -> void:
	for i in _have:
		var r := _cell(i).grow(-1.5)
		if i == _have - 1 and _fall < 1.0:
			if _fall <= 0.0:
				continue
			r = r.grow(3.0 * (1.0 - _fall))
			r.position.y -= 46.0 * (1.0 - _fall)
		var lit := 0.6 * (1.0 - _shine) if i == _have - 1 and _fall >= 1.0 else 0.0
		if _run < 1.0:
			var near := 1.0 - absf(_run * 1.5 - 0.25 - float(i) / _all) * 4.5
			lit = maxf(lit, 0.75 * clampf(near, 0, 1))
			r = r.grow(2.5 * clampf(near, 0, 1))
		_glass.draw_rect(r, Kit.glass((i * 3 + _tint) % Kit.GLASSES).lightened(lit))
