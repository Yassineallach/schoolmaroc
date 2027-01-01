class_name TitleScreen
extends Control
## The name over the islands, one main way in, and doors to the workshop and settings.

signal begun
signal workshop_wanted

var _margins: MarginContainer
var _col: VBoxContainer
var _name: Label
var _go: Button


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := TextureRect.new()
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color(Kit.STONE, 0.94), Color(Kit.STONE, 0.86), Color(Kit.STONE, 0.0)])
	g.gradient.offsets = PackedFloat32Array([0.0, 0.36, 0.62]) if not Kit.big() else PackedFloat32Array([0.0, 0.7, 1.0])
	g.fill_to = Vector2(1, 0)
	shade.texture = g
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	_margins = MarginContainer.new()
	_margins.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_margins)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	_margins.add_child(scroll)
	_col = VBoxContainer.new()
	_col.custom_minimum_size.x = 540 + 300 * (Save.settings.text_size - 1)
	_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_col.alignment = BoxContainer.ALIGNMENT_CENTER
	_col.add_theme_constant_override("separation", 20)
	scroll.add_child(_col)
	_name = Kit.label("Glazaria", 148, Kit.IVORY, Kit.display())
	_name.material = ShaderMaterial.new()
	_name.material.shader = preload("res://assets/shaders/title.gdshader")
	_col.add_child(_name)
	_col.add_child(Kit.paragraph("The windows above the clouds are empty. Cut new glass and set it in lead.", 34, Kit.IVORY))
	_col.add_child(Kit.spacer(12))
	var started := not Save.solved.is_empty()
	var go := Kit.button("Continue restoring" if started else "Restore the first pane", "main")
	go.custom_minimum_size = Vector2(440, 112)
	go.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	go.pressed.connect(func() -> void: begun.emit())
	go.set_meta("first", true)
	_col.add_child(go)
	_go = go
	var doors := Kit.flow()
	_col.add_child(doors)
	var bench := Kit.button("Workshop", "stone")
	bench.pressed.connect(func() -> void: workshop_wanted.emit())
	doors.add_child(bench)
	var prefs := Kit.button("Settings", "stone")
	prefs.pressed.connect(func() -> void: SettingsSheet.open(self))
	doors.add_child(prefs)


func _ready() -> void:
	resized.connect(_fit)
	_fit()
	var m: ShaderMaterial = _name.material
	m.set_shader_parameter("wide", _name.get_minimum_size().x)
	Motion.play(self, "title", func(k: float) -> void: m.set_shader_parameter("run", k))
	Motion.deal(self, _col.get_children().slice(1))
	Motion.breathe(_go)


func _fit() -> void:
	Kit.fit_margins(_margins, self)
	_margins.add_theme_constant_override("margin_left", _margins.get_theme_constant("margin_left") + 56)
