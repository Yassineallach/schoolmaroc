## The whole UI, landscape 1920×1080, laid out and paced like the reference game's table:
##   left sidebar: blind (chip, "Score at least", reward), round score, hand name with Chips × Mult,
##                 Run info / Options, Plays, Discards, money, Ante, Round;
##   top: Modifier cards and consumable cards with slot counts;
##   middle: the play area (here the grid, with the line being built beside it);
##   bottom: the hand (fanned cards), Play / Sort / Discard, and the bag at the right.
## Scoring plays back step by step: each scoring tile or Modifier pulses and pops its +Chips / +Mult,
## the sidebar counts update, then the total runs into the round score.
## Static parts are rebuilt from core/run.gd after every action; cards animate through draw offsets.
extends Control

const K = preload("res://ui/kit.gd")
const CardView = preload("res://ui/card_view.gd")

const OP_TEXT := {"+": "+", "-": "−", "*": "×", "/": "÷"}
const OPS := ["+", "-", "*", "/"]
const SIDE_W := 430
const MOD_GLYPH := {"fibonacci": "1,1,2", "successor": "n+1", "factor": "×", "identity": "1", "leading_digit": "d₁", "order": "<"}

var bg_mat: ShaderMaterial
var root: HBoxContainer
var fx: Control
var overlay: Control = null
var toast_label: Label

# Round UI state (not saved: a provisional placement is dropped on reload)
var sel_line := -1
var selected: Array = []        # uids, in the order they were tapped
var placement := {}             # Vector2i → uid, derived from selected
var ops: Array = []
var sort_mode := "value"
var last_result := {}
var shown_score := 0.0
var busy := false
var sel_card := ""              # "mod:i" | "cons:i" | "shop:i"
var _bag_index := 0
var _last_phase := ""
var _known_hand: Array = []
var _setup_tab := 0
var _info_tab := 0
var _coll_tab := 0
var _coll_page := 0
var _coll_pick := -1

# Nodes for animation, refreshed on each rebuild
var cell_nodes := {}            # Vector2i → Control
var hand_nodes := {}            # uid → CardView
var mod_nodes: Array = []       # CardView per Modifier
var cons_nodes: Array = []
var shop_nodes: Array = []
var deck_node: Control
var hand_title: Label
var chips_lbl: Label
var mult_lbl: Label
var score_lbl: Label


func _ready() -> void:
	get_tree().set_auto_accept_quit(false)
	theme = K.make_theme()
	CardView.reduced_motion = _setting("reduced_motion", false)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_mat = ShaderMaterial.new()
	bg_mat.shader = load("res://ui/background.gdshader")
	bg.material = bg_mat
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	add_child(margin)
	root = HBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	margin.add_child(root)
	fx = Control.new()
	fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fx)
	toast_label = K.label("", 40)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.position = Vector2(SIDE_W + 30, 470)
	toast_label.size = Vector2(1920 - SIDE_W - 60, 60)
	toast_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	toast_label.add_theme_constant_override("outline_size", 12)
	toast_label.modulate.a = 0.0
	add_child(toast_label)
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if Game.run and Game.run.phase not in ["lost", "won"]:
			Game.save()
		if overlay != null and Game.run and Game.run.phase in ["lost", "won"]:
			return
		if overlay != null:
			_close_overlay()
		elif Game.run == null:
			if what == NOTIFICATION_WM_CLOSE_REQUEST:
				get_tree().quit()
		else:
			_open_options()


# ── Settings ────────────────────────────────────────────────────────────────────

func _setting(key: String, default):
	return Game.profile.get("settings", {}).get(key, default)


func _set_setting(key: String, value) -> void:
	if not Game.profile.has("settings"):
		Game.profile["settings"] = {}
	Game.profile["settings"][key] = value
	Game.save()


## Seconds for one scoring step at the chosen game speed.
func _step(base := 0.32) -> float:
	return base / float(_setting("speed", 1.0))


# ── Routing ─────────────────────────────────────────────────────────────────────

func refresh() -> void:
	for c in root.get_children():
		root.remove_child(c)
		c.queue_free()
	for c in fx.get_children():
		if c.has_meta("tip"):
			c.queue_free()
	cell_nodes = {}
	hand_nodes = {}
	mod_nodes = []
	cons_nodes = []
	shop_nodes = []
	var run = Game.run
	_update_background()
	if run == null:
		var was := _last_phase
		_last_phase = "menu"
		_main_menu(was != "menu")
		return
	root.add_child(_sidebar())
	var main := K.vbox(10)
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(main)
	main.add_child(_top_row())
	var entering: bool = run.phase != _last_phase
	match run.phase:
		"blind_select": _blind_select(main, entering)
		"round": _round(main)
		"cash_out": _cash_out(main, entering)
		"shop": _shop(main, entering)
		"lost", "won":
			if run.grid:
				_round(main)
			if entering:
				_open_end(run.phase == "won")
	_last_phase = run.phase
	_after_layout.call_deferred()


## After containers have placed everything: deal new tiles from the bag, re-show a card tip.
func _after_layout() -> void:
	await get_tree().process_frame
	var run = Game.run
	if run == null:
		return
	if run.phase == "round" and deck_node:
		var from := deck_node.get_global_rect().get_center()
		var k := 0
		for u in run.hand:
			if not _known_hand.has(u) and hand_nodes.has(u):
				hand_nodes[u].fly_from(from, k * 0.06 / float(_setting("speed", 1.0)))
				k += 1
		_known_hand = run.hand.duplicate()
	else:
		_known_hand = []
	if sel_card != "":
		_show_card_tip()


func _act(result: Dictionary) -> void:
	if not result.get("ok", true):
		toast(result.get("error", "not allowed"))
		return
	sel_card = ""
	Game.save()
	if Game.run and Game.run.phase in ["lost", "won"]:
		Game.finish_run()
	refresh()


func toast(text: String) -> void:
	toast_label.text = text
	toast_label.pivot_offset = toast_label.size / 2.0
	toast_label.modulate.a = 1.0
	toast_label.scale = Vector2(0.6, 0.6)
	var tw := create_tween()
	tw.tween_property(toast_label, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.3)
	tw.tween_property(toast_label, "modulate:a", 0.0, 0.4)


func _update_background() -> void:
	var run = Game.run
	var c1 := K.RED.darkened(0.15)
	var c2 := Color("1a2433")
	var c3 := K.BLUE
	if run:
		match run.phase:
			"round", "cash_out":
				c1 = _blind_color(run.blind)
				c3 = c1.lightened(0.25)
				c2 = c1.darkened(0.72)
			"shop":
				c1 = K.GREEN.darkened(0.2)
				c3 = K.GOLD.darkened(0.2)
				c2 = Color("16302a")
			"blind_select":
				c1 = Color("2d7f74")
				c3 = Color("3b9d8f")
				c2 = Color("143330")
			"lost":
				c1 = K.RED.darkened(0.3)
				c3 = K.RED
				c2 = Color("2a1214")
			"won":
				c1 = K.GOLD.darkened(0.2)
				c3 = K.GREEN
				c2 = Color("2b2410")
	var tw := create_tween().set_parallel()
	for pair in [["colour_1", c1], ["colour_2", c2], ["colour_3", c3]]:
		var key: String = pair[0]
		var from = bg_mat.get_shader_parameter(key)
		if not (from is Color):
			from = pair[1]
		tw.tween_method(func(c: Color): bg_mat.set_shader_parameter(key, c), from, pair[1], 1.2)


# ── FX ──────────────────────────────────────────────────────────────────────────

## A floating "+N" badge over a point, popping in and drifting up.
func popup(text: String, color: Color, at: Vector2, size := 32) -> void:
	var p := K.box(K.label(text, size), color, 8, 10)
	fx.add_child(p)
	p.reset_size()
	p.position = at - p.size / 2.0
	p.pivot_offset = p.size / 2.0
	p.scale = Vector2(0.3, 0.3)
	var tw := p.create_tween()
	tw.tween_property(p, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(_step(0.45))
	tw.tween_property(p, "position:y", p.position.y - 40, 0.35)
	tw.parallel().tween_property(p, "modulate:a", 0.0, 0.35)
	tw.tween_callback(p.queue_free)


func _pop(c: Control, amount := 1.25) -> void:
	if not is_instance_valid(c):
		return
	c.pivot_offset = c.size / 2.0
	c.scale = Vector2(amount, amount)
	c.create_tween().tween_property(c, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _shake(strength := 8.0) -> void:
	if CardView.reduced_motion:
		return
	var tw := create_tween()
	for i in 6:
		tw.tween_property(root, "position", Vector2(randf_range(-1, 1), randf_range(-1, 1)) * strength, 0.04)
	tw.tween_property(root, "position", Vector2.ZERO, 0.05)


## Rises a control from below when a panel first appears.
func _rise(c: Control, delay := 0.0, dist := 700.0) -> void:
	await get_tree().process_frame
	if not is_instance_valid(c):
		return
	var end := c.position
	c.position.y += dist
	var tw := c.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(c, "position", end, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ── Main menu ───────────────────────────────────────────────────────────────────

func _main_menu(entering: bool) -> void:
	var stack := Control.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(stack)
	var card := CardView.new()
	card.kind = "tile"
	card.title = "7"
	card.custom_minimum_size = Vector2(200, 270)
	card.size = card.custom_minimum_size
	card.position = Vector2(1892 / 2.0 - 100, 120)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(card)
	var spin := card.create_tween().set_loops()
	spin.tween_property(card, "base_rot", 0.12, 2.2).set_trans(Tween.TRANS_SINE)
	spin.tween_property(card, "base_rot", -0.12, 2.2).set_trans(Tween.TRANS_SINE)
	var title := K.rich("[wave amp=40 freq=2]OPERAND[/wave]", 190)
	title.add_theme_constant_override("outline_size", 22)
	title.add_theme_color_override("font_outline_color", Color("1a2433"))
	title.position = Vector2(0, 250)
	title.size = Vector2(1892, 240)
	stack.add_child(title)
	var bar := K.panel(K.PANEL_DARK, 16)
	var h := K.hbox(18)
	bar.add_child(h)
	var play := K.button("PLAY", K.BLUE, 52, Vector2(300, 140))
	play.pressed.connect(_open_run_setup)
	h.add_child(play)
	var opts := K.button("OPTIONS", K.ORANGE, 40, Vector2(260, 140))
	opts.pressed.connect(_open_options)
	h.add_child(opts)
	var quit := K.button("QUIT", K.RED, 40, Vector2(220, 140))
	quit.pressed.connect(func(): get_tree().quit())
	h.add_child(quit)
	var coll := K.button("COLLECTION", K.GREEN, 30, Vector2(220, 110))
	coll.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coll.pressed.connect(_open_collection)
	h.add_child(coll)
	bar.position = Vector2(1892 / 2.0 - 560, 800)
	bar.size = Vector2(1120, 0)
	stack.add_child(bar)
	var ver := K.label("v" + str(ProjectSettings.get_setting("application/config/version", "0")), 24, K.GREY)
	ver.position = Vector2(1892 - 120, 1010)
	stack.add_child(ver)
	if entering:
		_rise(bar, 0.1, 300)


func _playable_bags() -> Array:
	return Game.catalog["bags"].filter(func(b): return ResourceLoader.exists("res://content/bags/%s.gd" % b["id"]))


func _bag_color(id: String) -> Color:
	var cols := [K.RED, K.BLUE, K.GREEN, K.GOLD, K.PURPLE, K.ORANGE, Color("5aa9b8"), Color("c45a8c")]
	return cols[abs(id.hash()) % cols.size()]


func _open_run_setup() -> void:
	var tabs: Array = ["New Run"]
	if Game.has_saved_run():
		tabs.append("Continue")
	_setup_tab = clampi(_setup_tab, 0, tabs.size() - 1)
	var v := _overlay_box("", 1250, tabs, _setup_tab, func(i):
		_setup_tab = i
		_open_run_setup())
	if _setup_tab == 0:
		var bags := _playable_bags()
		_bag_index = clampi(_bag_index, 0, bags.size() - 1)
		var b: Dictionary = bags[_bag_index]
		var row := K.hbox(20)
		var prev := K.button("‹", K.RED, 60, Vector2(90, 300))
		prev.pressed.connect(func():
			_bag_index = (_bag_index - 1 + bags.size()) % bags.size()
			_open_run_setup())
		row.add_child(prev)
		var back := CardView.new()
		back.kind = "back"
		back.accent = _bag_color(b["id"])
		back.glyph = b["name"].substr(0, 1)
		back.custom_minimum_size = Vector2(210, 290)
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(back)
		var info := K.panel(K.PANEL_INNER, 20)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var iv := K.vbox(14)
		iv.alignment = BoxContainer.ALIGNMENT_CENTER
		info.add_child(iv)
		iv.add_child(K.center(K.label(b["name"], 50)))
		var eff := K.box(K.rich("[color=#343a46]%s[/color]" % K.effect_bbcode(b["effect"]), 32, true, 600), K.CARD_FACE, 16)
		iv.add_child(eff)
		iv.add_child(K.center(K.label("%d / %d" % [_bag_index + 1, bags.size()], 24, K.GREY)))
		row.add_child(info)
		var nxt := K.button("›", K.RED, 60, Vector2(90, 300))
		nxt.pressed.connect(func():
			_bag_index = (_bag_index + 1) % bags.size()
			_open_run_setup())
		row.add_child(nxt)
		v.add_child(row)
		var play := K.button("PLAY", K.BLUE, 44, Vector2(0, 100))
		play.pressed.connect(func():
			_close_overlay(false)
			Game.new_run(b["id"])
			_reset_round_ui()
			_last_phase = ""
			refresh())
		v.add_child(play)
	else:
		var saved = Game._read(Game.RUN_PATH)
		if saved is Dictionary:
			var g := GridContainer.new()
			g.columns = 2
			g.add_theme_constant_override("h_separation", 40)
			for row in [["Ante", str(int(saved.get("ante", 1)))], ["Money", "$%d" % int(saved.get("money", 0))],
					["Bag", Game.run_entry("bags", saved.get("bag_id", "")).get("name", "")], ["Seed", str(saved.get("seed", ""))]]:
				g.add_child(K.label(row[0], 34, K.GREY))
				g.add_child(K.label(row[1], 34, K.GOLD if row[0] == "Money" else K.WHITE))
			v.add_child(K.center(g))
		var cont := K.button("CONTINUE", K.GREEN, 44, Vector2(0, 100))
		cont.pressed.connect(func():
			_close_overlay(false)
			if Game.load_run():
				_reset_round_ui()
				_last_phase = ""
				refresh()
			else:
				toast("The saved run could not be read"))
		v.add_child(cont)
	_overlay_back(v)


# ── Sidebar ─────────────────────────────────────────────────────────────────────

func _sidebar() -> Control:
	var run = Game.run
	var side := K.panel(K.PANEL_DARK, 12)
	side.custom_minimum_size = Vector2(SIDE_W, 0)
	var v := K.vbox(10)
	side.add_child(v)
	v.add_child(_blind_box())
	# Round score
	var rs := K.hbox(8)
	var rl := K.label("Round\nscore", 24)
	rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rl.custom_minimum_size = Vector2(120, 0)
	rs.add_child(rl)
	score_lbl = K.label("", 50)
	score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rs.add_child(K.grow(K.box(score_lbl, K.PANEL_DARK, 6)))
	v.add_child(K.box(rs, K.PANEL, 8, 12))
	_animate_score()
	v.add_child(_hand_box())
	var fill := K.spacer()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(fill)
	var h := K.hbox(8)
	var bcol := K.vbox(8)
	var info := K.button("Run\nInfo", K.RED, 30, Vector2(128, 168))
	info.pressed.connect(func(): if not busy: _open_run_info())
	bcol.add_child(info)
	var opts := K.button("Options", K.ORANGE, 26, Vector2(128, 120))
	opts.pressed.connect(func(): if not busy: _open_options())
	bcol.add_child(opts)
	h.add_child(bcol)
	var g := K.vbox(8)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var in_round: bool = run.phase == "round" or (run.phase in ["lost"] and run.grid != null)
	var r1 := K.hbox(8)
	r1.add_child(_counter("Plays", str(run.plays_left) if in_round else str(run.params["plays"]), K.BLUE))
	r1.add_child(_counter("Discards", str(run.discards_left) if in_round else str(run.params["discards"]), K.RED))
	g.add_child(r1)
	var money := K.label("$%d" % run.money, 58, K.GOLD)
	money.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	g.add_child(K.box(K.box(money, K.PANEL_DARK, 4), K.PANEL, 6, 12))
	var r2 := K.hbox(8)
	r2.add_child(_counter("Ante", "%d/%d" % [run.ante, run.WIN_ANTE], K.ORANGE))
	var round_no: int = run.stats["rounds"] + (1 if run.phase == "round" else 0)
	r2.add_child(_counter("Round", str(round_no), K.ORANGE))
	g.add_child(r2)
	h.add_child(g)
	v.add_child(h)
	return side


func _blind_box() -> Control:
	var run = Game.run
	if run.phase not in ["round", "cash_out", "lost"] or run.grid == null:
		var msg: String = {"blind_select": "Choose your\nnext Blind", "shop": "Improve\nyour run!", "won": "Q.E.D."}.get(run.phase, "")
		var t := K.label(msg, 40)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var p := K.box(t, K.PANEL, 10, 12)
		p.custom_minimum_size = Vector2(0, 270)
		return p
	var col := _blind_color(run.blind)
	var v := K.vbox(0)
	var name := K.label(_blind_name(run.blind), 34)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(K.box(name, col, 8, 10))
	var body := K.vbox(6)
	if run.blind == 2:
		body.add_child(K.para(Game.run_entry("bosses", run.boss_id)["effect"], 22))
	var row := K.hbox(10)
	var chip := _chip(run.blind, 104)
	row.add_child(chip)
	var req := K.vbox(0)
	req.add_child(K.center(K.label("Score at least", 22)))
	var rq := K.label(K.num(run.requirement), 48, K.RED)
	req.add_child(K.center(rq))
	req.add_child(K.center(K.rich("Reward: [color=#%s]%s[/color]" % [K.GOLD.to_html(false), "$".repeat(run.reward_for(run.blind))], 24, true, -1)))
	row.add_child(K.grow(K.box(req, K.PANEL_DARK, 6)))
	body.add_child(row)
	var bp := K.box(body, col.darkened(0.5), 10, 10)
	v.add_child(bp)
	return v


func _chip(b: int, size: int) -> Control:
	var c := CardView.new()
	c.kind = "chip"
	c.accent = _blind_color(b)
	c.glyph = ["S", "B", Game.run_entry("bosses", Game.run.boss_id).get("name", "?").replace("The ", "").substr(0, 1)][b]
	c.custom_minimum_size = Vector2(size, size)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return c


func _hand_box() -> Control:
	var run = Game.run
	var title := ""
	var chips := 0
	var mult := 0
	var pv := _current_preview()
	if not pv.is_empty() and pv.get("ok", false) and pv.get("hit", false):
		var b: Dictionary = run.base_for(pv["pattern"], pv["form"])
		title = "%s + %s" % [_hand_name("patterns", pv["pattern"]), _hand_name("forms", pv["form"])]
		chips = b["chips"]
		mult = b["mult"]
	elif not pv.is_empty():
		title = "Miss"
	var v := K.vbox(6)
	hand_title = K.label(title, 30)
	hand_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hand_title.custom_minimum_size = Vector2(0, 46)
	hand_title.clip_text = true
	v.add_child(hand_title)
	var h := K.hbox(6)
	chips_lbl = K.label(K.num(chips), 50)
	chips_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(K.grow(K.box(chips_lbl, K.BLUE, 6, 10)))
	h.add_child(K.label("×", 46, K.RED))
	mult_lbl = K.label(K.num(mult), 50)
	h.add_child(K.grow(K.box(mult_lbl, K.RED, 6, 10)))
	v.add_child(h)
	return K.box(v, K.PANEL, 10, 12)


func _counter(title: String, value: String, color: Color) -> Control:
	var v := K.vbox(2)
	v.add_child(K.center(K.label(title, 22)))
	var val := K.label(value, 42, color)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(K.box(val, K.PANEL_DARK, 2, 8))
	return K.grow(K.box(v, K.PANEL, 6, 12))


func _animate_score() -> void:
	var run = Game.run
	var target := float(run.score) if run.phase in ["round", "cash_out", "lost", "won"] else 0.0
	if target < shown_score:
		shown_score = target
	score_lbl.text = K.num(shown_score)
	if shown_score != target:
		var tw := score_lbl.create_tween()
		tw.tween_method(func(v: float):
			shown_score = v
			if is_instance_valid(score_lbl):
				score_lbl.text = K.num(v), shown_score, target, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


# ── Top row: Modifiers and consumables ──────────────────────────────────────────

func _top_row() -> Control:
	var run = Game.run
	var h := K.hbox(14)
	var mv := K.vbox(2)
	mv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var mrow := K.hbox(12)
	mrow.alignment = BoxContainer.ALIGNMENT_CENTER
	mrow.custom_minimum_size = Vector2(0, 160)
	for i in run.modifiers.size():
		var m = run.modifiers[i]
		var c := _modifier_card(m.id, m.data, Vector2(118, 158))
		c.selected = sel_card == "mod:%d" % i
		c.draggable = true
		c.tapped.connect(func(_c): _toggle_card("mod:%d" % i))
		c.dropped.connect(_on_mod_dropped.bind(i))
		mod_nodes.append(c)
		mrow.add_child(c)
	mv.add_child(K.box(mrow, Color(0, 0, 0, 0.28), 4, 14))
	mv.add_child(K.label("%d/%d" % [run.modifiers.size(), run.params["mod_slots"]], 22))
	h.add_child(mv)
	var cv := K.vbox(2)
	var crow := K.hbox(12)
	crow.alignment = BoxContainer.ALIGNMENT_CENTER
	crow.custom_minimum_size = Vector2(270, 160)
	for i in run.consumables.size():
		var c := _celestial_card(run.consumables[i]["id"], Vector2(118, 158))
		c.selected = sel_card == "cons:%d" % i
		c.tapped.connect(func(_c): _toggle_card("cons:%d" % i))
		cons_nodes.append(c)
		crow.add_child(c)
	cv.add_child(K.box(crow, Color(0, 0, 0, 0.28), 4, 14))
	var cl := K.label("%d/%d" % [run.consumables.size(), run.params["consumable_slots"]], 22)
	cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cv.add_child(cl)
	h.add_child(cv)
	return h


func _modifier_card(id: String, data: Dictionary, size: Vector2) -> CardView:
	var c := CardView.new()
	c.kind = "modifier"
	c.title = data.get("name", id)
	c.glyph = MOD_GLYPH.get(id, _initials(c.title))
	c.accent = K.rarity_color(data.get("rarity", "common"))
	c.custom_minimum_size = size
	return c


func _celestial_card(id: String, size: Vector2) -> CardView:
	var e: Dictionary = Game.run_entry("celestials", id)
	var c := CardView.new()
	c.kind = "celestial"
	c.title = e.get("name", id)
	c.glyph = "moon" if id.begins_with("moon_") else "planet"
	c.accent = Color("6fb4ff") if id.begins_with("planet_") else Color("cfd6e6")
	c.custom_minimum_size = size
	return c


func _initials(name: String) -> String:
	var out := ""
	for w in name.split(" "):
		if w != "" and out.length() < 2:
			out += w.substr(0, 1).to_upper()
	return out


func _toggle_card(key: String) -> void:
	if busy:
		return
	sel_card = "" if sel_card == key else key
	refresh()


func _on_mod_dropped(card: CardView, i: int) -> void:
	var x := card.visual_center().x
	var to := 0
	for k in mod_nodes.size():
		if k != i and mod_nodes[k].get_global_rect().get_center().x < x:
			to += 1
	if to != i:
		Game.run.move_modifier(i, to)
		sel_card = ""
		Game.save()
	refresh()


## Tooltip for the selected card, with its Sell / Use / Buy buttons beside it.
func _show_card_tip() -> void:
	var run = Game.run
	var parts := sel_card.split(":")
	var i := int(parts[1])
	var card: Control = null
	var name := ""
	var badge := ""
	var badge_col := K.GREY
	var effect := ""
	var buttons: Array = []
	match parts[0]:
		"mod":
			if i >= mod_nodes.size():
				return
			var m = run.modifiers[i]
			card = mod_nodes[i]
			name = m.data["name"]
			effect = m.data["effect"]
			badge = m.data.get("rarity", "").capitalize()
			badge_col = K.rarity_color(m.data.get("rarity", ""))
			buttons.append(["Sell\n$%d" % run.sell_value(m), K.GREEN, func(): _act(run.sell_modifier(i))])
		"cons":
			if i >= cons_nodes.size():
				return
			var e: Dictionary = Game.run_entry("celestials", run.consumables[i]["id"])
			card = cons_nodes[i]
			name = e["name"]
			effect = e["effect"]
			badge = e.get("kind", "")
			badge_col = K.BLUE
			buttons.append(["Use", K.RED, func():
				var r: Dictionary = run.use_consumable(i)
				if r.get("ok", false):
					toast(e["effect"])
				_act(r)])
		"shop":
			if i >= shop_nodes.size():
				return
			var it: Dictionary = run.shop["items"][i]
			var kind := "modifiers" if it["kind"] == "modifier" else "celestials"
			var e: Dictionary = Game.run_entry(kind, it["id"])
			card = shop_nodes[i]
			name = e["name"]
			effect = e["effect"]
			badge = e.get("rarity", "").capitalize() if kind == "modifiers" else e.get("kind", "")
			badge_col = K.rarity_color(e.get("rarity", "")) if kind == "modifiers" else K.BLUE
			buttons.append(["Buy", K.BLUE, func(): _act(run.buy(i))])
	if card == null or not is_instance_valid(card):
		return
	var tip := _tip_box(name, effect, badge, badge_col)
	tip.set_meta("tip", true)
	fx.add_child(tip)
	tip.reset_size()
	var r := card.get_global_rect()
	var below := r.position.y < 400
	tip.position = Vector2(clamp(r.get_center().x - tip.size.x / 2.0, SIDE_W + 20, 1900 - tip.size.x),
		r.end.y + 16 if below else r.position.y - tip.size.y - 40)
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bx := r.end.x + 6
	for k in buttons.size():
		var b := K.button(buttons[k][0], buttons[k][1], 26, Vector2(110, 80))
		b.pressed.connect(buttons[k][2])
		b.set_meta("tip", true)
		fx.add_child(b)
		b.reset_size()
		if parts[0] == "shop":
			b.custom_minimum_size = Vector2(r.size.x, 80)
			b.reset_size()
			b.position = Vector2(r.position.x, r.end.y + 14)
			tip.position.y = r.position.y - tip.size.y - 70
		else:
			b.position = Vector2(bx, r.position.y + 20 + k * 90)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _tip_box(name: String, effect: String, badge: String, badge_col: Color) -> Control:
	var p := K.panel(K.PANEL_DARK, 12)
	var v := K.vbox(8)
	p.add_child(v)
	v.add_child(K.center(K.label(name, 32)))
	var eff := K.box(K.rich("[color=#343a46]%s[/color]" % K.effect_bbcode(effect), 26, true, 330), K.CARD_FACE, 10)
	v.add_child(eff)
	if badge != "":
		v.add_child(K.center(K.box(K.label(badge, 22), badge_col, 4, 14)))
	return p


# ── Blind select ────────────────────────────────────────────────────────────────

func _blind_select(main: VBoxContainer, entering: bool) -> void:
	var run = Game.run
	var h := K.hbox(24)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	for b in 3:
		var current: bool = b == run.blind
		var col := _blind_color(b)
		var p := K.panel(K.PANEL_DARK if current else K.PANEL_DARK.lerp(Color.BLACK, 0.2), 14)
		p.custom_minimum_size = Vector2(390, 0)
		p.size_flags_vertical = Control.SIZE_SHRINK_END
		var v := K.vbox(12)
		p.add_child(v)
		var state := "Select" if current else ("Defeated" if b < run.blind else "Upcoming")
		var sb := K.button(state, K.ORANGE if current else K.PANEL_INNER, 36, Vector2(0, 86))
		sb.disabled = not current
		sb.pressed.connect(func():
			_reset_round_ui()
			_act(run.start_blind()))
		v.add_child(sb)
		var inner := K.vbox(12)
		var name := K.label(_blind_name(b), 36)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		inner.add_child(K.box(name, col, 6, 10))
		inner.add_child(K.center(_chip(b, 150)))
		var effect: String = "" if b < 2 else Game.run_entry("bosses", run.boss_id)["effect"]
		var e := K.para(effect, 24)
		e.custom_minimum_size = Vector2(0, 64)
		inner.add_child(e)
		var req := K.vbox(2)
		req.add_child(K.center(K.label("Score at least", 24)))
		req.add_child(K.center(K.label(K.num(run.requirement_for(run.ante, b)), 54, K.RED)))
		req.add_child(K.center(K.rich("Reward: [color=#%s]%s[/color]" % [K.GOLD.to_html(false), "$".repeat(run.reward_for(b))], 28, true, -1)))
		inner.add_child(K.box(req, Color(0, 0, 0, 0.35), 10, 10))
		v.add_child(K.box(inner, col.darkened(0.55), 12, 12))
		if not current:
			p.modulate = Color(0.75, 0.75, 0.75, 0.85)
		h.add_child(p)
		if entering:
			_rise(p, b * 0.08)
	main.add_child(h)


# ── Round ───────────────────────────────────────────────────────────────────────

func _reset_round_ui() -> void:
	sel_line = -1
	selected = []
	placement = {}
	ops = []
	last_result = {}
	shown_score = 0.0
	sel_card = ""


func _current_preview() -> Dictionary:
	var run = Game.run
	if run.phase != "round" or sel_line < 0:
		return {}
	var pv: Dictionary = run.preview(sel_line, placement, ops)
	return pv if pv.has("tiles") else {}


## Free cells of the selected line, in reading order.
func _free_cells() -> Array:
	if sel_line < 0:
		return []
	var g = Game.run.grid
	return g.lines[sel_line]["cells"].filter(func(c): return not g.tiles.has(c))


## Selected tiles fill the selected line's free cells in the order they were tapped.
func _sync_placement() -> void:
	placement = {}
	var free := _free_cells()
	if sel_line >= 0 and selected.size() > free.size():
		selected = selected.slice(0, free.size())
	for k in selected.size():
		if k < free.size():
			placement[free[k]] = selected[k]


func _round(main: VBoxContainer) -> void:
	var playing: bool = Game.run.phase == "round"
	var mid := K.hbox(14)
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_child(_grid_view())
	mid.add_child(_line_panel())
	main.add_child(mid)
	var bottom := K.hbox(14)
	var hv := K.vbox(8)
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.add_child(_hand_view())
	if playing:
		hv.add_child(_round_buttons())
	bottom.add_child(hv)
	bottom.add_child(_deck_view())
	main.add_child(bottom)


func _grid_view() -> Control:
	var run = Game.run
	var g = run.grid
	var n: int = g.size + 1
	var avail := 600.0
	var cell := int(min(100.0, (avail - 5.0 * (n - 1)) / n))
	var gc := GridContainer.new()
	gc.columns = n
	gc.add_theme_constant_override("h_separation", 5)
	gc.add_theme_constant_override("v_separation", 5)
	var sel_cells: Array = g.lines[sel_line]["cells"] if sel_line >= 0 else []
	for y in n:
		for x in n:
			var c := Vector2i(x, y)
			if g.is_block(c):
				gc.add_child(_clue_cell(c, cell))
				continue
			var b := Button.new()
			b.custom_minimum_size = Vector2(cell, cell)
			b.focus_mode = Control.FOCUS_NONE
			var on_line := sel_cells.has(c)
			var s: StyleBoxFlat
			var text := ""
			var ink := K.WHITE
			if g.tiles.has(c) or placement.has(c):
				var t: Dictionary = g.tiles[c] if g.tiles.has(c) else run.tiles[placement[c]]
				text = str(int(t["value"]))
				ink = K.ODD if int(t["value"]) % 2 == 1 else K.EVEN
				s = K.sb(K.CARD_FACE if g.tiles.has(c) else K.CARD_FACE.lerp(K.GOLD, 0.25), 10, 0)
				s.border_width_bottom = 5
				s.border_color = Color("b9ad95")
			else:
				s = K.sb(Color(0, 0, 0, 0.35), 10, 0)
				s.set_border_width_all(2)
				s.border_color = Color(1, 1, 1, 0.12)
			if on_line:
				s.set_border_width_all(4)
				s.border_color = K.GOLD
			for st in ["normal", "hover", "pressed", "focus", "disabled"]:
				b.add_theme_stylebox_override(st, s)
			b.add_theme_font_size_override("font_size", int(cell * 0.58))
			for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
				b.add_theme_color_override(k, ink)
			b.text = text
			b.pressed.connect(_on_cell.bind(c))
			cell_nodes[c] = b
			gc.add_child(b)
	var center := K.center(gc)
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return center


func _clue_cell(c: Vector2i, cell: int) -> Control:
	var g = Game.run.grid
	var p := Button.new()
	p.focus_mode = Control.FOCUS_NONE
	p.custom_minimum_size = Vector2(cell, cell)
	var s := K.sb(K.PANEL_DARK, 10, 0)
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		p.add_theme_stylebox_override(st, s)
	var v := K.vbox(0)
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	var mine: Array = []
	for i in g.lines.size():
		var l: Dictionary = g.lines[i]
		if l["clue"] == c:
			mine.append(i)
			var arrow := "→" if l["dir"] == "across" else "↓"
			var col := K.GREEN if l["done"] else (K.GOLD if i == sel_line else K.WHITE)
			var lb := K.label("%s%d" % [arrow, l["target"]], int(cell * (0.27 if l["target"] >= 100 else 0.32)), col)
			lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(lb)
	if mine.is_empty():
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		s.bg_color = Color(0, 0, 0, 0.18)
	else:
		p.pressed.connect(func():
			if busy or Game.run.phase != "round":
				return
			var open: Array = mine.filter(func(i): return g.is_open(i))
			if open.is_empty():
				return
			_select_line(open[(open.find(sel_line) + 1) % open.size()])
			refresh())
	return p


func _on_cell(c: Vector2i) -> void:
	if busy or Game.run.phase != "round":
		return
	var g = Game.run.grid
	if placement.has(c):
		selected.erase(placement[c])
		_sync_placement()
		refresh()
		return
	var open: Array = g.lines_at(c).filter(func(i): return g.is_open(i))
	if open.is_empty():
		toast("Both lines through this cell are played")
		return
	var next: int = open[0]
	if open.has(sel_line):
		next = open[(open.find(sel_line) + 1) % open.size()] if open.size() > 1 else sel_line
	if next != sel_line:
		_select_line(next)
	refresh()


func _select_line(i: int) -> void:
	sel_line = i
	var allowed: Array = OPS.filter(func(o): return not Game.run.rules["banned_ops"].has(o))
	ops = []
	for k in Game.run.grid.lines[i]["cells"].size() - 1:
		ops.append(allowed[0])
	_sync_placement()


## Beside the grid: the expression being built, with tappable operators, and its status.
func _line_panel() -> Control:
	var run = Game.run
	var p := K.panel(Color(0, 0, 0, 0.4), 18, false)
	p.custom_minimum_size = Vector2(520, 0)
	var pv := K.vbox(18)
	pv.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(pv)
	if sel_line < 0:
		var msg := "Tap a cell or a clue to choose a line, then tap tiles to fill it."
		if not last_result.is_empty():
			pv.add_child(K.rich(_result_bbcode(last_result), 30))
		pv.add_child(K.para(msg, 26, K.GREY))
		return p
	var g = run.grid
	var line: Dictionary = g.lines[sel_line]
	var cells: Array = line["cells"]
	pv.add_child(K.center(K.label(("Across" if line["dir"] == "across" else "Down") + "  ·  target %d" % line["target"], 26, K.GREY)))
	var row := K.hbox(6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in cells.size():
		var c: Vector2i = cells[i]
		var t := "_"
		if g.tiles.has(c):
			t = str(int(g.tiles[c]["value"]))
		elif placement.has(c):
			t = str(int(run.tiles[placement[c]]["value"]))
		row.add_child(K.label(t, 54))
		if i < cells.size() - 1:
			var ob := K.button(OP_TEXT[ops[i]], K.PANEL_INNER, 44, Vector2(72, 84))
			ob.pressed.connect(_cycle_op.bind(i))
			row.add_child(ob)
	row.add_child(K.label("= %d" % line["target"], 54, K.GOLD))
	pv.add_child(row)
	var pr := _current_preview()
	var status := ""
	var col := K.GREY
	if pr.is_empty():
		status = "Fill %d more cell(s)" % (_free_cells().size() - placement.size())
	elif pr.get("banned", false):
		status = "Uses a forbidden operator"
		col = K.RED
	elif not pr["ok"]:
		status = "Invalid: %s. Playing it is a Miss." % pr.get("error", "")
	elif pr["hit"]:
		status = "✓ %d" % pr["value"]
		col = K.GREEN
	else:
		status = "%d ≠ %d. Playing it is a Miss." % [pr["value"], line["target"]]
	pv.add_child(K.para(status, 28, col))
	return p


func _cycle_op(i: int) -> void:
	if busy:
		return
	var allowed: Array = OPS.filter(func(o): return not Game.run.rules["banned_ops"].has(o))
	ops[i] = allowed[(allowed.find(ops[i]) + 1) % allowed.size()]
	refresh()


func _sorted_hand() -> Array:
	var run = Game.run
	var out: Array = run.hand.duplicate()
	if sort_mode == "value":
		out.sort_custom(func(a, b): return run.tiles[a]["value"] < run.tiles[b]["value"] or (run.tiles[a]["value"] == run.tiles[b]["value"] and a < b))
	else:
		out.sort_custom(func(a, b):
			var pa: int = int(run.tiles[a]["value"]) % 2
			var pb: int = int(run.tiles[b]["value"]) % 2
			return pa > pb or (pa == pb and run.tiles[a]["value"] < run.tiles[b]["value"]))
	return out


func _hand_view() -> Control:
	var run = Game.run
	var h := K.hbox(8)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.custom_minimum_size = Vector2(0, 134)
	var sorted := _sorted_hand()
	var mid := (sorted.size() - 1) / 2.0
	for k in sorted.size():
		var u: int = sorted[k]
		var t: Dictionary = run.tiles[u]
		var c := CardView.new()
		c.kind = "tile"
		c.title = str(int(t["value"]))
		c.tile = t
		c.custom_minimum_size = Vector2(96, 128)
		c.selected = selected.has(u)
		c.base_rot = (k - mid) * 0.03
		c.base_off = Vector2(0, pow(abs(k - mid), 2) * 2.2)
		c.tapped.connect(func(_c): _on_hand(u))
		hand_nodes[u] = c
		h.add_child(c)
	return K.box(h, Color(0, 0, 0, 0.25), 4, 14)


func _round_buttons() -> Control:
	var run = Game.run
	var h := K.hbox(16)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	var play := K.button("Play line", K.BLUE, 30, Vector2(250, 70))
	play.disabled = sel_line < 0 or _current_preview().is_empty()
	play.pressed.connect(_on_play)
	h.add_child(play)
	var sortp := K.panel(Color(0, 0, 0, 0.3), 6)
	var sv := K.hbox(8)
	sortp.add_child(sv)
	sv.add_child(K.label("Sort\nhand", 18))
	var sh := K.hbox(6)
	for m in [["value", "Value"], ["parity", "Parity"]]:
		var b := K.button(m[1], K.ORANGE, 20, Vector2(96, 44))
		b.pressed.connect(func():
			sort_mode = m[0]
			refresh())
		sh.add_child(b)
	sv.add_child(sh)
	h.add_child(sortp)
	var disc := K.button("Discard", K.RED, 30, Vector2(250, 70))
	disc.disabled = selected.is_empty() or run.discards_left <= 0
	disc.pressed.connect(_on_discard)
	h.add_child(disc)
	return h


func _deck_view() -> Control:
	var run = Game.run
	var v := K.vbox(4)
	v.alignment = BoxContainer.ALIGNMENT_END
	var c := CardView.new()
	c.kind = "back"
	c.accent = _bag_color(run.bag_id)
	c.glyph = Game.run_entry("bags", run.bag_id).get("name", "B").substr(0, 1)
	c.custom_minimum_size = Vector2(104, 140)
	c.tapped.connect(func(_c): if not busy: _open_bag_view())
	deck_node = c
	v.add_child(c)
	v.add_child(K.center(K.label("%d/%d" % [run.draw_pile.size(), run.tiles.size()], 26)))
	return v


func _on_hand(u: int) -> void:
	if busy or Game.run.phase != "round":
		return
	if selected.has(u):
		selected.erase(u)
	else:
		var limit: int = _free_cells().size() if sel_line >= 0 else Game.run.MAX_DISCARD
		if selected.size() >= limit:
			toast("This line is full" if sel_line >= 0 else "Up to %d tiles at once" % limit)
			return
		selected.append(u)
	_sync_placement()
	refresh()


func _on_discard() -> void:
	if busy or selected.is_empty():
		return
	var uids := selected.duplicate()
	for u in uids:
		if hand_nodes.has(u):
			var n: CardView = hand_nodes[u]
			var tw := n.create_tween()
			tw.tween_property(n, "fly", Vector2(900, -200), 0.25 / float(_setting("speed", 1.0)))
	busy = true
	await get_tree().create_timer(_step(0.3)).timeout
	busy = false
	selected = []
	_sync_placement()
	_act(Game.run.discard(uids))


# ── Scoring playback ────────────────────────────────────────────────────────────

func _on_play() -> void:
	if busy or sel_line < 0:
		return
	var run = Game.run
	var line_cells: Array = run.grid.lines[sel_line]["cells"]
	var held_uids: Array = run.hand.filter(func(u): return not placement.values().has(u))
	var r: Dictionary = run.play(sel_line, placement, ops)
	if not r.get("ok", false):
		toast(r.get("error", "not allowed"))
		return
	busy = true
	sel_card = ""
	await _playback(r, line_cells, held_uids)
	busy = false
	last_result = r
	sel_line = -1
	selected = []
	placement = {}
	_act(r)


## The node that "fires" for a scoring event: a grid cell, a held hand tile, or a Modifier card.
func _node_for(e: Dictionary, line_cells: Array, held_uids: Array) -> Control:
	var src: String = e.get("source", "")
	var held: bool = e.get("held", false)
	var tile_node: Control = null
	if e.has("tile_index"):
		var i: int = e["tile_index"]
		if held:
			tile_node = hand_nodes.get(held_uids[i]) if i < held_uids.size() else null
		elif i < line_cells.size():
			tile_node = cell_nodes.get(line_cells[i])
	if src in ["tile", "finish", "held"]:
		return tile_node
	var id := src.split(":")[0]
	for k in Game.run.modifiers.size():
		if k < mod_nodes.size() and Game.run.modifiers[k].id == id:
			return mod_nodes[k]
	return tile_node


func _playback(r: Dictionary, line_cells: Array, held_uids: Array) -> void:
	var chips := 0.0
	var mult := 0.0
	if not r.get("hit", false):
		hand_title.text = "Miss"
		_pop(hand_title)
		for k in line_cells.size():
			var n: Control = cell_nodes.get(line_cells[k])
			if n:
				_pop(n, 1.2)
				chips += 0
		chips = r["chips"]
		mult = 1
		chips_lbl.text = K.num(chips)
		mult_lbl.text = "1"
		_pop(chips_lbl)
		await get_tree().create_timer(_step(0.6)).timeout
	else:
		hand_title.text = "%s + %s" % [_hand_name("patterns", r["pattern"]), _hand_name("forms", r["form"])]
		_pop(hand_title)
		for e in r["events"]:
			if e.get("source", "") == "base":
				chips = e["chips"]
				mult = e["mult"]
				chips_lbl.text = K.num(chips)
				mult_lbl.text = K.num(mult)
				_pop(chips_lbl)
				_pop(mult_lbl)
				await get_tree().create_timer(_step(0.45)).timeout
				continue
			var n := _node_for(e, line_cells, held_uids)
			var at := Vector2(SIDE_W + 600, 500)
			if n and is_instance_valid(n):
				var rect := n.get_global_rect()
				at = Vector2(rect.get_center().x, rect.position.y - 22)
				if n is CardView:
					(n as CardView).juice_up()
				else:
					_pop(n, 1.18)
			if e.has("chips"):
				chips += e["chips"]
				chips_lbl.text = K.num(chips)
				_pop(chips_lbl)
				popup("+%d" % e["chips"], K.BLUE, at)
			if e.has("mult"):
				mult += e["mult"]
				mult_lbl.text = K.num(mult)
				_pop(mult_lbl)
				popup("+%d Mult" % e["mult"], K.RED, at + Vector2(0, -48 if e.has("chips") else 0))
			if e.has("dollars"):
				popup("+$%d" % e["dollars"], K.GOLD, at + Vector2(0, 48))
			if e.has("x_mult"):
				mult *= e["x_mult"]
				mult_lbl.text = K.num(mult)
				_pop(mult_lbl, 1.4)
				popup("×%s Mult" % str(e["x_mult"]), K.RED, at)
			await get_tree().create_timer(_step()).timeout
		chips_lbl.text = K.num(r["chips"])
		mult_lbl.text = K.num(r["mult"])
	# Total, then it runs into the round score
	hand_title.text = K.num(r["score"])
	hand_title.add_theme_font_size_override("font_size", 40)
	_pop(hand_title, 1.5)
	if r["score"] >= Game.run.requirement / 2:
		_shake(6.0)
	await get_tree().create_timer(_step(0.7)).timeout
	if r.get("completion", false):
		toast("Grid complete: +$3 and +1 Play")
	if r.has("level_down"):
		toast("%s lost a level" % _hand_name("patterns", r["level_down"]))


func _result_bbcode(r: Dictionary) -> String:
	if not r.get("hit", false):
		return "Miss: [color=#%s]%d[/color] × 1 = %s" % [K.BLUE.to_html(false), r["chips"], K.num(r["score"])]
	return "%s + %s\n[color=#%s]%s[/color] × [color=#%s]%s[/color] = %s" % [_hand_name("patterns", r["pattern"]), _hand_name("forms", r["form"]),
		K.BLUE.to_html(false), K.num(r["chips"]), K.RED.to_html(false), K.num(r["mult"]), K.num(r["score"])]


# ── Cash out and shop ───────────────────────────────────────────────────────────

func _cash_out(main: VBoxContainer, entering: bool) -> void:
	var run = Game.run
	var holder := CenterContainer.new()
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var p := K.panel(K.PANEL_DARK, 18)
	p.custom_minimum_size = Vector2(860, 0)
	var v := K.vbox(12)
	p.add_child(v)
	var cash := K.button("Cash Out: $%d" % run.last_cash_out["total"], K.ORANGE, 44, Vector2(0, 110))
	cash.pressed.connect(func(): _act(run.cash_out()))
	v.add_child(cash)
	var rows: Array = run.last_cash_out["rows"]
	for k in rows.size():
		var row: Dictionary = rows[k]
		var h := K.hbox(14)
		if k == 0:
			h.add_child(_chip(run.blind, 70))
			var lv := K.vbox(0)
			lv.add_child(K.label("Score at least", 22))
			lv.add_child(K.label(K.num(run.requirement), 36, K.RED))
			h.add_child(K.grow(lv))
		else:
			h.add_child(K.grow(K.label(row["label"], 30)))
		var d := K.label("$".repeat(min(row["dollars"], 12)) + ("" if row["dollars"] <= 12 else " ($%d)" % row["dollars"]), 36, K.GOLD)
		h.add_child(d)
		var rb := K.box(h, K.PANEL, 12, 12)
		v.add_child(rb)
		if k == 0:
			var dots := K.label("· · · · · · · · · · · · · · · · · · · · · · · ·", 20, K.GREY)
			dots.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(dots)
		if entering:
			rb.modulate.a = 0.0
			var tw := rb.create_tween()
			tw.tween_interval(0.35 + k * 0.35)
			tw.tween_property(rb, "modulate:a", 1.0, 0.15)
			tw.tween_callback(func(): _pop(d, 1.4))
	holder.add_child(p)
	main.add_child(holder)
	if entering:
		_rise(p, 0.0, 600)


func _shop(main: VBoxContainer, entering: bool) -> void:
	var run = Game.run
	var holder := VBoxContainer.new()
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	holder.alignment = BoxContainer.ALIGNMENT_END
	var p := K.panel(K.PANEL_DARK, 18)
	var h := K.hbox(24)
	p.add_child(h)
	var bcol := K.vbox(14)
	var nx := K.button("Next\nRound", K.RED, 40, Vector2(250, 230))
	nx.pressed.connect(func(): _act(run.leave_shop()))
	bcol.add_child(nx)
	var rr := K.button("Reroll\n$%d" % run.shop["reroll_cost"], K.GREEN, 40, Vector2(250, 190))
	rr.pressed.connect(func(): _act(run.reroll()))
	bcol.add_child(rr)
	h.add_child(bcol)
	var items := K.hbox(40)
	items.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	items.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in run.shop["items"].size():
		var it: Dictionary = run.shop["items"][i]
		var v := K.vbox(10)
		var price := K.label("$%d" % it["cost"], 40, K.GOLD)
		price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(K.center(K.box(price, K.PANEL, 4, 10)))
		var c: CardView
		if it["kind"] == "modifier":
			c = _modifier_card(it["id"], Game.run_entry("modifiers", it["id"]), Vector2(190, 252))
		else:
			c = _celestial_card(it["id"], Vector2(190, 252))
		c.selected = sel_card == "shop:%d" % i
		c.dimmed = it["sold"]
		if it["sold"]:
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.tapped.connect(func(_c): _toggle_card("shop:%d" % i))
		shop_nodes.append(c)
		v.add_child(c)
		v.add_child(K.spacer(0, 90))
		items.add_child(v)
	h.add_child(items)
	holder.add_child(p)
	main.add_child(holder)
	if entering:
		_rise(p, 0.0, 700)


# ── End of run ──────────────────────────────────────────────────────────────────

func _open_end(victory: bool) -> void:
	var run = Game.run
	var v := _overlay_box("", 1300, [], 0, Callable(), false)
	var t := K.rich("[wave amp=30 freq=2][color=#%s]%s[/color][/wave]" % [(K.GREEN if victory else K.RED).to_html(false), "Q.E.D." if victory else "Game Over"], 96)
	v.add_child(t)
	var cols := K.hbox(20)
	var left := K.vbox(8)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var most := ""
	var most_n := 0
	for k in run.stats:
		if str(k).begins_with("played_") and int(run.stats[k]) > most_n:
			most_n = int(run.stats[k])
			most = str(k).trim_prefix("played_")
	left.add_child(_stat_row("Best line", K.num(run.stats["best_line"]), K.WHITE, true))
	left.add_child(_stat_row("Most played", ("%s (%d)" % [_hand_name("patterns", most), most_n]) if most != "" else "None", K.WHITE))
	left.add_child(_stat_row("Tiles played", str(run.stats.get("tiles_played", 0)), K.BLUE))
	left.add_child(_stat_row("Tiles discarded", str(run.stats.get("tiles_discarded", 0)), K.RED))
	left.add_child(_stat_row("Items purchased", str(run.stats.get("purchased", 0)), K.GOLD))
	left.add_child(_stat_row("Times rerolled", str(run.stats.get("rerolls", 0)), K.GREEN))
	left.add_child(_stat_row("Seed", run.seed_text, K.WHITE))
	cols.add_child(left)
	var right := K.vbox(8)
	right.custom_minimum_size = Vector2(420, 0)
	right.add_child(_stat_row("Ante", str(run.ante), K.ORANGE))
	right.add_child(_stat_row("Round", str(run.stats["rounds"] + (0 if victory else 1)), K.ORANGE))
	if not victory:
		var by: String = run.stats.get("defeated_by", "")
		var by_name: String = {"small": "Small Blind", "big": "Big Blind"}.get(by, Game.run_entry("bosses", by).get("name", by))
		var dv := K.vbox(6)
		dv.add_child(K.center(K.label("Defeated by", 26, K.GREY)))
		dv.add_child(K.center(_chip(run.blind, 110)))
		dv.add_child(K.center(K.label(by_name, 32)))
		right.add_child(K.box(dv, K.PANEL, 12, 12))
	cols.add_child(right)
	v.add_child(cols)
	var h := K.hbox(16)
	if victory:
		var endless := K.button("Endless Mode", K.GREEN, 34)
		endless.pressed.connect(func():
			run.continue_endless()
			_close_overlay(false)
			_act({"ok": true}))
		h.add_child(K.grow(endless))
	var nr := K.button("New Run", K.BLUE, 34)
	nr.pressed.connect(func():
		_close_overlay(false)
		Game.run = null
		refresh()
		_open_run_setup())
	h.add_child(K.grow(nr))
	var mm := K.button("Main Menu", K.ORANGE, 34)
	mm.pressed.connect(func():
		_close_overlay(false)
		Game.run = null
		refresh())
	h.add_child(K.grow(mm))
	v.add_child(h)


func _stat_row(name: String, value: String, col: Color, big := false) -> Control:
	var h := K.hbox(10)
	h.add_child(K.grow(K.label(name, 28)))
	h.add_child(K.box(K.label(value, 34 if big else 30, col), K.PANEL_DARK, 6, 8))
	return K.box(h, K.PANEL, 10, 12)


# ── Overlays ────────────────────────────────────────────────────────────────────

## Dimmed full-screen layer with a centred panel and optional tabs; returns the content box.
func _overlay_box(title: String, width: int, tabs: Array = [], active := 0, on_tab := Callable(), closable := true) -> VBoxContainer:
	_close_overlay(false)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay = dim
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var outer := K.vbox(0)
	center.add_child(outer)
	if not tabs.is_empty():
		var th := K.hbox(10)
		th.alignment = BoxContainer.ALIGNMENT_CENTER
		for i in tabs.size():
			var tb := K.button(tabs[i], K.RED if i == active else K.PANEL_INNER, 28, Vector2(200, 66))
			tb.pressed.connect(func(): if on_tab.is_valid(): on_tab.call(i))
			th.add_child(tb)
		outer.add_child(th)
		outer.add_child(K.spacer(0, 10))
	var p := K.panel(K.PANEL, 22)
	p.custom_minimum_size = Vector2(width, 0)
	outer.add_child(p)
	var v := K.vbox(16)
	p.add_child(v)
	if title != "":
		v.add_child(K.center(K.label(title, 48)))
	overlay.set_meta("closable", closable)
	add_child(overlay)
	p.pivot_offset = Vector2(width / 2.0, 200)
	p.scale = Vector2(0.85, 0.85)
	p.create_tween().tween_property(p, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return v


func _overlay_back(v: VBoxContainer) -> void:
	var b := K.button("Back", K.ORANGE, 34, Vector2(0, 80))
	b.pressed.connect(_close_overlay)
	v.add_child(b)


func _close_overlay(do_refresh := true) -> void:
	if overlay:
		overlay.queue_free()
		overlay = null
	if do_refresh:
		refresh()


func _open_options() -> void:
	var v := _overlay_box("Options", 720)
	var st := K.button("Settings", K.ORANGE, 34)
	st.pressed.connect(_open_settings)
	v.add_child(st)
	if Game.run:
		var nr := K.button("Start new run", K.RED, 34)
		nr.pressed.connect(func():
			Game.finish_run()
			Game.run = null
			_close_overlay(false)
			refresh()
			_open_run_setup())
		v.add_child(nr)
		var mm := K.button("Main menu", K.ORANGE, 34)
		mm.pressed.connect(func():
			Game.save()
			Game.run = null
			_close_overlay())
		v.add_child(mm)
	else:
		var sts := K.button("Stats", K.BLUE, 34)
		sts.pressed.connect(_open_stats)
		v.add_child(sts)
	var coll := K.button("Collection", K.GREEN, 34)
	coll.pressed.connect(_open_collection)
	v.add_child(coll)
	if Game.run:
		v.add_child(K.center(K.label("Seed: " + Game.run.seed_text, 28, K.GREY)))
	_overlay_back(v)


func _open_settings() -> void:
	var v := _overlay_box("Settings", 820, ["Game"], 0, Callable())
	var speeds := [0.5, 1.0, 2.0, 4.0]
	var cur: float = _setting("speed", 1.0)
	v.add_child(K.center(K.label("Game speed", 30)))
	var row := K.hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for sp in speeds:
		var b := K.button(("%s×" % str(sp)).replace(".0×", "×"), K.RED if is_equal_approx(sp, cur) else K.PANEL_INNER, 30, Vector2(130, 70))
		b.pressed.connect(func():
			_set_setting("speed", sp)
			_open_settings())
		row.add_child(b)
	v.add_child(row)
	var rm: bool = _setting("reduced_motion", false)
	v.add_child(K.center(K.label("Reduced motion", 30)))
	var tg := K.button("On" if rm else "Off", K.GREEN if rm else K.PANEL_INNER, 30, Vector2(200, 70))
	tg.pressed.connect(func():
		_set_setting("reduced_motion", not rm)
		CardView.reduced_motion = not rm
		_open_settings())
	v.add_child(K.center(tg))
	var back := K.button("Back", K.ORANGE, 34, Vector2(0, 80))
	back.pressed.connect(_open_options)
	v.add_child(back)


func _open_stats() -> void:
	var p: Dictionary = Game.profile
	var v := _overlay_box("Stats", 760)
	for row in [["Runs", p["runs"]], ["Wins", p["wins"]], ["Best Ante", p["best_ante"]], ["Best line", K.num(p["best_line"])]]:
		v.add_child(_stat_row(str(row[0]), str(row[1]), K.WHITE))
	var back := K.button("Back", K.ORANGE, 34, Vector2(0, 80))
	back.pressed.connect(_open_options)
	v.add_child(back)


## Run info: tabs for hands (every Pattern and Form with level, Chips, Mult, times played) and blinds.
func _open_run_info() -> void:
	var run = Game.run
	var v := _overlay_box("", 1560, ["Hands", "Blinds"], _info_tab, func(i):
		_info_tab = i
		_open_run_info())
	if _info_tab == 0:
		var h := K.hbox(24)
		for kind in ["patterns", "forms"]:
			var col := K.vbox(5)
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col.add_child(K.label(kind.capitalize(), 28, K.GREY))
			var prefix: String = "pattern:" if kind == "patterns" else "form:"
			for e in Game.catalog[kind]:
				var lv: int = run.levels.get(prefix + e["id"], 1)
				if e.get("secret", false) and lv == 1:
					continue
				var b: Dictionary = run.scoring.levelled(e, lv)
				var r := K.hbox(8)
				r.add_child(K.box(K.label("lvl.%d" % lv, 20, K.INK), K.CARD_FACE if lv == 1 else K.GOLD, 3, 8))
				r.add_child(K.grow(K.label(e["name"], 22)))
				r.add_child(K.box(K.label(str(b["chips"]), 20), K.BLUE, 3, 6))
				r.add_child(K.label("×", 20, K.RED))
				r.add_child(K.box(K.label(str(b["mult"]), 20), K.RED, 3, 6))
				if kind == "patterns":
					var played := K.label("#%d" % int(run.stats.get("played_" + e["id"], 0)), 20, K.GOLD)
					played.custom_minimum_size = Vector2(40, 0)
					r.add_child(played)
				col.add_child(K.box(r, K.PANEL_DARK, 4, 8))
			h.add_child(col)
		v.add_child(h)
	else:
		var h := K.hbox(18)
		for b in 3:
			var bv := K.vbox(8)
			bv.add_child(K.box(K.center(K.label(_blind_name(b), 30)), _blind_color(b), 6, 10))
			bv.add_child(K.center(_chip(b, 120)))
			bv.add_child(K.center(K.label("Score at least", 22)))
			bv.add_child(K.center(K.label(K.num(run.requirement_for(run.ante, b)), 44, K.RED)))
			bv.add_child(K.center(K.label("$".repeat(run.reward_for(b)), 28, K.GOLD)))
			if b == 2:
				bv.add_child(K.para(Game.run_entry("bosses", run.boss_id)["effect"], 22))
			var p := K.box(bv, K.PANEL_DARK, 14, 12)
			p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(p)
		v.add_child(h)
	_overlay_back(v)


## The bag: how many of each digit are left to draw, against the whole bag.
func _open_bag_view() -> void:
	var run = Game.run
	var v := _overlay_box("", 1300, ["Remaining", "Full bag"], _info_tab % 2, func(i):
		_info_tab = i
		_open_bag_view())
	var source: Array = run.draw_pile if _info_tab % 2 == 0 else run.tiles.keys()
	var counts := {}
	for u in source:
		var d := int(run.tiles[u]["value"])
		counts[d] = counts.get(d, 0) + 1
	var row := K.hbox(14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for d in range(0, 10):
		if not counts.has(d):
			continue
		var cv := K.vbox(6)
		var c := CardView.new()
		c.kind = "tile"
		c.title = str(d)
		c.custom_minimum_size = Vector2(100, 134)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(c)
		cv.add_child(K.center(K.label("×%d" % counts[d], 30)))
		row.add_child(cv)
	v.add_child(row)
	v.add_child(K.center(K.label("%d tiles" % source.size(), 28, K.GREY)))
	_overlay_back(v)


## Collection: every catalog item; ones not built yet show as locked "?" cards.
func _open_collection() -> void:
	var kinds := [["Modifiers", "modifiers"], ["Planets & Moons", "celestials"], ["Bosses", "bosses"], ["Bags", "bags"]]
	var v := _overlay_box("", 1500, kinds.map(func(k): return k[0]), _coll_tab, func(i):
		_coll_tab = i
		_coll_page = 0
		_coll_pick = -1
		_open_collection())
	var kind: String = kinds[_coll_tab][1]
	var all: Array = Game.catalog[kind]
	var per := 12
	var pages := int(ceil(all.size() / float(per)))
	_coll_page = clampi(_coll_page, 0, max(pages - 1, 0))
	var built := 0
	for e in all:
		if _built(kind, e["id"]):
			built += 1
	v.add_child(K.center(K.label("%d of %d built" % [built, all.size()], 26, K.GREY)))
	var g := GridContainer.new()
	g.columns = 6
	g.add_theme_constant_override("h_separation", 22)
	g.add_theme_constant_override("v_separation", 16)
	for k in range(_coll_page * per, min(all.size(), (_coll_page + 1) * per)):
		var e: Dictionary = all[k]
		var c: CardView
		var size := Vector2(140, 186)
		if not _built(kind, e["id"]):
			c = CardView.new()
			c.kind = "locked"
			c.custom_minimum_size = size
		elif kind == "modifiers":
			c = _modifier_card(e["id"], e, size)
		elif kind == "celestials":
			c = _celestial_card(e["id"], size)
		elif kind == "bosses":
			c = CardView.new()
			c.kind = "chip"
			c.accent = K.boss_color(e["id"])
			c.glyph = e["name"].replace("The ", "").substr(0, 1)
			c.custom_minimum_size = Vector2(140, 140)
		else:
			c = CardView.new()
			c.kind = "back"
			c.accent = _bag_color(e["id"])
			c.glyph = e["name"].substr(0, 1)
			c.custom_minimum_size = size
		c.selected = k == _coll_pick
		c.tapped.connect(func(_c):
			_coll_pick = -1 if _coll_pick == k else k
			_open_collection())
		g.add_child(c)
	v.add_child(K.center(g))
	if _coll_pick >= 0 and _coll_pick < all.size():
		var e: Dictionary = all[_coll_pick]
		if _built(kind, e["id"]):
			v.add_child(K.center(_tip_box(e["name"], e.get("effect", ""), e.get("rarity", e.get("kind", "")).capitalize(), K.rarity_color(e.get("rarity", "")))))
		else:
			v.add_child(K.center(K.label("Not in the game yet", 28, K.GREY)))
	var nav := K.hbox(14)
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	var pv := K.button("‹", K.RED, 40, Vector2(90, 70))
	pv.pressed.connect(func():
		_coll_page = (_coll_page - 1 + pages) % pages
		_coll_pick = -1
		_open_collection())
	nav.add_child(pv)
	nav.add_child(K.label("Page %d/%d" % [_coll_page + 1, pages], 28))
	var nx := K.button("›", K.RED, 40, Vector2(90, 70))
	nx.pressed.connect(func():
		_coll_page = (_coll_page + 1) % pages
		_coll_pick = -1
		_open_collection())
	nav.add_child(nx)
	v.add_child(nav)
	var back := K.button("Back", K.ORANGE, 34, Vector2(0, 80))
	back.pressed.connect(func():
		_close_overlay(Game.run != null))
	v.add_child(back)


func _built(kind: String, id: String) -> bool:
	if kind == "celestials":
		return true   # every Planet and Moon works (a level-up)
	return ResourceLoader.exists("res://content/%s/%s.gd" % [kind, id])


# ── Helpers ─────────────────────────────────────────────────────────────────────

func _blind_name(b: int) -> String:
	return ["Small Blind", "Big Blind", Game.run_entry("bosses", Game.run.boss_id).get("name", "Boss")][b]


func _blind_color(b: int) -> Color:
	return [K.BLUE, K.GOLD.darkened(0.1), K.boss_color(Game.run.boss_id) if Game.run else K.RED][b]


func _hand_name(kind: String, id: String) -> String:
	return Game.run_entry(kind, id).get("name", id)
