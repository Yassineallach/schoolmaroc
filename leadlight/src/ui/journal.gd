class_name Journal
extends Screen
## Every window and pane found so far, so nothing has to be searched for twice. One chapter
## is shown at a time, and one island in it with all its panes.

signal pane_wanted(id: String)
signal window_wanted(island: int)
signal visit_wanted(island: int)
signal letters_wanted

const STATE_TEXT := {"unvisited": "Not started", "in progress": "In progress", "restored": "Shining again",
	"silver": "Silver", "gold": "Gold"}
const STATE_MORE := {"silver": "Silver: every pane in sight.", "gold": "Gold: hidden panes included."}

static var _at := -1  # the island that was unfolded last

var _open := Levels.open_count()
var _next := Levels.next_id()
var _here := 0
var _reveal: Button  # a hidden pane for a rewarded ad
var _told: Label


func _init(here := 0) -> void:
	_here = mini(here, _open - 1)
	if _at < 0 or _at >= _open or Isles.chapter(_at) != Isles.chapter(_here):
		_at = _here
	build("Journal", "Back to the island")
	if not Kit.big():
		top.add_child(_letters())
	if _next:
		var b := Kit.button("Next unsolved", "main")
		b.pressed.connect(func() -> void: pane_wanted.emit(_next))
		top.add_child(b)
	_fill()


func _ready() -> void:
	super()
	Ads.changed.connect(_offer)
	_offer()
	if _at > Isles.span(Isles.chapter(_at)).x:
		_unfold(_at)


func _letters() -> Button:
	var b := Kit.button("Letters", "stone")
	b.pressed.connect(func() -> void: letters_wanted.emit())
	return b


func _fill() -> void:
	Kit.clear(body)
	if Kit.big():
		body.add_child(_letters())
	var c := Isles.chapter(_at)
	if _open > Isles.span(0).y:
		body.add_child(_chapters(c))
	var span := Isles.span(c)
	var have := Levels.tally(span.x, span.y)
	var all := Levels.tally()
	var sums := Words.count("{chapter}: {have} of {n} pane restored.|{chapter}: {have} of {n} panes restored.", have.y, {"chapter": Words.of(Isles.CHAPTERS[c].name), "have": have.x})
	body.add_child(Kit.paragraph(sums + " " + Words.fill("{have} of {all} in all.", {"have": all.x, "all": all.y}) if _open > span.y or c > 0 else sums, 28, Kit.PALE))
	body.add_child(_key())
	for i in range(span.x, mini(span.y, _open)):
		body.add_child(_island(i) if i == _at else _folded(i))
	if _open < span.y:
		body.add_child(_shut())
		var beyond := span.y - _open - 1
		if beyond > 0:
			body.add_child(Kit.paragraph(Words.count("{n} more island lies beyond it in this chapter.|{n} more islands lie beyond it in this chapter.", beyond), 28, Kit.PALE))


func _unfold(i: int) -> void:
	_at = i
	_fill()
	for _wait in 2:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	for n in body.get_children():
		if n.has_meta("unfolded"):
			scroll.scroll_vertical = int(n.position.y) - 12


## How far an island is, such as "In progress. 4 of 12 panes."
static func tally(i: int) -> String:
	var ids := Levels.visible_ids(i)
	return Words.sentences([Words.of(STATE_TEXT[Levels.window_state(i)]),
			Words.count("{have} of {n} pane|{have} of {n} panes", ids.size(), {"have": Levels.solved_count(ids)})])


static func _state_of(i: int) -> String:
	var state := Levels.window_state(i)
	return Words.of(STATE_MORE[state]) if STATE_MORE.has(state) else Words.of(STATE_TEXT[state])


## One button for each chapter that has been reached.
func _chapters(now: int) -> Control:
	var flow := Kit.flow(8)
	var group := ButtonGroup.new()
	for c in Isles.chapter(_open - 1) + 1:
		var b := Kit.button(Isles.CHAPTERS[c].name)
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = c == now
		for state in ["pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(state, Kit.box(Kit.AMBER, Vector2(20, 16), Kit.INK, 5))
		b.pressed.connect(func() -> void:
			var span := Isles.span(c)
			_unfold(_here if Isles.chapter(_here) == c else mini(span.y, _open) - 1))
		flow.add_child(b)
	return flow


## The island whose bridge is not open yet, and what it takes.
func _shut() -> Control:
	var need := Levels.gate_need(_open - 1) - Levels.solved_count(Levels.visible_ids(_open - 1))
	var shut := PanelContainer.new()
	shut.add_theme_stylebox_override("panel", Kit.box(Kit.STONE_UP, Vector2(28, 22)))
	var col := VBoxContainer.new()
	shut.add_child(col)
	col.add_child(Kit.label(Levels.ISLANDS[_open].name, 42, Kit.IVORY, Kit.display()))
	col.add_child(Kit.paragraph(Words.count("Restore {n} more pane in {island} to open its bridge.|Restore {n} more panes in {island} to open its bridge.", need, {"island": Levels.island_name(_open - 1)}), 28, Kit.PALE))
	return shut


## An island in short. A tap unfolds it.
func _folded(i: int) -> Control:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	panel.add_child(row)
	row.add_child(_window(i, 96))
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(col)
	col.add_child(Kit.wrapped_label(Levels.ISLANDS[i].name, 40, Kit.INK, Kit.display()))
	var ids := Levels.visible_ids(i)
	col.add_child(Kit.paragraph(tally(i), 27, Kit.INK_SOFT))
	var b := Kit.wrapped(Kit.button("Show panes"))
	b.custom_minimum_size.x = 220
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.accessibility_name = Words.fill("Show the panes of {island}", {"island": Levels.island_name(i)})
	b.pressed.connect(_unfold.bind(i))
	row.add_child(b)
	return panel


## What the shapes mean: one badge per tier.
func _key() -> Control:
	var flow := Kit.flow(28)
	for pair: Array in [[1, "Clear, 1 and 2"], [4, "Amber, 3 to 5"], [7, "Ruby, 6 and 7"]]:
		var item := HBoxContainer.new()
		item.add_child(Badge.make(pair[0]))
		item.add_child(Kit.label(pair[1], 27, Kit.PALE))
		flow.add_child(item)
	return flow


func _island(i: int) -> Control:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	panel.add_child(row)
	panel.set_meta("unfolded", true)
	row.add_child(_window(i, 150))
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	row.add_child(col)
	col.add_child(Kit.label(Levels.ISLANDS[i].name, 44, Kit.INK, Kit.display()))
	col.add_child(Kit.paragraph(Words.sentences([Words.of(Levels.ISLANDS[i].intro), _state_of(i)]), 27, Kit.INK_SOFT))
	var tiles := Kit.flow(10)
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
		col.add_child(Kit.paragraph(Words.count("{n} hidden pane not found yet.|{n} hidden panes not found yet.", missing), 27, Kit.INK_SOFT))
		_reveal = Kit.wrapped(Kit.button("Ad: show a hidden pane"))
		_reveal.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_reveal.custom_minimum_size.x = 420
		_reveal.pressed.connect(_ask_reveal.bind(i))
		_reveal.set_meta("island", i)
		col.add_child(_reveal)
	_told = Kit.paragraph("", 27)
	_told.visible = false
	col.add_child(_told)
	_offer()
	if i != _here:
		var go := Kit.wrapped(Kit.button("Go here"))
		go.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		go.custom_minimum_size.x = 240
		go.accessibility_name = Words.fill("Go to {island}", {"island": Levels.island_name(i)})
		go.pressed.connect(func() -> void: visit_wanted.emit(i))
		col.add_child(go)
	return panel


## The button is there only while its ad is loaded.
func _offer() -> void:
	if is_instance_valid(_reveal) and not _reveal.is_queued_for_deletion():
		_reveal.visible = Ads.offers("find_hidden", str(_reveal.get_meta("island")))


func _ask_reveal(i: int) -> void:
	AdOffer.ask(self, "Show a hidden pane?", Words.fill("Watch an ad, and a hidden pane of {island} appears here and on the island.", {"island": Levels.island_name(i)}),
			"find_hidden", str(i), _after_reveal.bind(i))


func _after_reveal(result: int, i: int) -> void:
	if result == Ads.EARNED:
		for id in Levels.hidden_ids(i):
			if not Save.found.has(id) and not Save.is_solved(id):
				Save.found[id] = true
				Save.write()
				break
		_fill()
	_told.text = Words.of("You found a hidden pane." if result == Ads.EARNED else AdOffer.excuse(result))
	_told.visible = true
	Reader.say(_told.text)


## A small picture of the great window that opens the large one.
func _window(i: int, wide: float) -> Button:
	var see := Button.new()
	see.flat = true
	see.mouse_filter = Control.MOUSE_FILTER_PASS
	see.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	see.accessibility_name = Words.fill("See the window of {island}", {"island": Levels.island_name(i)})
	see.tooltip_text = Words.of("See the window")
	see.custom_minimum_size = Vector2(wide, maxf(96, wide * WindowArt.shape(i)))
	see.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	see.pressed.connect(func() -> void:
		Sound.play("tap")
		window_wanted.emit(i))
	var art := WindowArt.new()
	art.island = i
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	see.add_child(art)
	var lens := Control.new()
	lens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lens.set_anchors_preset(Control.PRESET_FULL_RECT)
	lens.draw.connect(func() -> void:
		var r := 26.0 if wide > 100 else 17.0
		var at := lens.size - Vector2(r, r) + Vector2(2, 2)
		lens.draw_circle(at, r, Kit.INK, true, -1, true)
		Icons.draw(lens, "whole", at, r * 1.08, Kit.IVORY))
	see.add_child(lens)
	return see


func _tile(id: String, text: String, k: int) -> Button:
	var t := PaneTile.new()
	t.text_mark = text
	t.state = Levels.pane_state(id)
	t.is_next = id == _next
	t.glass = k % Kit.GLASSES
	t.pane = Levels.panes[id]
	t.accessibility_name = Levels.pane_text(id)
	t.tooltip_text = t.accessibility_name
	t.pressed.connect(func() -> void: pane_wanted.emit(id))
	return t


## A chip of glass with the pane's place on the island, its difficulty and its number.
## The glass is whole when restored, half when started and blank before that.
class PaneTile:
	extends Button
	var text_mark := ""
	var state := ""
	var is_next := false
	var glass := 0  # number in the palette
	var pane: Pane
	var _chip := 72.0
	var _code := ""
	var _glass: Control
	var _over: Control

	func _init() -> void:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for s in ["normal", "hover", "pressed"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		mouse_filter = Control.MOUSE_FILTER_PASS
		pressed.connect(func() -> void: Sound.play("tap"))
		Motion.answer(self)
		_glass = Kit.glass_layer(self, _draw_glass)
		_over = Control.new()
		_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_over.set_anchors_preset(Control.PRESET_FULL_RECT)
		_over.draw.connect(_draw_words)
		add_child(_over)

	func _ready() -> void:
		_code = pane.number()
		_chip = maxf(72, Kit.fs(34) * 1.7)
		custom_minimum_size = Vector2(_chip + 36 + _width(_code, 24), maxf(96, _chip + 24))

	func _width(text: String, s: int) -> float:
		return Kit.bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.fs(s)).x

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var fill := Kit.AMBER if is_next else Kit.IVORY_DOWN
		if get_draw_mode() == DRAW_PRESSED:
			fill = fill.darkened(0.15)
		draw_style_box(Kit.box(fill, Vector2.ZERO, Kit.INK, 3 if Save.settings.high_contrast else 0), r)
		var chip := _chip_rect()
		Swatch.lead_frame(self, chip)
		draw_rect(chip.grow(-5), Kit.IVORY)

	func _chip_rect() -> Rect2:
		return Rect2(Vector2(12, (size.y - _chip) / 2), Vector2(_chip, _chip))

	func _draw_glass() -> void:
		var r := _chip_rect().grow(-5)
		if state == "restored":
			_glass.draw_rect(r, Kit.glass(glass))
		elif state == "started":
			_glass.draw_colored_polygon(PackedVector2Array([r.position + Vector2(0, r.size.y), r.position + Vector2(r.size.x, 0), r.end]), Kit.glass(glass))

	func _draw_words() -> void:
		var chip := _chip_rect()
		var mid := chip.get_center()
		var s := Kit.fs(34)
		if state != "open":
			# Numbers sit on an ivory stud so they read on every colour.
			_over.draw_circle(mid, _chip * 0.36, Kit.LEAD, true, -1, true)
			_over.draw_circle(mid, _chip * 0.32, Kit.IVORY, true, -1, true)
			s = int(s * 0.86)
		var w := Kit.bold.get_string_size(text_mark, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
		_over.draw_string(Kit.bold, mid + Vector2(-w / 2, s * 0.34), text_mark, HORIZONTAL_ALIGNMENT_LEFT, -1, s, Kit.INK)
		var x := chip.end.x + 12 + _width(_code, 24) / 2
		var line := Kit.fs(24)
		var radius := minf((size.y - line - 14) / 2, line * 0.95)
		Badge.paint(_over, Vector2(x, 6 + radius), radius, pane.difficulty)
		_over.draw_string(Kit.bold, Vector2(chip.end.x + 12, size.y - 10), _code, HORIZONTAL_ALIGNMENT_LEFT, -1, line, Kit.INK)
