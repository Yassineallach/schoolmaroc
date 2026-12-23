class_name WindowView
extends Control
## One great window filling the screen, with daylight moving through it.

signal left

var island := 0
var _wall: ColorRect
var _pool: Control
var _art: WindowArt
var _margins: MarginContainer
var _words: VBoxContainer
var _time := 0.0


func _init(i: int) -> void:
	island = i
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_wall = ColorRect.new()
	_wall.set_anchors_preset(Control.PRESET_FULL_RECT)
	_wall.material = ShaderMaterial.new()
	_wall.material.shader = preload("res://assets/shaders/wall.gdshader")
	add_child(_wall)
	_pool = Control.new()
	_pool.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pool.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pool.material = CanvasItemMaterial.new()
	_pool.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_pool.draw.connect(_draw_pool)
	add_child(_pool)
	_margins = MarginContainer.new()
	_margins.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_margins)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	_margins.add_child(row)
	var back := IconButton.make("back", "Back", false)
	back.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(func() -> void: left.emit())
	_art = WindowArt.new()
	_art.glass_material = Kit.new_glass_material(84)
	_art.glass_material.set_shader_parameter("drift", 1.0)
	_art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_art.resized.connect(_fit)
	_words = VBoxContainer.new()
	_words.custom_minimum_size.x = 340 + 160 * (Save.settings.text_size - 1)
	_words.alignment = BoxContainer.ALIGNMENT_END
	var parts: Array[Control] = [back, _art, _words]
	if Save.settings.left_handed:
		parts.reverse()
	for p in parts:
		row.add_child(p)
	_show(i)


func _show(i: int) -> void:
	island = i
	_art.show_island(i)
	Kit.clear(_words)
	var ids := Levels.visible_ids(i)
	_words.add_child(Kit.wrapped_label(Levels.ISLANDS[i].name, 52, Kit.IVORY, Kit.display()))
	_words.add_child(Kit.paragraph("%s. %d of %d panes." % [Journal.STATE_TEXT[Levels.window_state(i)].get_slice(":", 0), Levels.solved_count(ids), ids.size()], 28, Kit.PALE))
	var open := Levels.open_count()
	if open > 1:
		var b := Kit.wrapped(Kit.button("Next window", "stone"))
		b.pressed.connect(func() -> void: _show((island + 1) % open))
		_words.add_child(b)
	_pool.queue_redraw()
	Motion.deal(self, _words.get_children())


func _ready() -> void:
	resized.connect(_fit)
	_fit()
	Motion.deal(self, _words.get_children())


func _fit() -> void:
	Kit.fit_margins(_margins, self)
	var m: ShaderMaterial = _wall.material
	m.set_shader_parameter("extent", size)
	m.set_shader_parameter("light_at", _art.get_global_rect().get_center())
	var ids := Levels.visible_ids(island)
	m.set_shader_parameter("glow", 1.4 * Levels.solved_count(ids) / ids.size())
	_pool.queue_redraw()


## Coloured light falling from the glass across the wall, leaning away from the sun.
func _draw_pool() -> void:
	var foot := _art.global_position - global_position + Vector2(_art.size.x / 2, _art.size.y)
	for piece: Dictionary in _art.pieces():
		if not piece.lit:
			continue
		for quad: PackedVector2Array in piece.strips:
			var fallen := PackedVector2Array()
			for q in quad:
				var off := q - Vector2(_art.size.x / 2, _art.size.y)
				fallen.append(foot + Vector2(off.x * 1.25 - off.y * 0.62, off.y * 0.8))
			_pool.draw_colored_polygon(fallen, Color(piece.colour, 0.10))


func _process(dt: float) -> void:
	if Save.settings.reduced_motion:
		return
	_time += dt
	_art.glass_material.set_shader_parameter("time", _time)
	_pool.position.x = sin(_time * 0.12) * 26
