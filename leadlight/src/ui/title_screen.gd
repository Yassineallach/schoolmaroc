class_name TitleScreen
extends Control
## The name over the islands, and one way in.

signal begun

var _margins: MarginContainer


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := TextureRect.new()
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color(Kit.STONE, 0.94), Color(Kit.STONE, 0.86), Color(Kit.STONE, 0.0)])
	g.gradient.offsets = PackedFloat32Array([0.0, 0.36, 0.62])
	g.fill_to = Vector2(1, 0)
	shade.texture = g
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	_margins = MarginContainer.new()
	_margins.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_margins)
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = 540
	col.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 20)
	_margins.add_child(col)
	col.add_child(Kit.label("Leadlight", 148, Kit.IVORY, Kit.display()))
	col.add_child(Kit.paragraph("The windows above the clouds are broken. Cut new glass and set it in lead.", 34, Kit.IVORY))
	col.add_child(Kit.spacer(12))
	var started := not Save.solved.is_empty()
	var go := Kit.button("Continue restoring" if started else "Restore the first pane", "main")
	go.custom_minimum_size = Vector2(440, 112)
	go.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	go.pressed.connect(func() -> void: begun.emit())
	go.set_meta("first", true)
	col.add_child(go)


func _ready() -> void:
	resized.connect(_fit)
	_fit()


func _fit() -> void:
	Kit.fit_margins(_margins, self)
	_margins.add_theme_constant_override("margin_left", _margins.get_theme_constant("margin_left") + 56)
