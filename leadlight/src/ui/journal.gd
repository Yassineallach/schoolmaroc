class_name Journal
extends Screen
## Every window and pane found so far, so nothing has to be searched for twice.

signal pane_wanted(id: String)

const STATE_TEXT := {"unvisited": "Not started", "in progress": "In progress", "restored": "Restored",
	"silver": "Silver: every pane in sight", "gold": "Gold: hidden panes included"}


func _init() -> void:
	build("Journal", "Back to the island")
	var open := Levels.open_count()
	for i in open:
		body.add_child(_island(i))
	if open < Levels.ISLANDS.size():
		var need := Levels.gate_need(open - 1) - Levels.solved_count(Levels.visible_ids(open - 1))
		var shut := PanelContainer.new()
		shut.add_theme_stylebox_override("panel", Kit.box(Kit.STONE_UP, Vector2(28, 22)))
		var col := VBoxContainer.new()
		shut.add_child(col)
		col.add_child(Kit.label(Levels.ISLANDS[open].name, 42, Kit.IVORY, Kit.display()))
		col.add_child(Kit.paragraph("Restore %d more %s in %s to open its bridge." % [need, "pane" if need == 1 else "panes", Levels.ISLANDS[open - 1].name], 28, Kit.PALE))
		body.add_child(shut)
		var beyond := Levels.ISLANDS.size() - open - 1
		if beyond > 0:
			body.add_child(Kit.paragraph("%d more %s beyond it." % [beyond, "island lies" if beyond == 1 else "islands lie"], 28, Kit.PALE))


func _island(i: int) -> Control:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	panel.add_child(row)
	var art := WindowArt.new()
	art.island = i
	var shape := IslandBuilder.window_size(i)
	art.custom_minimum_size = Vector2(150, 150 * (shape.y + 0.3) / (shape.x * 2 + 0.3))
	art.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(art)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	row.add_child(col)
	col.add_child(Kit.label(Levels.ISLANDS[i].name, 44, Kit.INK, Kit.display()))
	col.add_child(Kit.paragraph("%s. %s." % [Levels.ISLANDS[i].intro, STATE_TEXT[Levels.window_state(i)]], 27, Kit.INK_SOFT))
	var tiles := HFlowContainer.new()
	tiles.add_theme_constant_override("h_separation", 10)
	tiles.add_theme_constant_override("v_separation", 10)
	col.add_child(tiles)
	var ids := Levels.visible_ids(i)
	for k in ids.size():
		tiles.add_child(_tile(ids[k], str(k + 1), k))
	var missing := 0
	for id in Levels.hidden_ids(i):
		if Save.found.has(id) or Save.is_solved(id):
			tiles.add_child(_tile(id, "H", 2))
		else:
			missing += 1
	if missing:
		col.add_child(Kit.paragraph("%d hidden %s not found yet." % [missing, "pane" if missing == 1 else "panes"], 27, Kit.INK_SOFT))
	return panel


func _tile(id: String, text: String, k: int) -> Button:
	var t := PaneTile.new()
	t.text_mark = text
	t.solved = Save.is_solved(id)
	t.is_next = id == Levels.next_id()
	t.glass = Kit.GLASS[k % Kit.GLASS.size()]
	t.accessibility_name = "%s, %s" % [Levels.panes[id].title, "restored" if t.solved else "not restored"]
	t.tooltip_text = t.accessibility_name
	t.pressed.connect(func() -> void: pane_wanted.emit(id))
	return t


class PaneTile:
	extends Button
	var text_mark := ""
	var solved := false
	var is_next := false
	var glass := Color.WHITE

	func _init() -> void:
		custom_minimum_size = Vector2(88, 88)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for state in ["normal", "hover", "pressed"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		mouse_filter = Control.MOUSE_FILTER_PASS
		pressed.connect(func() -> void: Sound.play("tap"))

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_style_box(Kit.box(Kit.LEAD, Vector2.ZERO), r)
		var fill := glass if solved else (Kit.AMBER if is_next else Kit.IVORY_DOWN)
		if get_draw_mode() == DRAW_PRESSED:
			fill = fill.darkened(0.15)
		draw_rect(r.grow(-6 if solved else -3), fill)
		var c := Kit.INK
		var at := Vector2(size.x / 2, size.y / 2 + 13)
		if solved:
			# Numbers sit on an ivory stud so they read on every colour.
			draw_circle(size / 2, 25, Kit.LEAD, true, -1, true)
			draw_circle(size / 2, 22, Kit.IVORY, true, -1, true)
		var s := 32 if solved else 38
		var w := Kit.bold.get_string_size(text_mark, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
		draw_string(Kit.bold, at - Vector2(w / 2, 2 if solved else 0), text_mark, HORIZONTAL_ALIGNMENT_LEFT, -1, s, c)


class WindowArt:
	extends Control
	var island := 0

	func _draw() -> void:
		var s := IslandBuilder.window_size(island)
		var k := minf(size.x / (s.x * 2 + 0.3), size.y / (s.y + 0.3))
		var base := Vector2(size.x / 2, minf(size.y, (s.y + 0.3) * k) - 0.1 * k)
		var frame := PackedVector2Array()
		for side in [-1, 1]:
			for t in 13:
				var v := t / 12.0 if side == -1 else 1.0 - t / 12.0
				frame.append(base + Vector2(side * (IslandBuilder.arch(v) * s.x + 0.12), -v * (s.y + 0.12) + (0.1 if v == 0 else 0.0)) * k)
		draw_colored_polygon(frame, Kit.LEAD)
		var ids := Levels.visible_ids(island)
		var shards := IslandBuilder.shards(island)
		for n in shards.size():
			var pts := PackedVector2Array()
			var mid := Vector2.ZERO
			for q: Vector2 in shards[n]:
				mid += q / shards[n].size()
			for q: Vector2 in shards[n]:
				var p := q + (mid - q).normalized() * 0.07
				pts.append(base + Vector2(p.x, -(p.y - 0.35)) * k)
			var c := Kit.GLASS[(n * 3 + island) % Kit.GLASS.size()] if Save.is_solved(ids[n]) else Color("4a5660")
			for j in pts.size() / 2 - 1:
				var m := pts.size()
				var quad := PackedVector2Array([pts[j], pts[m - 1 - j], pts[m - 2 - j], pts[j + 1]])
				if quad[2].distance_to(quad[3]) < 0.5:
					quad.remove_at(3)
				draw_colored_polygon(quad, c)
