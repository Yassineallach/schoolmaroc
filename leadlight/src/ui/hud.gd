class_name Hud
extends Control
## Overlay on the islands: where you are, and the ways out.

signal journal_wanted
signal workshop_wanted
signal next_wanted

var world: World
var _place: Label
var _count: Label
var _toast: PanelContainer
var _toast_text: Label
var _margins: MarginContainer
var _next: Button
var _toast_tween: Tween
var card: NoteCard
var _motes := Motes.new()
var _later: Array[Dictionary] = []  # pages for it that wait for the news to end
var _read_spot := Vector2.ZERO
var in_flight: Array[String] = []  # panes that do not count until they are in the window


func _init(w: World) -> void:
	world = w
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_to_group("map")
	gui_input.connect(world.touch)
	add_child(MapBadges.new(world))
	_margins = MarginContainer.new()
	_margins.set_anchors_preset(Control.PRESET_FULL_RECT)
	_margins.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_margins)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_margins.add_child(column)

	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(top)
	var sign_box := PanelContainer.new()
	sign_box.add_theme_stylebox_override("panel", Kit.box(Kit.STONE, Vector2(24, 10)))
	sign_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(sign_box)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	sign_box.add_child(words)
	_place = Kit.label("", 42, Kit.IVORY, Kit.display())
	_count = Kit.label("", 27, Kit.PALE)
	words.add_child(_place)
	words.add_child(_count)
	top.add_child(Kit.spacer())
	var prefs := _stone_icon("settings", "Settings", false)
	prefs.pressed.connect(func() -> void: SettingsSheet.open(get_parent()))
	top.add_child(prefs)

	column.add_child(Kit.spacer())
	_toast = PanelContainer.new()
	_toast.add_theme_stylebox_override("panel", Kit.box(Kit.IVORY, Vector2(24, 14)))
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.visible = false
	_toast.offset_transform_enabled = true
	_toast.offset_transform_visual_only = true
	_toast.custom_minimum_size.x = 620 + 400 * (Save.settings.text_size - 1)
	_toast.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_toast_text = Kit.paragraph("", 30)
	_toast_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_child(_toast_text)
	column.add_child(_toast)
	card = NoteCard.new()
	column.add_child(card)
	var bottom := HBoxContainer.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(bottom)
	var journal := _stone_icon("journal", "Journal", true)
	journal.pressed.connect(func() -> void: journal_wanted.emit())
	bottom.add_child(journal)
	var bench := _stone_icon("bench", "Workshop", true)
	bench.pressed.connect(func() -> void: workshop_wanted.emit())
	bottom.add_child(bench)
	bottom.add_child(Kit.spacer())
	_next = Kit.button("Walk to next pane", "main")
	_next.custom_minimum_size.y = 112
	_next.mouse_filter = Control.MOUSE_FILTER_STOP
	_next.pressed.connect(func() -> void: next_wanted.emit())
	bottom.add_child(_next)
	add_child(_motes)
	if Save.settings.left_handed:
		for row: HBoxContainer in [top, bottom]:
			for c in row.get_children():
				row.move_child(c, 0)
	world.island_changed.connect(func(_i: int) -> void:
		refresh()
		Motion.deal(self, [_place, _count]))
	world.pane_found.connect(func(_id: String) -> void:
		refresh()
		say(Words.of("You found a hidden pane.")))
	resized.connect(_fit)


func _stone_icon(id: String, text: String, named: bool) -> IconButton:
	var b := IconButton.make(id, text, named)
	b._fill = Kit.STONE
	b.mouse_filter = Control.MOUSE_FILTER_STOP  # or the island behind takes the tap too
	b.widen(132 if named else 96)
	return b


func _ready() -> void:
	Motion.breathe(_next)
	_fit()
	refresh()


## A pane has come to its window. Lights fly on from there to the count, which takes a jump.
## "at_once" for a player who did not wait.
func land(id: String, at_once: bool) -> void:
	var count := func() -> void:
		refresh()
		Motion.bump(_count, 0.2, Vector2(0, 0.5))
	var from: Variant = world.on_screen(world.shard_place(id).origin)
	if at_once or from == null or not is_visible_in_tree():
		_motes.finish()
		count.call()
	else:
		_motes.fly(from, _count.get_global_rect().get_center() - global_position, world.pane_light(id), count)


func hurry() -> void:
	_motes.finish()


func _fit() -> void:
	Kit.fit_margins(_margins, self)


func refresh() -> void:
	var i := world.island
	var ids := Levels.visible_ids(i)
	_place.text = Levels.island_name(i)
	_count.text = Words.count("{have} of {n} pane|{have} of {n} panes", ids.size(), {"have": Levels.solved_count(ids, in_flight)})
	_next.visible = Levels.next_id() != ""


## For the reader: what lies under a finger on the open map.
func read_at(at: Vector2) -> String:
	_read_spot = at
	var id := world.altar_at(at)
	if id:
		return Levels.pane_text(id)
	var i := world.window_at(at)
	return Words.fill("The great window of {island}", {"island": Levels.island_name(i)}) if i >= 0 else Words.of("Island")


func read_act() -> void:
	if world.altar_at(_read_spot) or world.window_at(_read_spot) >= 0:
		world._tap(_read_spot)


func say(text: String, secs := 3.5) -> void:
	Reader.say(text)
	_toast_text.text = text
	var fresh := not _toast.visible
	_toast.visible = true
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	if fresh:
		_slide_toast(0.0)
		Motion.add(_toast_tween, "told", _slide_toast)
	else:
		_slide_toast(1.0)
	_toast_tween.tween_interval(secs)
	Motion.add(_toast_tween, "heard", func(k: float) -> void: _slide_toast(1.0 - k))
	_toast_tween.tween_callback(func() -> void:
		_toast.hide()
		_tell_now())


## A note of the story, once the news before it has been read.
func tell(pages: Array[Dictionary]) -> void:
	_later.append_array(pages)
	if not _toast.visible:
		_tell_now()


func _tell_now() -> void:
	card.tell(_later)
	_later.clear()


func _slide_toast(k: float) -> void:
	_toast.modulate.a = clampf(k, 0, 1)
	_toast.offset_transform_position.y = 0.0 if Motion.still() else 54.0 * (1.0 - k)
