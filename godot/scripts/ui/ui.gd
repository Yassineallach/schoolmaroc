class_name GameUI
extends CanvasLayer
## Every screen of the game, built in code: menu, shows, practice, customize, settings,
## round intro, HUD, pause, eliminated, results, victory and rewards.

const TYPE_COLORS := {"race": UIKit.SKY, "survival": UIKit.PINK, "logic": Color("c9a2ff"), "points": UIKit.GREEN, "chase": Color("5fe3d0"), "team": Color("ffa24d"), "boss": Color("ff7d7d"), "glide": Color("9fe6ff"), "rhythm": Color("e79bff"), "bumper": Color("b8f060"), "tag": Color("ffb3c7"), "splash": Color("7db8ff"), "delivery": Color("ffc46b"), "final": UIKit.YELLOW}

var main
var root: Control
var screens := {}
var current := ""
var controls: TouchControls
var league: LeagueUI            # the screens of the league and the cup

# HUD bits
var hud: Control
var status_pill: PanelContainer
var timer_label: Label
var round_label: Label
var big_label: Label
var big_tween: Tween
var toast_box: VBoxContainer
var spec_bar: Control
var spec_name: Label
var fast_btn: Button
var fps_label: Label
var status_icon: TextureRect
var team_box: HBoxContainer
var team_bars: Array = []
var team_labels: Array = []
var tags: NameTags
var crew_panel: CrewPanel
var elim_panel: Control
var pause_btn: Button
var school: Control             # card with the lesson of the introduction
var school_now := ""
var top_row: Control

# customize
var cust_tab := "skins"
var cust_grid: GridContainer
var cust_side: VBoxContainer
var name_edit: LineEdit
var lock_tex: Texture2D

func _init(m) -> void:
	main = m
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS

func _ready() -> void:
	UIKit.large = bool(G.setting("large_text"))
	root = Control.new()
	root.theme = UIKit.build_theme()
	UIKit.full(root)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	league = LeagueUI.new(self)
	_build_hud()
	for n in ["loading", "menu", "goals", "shows", "practice", "customize", "settings", "keys", "intro", "pause", "results", "victory", "rewards", "confirm", "crew", "league", "cabinet", "standings", "podium"]:
		var c: Control = call("_build_" + n) if has_method("_build_" + n) else league.call("build_" + n)
		c.name = n
		c.visible = false
		root.add_child(c)
		screens[n] = c
	fps_label = UIKit.label("", 18, Color.WHITE)
	fps_label.position = Vector2(12, 4)
	fps_label.add_theme_color_override("font_outline_color", UIKit.INK)
	fps_label.add_theme_constant_override("outline_size", 6)
	root.add_child(fps_label)
	# lies over everything for the blink of an eye after a change of screens, see show_screen()
	shield = Control.new()
	shield.mouse_filter = Control.MOUSE_FILTER_STOP
	shield.visible = false
	_whole(shield)
	root.add_child(shield)
	G.settings_changed.connect(_on_settings)
	_on_settings()
	get_viewport().size_changed.connect(_keep_clear)
	_keep_clear()

var shield: Control
var shield_no := 0
var wholes: Array[Control] = []
var clear_of := Vector4.ZERO         # left, top, right, bottom

## Something that reaches to the very edges of the glass, also where the camera hole of a phone is.
func _whole(c: Control) -> void:
	UIKit.full(c)
	wholes.append(c)

## Buttons and texts stay clear of the camera hole and of rounded corners. `cut` is for tests: the strips to keep clear.
func _keep_clear(cut = null) -> void:
	if cut == null:
		cut = Vector4.ZERO
		if OS.has_feature("mobile"):
			var whole := Vector2(DisplayServer.window_get_size())
			var free := DisplayServer.get_display_safe_area()
			if whole.x > 0.0 and free.size.x > 0:
				cut = Vector4(free.position.x, free.position.y, whole.x - free.end.x, whole.y - free.end.y) * (get_viewport().get_visible_rect().size.x / whole.x)
	clear_of = Vector4(maxf(0.0, cut.x), maxf(0.0, cut.y), maxf(0.0, cut.z), maxf(0.0, cut.w))
	root.offset_left = clear_of.x
	root.offset_top = clear_of.y
	root.offset_right = -clear_of.z
	root.offset_bottom = -clear_of.w
	for c in wholes:
		c.offset_left = -clear_of.x
		c.offset_top = -clear_of.y
		c.offset_right = clear_of.z
		c.offset_bottom = clear_of.w

func _on_settings() -> void:
	fps_label.visible = bool(G.setting("show_fps"))
	if UIKit.large != bool(G.setting("large_text")):
		UIKit.large = bool(G.setting("large_text"))
		UIKit.rewrite(root)
		for f in fits:
			f.call()

var fits: Array[Callable] = []

## Something that needs other measures with large text: done now, and again whenever the setting changes.
func _fit(f: Callable) -> void:
	fits.append(f)
	f.call()

# ------------------------------------------------------------------ screen switching

func show_screen(n: String) -> void:
	# the second half of a double tap must not hit whatever button happens to lie there on the new screen, and whoever is
	# still hammering on JUMP must not press the button of the results, which comes up in the same corner
	var wait := 0.0 if n == "" else 0.9 if n == "results" else 0.3 if current != "" and n != current else 0.0
	if wait > 0.0:
		shield.visible = true
		shield_no += 1
		var mine := shield_no
		get_tree().create_timer(wait, true, false, true).timeout.connect(func() -> void:
			if mine == shield_no:
				shield.visible = false)
	elif n == "":
		shield.visible = false
	for k in screens:
		screens[k].visible = k == n
	current = n
	if n != "":
		var s: Control = screens[n]
		s.modulate.a = 0.0
		s.create_tween().tween_property(s, "modulate:a", 1.0, 0.18)
		if s.has_meta("on_show"):
			s.get_meta("on_show").call()

func set_hud(on: bool) -> void:
	hud.visible = on
	controls.enabled = on
	controls.reset()
	controls.queue_redraw()

func _screen(dim := true) -> Control:
	var c := Control.new()
	UIKit.full(c)
	c.mouse_filter = Control.MOUSE_FILTER_STOP if dim else Control.MOUSE_FILTER_IGNORE
	if dim:
		var bg := ColorRect.new()
		bg.color = Color(0.16, 0.08, 0.35, 0.55)
		_whole(bg)
		c.add_child(bg)
	return c

func _back_btn(cb: Callable) -> Button:
	var b := UIKit.button("<  BACK", cb, Color.WHITE, 24, Vector2(170, 60))
	b.position = Vector2(24, 20)
	return b

# ------------------------------------------------------------------ loading

func _build_loading() -> Control:
	var c := Control.new()
	UIKit.full(c)
	var bg := TextureRect.new()
	bg.texture = UIKit.gradient_tex(Color("232a86"), Color("6b3df0"))
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_whole(bg)
	c.add_child(bg)
	var v := UIKit.vbox(18)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var t := UIKit.title("WOBBLE RUSH", 96, UIKit.YELLOW)
	v.add_child(t)
	var sub := UIKit.label("One you, 31 wobbly rivals", 28, Color.WHITE, UIKit.body_font, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(sub)
	var bar := ProgressBar.new()
	bar.name = "Bar"
	bar.custom_minimum_size = Vector2(520, 34)
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", UIKit.box(Color(1, 1, 1, 0.35), 17, 4, UIKit.INK, 0, 0))
	bar.add_theme_stylebox_override("fill", UIKit.box(UIKit.YELLOW, 17, 4, UIKit.INK, 0, 0))
	v.add_child(UIKit.spacer(20))
	v.add_child(bar)
	var tip := UIKit.label("", 24, Color.WHITE, UIKit.medium_font, HORIZONTAL_ALIGNMENT_CENTER)
	tip.name = "Tip"
	v.add_child(tip)
	var cc := UIKit.center(v)
	c.add_child(cc)
	c.set_meta("bar", bar)
	c.set_meta("tip", tip)
	return c

func set_loading(p: float, text: String) -> void:
	var s: Control = screens.loading
	s.get_meta("bar").value = p * 100.0
	s.get_meta("tip").text = text

# ------------------------------------------------------------------ menu

func _build_menu() -> Control:
	var c := _screen(false)
	# title, top left
	var t := UIKit.title("WOBBLE\nRUSH", 92, UIKit.YELLOW)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	t.position = Vector2(48, 26)
	t.rotation = -0.04
	c.add_child(t)
	# profile card, bottom left
	var card := UIKit.panel(Color.WHITE, 26, 5, 18)
	card.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	card.position = Vector2(36, -150)
	card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	card.anchor_top = 1.0
	card.anchor_bottom = 1.0
	card.offset_bottom = -30
	card.offset_left = 36
	_fit(func() -> void:
		card.offset_top = UIKit.pick(-170, -204)
		card.offset_right = UIKit.pick(444, 576))
	var cv := UIKit.vbox(6)
	var name_l := UIKit.label("", 30, UIKit.INK, UIKit.title_font)
	var lvl := UIKit.label("", 22, UIKit.PURPLE)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(320, 22)
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", UIKit.box(UIKit.SOFT, 11, 3, UIKit.INK, 0, 0))
	bar.add_theme_stylebox_override("fill", UIKit.box(UIKit.PINK, 11, 3, UIKit.INK, 0, 0))
	var wins := UIKit.label("", 22, UIKit.INK)
	cv.add_child(name_l)
	cv.add_child(lvl)
	cv.add_child(bar)
	cv.add_child(wins)
	card.add_child(cv)
	c.add_child(card)
	# buttons, right side
	var v := UIKit.vbox(16)
	v.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	v.anchor_left = 1.0
	v.anchor_right = 1.0
	v.anchor_top = 0.5
	v.anchor_bottom = 0.5
	v.offset_left = -400
	v.offset_right = -44
	v.offset_top = -245
	v.offset_bottom = 245
	v.add_child(UIKit.button("PLAY", func() -> void: show_screen("shows"), UIKit.YELLOW, 46, Vector2(340, 110)))
	var climb := league.menu_button()
	v.add_child(climb)
	v.add_child(UIKit.button("PRACTICE", func() -> void: show_screen("practice"), UIKit.SKY, 28, Vector2(340, 72)))
	var dress := UIKit.button("CUSTOMIZE", func() -> void: main.open_customize(), UIKit.PINK, 28, Vector2(340, 72))
	v.add_child(dress)
	var news := UIKit.pill("", UIKit.GREEN, UIKit.INK, 18)
	news.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	news.position = Vector2(-92, -14)
	news.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dress.add_child(news)
	c.add_child(_goals_card())
	v.add_child(UIKit.button("SETTINGS", func() -> void: open_settings("menu"), Color.WHITE, 28, Vector2(340, 72)))
	c.add_child(v)
	c.set_meta("on_show", func() -> void:
		var p: Dictionary = G.data.progress
		name_l.text = G.data.name
		news.visible = not G.data.fresh.is_empty()
		news.get_child(0).text = "%d NEW" % G.data.fresh.size()
		_fill_goals_card()
		climb.get_meta("fill").call()
		lvl.text = "Level %d  ·  %d / %d XP" % [p.level, p.xp, G.xp_for_level(p.level)]
		bar.max_value = G.xp_for_level(p.level)
		bar.value = p.xp
		wins.text = "Trophies: %d   ·   Shows: %d" % [p.wins, p.shows]
		UIKit.pop_in(v))
	return c

# ------------------------------------------------------------------ show select

func _build_shows() -> Control:
	var c := _screen()
	c.add_child(_back_btn(func() -> void: show_screen("menu")))
	var v := UIKit.vbox(22)
	var head := UIKit.title("CHOOSE A SHOW", 60)
	UIKit.write(head, 60, 48)
	v.add_child(head)
	var h := GridContainer.new()
	h.columns = 3
	_fit(func() -> void:
		v.add_theme_constant_override("separation", UIKit.pick(22, 8))
		h.add_theme_constant_override("h_separation", UIKit.pick(20, 12))
		h.add_theme_constant_override("v_separation", UIKit.pick(18, 10)))
	for kind in G.SHOWS:
		h.add_child(_show_card(kind))
	v.add_child(h)
	var note := UIKit.label("", 22, Color.WHITE, UIKit.medium_font, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(note)
	c.add_child(UIKit.center(v))
	c.set_meta("on_show", func() -> void:
		note.text = "Bots: %s   ·   Qualifying: %s   (change in Settings)" % [str(G.setting("difficulty")).capitalize(), str(G.setting("qualify")).capitalize()])
	return c

func _show_card(kind: String) -> Control:
	var show: Dictionary = G.SHOWS[kind]
	var col: Color = {"yellow": UIKit.YELLOW, "sky": UIKit.SKY, "pink": UIKit.PINK, "green": UIKit.GREEN, "lilac": Color("c9a2ff"), "orange": Color("ffa24a")}[show.color]
	var p := UIKit.panel(Color.WHITE, 26, 5, 18)
	var v := UIKit.vbox(8)
	v.add_child(UIKit.pill(show.name, col, UIKit.INK, 26))
	var about := UIKit.label(show.desc, 20, UIKit.INK, UIKit.medium_font, HORIZONTAL_ALIGNMENT_CENTER)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fit(func() -> void:
		p.custom_minimum_size = Vector2(UIKit.pick(386, 408), 0)
		v.add_theme_constant_override("separation", UIKit.pick(8, 5))
		about.custom_minimum_size = Vector2(0, UIKit.pick(54, 66)))          # two lines, so all cards are the same height
	about.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	about.size_flags_vertical = Control.SIZE_EXPAND_FILL          # the buttons of a row stay level
	v.add_child(about)
	var d := UIKit.label("", 20, UIKit.PURPLE, UIKit.body_font, HORIZONTAL_ALIGNMENT_CENTER)
	UIKit.write(d, 20, 22)
	v.add_child(d)
	var b := UIKit.button("START", func() -> void: main.start_show(kind), UIKit.GREEN, 26, Vector2(0, 60))
	v.add_child(b)
	p.add_child(v)
	var refresh := func() -> void:
		var tg: Array = G.show_targets(kind)
		var s := str(32 / G.crew_size(kind))
		for x in tg:
			s += " > %d" % x
		d.text = "%d rounds + final  ·  %s > 1" % [tg.size(), s]
	refresh.call()
	G.settings_changed.connect(refresh)
	return p

# ------------------------------------------------------------------ practice

func _build_practice() -> Control:
	var c := _screen()
	c.add_child(_back_btn(func() -> void: show_screen("menu")))
	var v := UIKit.vbox(18)
	v.add_child(UIKit.title("PRACTICE A ROUND", 56))
	var learn := UIKit.button("HOW TO PLAY", func() -> void: main.start_school(), UIKit.GREEN, 24, Vector2(230, 60))
	learn.anchor_left = 1.0
	learn.anchor_right = 1.0
	learn.offset_left = -254
	learn.offset_right = -24
	learn.offset_top = 20
	c.add_child(learn)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var grid := GridContainer.new()
	_fit(func() -> void:
		sc.custom_minimum_size = Vector2(UIKit.pick(1100, 1160), UIKit.pick(470, 510))
		grid.columns = UIKit.pick(3, 2))
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	for id in Courses.by_variety():
		grid.add_child(_course_card(id))
	sc.add_child(grid)
	v.add_child(sc)
	c.add_child(UIKit.center(v))
	return c

func _course_card(id: String) -> Control:
	var info := Courses.info(id)
	var col: Color = TYPE_COLORS[info.type]
	var p := UIKit.panel(Color.WHITE, 24, 5, 18)
	var v := UIKit.vbox(8)
	var h := UIKit.hbox(8)
	h.add_child(UIKit.expand(UIKit.label(info.name, 28, UIKit.INK, UIKit.title_font)))
	h.add_child(UIKit.pill(info.type.to_upper(), col, UIKit.INK, 16))
	v.add_child(h)
	var ways: int = Courses.LAYOUTS[id].size() if Courses.LAYOUTS.has(id) else 1
	v.add_child(UIKit.label(Stage.PLACES[Stage.world_of(info.mood)].name + ("  ·  %d layouts" % ways if ways > 1 else ""), 16, UIKit.PURPLE, UIKit.body_font))
	var d := UIKit.label(info.desc, 19, Color(UIKit.INK, 0.85), UIKit.medium_font)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fit(func() -> void:
		p.custom_minimum_size = Vector2(UIKit.pick(350, 566), 220)
		d.custom_minimum_size = Vector2(UIKit.pick(310, 520), 70))
	v.add_child(d)
	v.add_child(UIKit.button("PLAY", func() -> void: main.start_practice(id), col, 24, Vector2(0, 56)))
	p.add_child(v)
	return p

# ------------------------------------------------------------------ customize

func _build_customize() -> Control:
	var c := _screen(false)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock_tex = UIKit._circle_tex(28, Color("bfb8d9"), UIKit.INK)
	c.add_child(_back_btn(func() -> void:
		G.write_save()
		main.close_customize()))
	var p := UIKit.panel(Color(1, 1, 1, 0.96), 30, 5, 20)
	p.anchor_left = 1.0
	p.anchor_right = 1.0
	p.anchor_top = 0.0
	p.anchor_bottom = 1.0
	_fit(func() -> void: p.offset_left = UIKit.pick(-660, -724))
	p.offset_right = -24
	p.offset_top = 20
	p.offset_bottom = -20
	var v := UIKit.vbox(10)
	var top := UIKit.hbox(10)
	name_edit = LineEdit.new()
	name_edit.max_length = G.NAME_LENGTH
	name_edit.placeholder_text = "Your name"
	name_edit.custom_minimum_size = Vector2(300, 56)
	UIKit.write(name_edit, 26)
	name_edit.text_changed.connect(func(t: String) -> void:
		G.data.name = t.strip_edges() if t.strip_edges() != "" else "You")
	top.add_child(UIKit.expand(name_edit))
	top.add_child(UIKit.button("RANDOM", func() -> void:
		_randomize_look()
		Sfx.play("pop"), UIKit.SKY, 22, Vector2(170, 56)))
	v.add_child(top)
	var tabs := UIKit.hbox(6)
	for t in [["skins", "Skins"], ["colors", "Colors"], ["patterns", "Patterns"], ["hats", "Hats"], ["extras", "Extras"], ["emotes", "Emotes"]]:
		var tid: String = t[0]
		var b := UIKit.button(t[1], func() -> void:
			cust_tab = tid
			_fill_customize(), Color.WHITE, 18, Vector2(0, 50))
		UIKit.write(b, 18, 21)
		b.name = "tab_" + tid
		b.toggle_mode = false
		tabs.add_child(UIKit.expand(b))
	v.add_child(tabs)
	cust_side = UIKit.vbox(6)
	v.add_child(cust_side)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cust_grid = GridContainer.new()
	cust_grid.columns = 4
	cust_grid.add_theme_constant_override("h_separation", 10)
	cust_grid.add_theme_constant_override("v_separation", 10)
	sc.add_child(cust_grid)
	v.add_child(sc)
	p.add_child(v)
	c.add_child(p)
	c.set_meta("tabs", tabs)
	c.set_meta("on_show", func() -> void:
		name_edit.text = G.data.name
		_fill_customize())
	return c

var cust_slot := "upper"

func _fill_customize() -> void:
	for ch in cust_grid.get_children():
		ch.queue_free()
	for ch in cust_side.get_children():
		ch.queue_free()
	var tabs: Control = screens.customize.get_meta("tabs")
	for b in tabs.get_children():
		var on: bool = b.name == "tab_" + cust_tab
		b.add_theme_stylebox_override("normal", UIKit.box(UIKit.YELLOW if on else Color.WHITE, 20, 4, UIKit.INK, 3 if not on else 1, 10))
	var items: Array
	var slot: String
	var costume: bool = G.data.look.skin != "classic"
	if costume and cust_tab in ["patterns", "hats", "extras"]:
		var note := UIKit.label("The costume covers this. Pick the Original skin to use it.", 18, UIKit.PURPLE, UIKit.body_font, HORIZONTAL_ALIGNMENT_CENTER)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cust_side.add_child(note)
	match "suit" if costume and cust_tab == "colors" else cust_tab:
		"skins":
			items = G.SKINS
			slot = "skin"
		"suit":
			cust_side.add_child(UIKit.label("Costume color", 20, UIKit.PURPLE, UIKit.body_font, HORIZONTAL_ALIGNMENT_CENTER))
			items = G.SUIT_ITEMS
			slot = "suit"
		"colors":
			if cust_slot not in ["upper", "lower"]:
				cust_slot = "upper"
			_slot_switch([["upper", "Top"], ["lower", "Bottom"]])
			items = G.COLOR_ITEMS
			slot = cust_slot
		"patterns":
			if cust_slot not in ["pattern", "lower_pattern", "pattern_color"]:
				cust_slot = "pattern"
			_slot_switch([["pattern", "Top pattern"], ["lower_pattern", "Bottom"], ["pattern_color", "Pattern color"]])
			items = G.COLOR_ITEMS if cust_slot == "pattern_color" else G.PATTERNS
			slot = cust_slot
		"hats":
			items = G.HATS
			slot = "hat"
		"extras":
			items = G.ACCESSORIES
			slot = "accessory"
		"emotes":
			if not cust_slot.begins_with("emote") and cust_slot != "cheer":
				cust_slot = "emote1"
			_slot_switch([["emote1", "1"], ["emote2", "2"], ["emote3", "3"], ["emote4", "4"], ["cheer", "Winner"]])
			items = G.EMOTES
			slot = cust_slot
	for b in tabs.get_children():
		var news := _fresh_in(String(b.name).trim_prefix("tab_"))
		var dot: Control = b.get_node_or_null("Dot")
		if news and dot == null:
			dot = Panel.new()
			dot.add_theme_stylebox_override("panel", UIKit.disc(UIKit.GREEN, 9, 2, UIKit.INK, 0, 0))
			dot.name = "Dot"
			dot.size = Vector2(18, 18)
			dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			dot.position = Vector2(4, -5)
			b.add_child(dot)
		elif dot:
			dot.visible = news
	var is_color: bool = slot in ["suit", "upper", "lower", "pattern_color"]
	cust_grid.columns = UIKit.pick(5, 4) if is_color else (3 if slot == "skin" or cust_tab == "emotes" else UIKit.pick(4, 3))
	for it in items:
		cust_grid.add_child(_item_tile(it, slot, is_color))

const TAB_ITEMS := {"skins": "SKINS", "colors": "COLOR_ITEMS", "patterns": "PATTERNS", "hats": "HATS", "extras": "ACCESSORIES", "emotes": "EMOTES"}

## Something in this tab was unlocked and has not been looked at.
func _fresh_in(tab: String) -> bool:
	return G.get(TAB_ITEMS[tab]).any(func(it): return G.data.fresh.has(it.id))

func _slot_switch(slots: Array) -> void:
	var h := UIKit.hbox(6)
	for s in slots:
		var sid: String = s[0]
		var on := cust_slot == sid
		var b := UIKit.button(s[1], func() -> void:
			cust_slot = sid
			_fill_customize(), UIKit.PINK if on else UIKit.SOFT, 18, Vector2(0, 42))
		h.add_child(UIKit.expand(b))
	cust_side.add_child(h)

func _item_tile(it: Dictionary, slot: String, is_color: bool) -> Control:
	var unlocked := G.is_unlocked(it)
	var selected: bool = G.data.look.get(slot, "") == it.id
	var b := Button.new()
	b.custom_minimum_size = Vector2(UIKit.pick(108, 150), 108) if is_color else Vector2(140, 96)
	var bg := Color.WHITE
	if is_color:
		bg = G.color(it.id)
	b.add_theme_stylebox_override("normal", UIKit.box(bg, 20, 6 if selected else 3, UIKit.PINK if selected else UIKit.INK, 3, 6))
	b.add_theme_stylebox_override("hover", UIKit.box(bg.lightened(0.1), 20, 6 if selected else 3, UIKit.PINK if selected else UIKit.INK, 3, 6))
	b.add_theme_stylebox_override("pressed", UIKit.box(bg.darkened(0.1), 20, 6, UIKit.PINK, 1, 6))
	b.add_theme_font_override("font", UIKit.body_font)
	UIKit.write(b, 17 if not is_color else 15, 23 if not is_color else 20)
	var fc := UIKit.INK if bg.get_luminance() > 0.45 else Color.WHITE
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, fc)
	b.text = it.name
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.clip_text = false
	var move: bool = slot.begins_with("emote") or slot == "cheer"
	if not is_color:
		b.custom_minimum_size = Vector2(UIKit.pick(188, 205), 200 if slot == "skin" else 176) if slot == "skin" or move else Vector2(UIKit.pick(140, 205), UIKit.pick(150, 170))
		b.expand_icon = true
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.icon = UIKit.portrait({"skin": "skin_", "hat": "hat_", "accessory": "extra_", "pattern": "pattern_", "lower_pattern": "pattern_"}.get(slot, "emote_") + it.id)
	if not unlocked:
		b.self_modulate = Color(1, 1, 1, 0.5)
		b.tooltip_text = "Unlocks at " + G.unlock_text(it)
		_tag(b, G.unlock_text(it), UIKit.INK, Color.WHITE)
	elif G.data.fresh.has(it.id):
		_tag(b, "NEW", UIKit.GREEN, UIKit.INK)
	b.pressed.connect(func() -> void:
		if move:
			main.preview_emote(it.id)            # locked ones may be looked at
		if not unlocked:
			toast("Unlocks at %s" % G.unlock_text(it))
			Sfx.play("click", null, 0.4)
			return
		G.data.look[slot] = it.id
		G.data.fresh.erase(it.id)
		Sfx.play("pop", null, 0.7)
		main.preview_look()
		_fill_customize())
	return b

func _tag(b: Control, text: String, bg: Color, fg: Color) -> void:
	var t := UIKit.pill(text, bg, fg, 15)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.position = Vector2(5, 5)
	b.add_child(t)

func _randomize_look() -> void:
	for slot_items in [["upper", G.COLOR_ITEMS], ["lower", G.COLOR_ITEMS], ["pattern", G.PATTERNS], ["lower_pattern", G.PATTERNS], ["pattern_color", G.COLOR_ITEMS], ["hat", G.HATS], ["accessory", G.ACCESSORIES], ["skin", G.SKINS], ["suit", G.SUIT_ITEMS]]:
		var ok: Array = slot_items[1].filter(func(it): return G.is_unlocked(it))
		G.data.look[slot_items[0]] = ok.pick_random().id
	main.preview_look()
	_fill_customize()

# ------------------------------------------------------------------ goals

var goal_rows := {}           # screen -> the rows of its goals

## The goals of today on the menu; a tap opens all of them.
func _goals_card() -> Control:
	var b := Button.new()
	for st in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(st, UIKit.box(Color.WHITE if st == "normal" else UIKit.SOFT, 26, 5, UIKit.INK, 5 if st != "pressed" else 2, 14))
	b.anchor_top = 1.0
	b.anchor_bottom = 1.0
	b.offset_left = 36
	_fit(func() -> void:
		b.offset_right = UIKit.pick(444, 576)
		b.offset_top = UIKit.pick(-398, -444)
		b.offset_bottom = UIKit.pick(-200, -220))
	b.pressed.connect(func() -> void:
		Sfx.play("click")
		show_screen("goals"))
	var v := UIKit.vbox(7)
	UIKit.full(v)
	v.offset_left = 18
	v.offset_right = -18
	v.offset_top = 12
	v.offset_bottom = -12
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var head := UIKit.hbox(8)
	head.add_child(UIKit.expand(UIKit.label("TODAY", 24, UIKit.INK, UIKit.title_font)))
	head.add_child(UIKit.label("ALL GOALS  >", 17, UIKit.PURPLE))
	v.add_child(head)
	goal_rows.menu = []
	for i in 3:
		v.add_child(_goal_row("menu", 16, 14))
	return b

## One goal: what to do, how far it is, what it pays. On the menu the numbers stand behind the text, else behind the bar.
func _goal_row(where: String, size: int, thick: int) -> Control:
	var v := UIKit.vbox(3)
	var h := UIKit.hbox(8)
	var text := UIKit.label("", size, UIKit.INK, UIKit.medium_font)
	UIKit.write(text, size, 21 if where == "menu" else 26)
	text.clip_text = true
	text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var much := UIKit.label("", size, UIKit.PURPLE, UIKit.title_font, HORIZONTAL_ALIGNMENT_RIGHT)
	var bar := UIKit.bar(Vector2(100, thick), UIKit.GREEN)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if where == "menu":
		h.add_child(UIKit.expand(text))
		h.add_child(much)
		v.add_child(h)
		v.add_child(bar)
	else:
		UIKit.write(much, size, 25)
		v.add_child(text)
		h.add_child(UIKit.expand(bar))
		h.add_child(much)
		v.add_child(h)
	for x in [v, h]:
		x.mouse_filter = Control.MOUSE_FILTER_IGNORE
	goal_rows.get_or_add(where, []).append({"text": text, "much": much, "bar": bar})
	return v

func _fill_goals(where: String, kind: String, with_xp: bool) -> void:
	var list := Goals.rows(kind)
	for i in list.size():
		var g: Dictionary = list[i]
		var r: Dictionary = goal_rows[where][i]
		r.text.text = g.text
		r.text.add_theme_color_override("font_color", UIKit.INK if not g.done else UIKit.INK.lightened(0.35))
		r.much.text = "DONE" if g.done else ("%d / %d" % [g.have, g.need] if not with_xp else "%d / %d   +%d XP" % [g.have, g.need, g.xp])
		r.much.add_theme_color_override("font_color", UIKit.GREEN.darkened(0.3) if g.done else UIKit.PURPLE)
		r.bar.max_value = g.need
		r.bar.value = g.have

func _fill_goals_card() -> void:
	_fill_goals("menu", "daily", false)

func _build_goals() -> Control:
	var c := _screen()
	c.add_child(_back_btn(func() -> void: show_screen("menu")))
	var v := UIKit.vbox(16)
	v.add_child(UIKit.title("GOALS AND REWARDS", 50))
	var two := UIKit.hbox(20)
	two.alignment = BoxContainer.ALIGNMENT_CENTER
	var left := {}
	for k in [["daily", "TODAY", UIKit.YELLOW], ["weekly", "THIS WEEK", UIKit.SKY]]:
		var p := UIKit.panel(Color.WHITE, 26, 5, 20)
		p.custom_minimum_size = Vector2(600, 0)
		var pv := UIKit.vbox(10)
		var h := UIKit.hbox(10)
		h.add_child(UIKit.pill(k[1], k[2], UIKit.INK, 24))
		var l := UIKit.label("", 18, UIKit.PURPLE, UIKit.body_font, HORIZONTAL_ALIGNMENT_RIGHT)
		left[k[0]] = l
		h.add_child(UIKit.expand(l))
		pv.add_child(h)
		for i in 3:
			pv.add_child(_goal_row(k[0], 21, 18))
		p.add_child(pv)
		two.add_child(p)
	v.add_child(two)
	var tr := UIKit.panel(Color.WHITE, 26, 5, 16)
	tr.custom_minimum_size = Vector2(1200, 0)
	var tv := UIKit.vbox(8)
	var th := UIKit.hbox(14)
	var lvl := UIKit.label("", 24, UIKit.INK, UIKit.title_font)
	th.add_child(lvl)
	var bar := UIKit.bar(Vector2(300, 22))
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	th.add_child(UIKit.expand(bar))
	var xp := UIKit.label("", 20, UIKit.PURPLE)
	th.add_child(xp)
	tv.add_child(th)
	var sc := ScrollContainer.new()
	_fit(func() -> void: sc.custom_minimum_size = Vector2(0, UIKit.pick(196, 226)))
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var track := UIKit.hbox(10)
	sc.add_child(track)
	tv.add_child(sc)
	tr.add_child(tv)
	v.add_child(tr)
	c.add_child(UIKit.center(v))
	c.set_meta("track", sc)
	c.set_meta("on_show", func() -> void:
		var p: Dictionary = G.data.progress
		_fill_goals("daily", "daily", true)
		_fill_goals("weekly", "weekly", true)
		var hours := Goals.hours_left()
		left.daily.text = "All 3: +%d XP  ·  new in %s" % [Goals.ALL_XP, "%d hours" % hours if hours > 1 else "an hour"]
		left.weekly.text = "New in %s" % ("%d days" % Goals.days_left() if Goals.days_left() > 1 else "a day")
		lvl.text = "LEVEL %d" % p.level
		bar.max_value = G.xp_for_level(p.level)
		bar.value = p.xp
		xp.text = "%d / %d XP" % [p.xp, G.xp_for_level(p.level)]
		for ch in track.get_children():
			track.remove_child(ch)
			ch.queue_free()
		var next := G.next_reward()
		var at := 0
		var i := 0
		for r in G.rewards():
			var now: bool = not next.is_empty() and r.at == next.at
			track.add_child(_reward_tile(r, now))
			if now and at == 0:
				at = i
			i += 1
		await get_tree().process_frame
		sc.scroll_horizontal = maxi(0, at * UIKit.pick(140, 166) - 380))
	return c

func _reward_tile(r: Dictionary, next := false, small := false, wide := 0) -> Control:
	var have := G.is_unlocked(r.item)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit.box(Color("e4fbe9") if have else (Color("fff3c4") if next else UIKit.SOFT), 18, 5 if next else 3, UIKit.INK, 0, 8))
	p.custom_minimum_size = Vector2(wide if wide > 0 else UIKit.pick(130, 156), 142 if small else 178)
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	var v := UIKit.vbox(3)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(UIKit.label(("NEW" if small else "YOURS") if have else ("Level %d" % r.item.level if r.item.has("level") else G.unlock_text(r.item)), 17, UIKit.GREEN.darkened(0.35) if have else UIKit.PURPLE, UIKit.title_font, HORIZONTAL_ALIGNMENT_CENTER))
	var t := TextureRect.new()
	t.texture = UIKit.picture(r.kind, r.item.id)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(104, 92)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if r.kind == "color":
		t.custom_minimum_size.x = 64
	if small:
		t.custom_minimum_size.y = 72
	if not have and not next:
		t.modulate = Color(1, 1, 1, 0.75)
	v.add_child(t)
	var n := UIKit.label(r.item.name, 15, UIKit.INK, UIKit.medium_font, HORIZONTAL_ALIGNMENT_CENTER)
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.custom_minimum_size = Vector2(110 if wide == 0 else wide - 24, 0)
	v.add_child(n)
	p.add_child(v)
	return p

# ------------------------------------------------------------------ settings

var settings_return := "menu"

func open_settings(from: String) -> void:
	settings_return = from
	show_screen("settings")

func _build_settings() -> Control:
	var c := _screen()
	var p := UIKit.panel(Color.WHITE, 30, 5, 26)
	_fit(func() -> void: p.custom_minimum_size = Vector2(UIKit.pick(980, 1200), 0))
	var v := UIKit.vbox(10)
	var head := UIKit.hbox()
	head.add_child(UIKit.expand(UIKit.label("SETTINGS", 44, UIKit.PURPLE, UIKit.title_font)))
	head.add_child(UIKit.button("DONE", func() -> void:
		G.write_save()
		if settings_return == "pause":
			show_screen("pause")
		else:
			show_screen(settings_return), UIKit.GREEN, 26, Vector2(160, 60)))
	v.add_child(head)
	var cols := UIKit.hbox(40)
	var a := UIKit.vbox(10)
	var b := UIKit.vbox(10)
	a.add_child(_slider("Music volume", "music", 0, 1))
	a.add_child(_slider("Game sounds", "sfx", 0, 1))
	a.add_child(_slider("Menu sounds", "menu_sfx", 0, 1))
	a.add_child(_slider("Camera sensitivity", "sensitivity", 0.3, 2.5))
	a.add_child(_slider("Touch controls size", "control_size", 0.7, 1.4))
	a.add_child(_toggle("Auto-center camera", "auto_cam"))
	a.add_child(_toggle("Invert camera up/down", "invert_cam"))
	a.add_child(_toggle("Left-handed controls", "left_handed"))
	b.add_child(_choice("Graphics", "quality", [["auto", "Auto"], ["low", "Low"], ["medium", "Medium"], ["high", "High"]]))
	b.add_child(_choice("Bot skill", "difficulty", [["easy", "Easy"], ["normal", "Normal"], ["hard", "Hard"]]))
	b.add_child(_choice("Qualifying spots", "qualify", [["generous", "Generous"], ["normal", "Normal"], ["tight", "Tight"]]))
	b.add_child(_toggle("Large text", "large_text"))
	b.add_child(_toggle("Reduce motion", "reduce_motion"))
	b.add_child(_toggle("Vibration", "vibration"))
	b.add_child(_toggle("Show FPS", "show_fps"))
	var last := UIKit.hbox(10)
	last.add_child(UIKit.expand(UIKit.button("CHANGE KEYS", func() -> void: show_screen("keys"), UIKit.SKY, 19, Vector2(0, 52))))
	var rst := UIKit.button("RESET PROGRESS", func() -> void:
		confirm("Reset all progress?", "Levels, trophies and unlocked items will be lost.", func() -> void:
			G.reset_progress()
			main.preview_look()
			toast("Progress reset")
			show_screen("settings")), UIKit.RED, 19, Vector2(0, 52))
	rst.name = "Reset"
	last.add_child(UIKit.expand(rst))
	b.add_child(last)
	cols.add_child(UIKit.expand(a))
	cols.add_child(UIKit.expand(b))
	v.add_child(cols)
	p.add_child(v)
	c.add_child(UIKit.center(p))
	c.set_meta("on_show", func() -> void:
		rst.visible = settings_return == "menu")
	return c

func _slider(text: String, key: String, lo: float, hi: float) -> Control:
	var v := UIKit.vbox(2)
	var l := UIKit.label(text, 22)
	v.add_child(l)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 0.01
	s.custom_minimum_size = Vector2(380, 36)
	s.value = float(G.setting(key))
	s.value_changed.connect(func(x: float) -> void:
		G.data.settings[key] = x
		G.settings_changed.emit())
	s.drag_ended.connect(func(_c: bool) -> void:
		G.write_save()
		if key == "sfx":
			Sfx.play("ding")
		elif key == "menu_sfx":
			Sfx.play("pop"))
	v.add_child(s)
	return v

func _toggle(text: String, key: String) -> Control:
	var h := UIKit.hbox()
	h.add_child(UIKit.expand(UIKit.label(text, 22)))
	var b := Button.new()
	b.custom_minimum_size = Vector2(110, 48)
	UIKit.write(b, 20)
	var refresh := func() -> void:
		var on := bool(G.setting(key))
		b.text = "ON" if on else "OFF"
		b.add_theme_stylebox_override("normal", UIKit.box(UIKit.GREEN if on else UIKit.SOFT, 24, 4, UIKit.INK, 3, 10))
		b.add_theme_stylebox_override("hover", UIKit.box(UIKit.GREEN.lightened(0.1) if on else Color.WHITE, 24, 4, UIKit.INK, 3, 10))
	refresh.call()
	G.settings_changed.connect(refresh)
	b.pressed.connect(func() -> void:
		G.set_setting(key, not bool(G.setting(key)))
		Sfx.play("click", null, 0.6))
	h.add_child(b)
	return h

func _choice(text: String, key: String, opts: Array) -> Control:
	var v := UIKit.vbox(4)
	v.add_child(UIKit.label(text, 22))
	var h := UIKit.hbox(6)
	var btns := []
	var refresh := func() -> void:
		for i in opts.size():
			var on: bool = G.setting(key) == opts[i][0]
			btns[i].add_theme_stylebox_override("normal", UIKit.box(UIKit.PINK if on else UIKit.SOFT, 18, 3, UIKit.INK, 2, 8))
			btns[i].add_theme_stylebox_override("hover", UIKit.box(UIKit.PINK.lightened(0.15) if on else Color.WHITE, 18, 3, UIKit.INK, 2, 8))
	for o in opts:
		var val: String = o[0]
		var b := Button.new()
		b.text = o[1]
		b.custom_minimum_size = Vector2(0, 46)
		UIKit.write(b, 19)
		b.pressed.connect(func() -> void:
			G.set_setting(key, val)
			Sfx.play("click", null, 0.6)
			refresh.call())
		btns.append(b)
		h.add_child(UIKit.expand(b))
	refresh.call()
	v.add_child(h)
	return v

# ------------------------------------------------------------------ keys

## Action waiting for a key press, or "".
var waiting_key := ""

func _build_keys() -> Control:
	var c := _screen()
	var p := UIKit.panel(Color.WHITE, 30, 5, 26)
	_fit(func() -> void: p.custom_minimum_size = Vector2(UIKit.pick(900, 1000), 0))
	var v := UIKit.vbox(10)
	var head := UIKit.hbox()
	head.add_child(UIKit.expand(UIKit.label("KEYS", 44, UIKit.PURPLE, UIKit.title_font)))
	head.add_child(UIKit.button("DONE", func() -> void:
		waiting_key = ""
		show_screen("settings"), UIKit.GREEN, 26, Vector2(160, 60)))
	v.add_child(head)
	var btns := {}
	var refresh := func() -> void:
		for a in btns:
			btns[a].text = "Press a key..." if waiting_key == a else OS.get_keycode_string(G.key_for(a))
	for a in G.ACTIONS:
		var id: String = a[0]
		var h := UIKit.hbox()
		h.add_child(UIKit.expand(UIKit.label(a[1], 24)))
		btns[id] = UIKit.button("", func() -> void:
			waiting_key = id
			refresh.call(), UIKit.SOFT, 20, Vector2(260, 50))
		btns[id].focus_mode = Control.FOCUS_NONE
		UIKit.write(btns[id], 20, 22)
		h.add_child(btns[id])
		v.add_child(h)
	var also := UIKit.label("The arrow keys always move too, 1 to 4 play your emotes. Drag with the mouse to look around, Esc pauses.", 18, Color(UIKit.INK, 0.7), UIKit.medium_font, HORIZONTAL_ALIGNMENT_CENTER)
	also.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(also)
	v.add_child(UIKit.button("USUAL KEYS", func() -> void:
		waiting_key = ""
		G.set_setting("keys", {})
		refresh.call(), Color.WHITE, 20, Vector2(0, 50)))
	p.add_child(v)
	c.add_child(UIKit.center(p))
	c.set_meta("on_show", refresh)
	return c

func _input(event: InputEvent) -> void:
	if waiting_key == "" or not (event is InputEventKey and event.pressed and not event.echo):
		return
	get_viewport().set_input_as_handled()
	if event.physical_keycode != KEY_ESCAPE:
		G.set_key(waiting_key, event.physical_keycode)
		Sfx.play("pop")
	waiting_key = ""
	screens["keys"].get_meta("on_show").call()

# ------------------------------------------------------------------ confirm dialog

var confirm_cb: Callable

func _build_confirm() -> Control:
	var c := _screen()
	var p := UIKit.panel(Color.WHITE, 30, 5, 30)
	_fit(func() -> void: p.custom_minimum_size = Vector2(UIKit.pick(620, 740), 0))
	var v := UIKit.vbox(16)
	var t := UIKit.label("", 34, UIKit.PURPLE, UIKit.title_font, HORIZONTAL_ALIGNMENT_CENTER)
	var d := UIKit.label("", 22, UIKit.INK, UIKit.medium_font, HORIZONTAL_ALIGNMENT_CENTER)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	v.add_child(d)
	var h := UIKit.hbox(16)
	var no := UIKit.button("CANCEL", func() -> void: (c.get_meta("no") as Callable).call(), Color.WHITE, 26)
	var yes := UIKit.button("YES", func() -> void: confirm_cb.call(), UIKit.RED, 26)
	h.add_child(UIKit.expand(no))
	h.add_child(UIKit.expand(yes))
	c.set_meta("buttons", [no, yes])
	v.add_child(h)
	p.add_child(v)
	c.add_child(UIKit.center(p))
	c.set_meta("t", t)
	c.set_meta("d", d)
	return c

func confirm(title: String, desc: String, cb: Callable, yes := "YES", no := "CANCEL", color := UIKit.RED, on_no := Callable()) -> void:
	var c: Control = screens.confirm
	var back := current
	c.set_meta("no", on_no if on_no.is_valid() else func() -> void: show_screen(back))
	var two: Array = c.get_meta("buttons")
	two[0].text = no
	two[1].text = yes
	for k in [["normal", 0.0, 6], ["hover", 0.15, 6], ["pressed", -0.12, 2]]:
		two[1].add_theme_stylebox_override(k[0], UIKit.face(color.lightened(k[1]) if k[1] >= 0.0 else color.darkened(-k[1]), k[2] < 3))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		two[1].add_theme_color_override(k, UIKit.INK if color.get_luminance() > 0.35 else Color.WHITE)
	c.get_meta("t").text = title
	c.get_meta("d").text = desc
	confirm_cb = cb
	show_screen("confirm")

# ------------------------------------------------------------------ round intro

func _build_intro() -> Control:
	var c := _screen(false)
	var p := UIKit.panel(Color(1, 1, 1, 0.95), 34, 5, 28)
	p.anchor_left = 0.5
	p.anchor_right = 0.5
	p.anchor_top = 1.0
	p.anchor_bottom = 1.0
	_fit(func() -> void:
		p.offset_left = UIKit.pick(-430, -540)
		p.offset_right = UIKit.pick(430, 540))
	p.offset_top = -300
	p.offset_bottom = -40
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var v := UIKit.vbox(8)
	var top := UIKit.hbox(10)
	var round_l := UIKit.pill("ROUND 1", UIKit.PURPLE, Color.WHITE, 22)
	var type_l := UIKit.pill("RACE", UIKit.SKY, UIKit.INK, 22)
	top.add_child(round_l)
	top.add_child(type_l)
	top.add_child(UIKit.expand(UIKit.spacer()))
	var goal := UIKit.pill("", UIKit.YELLOW, UIKit.INK, 22)
	top.add_child(goal)
	v.add_child(top)
	var name_row := UIKit.hbox(10)
	var name_l := UIKit.label("", 52, UIKit.INK, UIKit.title_font)
	name_row.add_child(UIKit.expand(name_l))
	var place := UIKit.pill("", UIKit.SKY, UIKit.INK, 20)
	place.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_row.add_child(place)
	v.add_child(name_row)
	var desc := UIKit.label("", 23, UIKit.INK, UIKit.medium_font)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(desc)
	var tip := UIKit.label("", 21, UIKit.PURPLE, UIKit.body_font)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(tip)
	p.add_child(v)
	c.add_child(p)
	c.set_meta("parts", {"round": round_l, "type": type_l, "goal": goal, "name": name_l, "place": place, "desc": desc, "tip": tip, "panel": p})
	return c

func _crew_rule(rnd: Round) -> String:
	if rnd.mode == "team":
		return "Your whole crew is on this side. If it wins, all of you go on."
	if rnd.is_final:
		return {"race": "One of you at the top is enough.", "points": "What you collect counts together."}.get(rnd.mode, "The last crew with somebody standing wins.")
	return {"race": "The better the place, the more points for the crew. The best crews go on, with everybody.",
		"points": "You collect together: %d %s take the whole crew through." % [rnd.crew_goal(), rnd.course.points_name.to_lower()]}.get(rnd.mode,
		"The longer you last, the more points for the crew. The best crews go on, also with those who fell.")

func show_intro(rnd: Round, idx: int, total: int, practice: bool) -> void:
	var parts: Dictionary = screens.intro.get_meta("parts")
	var info := Courses.info("%s:%d" % [rnd.course.id, rnd.course.layout])
	parts.round.get_node("L").text = "PRACTICE" if practice else ("SHOW %d  ·  " % (main.show.cup_show + 1) if main.show.has("cup") else "") + ("FINAL" if rnd.is_final else "ROUND %d / %d" % [idx + 1, total])
	var col: Color = TYPE_COLORS[info.type]
	var t: String = info.type.to_upper() if info.type != "final" else "FINAL · " + str(info.get("mode", "race")).to_upper()
	parts.type.get_node("L").text = t
	parts.type.add_theme_stylebox_override("panel", UIKit.box(col, 40, 3, UIKit.INK, 4, 18))
	var n := rnd.contestants.size()
	var g := ""
	if rnd.is_final:
		g = "ONE WINNER" if rnd.crews.is_empty() else "ONE %s WINS" % rnd.crews[0].kind().trim_suffix("s").to_upper()
	elif not rnd.crews.is_empty() and rnd.mode != "team":
		g = "%d OF %d %s GO ON" % [rnd.crews_on, rnd.crews.size(), rnd.crews[0].kind().to_upper()]
	elif rnd.mode == "race":
		g = "TOP %d QUALIFY" % rnd.target
	elif rnd.mode == "points":
		g = "FIRST %d TO %d %s" % [rnd.target, rnd.course.points_goal, rnd.course.points_name]
	elif rnd.mode == "team":
		g = "YOU ARE TEAM " + Round.TEAM_NAMES[rnd.player.team] if rnd.player else "TEAMS"
	else:
		g = "SURVIVE · %d OF %d" % [rnd.target, n]
	parts.goal.get_node("L").text = g
	parts.name.text = info.name
	var where: Dictionary = Stage.PLACES[Stage.world_of(info.mood)]
	var laid := Courses.layout_name(rnd.course.id, rnd.course.layout)
	parts.place.get_node("L").text = where.name if laid == "" else "%s  ·  %s" % [where.name, laid.to_upper()]
	parts.place.add_theme_stylebox_override("panel", UIKit.box(Color(where.color), 40, 3, UIKit.INK, 4, 18))
	parts.desc.text = info.desc
	parts.tip.text = "TIP: " + info.tip if rnd.crews.is_empty() else "CREW: " + _crew_rule(rnd)
	show_screen("intro")
	var p: Control = parts.panel
	# fit the card to its text once the line breaks are known
	await get_tree().process_frame
	p.offset_top = -40 - p.get_combined_minimum_size().y
	p.offset_bottom = -40
	if G.calm():
		return
	p.position.y += 340
	p.create_tween().tween_property(p, "position:y", p.position.y - 340, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# ------------------------------------------------------------------ HUD

func _build_hud() -> void:
	hud = Control.new()
	UIKit.full(hud)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.theme = UIKit.build_theme()
	root.add_child(hud)
	controls = TouchControls.new()
	controls.camera_drag.connect(func(d: Vector2) -> void: main.cam.rotate_by(d.x, d.y))
	hud.add_child(controls)
	var beats := BeatStrip.new()
	beats.main = main
	hud.add_child(beats)
	# top centre status
	var top := UIKit.hbox(12)
	top.anchor_left = 0.5
	top.anchor_right = 0.5
	top.offset_left = -300
	top.offset_right = 300
	top.offset_top = 14
	top.grow_horizontal = Control.GROW_DIRECTION_BOTH          # long texts stay in the middle
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_icon = TextureRect.new()
	status_icon.custom_minimum_size = Vector2(76, 76)
	status_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	status_icon.visible = false
	top.add_child(status_icon)
	status_pill = UIKit.pill("", UIKit.PURPLE, Color.WHITE, 28)
	top.add_child(status_pill)
	# team score: sign, name and number for each side
	team_box = UIKit.hbox(10)
	for i in 2:
		var tpill := UIKit.pill("", G.COLORS[["team_a", "team_b"][i]], UIKit.INK if i == 0 else Color.WHITE, 26)
		team_bars.append(tpill)
		team_labels.append(tpill.get_node("L"))
		team_box.add_child(tpill)
	team_box.visible = false
	top.add_child(team_box)
	var tp := UIKit.pill("", Color.WHITE, UIKit.INK, 28)
	timer_label = tp.get_node("L")
	top.add_child(tp)
	hud.add_child(top)
	top_row = top
	round_label = UIKit.label("", 20, Color.WHITE, UIKit.body_font, HORIZONTAL_ALIGNMENT_CENTER)
	round_label.add_theme_color_override("font_outline_color", UIKit.INK)
	round_label.add_theme_constant_override("outline_size", 6)
	round_label.anchor_left = 0.5
	round_label.anchor_right = 0.5
	round_label.offset_left = -300
	round_label.offset_right = 300
	_fit(func() -> void: round_label.offset_top = UIKit.pick(78, 80))
	hud.add_child(round_label)
	crew_panel = CrewPanel.new()
	crew_panel.position = Vector2(20, 94)
	crew_panel.visible = false
	hud.add_child(crew_panel)
	tags = NameTags.new()
	_whole(tags)          # its marks belong to places in the picture, not to the panels
	root.add_child(tags)
	root.move_child(tags, 0)          # behind the panels and buttons
	# pause button
	pause_btn = UIKit.button("II", func() -> void: main.pause(), Color.WHITE, 28, Vector2(70, 64))
	pause_btn.position = Vector2(20, 16)
	hud.add_child(pause_btn)
	_build_school()
	# big centre message
	big_label = UIKit.title("", 120, UIKit.YELLOW, UIKit.INK, 22)
	UIKit.full(big_label)
	big_label.offset_bottom = -120
	big_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	big_label.visible = false
	hud.add_child(big_label)
	# toasts
	toast_box = UIKit.vbox(8)
	toast_box.anchor_left = 0.5
	toast_box.anchor_right = 0.5
	toast_box.anchor_top = 0.0
	toast_box.offset_left = -360
	toast_box.offset_right = 360
	toast_box.offset_top = 120
	toast_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(toast_box)
	# spectate bar
	spec_bar = UIKit.hbox(10)
	spec_bar.anchor_left = 0.5
	spec_bar.anchor_right = 0.5
	spec_bar.anchor_top = 1.0
	spec_bar.anchor_bottom = 1.0
	spec_bar.offset_left = -390
	spec_bar.offset_right = 390
	spec_bar.offset_top = -100
	spec_bar.offset_bottom = -24
	spec_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	spec_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	spec_bar.add_child(UIKit.button("<", func() -> void: main.spec_cycle(-1), Color.WHITE, 30, Vector2(80, 70)))
	var np := UIKit.pill("", UIKit.PURPLE, Color.WHITE, 26)
	np.custom_minimum_size = Vector2(280, 0)
	spec_name = np.get_node("L")
	spec_bar.add_child(np)
	spec_bar.add_child(UIKit.button(">", func() -> void: main.spec_cycle(1), Color.WHITE, 30, Vector2(80, 70)))
	fast_btn = UIKit.button(">>", func() -> void: main.toggle_fast(), UIKit.SKY, 26, Vector2(90, 70))
	spec_bar.add_child(fast_btn)
	spec_bar.add_child(UIKit.button("LEAVE", func() -> void: main.leave_show(), UIKit.RED, 24, Vector2(130, 70)))
	spec_bar.visible = false
	hud.add_child(spec_bar)
	# eliminated panel
	elim_panel = UIKit.panel(Color.WHITE, 30, 5, 26)
	var ev := UIKit.vbox(14)
	ev.add_child(UIKit.label("You were eliminated", 38, UIKit.RED, UIKit.title_font, HORIZONTAL_ALIGNMENT_CENTER))
	ev.add_child(UIKit.label("Watch the rest of the round or head back to the menu.", 22, UIKit.INK, UIKit.medium_font, HORIZONTAL_ALIGNMENT_CENTER))
	var eh := UIKit.hbox(16)
	eh.add_child(UIKit.expand(UIKit.button("SPECTATE", func() -> void: main.spectate_on(), UIKit.SKY, 26)))
	eh.add_child(UIKit.expand(UIKit.button("LEAVE SHOW", func() -> void: main.leave_show(), UIKit.RED, 26)))
	ev.add_child(eh)
	elim_panel.add_child(ev)
	var ec := UIKit.center(elim_panel)
	ec.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ec.name = "Elim"
	ec.visible = false
	hud.add_child(ec)
	hud.visible = false

## Parts of the picture that panels and buttons cover: no arrows there.
func busy_corners() -> Array:
	var out := []
	if hud.visible and crew_panel.visible:
		out.append(Rect2(Vector2.ZERO, Vector2(crew_panel.position.x + crew_panel.size.x + 40.0, crew_panel.position.y + crew_panel.size.y + 50.0)))
	if hud.visible and controls.enabled and controls.show_touch:
		for part in [[Vector2(290, 270), controls.lefty], [Vector2(360, 380), not controls.lefty]]:
			var big: Vector2 = part[0] * maxf(1.0, controls.scale_k)
			out.append(Rect2(Vector2(hud.size.x - big.x if part[1] else 0.0, hud.size.y - big.y), big))
	if spec_bar.visible:
		out.append(Rect2(Vector2(0, hud.size.y - 150.0), Vector2(hud.size.x, 150)))
	return out.map(func(r: Rect2) -> Rect2: return Rect2(r.position + Vector2(clear_of.x, clear_of.y), r.size))

func show_eliminated(on: bool) -> void:
	var ec := hud.get_node("Elim")
	ec.visible = on
	if on:
		UIKit.pop_in(elim_panel)

func set_spectate(on: bool, name_text := "") -> void:
	spec_bar.visible = on
	if name_text != "":
		spec_name.text = name_text
	controls.enabled = not on and hud.visible
	controls.queue_redraw()

func set_fast(on: bool) -> void:
	fast_btn.add_theme_stylebox_override("normal", UIKit.face(UIKit.YELLOW if on else UIKit.SKY))

## A HUD pill jumps when its number changes.
func bump(c: Control, size := 1.18) -> void:
	if G.calm():
		return
	c.pivot_offset = c.size / 2
	c.scale = Vector2.ONE * size
	c.create_tween().tween_property(c, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

var hud_before := ""

func update_hud(rnd: Round, idx: int, total: int, practice: bool) -> void:
	var teach: bool = main.show.has("school")
	top_row.visible = not teach
	round_label.visible = not teach
	toast_box.offset_top = UIKit.pick(176.0, 206.0) if teach else 120.0          # below the card
	_teach(rnd if teach else null)
	if teach:
		return
	crew_panel.visible = not rnd.crews.is_empty()
	if crew_panel.visible:
		crew_panel.refresh(rnd)
	var s := rnd.hud_status()
	var l: Label = status_pill.get_node("L")
	var told: bool = rnd.course.hud_text != ""
	status_pill.visible = s.kind != "team"
	team_box.visible = s.kind == "team"
	status_icon.visible = told and rnd.course.hud_icon != null
	status_icon.texture = rnd.course.hud_icon
	if told:
		l.text = rnd.course.hud_text
	elif s.kind == "points":
		l.text = "%s  %s   ·   %s" % [rnd.course.points_name, rnd.tally(), rnd.through_text()]
	elif s.kind == "team":
		for i in 2:
			team_labels[i].text = "%s  %d%s" % [Round.TEAM_NAMES[i], s.counts[i], "  (YOU)" if s.mine == i else ""]
	elif s.kind == "race":
		l.text = rnd.through_text() if not rnd.is_final else "FIRST TO THE TOP WINS"
	else:
		l.text = "ALIVE  %d" % s.alive if rnd.is_final else rnd.alive_text()
	# only real changes, not the countdown text of the memory round
	var now := "%s|%s|%s" % [s.get("qualified", ""), s.get("alive", ""), s.get("score", "")]
	if now != hud_before and not told:
		if hud_before != "" and rnd.phase == "play":
			bump(status_pill, 1.12)
		hud_before = now
	var tl: float = s.time_left
	timer_label.text = "%d:%02d" % [int(tl) / 60, int(tl) % 60]
	timer_label.add_theme_color_override("font_color", UIKit.RED if tl < 10 else UIKit.INK)
	round_label.text = "PRACTICE · " + Courses.info(rnd.course.id).name if practice else ("FINAL · " if rnd.is_final else "ROUND %d / %d · " % [idx + 1, total]) + Courses.info(rnd.course.id).name

# ------------------------------------------------------------------ the introduction

func _build_school() -> void:
	school = Control.new()
	UIKit.full(school)
	school.mouse_filter = Control.MOUSE_FILTER_IGNORE
	school.visible = false
	var p := UIKit.panel(Color(1, 1, 1, 0.96), 28, 5, 16)
	p.anchor_left = 0.5
	p.anchor_right = 0.5
	_fit(func() -> void:
		p.offset_left = UIKit.pick(-330, -440)
		p.offset_right = UIKit.pick(330, 440))
	p.offset_top = 14
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := UIKit.hbox(18)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sign_ := PanelContainer.new()
	sign_.custom_minimum_size = Vector2(112, 96)
	sign_.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var word := UIKit.label("", 28, UIKit.INK, UIKit.title_font, HORIZONTAL_ALIGNMENT_CENTER)
	word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sign_.add_child(word)
	h.add_child(sign_)
	var v := UIKit.vbox(2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := UIKit.hbox(8)
	var head := UIKit.label("", 34, UIKit.PURPLE, UIKit.title_font)
	row.add_child(UIKit.expand(head))
	var dots := UIKit.hbox(6)
	dots.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(dots)
	v.add_child(row)
	var text := UIKit.label("", 22, UIKit.INK, UIKit.medium_font)
	v.add_child(text)
	var more := UIKit.label("", 19, UIKit.PURPLE, UIKit.body_font)
	UIKit.write(more, 19, 24)
	v.add_child(more)
	h.add_child(UIKit.expand(v))
	p.add_child(h)
	school.add_child(p)
	var skip := UIKit.button("SKIP", func() -> void: main.to_menu(), Color.WHITE, 24, Vector2(120, 64))
	skip.anchor_left = 1.0
	skip.anchor_right = 1.0
	skip.offset_left = -140
	skip.offset_right = -20
	skip.offset_top = 16
	school.add_child(skip)
	school.set_meta("parts", {"panel": p, "sign": sign_, "word": word, "head": head, "dots": dots, "text": text, "more": more})
	hud.add_child(school)

## Names the buttons as this player has them: on the screen, on the keyboard or on the gamepad.
func _teach(rnd: Round) -> void:
	var l: Dictionary = rnd.course.lesson if rnd else {}
	school.visible = not l.is_empty()
	if l.is_empty():
		controls.hint = ""
		controls.known = []
		school_now = ""
		return
	var how := "touch" if controls.show_touch else ("pad" if controls.pad else "keys")
	var now := "%s %s %s" % [l.i, l.again, how]
	if now == school_now:
		return
	var fresh := not school_now.begins_with("%s " % l.i)
	school_now = now
	var steps: Array = rnd.course.STEPS
	var s: Dictionary = steps[l.i]
	var names := {"jump": "JUMP", "dive": "DIVE", "grab": "GRAB", "move": ""}
	if how == "pad":
		names = {"jump": "A", "dive": "X", "grab": "R1", "move": ""}
	elif how == "keys":
		for a in ["jump", "dive", "grab"]:
			names[a] = OS.get_keycode_string(G.key_for(a)).to_upper()
		names.move = " ".join(["forward", "left", "back", "right"].map(func(a): return OS.get_keycode_string(G.key_for(a)).to_upper()))
	var parts: Dictionary = school.get_meta("parts")
	parts.head.text = s.title
	parts.text.text = s[how].format(names)
	parts.more.text = s.again if l.again else ""
	parts.more.visible = l.again
	# a picture of the button
	var use: String = s.use
	var col: Color = {"jump": UIKit.YELLOW, "dive": UIKit.SKY, "grab": UIKit.PINK, "stick": Color.WHITE}.get(use, UIKit.RED)
	parts.word.text = {"stick": "RUN", "": "!"}.get(use, names.get(use, ""))
	UIKit.write(parts.word, 60 if use == "" else (28 if parts.word.text.length() < 6 else 20), 60 if use == "" else 28)
	parts.word.add_theme_color_override("font_color", Color.WHITE if use == "" else UIKit.INK)
	parts.sign.add_theme_stylebox_override("panel", UIKit.disc(col, 48 if how != "keys" or use in ["", "stick"] else 9, 3, UIKit.INK, 8 if how == "keys" else 4, 8))
	for d in parts.dots.get_children():
		d.free()
	for i in int(l.n):
		var d := Panel.new()
		d.custom_minimum_size = Vector2(30 if i == l.i else 16, 16)
		d.add_theme_stylebox_override("panel", UIKit.disc(UIKit.GREEN if i < l.i else (UIKit.YELLOW if i == l.i else UIKit.SOFT), 8, 3, UIKit.INK, 0, 0))
		parts.dots.add_child(d)
	controls.hint = use
	controls.known = ["stick", "jump", "dive", "grab", "emote", "emote1", "emote2", "emote3", "emote4"].slice(0, [1, 2, 3, 4, 4, 9][l.i])
	controls.queue_redraw()
	if fresh:
		bump(parts.panel, 1.08)

func offer_school() -> void:
	confirm("NEW HERE?", "A coach shows you how to run, jump, dive and climb.\nIt takes about a minute.", func() -> void: main.start_school(), "SHOW ME", "NOT NOW", UIKit.GREEN, func() -> void:
		main.learned()
		show_screen("menu"))

func school_done() -> void:
	confirm("YOU ARE READY!", "One more thing: GRAB also holds on to other racers. If somebody holds you, tap JUMP to get free.\nShall we start your first show?" if G.data.progress.shows == 0 else "You know all the moves. Shall we start a show?", func() -> void: main.start_show("quick"), "LET'S GO", "TO THE MENU", UIKit.GREEN)

func big(text: String, color := UIKit.YELLOW, dur := 1.0, size := 120) -> void:
	big_label.text = text
	# blue and purple words would drown in the dark outline and in the water behind them
	while color.b > color.r and color.get_luminance() < 0.38:
		color = color.lightened(0.12)
	big_label.add_theme_color_override("font_color", color)
	# long lines get smaller, so nothing runs off a narrow screen
	var wide := UIKit.title_font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, size).x + 44.0
	big_label.add_theme_font_size_override("font_size", mini(size, int(size * hud.size.x * 0.86 / wide)))
	big_label.visible = true
	big_label.pivot_offset = big_label.size / 2
	if big_tween:
		big_tween.kill()
	big_label.scale = Vector2.ONE if G.calm() else Vector2(1.9, 1.9)
	big_label.rotation = 0.0 if G.calm() else randf_range(-0.09, 0.09)
	big_label.modulate.a = 1.0
	big_tween = create_tween()
	# slams down from above, overshoots and settles
	big_tween.tween_property(big_label, "scale", Vector2(0.9, 0.9), 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	big_tween.parallel().tween_property(big_label, "rotation", -big_label.rotation * 0.4, 0.11)
	big_tween.tween_property(big_label, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	big_tween.parallel().tween_property(big_label, "rotation", 0.0, 0.26)
	big_tween.tween_interval(dur)
	big_tween.tween_property(big_label, "modulate:a", 0.0, 0.25)
	big_tween.tween_callback(func() -> void: big_label.visible = false)

func clear_toasts() -> void:
	for ch in toast_box.get_children():
		ch.queue_free()

func toast(text: String, dur := 2.4) -> void:
	var p := UIKit.pill(text, UIKit.INK, Color.WHITE, 20)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# a long tip breaks into two lines instead of reaching under the crew panel
	var edge := crew_panel.position.x + crew_panel.get_combined_minimum_size().x + 20.0 if crew_panel.visible and hud.visible else 130.0
	var room := root.size.x - 2.0 * edge - 40.0
	var wide := UIKit.body_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UIKit.fs(20)).x
	if wide > room:
		var l: Label = p.get_node("L")
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = minf(room, wide / ceilf(wide / room) * 1.15)
	var cc := CenterContainer.new()
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(p)
	toast_box.add_child(cc)
	cc.modulate.a = 0.0
	var tw := cc.create_tween()
	tw.tween_property(cc, "modulate:a", 1.0, 0.2)
	tw.tween_interval(dur)
	tw.tween_property(cc, "modulate:a", 0.0, 0.3)
	tw.tween_callback(cc.queue_free)

func set_fps(f: int) -> void:
	fps_label.text = "%d FPS" % f

# ------------------------------------------------------------------ pause

func _build_pause() -> Control:
	var c := _screen()
	var v := UIKit.vbox(16)
	v.add_child(UIKit.title("PAUSED", 80))
	v.add_child(UIKit.button("RESUME", func() -> void: main.resume(), UIKit.GREEN, 32, Vector2(380, 84)))
	v.add_child(UIKit.button("SETTINGS", func() -> void: open_settings("pause"), Color.WHITE, 26, Vector2(380, 70)))
	v.add_child(UIKit.button("QUIT SHOW", func() -> void:
		if main.show.get("practice", false):
			main.quit_show()
		else:
			confirm("Quit this show?", main.quit_text(), func() -> void: main.quit_show()), UIKit.RED, 26, Vector2(380, 70)))
	c.add_child(UIKit.center(v))
	return c

# ------------------------------------------------------------------ results

func _build_results() -> Control:
	var c := _screen(false)
	# over the scene: what happened at the top, what comes next at the bottom
	var top := UIKit.vbox(2)
	top.anchor_right = 1.0
	top.offset_top = 22
	var head := UIKit.title("", 84, UIKit.GREEN, UIKit.INK, 20)
	var sub := UIKit.label("", 28, Color.WHITE, UIKit.title_font, HORIZONTAL_ALIGNMENT_CENTER)
	sub.add_theme_color_override("font_outline_color", UIKit.INK)
	sub.add_theme_constant_override("outline_size", 10)
	top.add_child(head)
	top.add_child(sub)
	c.add_child(top)
	var row := UIKit.hbox(16)
	row.anchor_left = 1.0
	row.anchor_right = 1.0
	row.anchor_top = 1.0
	row.anchor_bottom = 1.0
	row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	row.offset_right = -34
	row.offset_bottom = -30
	row.offset_left = -34
	row.offset_top = -30
	var more := UIKit.button("RANKING", Callable(), Color.WHITE, 26, Vector2(190, 78))
	var btn := UIKit.button("CONTINUE", func() -> void: main.results_continue(), UIKit.YELLOW, 32, Vector2(300, 86))
	row.add_child(more)
	row.add_child(btn)
	c.add_child(row)
	# the list of names, for whoever wants to know
	var cover := Control.new()
	UIKit.full(cover)
	var bg := ColorRect.new()
	bg.color = Color(0.16, 0.08, 0.35, 0.55)
	_whole(bg)
	cover.add_child(bg)
	var p := UIKit.panel(Color.WHITE, 30, 5, 26)
	_fit(func() -> void: p.custom_minimum_size = Vector2(UIKit.pick(1040, 1210), 560))
	var v := UIKit.vbox(10)
	var title := UIKit.label("", 34, UIKit.INK, UIKit.title_font, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(title)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 390)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	sc.add_child(grid)
	v.add_child(sc)
	v.add_child(UIKit.button("CLOSE", func() -> void: cover.visible = false, UIKit.YELLOW, 28, Vector2(0, 70)))
	p.add_child(v)
	cover.add_child(UIKit.center(p))
	cover.visible = false
	c.add_child(cover)
	more.pressed.connect(func() -> void:
		cover.visible = true
		UIKit.pop_in(p))
	c.set_meta("parts", {"head": head, "sub": sub, "title": title, "grid": grid, "btn": btn, "row": row, "cover": cover})
	return c

func show_results(rnd: Round, player_q: bool, next_text: String) -> void:
	var parts: Dictionary = screens.results.get_meta("parts")
	parts.head.text = "QUALIFIED!" if player_q else "ELIMINATED"
	parts.head.add_theme_color_override("font_color", UIKit.GREEN if player_q else UIKit.RED)
	parts.head.modulate.a = 0.0
	var crews: bool = not rnd.crews.is_empty()
	if crews:
		var two: bool = rnd.player.crew.members.size() == 2
		parts.head.text = ("YOU BOTH GO ON!" if two else "YOUR CREW GOES ON!") if player_q else ("YOU ARE BOTH OUT" if two else "YOUR CREW IS OUT")
	clear_toasts()
	var n: int = rnd.qualified.size()
	var gone: int = rnd.contestants.size() - n
	parts.sub.text = "Who goes on?" if not rnd.is_final else "And the winner is..."
	parts.sub.set_meta("after", ("%d go on  ·  %d are out" % [n, gone]) if not rnd.is_final else "%s wins the show" % (rnd.qualified[0].display_name if n > 0 else "Nobody"))
	parts.title.text = "%s  ·  %d qualified  ·  %d eliminated" % [Courses.info(rnd.course.id).name, n, rnd.eliminated.size()]
	if crews:
		var on: Array = rnd.crews.filter(func(q): return q.through)
		var mine: Crew = rnd.player.crew
		parts.sub.set_meta("after", "%s: %d points, %s of %d %s" % [mine.name, mine.points, Crew.nth(mine.place), rnd.crews.size(), mine.kind()] if not rnd.is_final else "%s win the show" % on[0].name)
		if rnd.mode == "team" and not rnd.is_final:
			parts.sub.set_meta("after", "%d %s go on" % [on.size(), mine.kind()])
		parts.title.text = "%s  ·  %d of %d %s go on" % [Courses.info(rnd.course.id).name, on.size(), rnd.crews.size(), mine.kind()]
	parts.btn.text = next_text
	parts.cover.visible = false
	var grid: GridContainer = parts.grid
	for ch in grid.get_children():
		ch.queue_free()
	grid.columns = 1 if crews else UIKit.pick(4, 3)
	if crews:
		_crew_rows(grid, rnd)
		show_screen("results")
		_row_in(parts.row)
		return
	var order: Array = rnd.qualified.duplicate()
	# best to worst: the last one to go out comes first
	for k in range(rnd.eliminated.size() - 1, -1, -1):
		order.append(rnd.eliminated[k])
	var i := 0
	for c in order:
		var q: bool = rnd.qualified.has(c)
		var bg := UIKit.GREEN.lightened(0.55) if q else Color("ffd6de")
		if c.is_player:
			bg = UIKit.YELLOW
		var cell := PanelContainer.new()
		cell.add_theme_stylebox_override("panel", UIKit.box(bg, 14, 3 if c.is_player else 2, UIKit.INK, 0, 10))
		cell.custom_minimum_size = Vector2(UIKit.pick(246, 376), 0)
		var h := UIKit.hbox(6)
		var rank := UIKit.label(("%d." % (i + 1)) if q else "x", 18, UIKit.INK if q else UIKit.RED, UIKit.title_font)
		rank.custom_minimum_size = Vector2(36, 0)
		h.add_child(rank)
		var nm := UIKit.label(c.display_name + (" (You)" if c.is_player and c.display_name != "You" else ""), 18, UIKit.INK, UIKit.body_font)
		nm.clip_text = true
		h.add_child(UIKit.expand(nm))
		if rnd.mode == "team":
			var sign := TextureRect.new()
			sign.texture = Symbols.texture(3 if c.team == 0 else 2)
			sign.custom_minimum_size = Vector2(22, 22)
			sign.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			h.add_child(sign)
		if rnd.mode in ["points", "team"]:
			h.add_child(UIKit.label(str(c.score), 18, UIKit.PURPLE, UIKit.title_font))
		cell.add_child(h)
		grid.add_child(cell)
		i += 1
	show_screen("results")
	_row_in(parts.row)

## The buttons: a moment to look first, but never forced to wait.
func _row_in(row: Control) -> void:
	row.modulate.a = 0.0
	row.create_tween().tween_property(row, "modulate:a", 1.0, 0.25).set_delay(0.8)

## One line per crew: place, name, what each member brought, and the sum.
func _crew_rows(grid: GridContainer, rnd: Round) -> void:
	var list: Array = rnd.crews.duplicate()
	list.sort_custom(func(a, b): return a.place < b.place if a.through == b.through else a.through)
	for q: Crew in list:
		var mine: bool = q == rnd.player.crew
		var cell := PanelContainer.new()
		cell.add_theme_stylebox_override("panel", UIKit.box(UIKit.YELLOW if mine else (UIKit.GREEN.lightened(0.55) if q.through else Color("ffd6de")), 14, 3 if mine else 2, UIKit.INK, 0, 9))
		cell.custom_minimum_size = Vector2(UIKit.pick(976, 1146), 0)
		var h := UIKit.hbox(10)
		var rank := UIKit.label(Crew.nth(q.place), 20, UIKit.INK if q.through else UIKit.RED, UIKit.title_font)
		rank.custom_minimum_size = Vector2(56, 0)
		h.add_child(rank)
		var tag := PanelContainer.new()
		tag.custom_minimum_size = Vector2(150, 0)
		tag.add_theme_stylebox_override("panel", UIKit.box(q.color, 12, 3, UIKit.INK, 0, 6))
		tag.add_child(UIKit.label(q.name, 17, UIKit.INK, UIKit.title_font, HORIZONTAL_ALIGNMENT_CENTER))
		h.add_child(tag)
		for c: Contestant in q.members:
			var one := UIKit.hbox(4)
			var nm := UIKit.label("You" if c.is_player else c.display_name, 17, UIKit.INK, UIKit.body_font)
			nm.clip_text = true
			one.add_child(UIKit.expand(nm))
			one.add_child(UIKit.label("+%d" % c.worth, 17, UIKit.PURPLE, UIKit.title_font))
			for t in one.get_children():
				UIKit.write(t, 17, 21)
			h.add_child(UIKit.expand(one))
		var sum := UIKit.label(str(q.points), 24, UIKit.INK, UIKit.title_font, HORIZONTAL_ALIGNMENT_RIGHT)
		sum.custom_minimum_size = Vector2(64, 0)
		h.add_child(sum)
		cell.add_child(h)
		grid.add_child(cell)

# ------------------------------------------------------------------ meet your crew

func _build_crew() -> Control:
	var c := _screen(false)
	var top := UIKit.vbox(6)
	top.anchor_right = 1.0
	top.offset_top = 24
	var head := UIKit.title("", 84, UIKit.YELLOW, UIKit.INK, 22)
	top.add_child(head)
	var mid := UIKit.hbox(12)
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	var name_p := UIKit.pill("", UIKit.PINK, UIKit.INK, 32)
	var rest := UIKit.pill("", Color.WHITE, UIKit.INK, 24)
	rest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mid.add_child(name_p)
	mid.add_child(rest)
	top.add_child(mid)
	c.add_child(top)
	var row := UIKit.hbox(16)
	row.anchor_left = 0.5
	row.anchor_right = 0.5
	row.anchor_top = 1.0
	row.anchor_bottom = 1.0
	row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	row.offset_top = -30
	row.offset_bottom = -30
	row.add_child(UIKit.button("OTHER PARTNERS", func() -> void: main.swap_partners(), Color.WHITE, 26, Vector2(300, 82)))
	row.add_child(UIKit.button("LET'S GO", func() -> void: main.crew_go(), UIKit.GREEN, 32, Vector2(300, 86)))
	c.add_child(row)
	c.set_meta("parts", {"head": head, "name": name_p, "rest": rest, "other": row.get_child(0)})
	return c

func show_crew(crew: Crew, others: int) -> void:
	var parts: Dictionary = screens.crew.get_meta("parts")
	var two := crew.members.size() == 2
	parts.head.text = "YOUR PARTNER" if two else "YOUR CREW"
	parts.other.text = "SOMEBODY ELSE" if two else "OTHER PARTNERS"
	parts.name.get_node("L").text = crew.name
	parts.name.add_theme_stylebox_override("panel", UIKit.box(crew.color, 40, 4, UIKit.INK, 5, 26))
	parts.rest.get_node("L").text = "against %d other %s" % [others, crew.kind()]
	if current != "crew":
		show_screen("crew")
	UIKit.pop_in(parts.name)

## The last one has left the stand.
func results_verdict() -> void:
	var parts: Dictionary = screens.results.get_meta("parts")
	parts.sub.text = parts.sub.get_meta("after")
	parts.head.modulate.a = 1.0
	UIKit.pop_in(parts.head)

# ------------------------------------------------------------------ victory

func _build_victory() -> Control:
	var c := _screen(false)
	var v := UIKit.vbox(12)
	v.anchor_left = 0.5
	v.anchor_right = 0.5
	v.offset_left = -500
	v.offset_right = 500
	v.offset_top = 10
	var t := UIKit.title("", 116, UIKit.YELLOW, UIKit.INK, 24)
	v.add_child(t)
	c.add_child(v)
	var b := UIKit.button("TAKE THE TROPHY", func() -> void: main.to_rewards(), UIKit.YELLOW, 32, Vector2(380, 86))
	b.anchor_left = 0.5
	b.anchor_right = 0.5
	b.anchor_top = 1.0
	b.anchor_bottom = 1.0
	b.offset_left = -190
	b.offset_right = 190
	b.offset_top = -120
	b.offset_bottom = -34
	c.add_child(b)
	c.set_meta("parts", {"title": t, "btn": b})
	c.set_meta("on_show", func() -> void:
		for q in [t, b]:
			q.visible = false)
	return c

## The trophy is in the winner's hands.
func victory_verdict() -> void:
	var parts: Dictionary = screens.victory.get_meta("parts")
	parts.title.text = {2: "YOU BOTH WIN!", 4: "YOUR CREW WINS!"}.get(main.show.get("crew", 1), "YOU WIN!")
	parts.title.visible = true
	UIKit.pop_in(parts.title)
	get_tree().create_timer(1.2).timeout.connect(func() -> void:
		parts.btn.visible = true
		UIKit.pop_in(parts.btn))

# ------------------------------------------------------------------ rewards

func _build_rewards() -> Control:
	var c := _screen(false)
	var p := UIKit.panel(Color.WHITE, 30, 5, 22)
	p.custom_minimum_size = Vector2(700, 0)
	var v := UIKit.vbox(9)
	var head := UIKit.label("SHOW COMPLETE", 44, UIKit.PURPLE, UIKit.title_font, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(head)
	var lines := UIKit.vbox(1)
	v.add_child(lines)
	var lvl := UIKit.label("", 26, UIKit.INK, UIKit.title_font, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(lvl)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(560, 24)
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", UIKit.box(UIKit.SOFT, 15, 3, UIKit.INK, 0, 0))
	bar.add_theme_stylebox_override("fill", UIKit.box(UIKit.PINK, 15, 3, UIKit.INK, 0, 0))
	v.add_child(bar)
	var next := UIKit.label("", 21, UIKit.PURPLE, UIKit.body_font, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(next)
	var unl := UIKit.hbox(10)
	unl.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(unl)
	var h := UIKit.hbox(16)
	h.add_child(UIKit.expand(UIKit.button("MENU", func() -> void: main.to_menu(), Color.WHITE, 28)))
	var again := UIKit.button("PLAY AGAIN", func() -> void: main.play_again(), UIKit.GREEN, 28)
	h.add_child(UIKit.expand(again))
	v.add_child(h)
	p.add_child(v)
	var side := UIKit.center(p)
	_fit(func() -> void: side.anchor_left = UIKit.pick(0.40, 0.38))
	c.add_child(side)
	var card := league.build_card()
	c.add_child(card)
	c.set_meta("parts", {"card": card, "again": again, "head": head, "lines": lines, "lvl": lvl, "bar": bar, "unl": unl, "next": next, "panel": p})
	return c

func show_rewards(r: Dictionary) -> void:
	var parts: Dictionary = screens.rewards.get_meta("parts")
	parts.head.text = "YOU WON THE SHOW!" if r.won else ("PRACTICE DONE" if r.practice else "SHOW COMPLETE")
	parts.again.text = "PLAY AGAIN"
	if r.get("cup", false):
		var left := League.SHOWS - League.shows_done()
		parts.again.text = "SHOW %d OF %d" % [League.SHOWS - left + 1, League.SHOWS] if left > 0 and League.open() else "LEAGUE"
	for ch in parts.lines.get_children():
		ch.queue_free()
	var k := 0
	for l in r.lines:
		var h := UIKit.hbox()
		var goal: bool = l.size() > 2
		if goal:
			h.add_child(UIKit.label("GOAL", 18, Color("d98200") if l[2] == "daily" else Color("2f6fe0"), UIKit.title_font))
		h.add_child(UIKit.expand(UIKit.label(l[0], 22, UIKit.INK, UIKit.medium_font)))
		h.add_child(UIKit.label("+%d XP" % l[1] if l[1] > 0 else "", 22, UIKit.PURPLE, UIKit.title_font))
		if r.lines.size() > 6:                    # a long list has to fit as well
			for t in [h.get_child(-1), h.get_child(-2)]:
				UIKit.write(t, 22, 24)
		parts.lines.add_child(h)
		h.modulate.a = 0.0
		h.create_tween().tween_property(h, "modulate:a", 1.0, 0.25).set_delay(0.25 + k * 0.25)
		k += 1
	if r.xp > 0:
		var tot := UIKit.hbox()
		tot.add_child(UIKit.expand(UIKit.label("Total", 24, UIKit.INK, UIKit.title_font)))
		tot.add_child(UIKit.label("+%d XP" % r.xp, 24, UIKit.PINK, UIKit.title_font))
		parts.lines.add_child(tot)
	parts.lvl.text = "LEVEL %d%s" % [r.level, "  ·  LEVEL UP!" if r.levels > 0 else ""]
	parts.bar.max_value = G.xp_for_level(r.level)
	parts.bar.value = 0
	parts.bar.create_tween().tween_property(parts.bar, "value", float(r.xp_now), 0.9).set_delay(0.4 + k * 0.25)
	for ch in parts.unl.get_children():
		ch.queue_free()
	# what the levels brought; the wardrobe shows the rest
	var most: int = UIKit.pick(4, 3)
	for i in mini(most, r.unlocked.size()):
		var t := _reward_tile(r.unlocked[i], false, true)
		parts.unl.add_child(t)
		UIKit.pop_in(t, 0.5 + k * 0.25 + i * 0.15)
	if r.unlocked.size() > most:
		parts.unl.add_child(UIKit.label("+%d" % (r.unlocked.size() - most), 30, UIKit.PURPLE, UIKit.title_font))
	var close: Dictionary = G.next_reward()
	parts.next.visible = r.unlocked.is_empty() and not close.is_empty() and not r.practice
	if parts.next.visible:
		parts.next.text = "Next reward: %s at level %d" % [close.item.name, close.item.level]
	show_screen("rewards")
	UIKit.pop_in(parts.panel)
	league.show_card(parts.card, r.get("league", {}), r.get("place", 0), r.get("field", 32))

# ------------------------------------------------------------------ the cup, called by main

func show_table(before: Array, place: int) -> void:
	league.fill_table(before, place)
	show_screen("standings")

func show_podium(theme: Dictionary, table: Array) -> void:
	league.show_podium(theme, table)

func podium_step(place: int) -> void:
	league.podium_step(place)

func podium_verdict() -> void:
	league.podium_verdict()

func _unhandled_input(event: InputEvent) -> void:
	var esc: bool = event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE
	if esc or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START):
		main._back()
