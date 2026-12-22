class_name LevelScreen
extends Control
## The levels inside one world.

signal level_chosen(world: int, index: int, from: Rect2)
signal back_wanted

const GAP := 18.0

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
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", int(GAP))
	pad.add_child(column)

	# The main path on top, the extras below, all in view at once.
	var main := Catalog.main_count(world)
	var count := Catalog.levels(world).size()
	var half := main if main > 0 else ceili(count / 2.0)
	var words := Kit.label("Extras. Try them in any order, or skip them.", 30)
	column.add_child(words)
	var room := safe.end.y - top - 6.0 - words.get_combined_minimum_size().y - GAP * 2.0
	var most := maxi(half, count - half)
	var tall := room * 0.5
	var width := minf((safe.size.x - GAP * (most - 1)) / most, tall * 1.1)
	var focus: Control
	for row in [range(half), range(half, count)]:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", int(GAP))
		column.add_child(line)
		for i in row:
			var tile := _level_tile(i)
			tile.custom_minimum_size = Vector2(width, tall)
			line.add_child(tile)
			if focus == null and not tile.disabled and not tile.solved:
				focus = tile
	if main > 0:
		column.move_child(words, 1)
	if focus:
		focus.grab_focus.call_deferred(true)


func _level_tile(i: int) -> BoxTile:
	var level: Dictionary = Catalog.levels(world)[i]
	var open := Catalog.is_level_open(world, i)
	var done := Progress.is_solved(level.id)
	var state := "solved" if done else "open" if open else "locked"
	var title := Catalog.level_name(world, i)
	var spoken := "%s, %s" % [title.capitalize() if level.side else "Level " + title, state]
	var tint := Catalog.color(world) if done else Palette.BONE
	var tile := BoxTile.make(tint, title.trim_prefix("extra "), spoken, LevelFile.build(level) if open else null)
	tile.solved = done
	tile.caption_size = 38
	tile.pressed.connect(func() -> void:
		Sound.play("tap", -4.0)
		level_chosen.emit(world, i, tile.get_global_rect()))
	return tile
