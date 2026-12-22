class_name LevelScreen
extends Control
## The levels inside one world.

signal level_chosen(world: int, index: int, from: Rect2)
signal back_wanted

var world := 0


func _ready() -> void:
	resized.connect(_rebuild)
	_rebuild()


func _rebuild() -> void:
	for child in get_children():
		child.queue_free()
	var safe := Kit.safe_rect(self).grow(-24.0)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 24)
	head.position = safe.position
	head.size = Vector2(safe.size.x, Kit.TOUCH)
	head.add_child(IconButton.make("back", "Back to the worlds", func() -> void:
		Sound.play("tap", -4.0)
		back_wanted.emit()))
	head.add_child(Kit.label(Catalog.WORLDS[world].name, 64, true))
	add_child(head)

	var top := head.position.y + Kit.TOUCH + 24.0
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.follow_focus = true
	scroll.position = Vector2(safe.position.x, top)
	scroll.size = Vector2(safe.size.x, size.y - top)
	add_child(scroll)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_top", 6)
	pad.add_theme_constant_override("margin_bottom", int(size.y - safe.end.y))
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(pad)
	var grid := GridContainer.new()
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 20)
	pad.add_child(grid)

	# Two rows, so a whole world is in view at once.
	var levels := Catalog.levels(world)
	grid.columns = ceili(levels.size() / 2.0)
	var tall := (safe.end.y - top - 6.0 - 20.0) * 0.5
	var width := minf((safe.size.x - 20.0 * (grid.columns - 1)) / grid.columns, tall * 1.1)
	var focus: Control
	for i in levels.size():
		var open := Catalog.is_level_open(world, i)
		var done := Progress.is_solved(levels[i].id)
		var state := "solved" if done else "open" if open else "locked"
		var tint := Catalog.color(world) if done else Palette.BONE
		var tile := BoxTile.make(tint, str(i + 1), "Level %d, %s" % [i + 1, state], LevelFile.build(levels[i]) if open else null)
		tile.solved = done
		tile.caption_size = 38
		tile.custom_minimum_size = Vector2(width, tall)
		tile.pressed.connect(func() -> void:
			Sound.play("tap", -4.0)
			level_chosen.emit(world, i, tile.get_global_rect()))
		grid.add_child(tile)
		if open and not done and focus == null:
			focus = tile
	if focus:
		focus.grab_focus.call_deferred(true)
