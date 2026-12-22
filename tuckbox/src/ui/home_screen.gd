class_name HomeScreen
extends Control
## The shelf of worlds. The world being played is the big box; the rest line up after it.

signal world_chosen(world: int, from: Rect2)
signal level_chosen(world: int, index: int, from: Rect2)
signal menu_wanted

const GAP := 22


func _ready() -> void:
	resized.connect(_rebuild)
	_rebuild()


func _rebuild() -> void:
	for child in get_children():
		child.queue_free()
	var safe := Kit.safe_rect(self).grow(-24.0)
	var next := Catalog.next_unsolved()
	var current := next.x if next.x >= 0 else 0

	var head := HBoxContainer.new()
	var title := Kit.label("Tuckbox", 92, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var menu := IconButton.make("menu", "Settings", func() -> void: menu_wanted.emit())
	menu.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(menu)

	var hero := _world_tile(current, 58)
	var go: Button
	if next.x >= 0:
		var text := "Play %s %s" % [Catalog.WORLDS[next.x].name, Catalog.level_name(next.x, next.y)]
		go = Kit.button(text, func() -> void: level_chosen.emit(next.x, next.y, hero.get_global_rect()), true)
	else:
		go = Kit.button("Every puzzle is solved", func() -> void: world_chosen.emit(current, hero.get_global_rect()), true)

	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 20)
	left.position = safe.position
	left.size = Vector2(maxf(safe.size.x * 0.36, 500.0), safe.size.y)
	hero.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(head)
	left.add_child(hero)
	left.add_child(go)
	add_child(left)

	# The other worlds stand two high and slide sideways, off the right edge.
	var x := left.position.x + left.size.x + 36.0
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.position = Vector2(x, 0)
	scroll.size = Vector2(size.x - x, size.y)
	add_child(scroll)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_top", int(safe.position.y))
	pad.add_theme_constant_override("margin_bottom", int(size.y - safe.end.y))
	pad.add_theme_constant_override("margin_left", 8)
	pad.add_theme_constant_override("margin_right", int(size.x - safe.end.x))
	pad.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(pad)
	var shelf := HBoxContainer.new()
	shelf.add_theme_constant_override("separation", GAP)
	pad.add_child(shelf)
	var tall := (safe.size.y - GAP) * 0.5
	# Always leave part of a box showing at the edge, so it is clear the shelf goes on.
	var across := scroll.size.x - 8.0
	var wide := across / (floorf(across / (tall * 0.88)) + 0.4) - GAP
	var stack: VBoxContainer
	for w in Catalog.WORLDS.size():
		if w == current:
			continue
		if stack == null or stack.get_child_count() == 2:
			stack = VBoxContainer.new()
			stack.add_theme_constant_override("separation", GAP)
			shelf.add_child(stack)
		var tile := _world_tile(w, 34)
		tile.custom_minimum_size = Vector2(wide, tall)
		stack.add_child(tile)
	go.grab_focus.call_deferred(true)


func _world_tile(world: int, font_size: int) -> BoxTile:
	var levels := Catalog.levels(world)
	var open := Catalog.is_world_open(world)
	var puzzle: Puzzle
	if open:
		var show := 0
		for i in levels.size():
			if Catalog.is_level_open(world, i):
				show = i
				if not Progress.is_solved(levels[i].id):
					break
		puzzle = LevelFile.build(levels[show])
	var done := Catalog.solved_count(world, false)
	var main := Catalog.main_count(world)
	var extras := levels.size() - main
	var extras_done := Catalog.solved_count(world, true)
	var world_name: String = Catalog.WORLDS[world].name
	var spoken := "%s, locked" % world_name
	if open:
		spoken = "%s, %d of %d solved, %d of %d extras" % [world_name, done, main, extras_done, extras]
	var tile := BoxTile.make(Catalog.color(world), world_name, spoken, puzzle)
	tile.caption_size = font_size
	tile.pips = main
	tile.pips_done = done
	tile.dots = extras
	tile.dots_done = extras_done
	tile.pressed.connect(func() -> void:
		Sound.play("tap", -4.0)
		world_chosen.emit(world, tile.get_global_rect()))
	return tile
