extends Node
## Lays out every screen at each text size, for both hands and four screen shapes, and
## checks that nothing is cut off, off screen, overlapping or too small to touch.
## Run: godot --headless -s tests/drive_main.gd -- node=layout [part=0/2] [lang=all|de,fr,...] [text=1,2]
## With lang= it takes other languages, on the two narrowest shapes and for the right hand only.

const SHAPES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 720), Vector2i(1680, 720), Vector2i(1280, 960)]
const TOUCH := 96.0  # 48 dp

var checked := 0
var faults := {}
var save: Node
var levels: Node
var main: Control


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for _i in 4:
		await get_tree().process_frame
	Engine.max_fps = 0
	save = get_tree().root.get_node("Save")
	levels = get_tree().root.get_node("Levels")
	save.path = "user://layout_test_%d.json" % OS.get_process_id()
	save.settings.merge({"reduced_motion": true, "sounds": 0.0, "frame_rate": 0.0}, true)
	for id: String in levels.panes:
		if levels.panes[id].island < 5:
			save.solved[id] = true
	save.told = Story.FIRST_NOTE + 39
	for t in RuleBook.ORDER:
		save.rules_seen[t] = true
	save.custom = [{"id": "my-1", "title": "A long name for a pane to share", "rows": ["....", "...."], "rules": [], "clues": [], "solution": ["aabb", "aabb"]}]
	var part := [0, 1]
	var tongues := ["en"]
	var sizes: Array = save.CHOICES.text_size
	for a in OS.get_cmdline_user_args():
		if a.begins_with("part="):
			part = Array(a.substr(5).split("/")).map(func(n: String) -> int: return int(n))
		if a.begins_with("lang="):
			tongues = Words.TONGUES.keys().slice(1) if a == "lang=all" else Array(a.substr(5).split(","))
		if a.begins_with("text="):
			sizes = Array(a.substr(5).split(",")).map(func(t: String) -> float: return float(t))
	var n := 0
	for language: String in tongues:
		save.settings.language = language
		for shape in SHAPES if language == "en" else [SHAPES[0], SHAPES[3]]:
			for text: float in sizes:
				for left: bool in [false, true] if language == "en" else [false]:
					n += 1
					if n % part[1] == part[0]:
						await _screens(shape, text, left)
	for f: String in faults:
		print("FAIL %s  (%d times, first at %s)" % [f, faults[f][0], faults[f][1]])
	print("layout %d: %d controls checked, %d faults" % [part[0], checked, faults.size()])
	DirAccess.remove_absolute(save.path)
	DirAccess.remove_absolute(save.path + ".ads")
	get_tree().quit(1 if faults.size() else 0)


func _screens(shape: Vector2i, text: float, left: bool) -> void:
	get_tree().root.size = shape
	save.settings.text_size = text
	save.settings.left_handed = left
	var where := "%s %dx%d, %d%%%s" % [save.settings.language, shape.x, shape.y, text * 100, ", left" if left else ""]
	main = get_tree().root.get_node("Main")
	main._change_look()
	var hard := "6-6"
	var steps := {
		"title": func() -> void:
			if main._title:
				main._title.free()
			main._make_title(),
		"map": func() -> void:
			main._drop_title()
			main._show_world(),
		"settings": func() -> void: SettingsSheet.open(main),
		"language": func() -> void: SettingsSheet._choose_language(main),
		"clear": func() -> void: SettingsSheet._ask_clear(main),
		"restore": func() -> void: SettingsSheet._paste(main),
		"journal": func() -> void: main._open_journal(),
		"window": func() -> void: main._open_window(4, main._show_world),
		"workshop": func() -> void: main._open_workshop(),
		"puzzle": func() -> void: main.open_pane(hard),
		"puzzle lead": func() -> void: main._page._pick_tool("cut"),
		"puzzle notes": func() -> void: main._page._pick_tool("note"),
		"puzzle says": func() -> void: main._page._say(Words.sentences([Words.of("These leads do not belong here."), Words.of("Go back undoes it and all that followed.")])),
		"puzzle bank": func() -> void: main.open_pane("15-4"),
		"puzzle crowded": func() -> void: main.open_pane("35-12"),
		"puzzle named": func() -> void: main.open_pane("2-7"),
		"puzzle again": func() -> void: main.open_pane(hard),
		"rule card": func() -> void: RuleCard.open(main._page, "compass", {}, true),
		"more": func() -> void: main._page._open_more(),
		"map says": func() -> void:
			main._show_world()
			main.hud.say(Words.fill("Every pane in sight is set. The window of {island} turns silver.", {"island": Levels.island_name(3)}), 5.0),
		"letter": func() -> void: main._show_letter(func() -> void: pass),
		"note": func() -> void:
			main.hud._toast.hide()
			var longest: Array = Story.NOTES.duplicate()
			longest.sort_custom(func(a: String, b: String) -> bool: return Words.of(a).length() > Words.of(b).length())
			main.hud.card._pages.clear()
			main.hud.card._open = false
			main.hud.tell([{"title": "The Quarrelling Pines", "text": longest[0]}] as Array[Dictionary]),
		"letters": func() -> void:
			main.hud.card.turn()
			main._open_letters(),
		"ending": func() -> void: main._come_home(),
		"ending words": func() -> void:
			main._ending.next()
			main._ending.next(),
		"ending names": func() -> void: main._ending.next(),
		"ending over": func() -> void:
			for _k in 2:
				main._ending.next()
			main.hud.card.turn()
			save.told = Story.FIRST_NOTE + 39,
		"solved": func() -> void:
			main.open_pane("3-1")
			main._page._show_done(true),
		"editor": func() -> void: main._open_editor(save.custom[0].duplicate(true)),
		"editor clues": func() -> void: main._page._mode("clue"),
		"editor outline": func() -> void: main._page._mode("hole"),
		"editor rules": func() -> void: main._page._open_rules(),
		"puzzle ad": func() -> void:
			_bring_ads()
			main.open_pane(hard),
		"puzzle ad lead": func() -> void: main._page._pick_tool("cut"),
		"puzzle ad bank": func() -> void: main.open_pane("15-4"),
		"puzzle ad crowded": func() -> void: main.open_pane("35-12"),
		"ad offer": func() -> void: main._page._on_hint(),
		"ad refused": func() -> void: main._page._say(AdOffer.excuse(Ads.EARLY)),
		"journal ad": func() -> void: main._open_journal(),
		"journal ad offer": func() -> void: main._page._ask_reveal(3),
		"journal ad refused": func() -> void: main._page._after_reveal(Ads.EARLY, 3),
		"settings privacy": func() -> void: SettingsSheet.open(main),
	}
	if save.settings.language != "en":
		for rule: String in RuleBook.ORDER:
			steps["card " + rule] = func() -> void: RuleCard.open(main, rule, {"n": 12, "lo": 10, "hi": 12}, true)
	for name: String in steps:
		steps[name].call()
		for _i in 4:
			await get_tree().process_frame
		_check(name, where)
		for s in get_tree().get_nodes_in_group("sheets"):
			s.remove_from_group("sheets")
			s.free()
	main._show_world()
	Ads.use(AdProvider.new(), save.path + ".ads")


## Fills every placement, so that all buttons for ads are there.
func _bring_ads() -> void:
	var fake: AdProvider = preload("res://tests/fake_ads.gd").new()
	fake.takes = 0.0
	fake.needs_privacy = true
	Ads.use(fake, save.path + ".ads")
	fake.event.emit("started", "")
	Ads._process(0.0)
	fake.answer()


func _fault(what: String, where: String) -> void:
	if faults.has(what):
		faults[what][0] += 1
	else:
		faults[what] = [1, where]


func _name_of(c: Control) -> String:
	for text: Variant in [c.accessibility_name, c.get("text"), c.get("caption"), c.name]:
		if text:
			return "%s \"%s\"" % [c.get_script().get_global_name() if c.get_script() else c.get_class(), str(text).left(44)]
	return str(c)


func _scroller(c: Control) -> ScrollContainer:
	var up := c.get_parent()
	while up:
		if up is ScrollContainer:
			return up
		up = up.get_parent()
	return null


func _check(screen: String, where: String) -> void:
	var sheets := get_tree().get_nodes_in_group("sheets")
	var top: Node = sheets[-1] if not sheets.is_empty() else main
	var view := Rect2(Vector2.ZERO, main.get_viewport_rect().size).grow(1)
	var buttons: Array[Control] = []
	for c: Control in top.find_children("*", "Control", true, false):
		if not c.is_visible_in_tree() or not (c is Label or c is Button or c is LineEdit or c is BoardView):
			continue
		checked += 1
		var r := c.get_global_rect()
		var who := "%s: %s" % [screen, _name_of(c)]
		var s := _scroller(c)
		var room := view if s == null else s.get_global_rect().grow(1)
		_check_spoken(c, who, where)
		if r.position.x < room.position.x or r.end.x > room.end.x:
			_fault(who + " is cut off at the side", where)
		if s == null and (r.position.y < room.position.y or r.end.y > room.end.y):
			_fault(who + " is cut off above or below", where)
		if s and s.is_visible_in_tree() and s.size.y < 90:
			_fault("%s: a list has under 90 units to scroll in" % screen, where)
		if c is Label:
			_check_label(c, who, where)
			continue
		if c is BoardView:
			if c.mouse_filter == Control.MOUSE_FILTER_STOP and minf(r.size.x, r.size.y) < 300:
				_fault(who + " has under 300 units", where)
			continue
		buttons.append(c)
		if c is IconButton and c.caption and c.caption_size() < 18:
			_fault("%s has a name of only %d units" % [who, c.caption_size()], where)
		# A colour on the ring has others only beside it, so it may be smaller.
		var least := Vector2(72, 60) if c is Swatch else Vector2(TOUCH, 56.0 if c is RuleRow else TOUCH)
		if r.size.x < least.x - 0.5 or r.size.y < least.y - 0.5:
			_fault("%s is too small to touch, %d x %d" % [who, r.size.x, r.size.y], where)
		var need: Vector2 = c.get_minimum_size()
		if need.x > r.size.x + 1 or need.y > r.size.y + 1:
			_fault(who + " is smaller than its text", where)
	for i in buttons.size():
		for j in range(i + 1, buttons.size()):
			var a := buttons[i]
			var b := buttons[j]
			if _scroller(a) != _scroller(b) or a.is_ancestor_of(b) or b.is_ancestor_of(a) or a.tooltip_text == "Show the whole pane" or b.tooltip_text == "Show the whole pane":
				continue
			if a.get_global_rect().grow(-2).intersects(b.get_global_rect().grow(-2)):
				_fault("%s: %s covers %s" % [screen, _name_of(a), _name_of(b)], where)


## In another script, English that was left over shows by its letters.
func _check_spoken(c: Control, who: String, where: String) -> void:
	if not save.settings.language in ["ru", "uk", "th", "ja", "ko", "zh_CN", "zh_TW"] or c is LineEdit or Words.TONGUES.values().has(c.get("text")):
		return
	var latin := RegEx.create_from_string("[A-Za-z]{2,}")
	for text: Variant in [c.get("text"), c.accessibility_name, c.tooltip_text]:
		if text and not Words._table.has(Story.GROUND) and (Story.texts().has(text) or Story.names().any(func(n: Array) -> bool: return text.contains(n[0]))):
			continue  # the story is still in English everywhere
		if text and latin.search(text) and not text.contains("Glazaria") and not text.contains("Quaternius") and not save.custom.any(func(p: Dictionary) -> bool: return p.title == text):
			_fault("%s is not translated: %s" % [who, text], where)
			return


func _check_label(l: Label, who: String, where: String) -> void:
	var up := l.get_parent()
	if up is Button and not up.get_global_rect().grow(2).encloses(l.get_global_rect()):
		_fault(who + " spills out of its button", where)
	if l.autowrap_mode == TextServer.AUTOWRAP_OFF:
		var font := l.get_theme_font("font")
		var wide := font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
		if wide > l.size.x + 2:
			_fault("%s is cut short" % who, where)
		return
	if ["th", "ja", "zh_CN", "zh_TW"].has(save.settings.language):
		return  # written without spaces
	# A word longer than its line gets broken in the middle.
	for word in l.text.split(" "):
		var wide := l.get_theme_font("font").get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
		if wide > l.size.x + 2:
			_fault("%s: \"%s\" is wider than its line" % [who, word], where)
