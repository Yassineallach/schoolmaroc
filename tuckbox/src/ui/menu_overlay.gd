class_name MenuOverlay
extends Control
## Settings, the achievements, and the way out of a level when one is being played.

signal closed
signal levels_wanted
signal mine_wanted
signal ending_wanted
signal progress_cleared

var in_level := false
var way_out := ""  # what the button out of here says, when it is not the map
var _panel: PanelContainer
var _scroll: ScrollContainer
var _quiet: Button  # the ad for an hour without ads between puzzles
var _quiet_words: Label
var _quiet_for := 0  # minutes left
var _page := ""  # "" for the settings, "ask" before forgetting, "awards" for the achievements


func _ready() -> void:
	z_index = 6  # over a Toast as well
	_panel = PanelContainer.new()
	add_child(_panel)
	_fill()
	resized.connect(_place)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.12)
	Juice.pop_in(_panel, 0.0, 0.9)
	Sound.play("sheet", -6.0)


## Goes away by itself. Whatever lies below can be used at once.
func leave() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	mouse_behavior_recursive = MOUSE_BEHAVIOR_DISABLED
	focus_behavior_recursive = FOCUS_BEHAVIOR_DISABLED
	set_process(false)
	Sound.play("sheet_away", -8.0)
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "modulate:a", 0.0, 0.11)
	if not Progress.calm:
		_panel.offset_transform_enabled = true
		tween.tween_property(_panel, "offset_transform_scale", Vector2.ONE * 0.94, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(queue_free)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(Palette.INK, 0.55))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		closed.emit()


func _fill() -> void:
	for child in _panel.get_children():
		_panel.remove_child(child)
		child.queue_free()  # one of its buttons may be the one being pressed
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	if _page == "awards":
		_fill_awards()
		return
	_panel.add_child(_scroll)
	var halves := HBoxContainer.new()
	halves.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	halves.add_theme_constant_override("separation", 48)
	_scroll.add_child(halves)
	var list := _column(halves)

	_quiet = null
	var first: Button
	if _page == "ask":
		var ask := Kit.label("Forget every solved puzzle and every achievement? This cannot be undone.", 32)
		ask.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		list.add_child(ask)
		first = Kit.button("Keep my progress", func() -> void: _turn_to(""))
		list.add_child(first)
		list.add_child(Kit.button("Forget it all", func() -> void:
			Progress.forget_everything()
			_turn_to("")
			progress_cleared.emit(), true))
	else:
		first = Kit.button("Back to the puzzle" if in_level and way_out != "Back to the map" else "Close", func() -> void: closed.emit(), true)
		list.add_child(first)
		if in_level:
			list.add_child(Kit.button(way_out, func() -> void: levels_wanted.emit()))
		else:
			list.add_child(Kit.button("My puzzles", func() -> void: mine_wanted.emit()))
			if Catalog.has_ended():
				list.add_child(Kit.button("Walk out again", func() -> void: ending_wanted.emit()))
		list.add_child(Kit.button("Achievements: %d of %d" % [Achievements.earned_count(), Achievements.total()], func() -> void: _turn_to("awards")))
		_quiet = Kit.button("Watch an ad: no ads between puzzles for 1 hour", _ask_for_quiet)
		_quiet.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_quiet_words = Kit.label("", 28)
		_quiet_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_quiet_words.accessibility_live = AccessibilityServer.LIVE_POLITE
		list.add_child(_quiet)
		list.add_child(_quiet_words)
		_quiet.visible = Ads.can_watch("quiet_hour")
		_quiet_words.hide()
		list.add_child(_switch("Arrow buttons", "arrows"))
		if not in_level:
			list.add_child(Kit.button("Forget my progress", func() -> void: _turn_to("ask")))
		if Ads.needs_privacy_button():
			list.add_child(Kit.button("Privacy choices", Ads.show_privacy))
		if OS.is_debug_build():
			list.add_child(_switch("Open all (test build)", "open_all", func() -> void: progress_cleared.emit()))
		if not Input.get_connected_joypads().is_empty() or WalkScreen.by_pad:
			var words := Kit.label("Controller: A choose, B undo, RB redo, Y start again, Start this menu", 26)
			words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			list.add_child(words)
		var switches := _column(halves)
		switches.add_child(_volume("Music", "music", func() -> void: Sound.refresh_music(0.12)))
		switches.add_child(_volume("Sounds", "sounds", func() -> void: Sound.play("cover", -4.0)))
		switches.add_child(_pace())
		switches.add_child(_switch("Vibration", "vibration"))
		switches.add_child(_switch("Marks on boxes", "shapes"))
		switches.add_child(_switch("Less movement", "calm"))
	_place.call_deferred()
	first.grab_focus.call_deferred(true)
	_to_top.call_deferred()


## Ads come and go, and so does the button for one.
func _process(_delta: float) -> void:
	if _quiet == null:
		return
	var left := ceili(Ads.quiet_left() / 60.0)
	if left > 0 or _quiet_for > 0:
		_quiet_words.text = "" if left == 0 else "No ads between puzzles for %s." % ("1 more minute" if left == 1 else "%d more minutes" % left)
	_quiet_for = left
	var offer := Ads.can_watch("quiet_hour")
	if offer != _quiet.visible or (_quiet_words.text != "") != _quiet_words.visible:
		if _quiet.has_focus() and not offer:
			_quiet.find_next_valid_focus().grab_focus(true)
		_quiet.visible = offer
		_quiet_words.visible = _quiet_words.text != ""
		_place.call_deferred()


func _ask_for_quiet() -> void:
	Ads.watch("quiet_hour", Callable(), func() -> void:
		if Ads.quiet_left() <= 0.0:
			_quiet_words.text = "The ad did not play to its end, so nothing has changed."
			Juice.refuse(_quiet_words))


## Taking the focus scrolls to it before the list has its size.
func _to_top() -> void:
	await get_tree().process_frame
	_scroll.scroll_vertical = 0


func _column(parent: Control) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.custom_minimum_size.x = 420
	column.add_theme_constant_override("separation", 14)
	parent.add_child(column)
	return column


func _turn_to(page: String) -> void:
	_page = page
	_fill()
	Juice.slide_in(_panel.get_child(0), Vector2(-36 if page == "" else 36, 0))


## One page back. False when there is none and the menu may close.
func go_back() -> bool:
	if _page == "":
		return false
	_turn_to("")
	return true


## Surprises on the left, work done on the right. What a surprise is stays hidden until it
## has happened, because finding it out is the game.
func _fill_awards() -> void:
	var page := VBoxContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", 20)
	_panel.add_child(page)
	var back := Kit.button("Back to the settings", func() -> void: _turn_to(""), true)
	page.add_child(back)
	var halves := HBoxContainer.new()
	halves.add_theme_constant_override("separation", 48)
	halves.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.add_child(halves)
	page.add_child(_scroll)  # the way back stays put above it
	for half: Array in [["Things to find", Achievements.FINDS], ["Things to do", Achievements.DEEDS]]:
		var column := _column(halves)
		column.add_theme_constant_override("separation", 6)
		var got: int = half[1].filter(func(a: Dictionary) -> bool: return Progress.has_earned(a.id)).size()
		column.add_child(Kit.label("%s, %d of %d" % [half[0], got, half[1].size()], 32, true))
		for a: Dictionary in half[1]:
			column.add_child(_award(a))
	_place.call_deferred()
	back.grab_focus.call_deferred(true)


## A line that can be stepped to with keys or a controller, so the list scrolls along.
func _award(a: Dictionary) -> Control:
	var earned := Progress.has_earned(a.id)
	var title: String = a.name
	var words: String = a.how
	if not earned and a.has("world"):
		title = "Still to find"
		words = "Look in %s" % Achievements.where(a)
	elif not earned:
		var so_far := Achievements.progress(a.id)
		if so_far.y > 1:
			words += ". %d so far" % so_far.x
	var line := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		line.add_theme_constant_override("margin_" + side, 8)
	line.focus_mode = Control.FOCUS_ALL
	line.mouse_filter = Control.MOUSE_FILTER_PASS
	line.accessibility_name = "%s. %s. %s" % [title, words, "Earned" if earned else "Not yet"]
	line.draw.connect(func() -> void:
		if line.has_focus(true):
			line.draw_style_box(Kit.focus_ring(), Rect2(Vector2.ZERO, line.size).grow(-6.0)))
	line.focus_entered.connect(line.queue_redraw)
	line.focus_exited.connect(line.queue_redraw)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(row)
	row.add_child(Badge.make(a, earned, 84.0))
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text.add_theme_constant_override("separation", 0)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(text)
	for part: Label in [Kit.label(title, 30, true), Kit.label(words, 25)]:
		part.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if not earned:
			part.add_theme_color_override("font_color", Palette.INK_SOFT)
		text.add_child(part)
	return line


func _volume(text: String, key: String, after: Callable) -> Control:
	var bar := VolumeBar.make(Progress.get(key), text + " volume")
	bar.value_changed.connect(func(to: float) -> void:
		Progress.set(key, to)
		Progress.save()
		after.call())
	return _with_bar(text, bar)


## How fast everything moves, from slower to very fast.
func _pace() -> Control:
	var last := Progress.PACES.size() - 1
	var bar := VolumeBar.make(float(Progress.speed) / last, "Speed of movement", last)
	bar.value_changed.connect(func(to: float) -> void:
		Progress.speed = roundi(to * last)
		Progress.save()
		Sound.play("step", -6.0))
	return _with_bar("Speed", bar)


func _with_bar(text: String, bar: VolumeBar) -> Control:
	var row := HBoxContainer.new()
	var name_label := Kit.label(text, 32)
	name_label.custom_minimum_size.x = 150
	var inset := MarginContainer.new()
	inset.add_theme_constant_override("margin_left", 12)
	inset.add_theme_constant_override("margin_right", 12)
	inset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	row.add_child(bar)
	inset.add_child(row)
	return inset


func _switch(text: String, key: String, after := Callable()) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.button_pressed = Progress.get(key)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size.y = Kit.TOUCH
	dress_switch(b)
	Juice.button(b)
	b.toggled.connect(func(on: bool) -> void:
		Progress.set(key, on)
		Progress.save()
		Sound.play("tap", -4.0)
		if after.is_valid():
			after.call())
	return b


## Words on the left, a knob on the right.
static func dress_switch(b: Button) -> void:
	var flat := StyleBoxEmpty.new()
	flat.content_margin_left = 12
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, flat)
	b.add_theme_color_override("font_pressed_color", Palette.INK)
	b.toggled.connect(func(on: bool) -> void:  # the knob runs over, and a little too far
		if Progress.calm or not b.is_inside_tree():
			return
		var tween := b.create_tween()
		tween.tween_method(func(at: float) -> void:
			b.set_meta("knob", at)
			b.queue_redraw(), 0.0 if on else 1.0, 1.0 if on else 0.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_callback(b.remove_meta.bind("knob")))
	b.draw.connect(func() -> void:
		var track := Rect2(b.size.x - 118.0, b.size.y * 0.5 - 28.0, 106.0, 56.0)
		var on := b.button_pressed
		var at: float = b.get_meta("knob", 1.0 if on else 0.0)
		b.draw_style_box(_track_style(at), track)
		var knob := Rect2(track.position + Vector2(lerpf(6.0, 56.0, at), 5.0), Vector2(44, 46))
		b.draw_style_box(Kit.block(Palette.BONE, true), knob))


static func _track_style(on: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Palette.INK_SOFT.lerp(Palette.GREEN, clampf(on, 0.0, 1.0))
	s.set_corner_radius_all(14)
	return s


func _place() -> void:
	var safe := Kit.safe_rect(self).grow(-28.0)
	var width := minf(safe.size.x, 620.0 if _page == "ask" else 1060.0)
	var list: Control = _scroll.get_child(0)
	var height := minf(safe.size.y, list.get_combined_minimum_size().y + 74.0 + (Kit.TOUCH + 20.0 if _page == "awards" else 0.0))
	_panel.size = Vector2(width, height)
	_panel.position = safe.position + (safe.size - _panel.size) * 0.5
	queue_redraw()
