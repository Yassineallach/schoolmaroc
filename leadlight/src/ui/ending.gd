class_name Ending
extends Control
## The ferry comes home. A tap goes on to the next line, and never waits for anything to finish.

signal done

const NAMES_AT := 3  # the page with everybody who was on board

var world: World
var _page := -1
var _text: Label
var _veil: ColorRect  # darkens the islands behind the names
var _foot: MarginContainer
var _column: VBoxContainer
var _names: ScrollContainer
var _flow: HFlowContainer
var _runs: Array[Tween] = []


func _init(w: World) -> void:
	world = w
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			next())
	var shade := TextureRect.new()
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color(Kit.STONE, 0.0), Color(Kit.STONE, 0.9)])
	g.gradient.offsets = PackedFloat32Array([0.5 if not Kit.big() else 0.15, 0.86 if not Kit.big() else 0.6])
	g.fill_to = Vector2(0, 1)
	shade.texture = g
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	_veil = ColorRect.new()
	_veil.color = Color(Kit.STONE, 0.62)
	_veil.modulate.a = 0.0
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_veil)
	_foot = MarginContainer.new()
	_foot.set_anchors_preset(Control.PRESET_FULL_RECT)
	_foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_foot)
	_column = VBoxContainer.new()
	_column.alignment = BoxContainer.ALIGNMENT_END
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_foot.add_child(_column)
	_names = ScrollContainer.new()
	_names.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_names.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_names.mouse_filter = Control.MOUSE_FILTER_PASS
	_names.visible = false
	_column.add_child(_names)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_child(row)
	_text = Kit.paragraph("", 36, Kit.IVORY)
	_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_text)
	var on := Kit.button("Continue", "main")
	on.size_flags_vertical = Control.SIZE_SHRINK_END
	on.set_meta("first", true)
	on.mouse_filter = Control.MOUSE_FILTER_STOP
	on.pressed.connect(next)
	row.add_child(on)
	if Save.settings.left_handed:
		row.move_child(on, 0)


func _ready() -> void:
	resized.connect(_fit)
	_fit()
	world.ferry().sail(0.0)
	world.ferry().visible = false
	_run("film", world.film)
	next()


func _fit() -> void:
	Kit.fit_margins(_foot, self, 1200)
	_foot.add_theme_constant_override("margin_bottom", _foot.get_theme_constant("margin_bottom") + 16)


func _run(id: String, step: Callable) -> void:
	var t := Motion.play(self, id, step)
	if t:
		_runs.append(t)


## What still moves arrives at once.
func _hurry() -> void:
	for t in _runs:
		if t.is_running():
			t.custom_step(120.0)
	_runs.clear()


func next() -> void:
	if _page >= 0:
		_hurry()
	if _page >= Story.ENDING.size():
		return
	_page += 1
	if _page == Story.ENDING.size():
		_leave()
		return
	_text.text = Words.of(Story.ENDING[_page])
	Reader.say(_text.text)
	var dark := _veil.modulate.a
	_run("card", func(k: float) -> void:
		_text.modulate.a = k
		_veil.modulate.a = lerpf(dark, 1.0 if _page == NAMES_AT else 0.0, k))
	_names.visible = _page == NAMES_AT
	match _page:
		1:
			Sound.play("ferry")
			Sound.hush(4.0)
			world.ferry().visible = true
			_run("sail", world.ferry().sail)
		2:
			Sound.play("ferry", 1.0, 3.0)
		NAMES_AT:
			_run("ashore", world.ferry().land)
			_call_names()
		4:
			Sound.chord("window3")


## Each name comes up in turn. Those that were never found in the lead stay a small lantern.
func _call_names() -> void:
	_flow = Kit.flow(8)
	_flow.add_theme_constant_override("h_separation", 26)
	_flow.mouse_filter = Control.MOUSE_FILTER_PASS
	_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_flow.alignment = FlowContainer.ALIGNMENT_CENTER
	_names.add_child(_flow)
	var all := Story.names()
	for n: Array in all:
		var c: Control
		if n[1]:
			c = Kit.label(n[0], 27, Kit.IVORY)
			c.add_theme_constant_override("outline_size", 8)
			c.add_theme_color_override("font_outline_color", Color(Kit.LEAD, 0.85))
		else:
			c = Lantern.new()
		_flow.add_child(c)
	var parts := _flow.get_children()
	_run("ashore", func(k: float) -> void:
		for n in parts.size():
			parts[n].modulate.a = clampf(k * parts.size() * 1.25 - n, 0, 1))


func _leave() -> void:
	_run("film", func(k: float) -> void:
		modulate.a = 1.0 - k
		world.film(1.0 - k))
	if _runs.is_empty():
		_finish()
	else:
		_runs[-1].tween_callback(_finish)


func _finish() -> void:
	world.film(0.0)
	done.emit()
	queue_free()


class Lantern:
	extends Control

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(26, Kit.fs(27) * 1.25)

	func _draw() -> void:
		var mid := size / 2 + Vector2(0, 3)
		draw_circle(mid, 14, Color(Kit.AMBER, 0.22), true, -1, true)
		draw_rect(Rect2(mid - Vector2(7, 9), Vector2(14, 18)), Kit.LEAD)
		draw_rect(Rect2(mid - Vector2(4.5, 6), Vector2(9, 12)), Color("ffcf70"))
		draw_colored_polygon(PackedVector2Array([mid + Vector2(-10, -8), mid + Vector2(0, -15), mid + Vector2(10, -8)]), Kit.LEAD)
