class_name VolumeBar
extends HSlider
## A setting with steps, such as a volume from silent to loud, painted like the switches below it.

const KNOB := Vector2(44, 46)
const TRACK := 56.0

var _grip := 0.0  # how firmly the knob is held


static func make(level: float, spoken: String, steps := 10) -> VolumeBar:
	var bar := VolumeBar.new()
	bar.max_value = 1.0
	bar.step = 1.0 / steps
	bar.value = level
	bar.accessibility_name = spoken
	bar.custom_minimum_size.y = Kit.TOUCH
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_FILL
	# The slider's own knob is left clear but keeps its size, so a finger lands where it points.
	var clear := ImageTexture.create_from_image(Image.create_empty(int(KNOB.x) + 12, int(KNOB.y), false, Image.FORMAT_RGBA8))
	for part in ["grabber", "grabber_highlight", "grabber_disabled"]:
		bar.add_theme_icon_override(part, clear)
	for part in ["slider", "grabber_area", "grabber_area_highlight"]:
		bar.add_theme_stylebox_override(part, StyleBoxEmpty.new())
	bar.drag_started.connect(bar._hold.bind(1.0, 0.08))
	bar.drag_ended.connect(func(_changed: bool) -> void: bar._hold(0.0, 0.3))
	return bar


func _hold(to: float, sec: float) -> void:
	if Progress.calm:
		return
	create_tween().tween_method(func(g: float) -> void:
		_grip = g
		queue_redraw(), _grip, to, sec).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	var track := Rect2(0.0, size.y * 0.5 - TRACK * 0.5, size.x, TRACK)
	draw_style_box(_strip(Palette.INK_SOFT), track)
	var knob := Rect2(Vector2(6.0 + (size.x - KNOB.x - 12.0) * ratio, track.position.y + 5.0), KNOB)
	if value > 0.0:
		draw_style_box(_strip(Palette.GREEN), Rect2(track.position, Vector2(knob.end.x + 6.0, TRACK)))
	draw_style_box(Kit.block(Palette.BONE, true), knob.grow(_grip * 5.0))
	if has_focus(true):
		draw_style_box(Kit.focus_ring(), track)


func _strip(color: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(14)
	return s
