class_name GoalBar
extends Control
## How much of a world is solved, as a painted strip that fills up when there is one more.

const TALL := 26.0
const KNOCK := 0.55  # seconds to fill

var _from := 0.0
var _to := 0.0
var _at := 0.0
var _color := Palette.GREEN
var _bright := 0.0


static func make(was: int, now: int, all: int, color: Color) -> GoalBar:
	var bar := GoalBar.new()
	bar._from = float(was) / maxi(all, 1)
	bar._to = float(now) / maxi(all, 1)
	bar._at = bar._from
	bar._color = color
	bar.custom_minimum_size = Vector2(60, TALL)
	bar.size_flags_horizontal = SIZE_EXPAND_FILL
	bar.size_flags_vertical = SIZE_SHRINK_CENTER
	bar.mouse_filter = MOUSE_FILTER_IGNORE
	return bar


func fill(wait: float) -> void:
	if Progress.calm or _from == _to:
		_set_to(_to)
		return
	var tween := create_tween()
	tween.tween_interval(wait)
	tween.tween_method(_set_to, _from, _to, KNOCK).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_method(func(b: float) -> void: _bright = b, 1.0, 0.0, KNOCK + 0.2)


func _set_to(at: float) -> void:
	_at = clampf(at, 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	var s := StyleBoxFlat.new()
	s.set_corner_radius_all(9)
	s.bg_color = Palette.INK_SOFT
	draw_style_box(s, Rect2(Vector2.ZERO, size))
	var wide := (size.x - 8.0) * _at
	if wide < 2.0:
		return
	s.set_corner_radius_all(6)
	s.bg_color = _color.darkened(0.26)
	draw_style_box(s, Rect2(4, 4, wide, size.y - 8.0))
	s.bg_color = _color.lerp(Palette.BONE, _bright * 0.7)
	draw_style_box(s, Rect2(4, 4, wide, size.y - 12.0))
