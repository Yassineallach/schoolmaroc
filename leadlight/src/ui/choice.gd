class_name Choice
extends VBoxContainer
## A setting with a few named values, one button each.


static func make(title: String, detail: String, options: Array, now: Variant, changed: Callable) -> Choice:
	var c := Choice.new()
	c.add_theme_constant_override("separation", 4)
	var head := Kit.paragraph(title, 30)
	head.add_theme_font_override("font", Kit.bold)
	c.add_child(head)
	if detail:
		c.add_child(Kit.paragraph(detail, 25, Kit.INK_SOFT))
	var flow := Kit.flow(8)
	c.add_child(flow)
	var group := ButtonGroup.new()
	for o: Array in options:
		var b := Kit.button(o[1])
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = o[0] == now
		b.accessibility_name = "%s: %s" % [Words.of(title), Words.of(o[1])]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# The chosen one has a frame as well as the colour.
		for state in ["pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(state, Kit.box(Kit.AMBER, Vector2(14, 16), Kit.INK, 5))
		b.add_theme_stylebox_override("normal", Kit.box(Kit.IVORY_DOWN, Vector2(14, 16)))
		b.pressed.connect(func() -> void: changed.call(o[0]))
		flow.add_child(b)
	return c
