## The whole UI, landscape 1920×1080. There are no cards: the grid is the play area.
##   left sidebar: Challenge (coin, "Score at least", reward), round score, the selected line's
##                 combination with Chips × Mult, Run info / Options, Plays, Rewrites, money, Ante, Round;
##   top: Relic medallions and Upgrade / Tool orbs with slot counts;
##   middle: the grid (tap a cell, write digits with the keypad) and, beside it, the expression
##           builder (digit and operator slots, live value, scoring combination, Submit / Rewrite).
## Scoring plays back step by step: each scoring cell or Relic pulses and pops its +Chips / +Mult,
## the sidebar counts update, then the total runs into the round score.
## Static parts are rebuilt from core/run.gd after every action; tokens animate through draw offsets.
extends Control

const K = preload("res://ui/kit.gd")
const Token = preload("res://ui/token_view.gd")
const Run = preload("res://core/run.gd")

const OP_TEXT := {"+": "+", "-": "−", "*": "×", "/": "÷"}
const OPS := ["+", "-", "*", "/"]
const SIDE_W := 430
const MOD_GLYPH := {"fibonacci": "1,1,2", "successor": "n+1", "factor": "×", "identity": "1", "leading_digit": "d₁", "order": "<"}

var bg_mat: ShaderMaterial
var root: HBoxContainer
var fx: Control
var overlay: Control = null
var toast_label: Label

# Round UI state (digits and operators live in the run and are saved; this is only the cursor)
var sel_line := -1
var sel_cell := Vector2i(-1, -1)
var sel_gap := 0                # which operator slot the operator keys write to
var pv_cache := {}              # run.preview(sel_line) for this rebuild
var builder_node: Control       # the expression builder; the detection card covers it
var detect_card: Control = null
var last_result := {}
var shown_score := 0.0
var busy := false
var sel_card := ""              # "mod:i" | "cons:i" | "shop:i"
var _bag_index := 0
var _last_phase := ""
var _setup_tab := 0
var _info_tab := 0
var _coll_tab := 0
var _coll_page := 0
var _coll_pick := -1

# Nodes for animation, refreshed on each rebuild
var cell_nodes := {}            # Vector2i → Control
var mod_nodes: Array = []       # Token per Relic
var cons_nodes: Array = []
var shop_nodes: Array = []
var hand_title: Label
var chips_lbl: Label
var mult_lbl: Label
var score_lbl: Label


func _ready() -> void:
	get_tree().set_auto_accept_quit(false)
	theme = K.make_theme()
	Token.reduced_motion = _setting("reduced_motion", false)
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
	if run.phase == "round" and (sel_line < 0 or not run.grid.is_open(sel_line)):
		_auto_select()
	pv_cache = _current_preview()
	root.add_child(_sidebar())
	var main := K.vbox(10)
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(main)
	main.add_child(_top_row())
	var entering: bool = run.phase != _last_phase
	if busy and run.grid:
		# Scoring playback keeps the grid on screen even if the line just won or lost the round.
		_round(main)
		_after_layout.call_deferred()
		return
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


## After containers have placed everything: re-show an item tip.
func _after_layout() -> void:
	await get_tree().process_frame
	if Game.run == null:
		return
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
	if Token.reduced_motion:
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
	# A floating equation of grid tiles: 6 × 7 = 42
	var parts := [["6", "cell"], ["×", "op"], ["7", "cell"], ["=", "op"], ["4", "cell"], ["2", "cell"]]
	var x0 := 1892 / 2.0 - 3.0 * 132
	for k in parts.size():
		var t := Token.new()
		t.kind = "cell" if parts[k][1] == "cell" else "relic"
		t.title = parts[k][0]
		t.glyph = parts[k][0]
		t.show_title = false
		t.accent = K.ORANGE
		t.custom_minimum_size = Vector2(118, 118)
		t.size = t.custom_minimum_size
		t.position = Vector2(x0 + k * 132, 110)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_child(t)
		var bob := t.create_tween().set_loops()
		bob.tween_interval(k * 0.15)
		bob.tween_property(t, "base_off", Vector2(0, -14), 1.1).set_trans(Tween.TRANS_SINE)
		bob.tween_property(t, "base_off", Vector2(0, 0), 1.1).set_trans(Tween.TRANS_SINE)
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
		var back := Token.new()
		back.kind = "rule"
		back.accent = _bag_color(b["id"])
		back.glyph = b["name"].substr(0, 1)
		back.custom_minimum_size = Vector2(240, 240)
		back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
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
		iv.add_child(K.center(_digit_strip(Run.new_run(Game.catalog, "PREVIEW", b["id"]).allowed_digits, 46)))
		iv.add_child(K.center(K.label("Rule Variant %d / %d" % [_bag_index + 1, bags.size()], 24, K.GREY)))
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
					["Rules", Game.run_entry("bags", saved.get("bag_id", "")).get("name", "")], ["Seed", str(saved.get("seed", ""))]]:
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
	r1.add_child(_counter("Rewrites", str(run.rewrites_left) if in_round else str(run.params["rewrites"]), K.RED))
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
		var msg: String = {"blind_select": "Choose your\nnext Challenge", "shop": "Improve\nyour run!", "won": "Q.E.D."}.get(run.phase, "")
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
	var c := Token.new()
	c.kind = "chip"
	c.accent = _blind_color(b)
	c.glyph = ["I", "II", Game.run_entry("bosses", Game.run.boss_id).get("name", "?").replace("The ", "").substr(0, 1)][b]
	c.custom_minimum_size = Vector2(size, size)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return c


func _hand_box() -> Control:
	var run = Game.run
	var title := ""
	var chips := 0
	var mult := 0
	var pv: Dictionary = pv_cache if run.phase == "round" else {}
	if pv.has("pattern"):
		title = "%s + %s" % [_hand_name("patterns", pv["pattern"]), _hand_name("forms", pv["form"])]
		chips = pv["chips"]
		mult = pv["mult"]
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


# ── Top row: Relics, Upgrades and Tools ─────────────────────────────────────────

func _top_row() -> Control:
	var run = Game.run
	var h := K.hbox(14)
	var mv := K.vbox(2)
	mv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var mrow := K.hbox(12)
	mrow.alignment = BoxContainer.ALIGNMENT_CENTER
	mrow.custom_minimum_size = Vector2(0, 150)
	for i in run.modifiers.size():
		var m = run.modifiers[i]
		var c := _relic_token(m.id, m.data, Vector2(128, 150))
		c.selected = sel_card == "mod:%d" % i
		c.draggable = true
		c.tapped.connect(func(_c): _toggle_card("mod:%d" % i))
		c.dropped.connect(_on_mod_dropped.bind(i))
		mod_nodes.append(c)
		mrow.add_child(c)
	mv.add_child(K.box(mrow, Color(0, 0, 0, 0.28), 4, 14))
	mv.add_child(K.label("Relics %d/%d" % [run.modifiers.size(), run.params["mod_slots"]], 22))
	h.add_child(mv)
	var cv := K.vbox(2)
	var crow := K.hbox(12)
	crow.alignment = BoxContainer.ALIGNMENT_CENTER
	crow.custom_minimum_size = Vector2(290, 150)
	for i in run.consumables.size():
		var c := _upgrade_token(run.consumables[i]["id"], Vector2(128, 150))
		c.selected = sel_card == "cons:%d" % i
		c.tapped.connect(func(_c): _toggle_card("cons:%d" % i))
		cons_nodes.append(c)
		crow.add_child(c)
	cv.add_child(K.box(crow, Color(0, 0, 0, 0.28), 4, 14))
	var cl := K.label("Upgrades & Tools %d/%d" % [run.consumables.size(), run.params["consumable_slots"]], 22)
	cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cv.add_child(cl)
	h.add_child(cv)
	return h


## A Relic (the game's Modifier) as a hexagonal medallion.
func _relic_token(id: String, data: Dictionary, size: Vector2) -> Token:
	var c := Token.new()
	c.kind = "relic"
	c.title = data.get("name", id)
	c.glyph = MOD_GLYPH.get(id, _initials(c.title))
	c.accent = K.rarity_color(data.get("rarity", "common"))
	c.custom_minimum_size = size
	return c


## An Upgrade (Planet: levels a Pattern; Moon: levels a Form) as an orb.
func _upgrade_token(id: String, size: Vector2) -> Token:
	var e: Dictionary = Game.run_entry("celestials", id)
	var c := Token.new()
	c.kind = "upgrade"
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


func _on_mod_dropped(card: Token, i: int) -> void:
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


# ── Challenge select ────────────────────────────────────────────────────────────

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


# ── Round: the grid ─────────────────────────────────────────────────────────────

func _reset_round_ui() -> void:
	sel_line = -1
	sel_cell = Vector2i(-1, -1)
	sel_gap = 0
	last_result = {}
	shown_score = 0.0
	sel_card = ""


func _current_preview() -> Dictionary:
	var run = Game.run
	if run.phase != "round" or sel_line < 0 or not run.grid.is_open(sel_line):
		return {}
	return run.preview(sel_line)


func _round(main: VBoxContainer) -> void:
	var playing: bool = Game.run.phase == "round" or busy
	var mid := K.hbox(14)
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var gv := K.vbox(10)
	gv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gv.add_child(_grid_view())
	if playing:
		gv.add_child(_keypad())
	mid.add_child(gv)
	mid.add_child(_builder_panel())
	main.add_child(mid)


## When nothing is selected: the first open line, starting at its first empty cell.
func _auto_select() -> void:
	var open: Array = Game.run.open_lines()
	if open.is_empty():
		sel_line = -1
		return
	_select_line(open[0])


func _select_line(i: int, cell := Vector2i(-1, -1)) -> void:
	var run = Game.run
	sel_line = i
	sel_gap = 0
	var cells: Array = run.grid.lines[i]["cells"]
	if cell != Vector2i(-1, -1) and cells.has(cell):
		sel_cell = cell
		return
	sel_cell = cells[0]
	for c in cells:
		if not run.is_locked(c) and run.digit_at(c) < 0:
			sel_cell = c
			return


func _grid_view() -> Control:
	var run = Game.run
	var g = run.grid
	var n: int = g.size + 1
	var avail := 760.0 if run.phase == "round" else 860.0
	var cell := int(min(112.0, (avail - 6.0 * (n - 1)) / n))
	var gc := GridContainer.new()
	gc.columns = n
	gc.add_theme_constant_override("h_separation", 6)
	gc.add_theme_constant_override("v_separation", 6)
	var sel_cells: Array = g.lines[sel_line]["cells"] if sel_line >= 0 else []
	var status: String = run.line_status(sel_line) if sel_line >= 0 else ""
	for y in n:
		for x in n:
			var c := Vector2i(x, y)
			if g.is_block(c):
				gc.add_child(_clue_cell(c, cell))
			else:
				gc.add_child(_cell_button(c, cell, sel_cells.has(c), status))
	var frame := K.panel(Color(0, 0, 0, 0.32), 14, false)
	frame.add_child(gc)
	var center := K.center(frame)
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return center


func _cell_button(c: Vector2i, cell: int, on_line: bool, status: String) -> Control:
	var run = Game.run
	var g = run.grid
	var b := Button.new()
	b.custom_minimum_size = Vector2(cell, cell)
	b.focus_mode = Control.FOCUS_NONE
	var d: int = run.digit_at(c)
	var locked: bool = run.is_locked(c)
	var s: StyleBoxFlat
	if locked:
		s = K.sb(K.CARD_FACE, 12, 0)
		s.border_width_bottom = 6
		s.border_color = Color("b9ad95")
	elif d >= 0:
		s = K.sb(Color("fff8e3"), 12, 0)
		s.border_width_bottom = 6
		s.border_color = K.GOLD.darkened(0.2)
	else:
		s = K.sb(Color(1, 1, 1, 0.09), 12, 0)
		s.set_border_width_all(2)
		s.border_color = Color(1, 1, 1, 0.14)
	var sp: Dictionary = g.specials.get(c, {})
	if not sp.is_empty() and not locked and d < 0:
		s.bg_color = _special_color(sp).darkened(0.35)
		s.bg_color.a = 0.75
	if on_line:
		s.set_border_width_all(4)
		s.border_color = {"hit": K.GREEN, "miss": K.RED}.get(status, K.GOLD)
	if c == sel_cell and run.phase == "round":
		s.set_border_width_all(7)
		s.border_color = Color.WHITE
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(st, s)
	b.add_theme_font_size_override("font_size", int(cell * 0.6))
	var ink: Color = K.ODD if d % 2 == 1 else K.EVEN
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, ink)
	b.text = str(d) if d >= 0 else ""
	if not sp.is_empty():
		var badge := K.box(K.label(_special_short(sp), int(cell * 0.2)), _special_color(sp), 2, 8)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.position = Vector2(4, 4)
		b.add_child(badge)
	b.pressed.connect(_on_cell.bind(c))
	cell_nodes[c] = b
	return b


func _clue_cell(c: Vector2i, cell: int) -> Control:
	var run = Game.run
	var g = run.grid
	var p := Button.new()
	p.focus_mode = Control.FOCUS_NONE
	p.custom_minimum_size = Vector2(cell, cell)
	var s := K.sb(K.PANEL_DARK, 12, 0)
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
		if l["clue"] != c:
			continue
		mine.append(i)
		var st: String = run.line_status(i) if run.phase == "round" else ("done" if l["done"] else "")
		var arrow := "→" if l["dir"] == "across" else "↓"
		var col := K.WHITE
		var mark := ""
		match st:
			"done":
				col = K.GREEN.darkened(0.1)
				mark = "✓"
			"hit":
				col = K.GREEN
				mark = "!"
			"miss":
				col = K.RED
		if i == sel_line and st not in ["done"]:
			col = K.GOLD if st not in ["hit", "miss"] else col
		var lb := K.label("%s%d%s" % [arrow, l["target"], mark], int(cell * (0.25 if l["target"] >= 100 else 0.3)), col)
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(lb)
	if mine.is_empty():
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		s.bg_color = Color(0, 0, 0, 0.2)
	else:
		p.pressed.connect(func():
			if busy or run.phase != "round":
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
	var open: Array = g.lines_at(c).filter(func(i): return g.is_open(i))
	if open.is_empty():
		toast("Both lines through this cell are solved")
		return
	if c == sel_cell and open.size() > 1:
		# Tapping the selected cell again switches between its across and down line.
		_select_line(open[(open.find(sel_line) + 1) % open.size()], c)
	elif open.has(sel_line):
		sel_cell = c
	else:
		_select_line(open[0], c)
	refresh()


# ── Entering digits and operators ───────────────────────────────────────────────

func _keypad() -> Control:
	var run = Game.run
	var h := K.hbox(8)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	for d in range(1, 10):
		var b := K.button(str(d), K.CARD_FACE, 44, Vector2(76, 92))
		K.style_button(b, K.CARD_FACE, 44, K.ODD if d % 2 == 1 else K.EVEN)
		b.disabled = not run.rules["digits"].has(d)
		b.pressed.connect(_write.bind(d))
		h.add_child(b)
	var clr := K.button("⌫", K.PANEL_INNER, 40, Vector2(96, 92))
	clr.pressed.connect(_erase)
	h.add_child(clr)
	return K.box(h, Color(0, 0, 0, 0.3), 10, 16)


func _write(d: int) -> void:
	if busy or sel_line < 0:
		return
	var run = Game.run
	var r: Dictionary = run.set_digit(sel_cell, d)
	if not r["ok"]:
		toast(r["error"])
		return
	var cells: Array = run.grid.lines[sel_line]["cells"]
	var k := cells.find(sel_cell)
	for j in range(k + 1, cells.size()):
		if not run.is_locked(cells[j]) and run.digit_at(cells[j]) < 0:
			sel_cell = cells[j]
			break
	Game.save()
	refresh()
	if cell_nodes.has(sel_cell):
		pass


func _erase() -> void:
	if busy or sel_line < 0:
		return
	var run = Game.run
	if run.digit_at(sel_cell) < 0 or run.is_locked(sel_cell):
		# Step back to the previous written cell of the line, like a backspace.
		var cells: Array = run.grid.lines[sel_line]["cells"]
		for j in range(cells.find(sel_cell) - 1, -1, -1):
			if not run.is_locked(cells[j]) and run.digit_at(cells[j]) >= 0:
				sel_cell = cells[j]
				break
	run.clear_digit(sel_cell)
	Game.save()
	refresh()


func _set_gap_op(o: String) -> void:
	if busy or sel_line < 0:
		return
	var r: Dictionary = Game.run.set_op(sel_line, sel_gap, o)
	if not r["ok"]:
		toast(r["error"])
		return
	sel_gap = min(sel_gap + 1, Game.run.ops_for(sel_line).size() - 1)
	Game.save()
	refresh()


func _clear_line() -> void:
	if busy or sel_line < 0:
		return
	for c in Game.run.grid.lines[sel_line]["cells"]:
		Game.run.clear_digit(c)
	_select_line(sel_line)
	Game.save()
	refresh()


## Hardware keys: digits, Backspace, operators, Enter to submit, arrows to move along the line.
func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not e.pressed or Game.run == null or Game.run.phase != "round" or overlay != null:
		return
	var key: int = e.keycode
	if key >= KEY_1 and key <= KEY_9:
		_write(key - KEY_0)
	elif key >= KEY_KP_1 and key <= KEY_KP_9:
		_write(key - KEY_KP_0)
	elif key in [KEY_BACKSPACE, KEY_DELETE]:
		_erase()
	elif key in [KEY_ENTER, KEY_KP_ENTER]:
		_on_submit()
	elif e.unicode in ["+".unicode_at(0), "-".unicode_at(0), "*".unicode_at(0), "/".unicode_at(0)]:
		_set_gap_op(char(e.unicode))
	elif key in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN] and sel_line >= 0:
		var cells: Array = Game.run.grid.lines[sel_line]["cells"]
		var step := 1 if key in [KEY_RIGHT, KEY_DOWN] else -1
		sel_cell = cells[clampi(cells.find(sel_cell) + step, 0, cells.size() - 1)]
		refresh()
	else:
		return
	get_viewport().set_input_as_handled()


# ── Expression builder ──────────────────────────────────────────────────────────

## Beside the grid: the selected line as an expression (digit slots and operator slots),
## its live value, the scoring combination it would make, and Submit / Rewrite.
func _builder_panel() -> Control:
	var run = Game.run
	var p := K.panel(K.PANEL_DARK, 18)
	p.custom_minimum_size = Vector2(500, 0)
	builder_node = p
	var pv := K.vbox(12)
	p.add_child(pv)
	if run.phase != "round" or busy:
		pv.alignment = BoxContainer.ALIGNMENT_CENTER
		if not last_result.is_empty():
			pv.add_child(K.rich(_result_bbcode(last_result), 30))
		return p
	if sel_line < 0:
		pv.add_child(K.para("Every line is solved.", 28, K.GREY))
		return p
	var g = run.grid
	var line: Dictionary = g.lines[sel_line]
	var cells: Array = line["cells"]
	if not last_result.is_empty():
		var lb := Button.new()
		lb.focus_mode = Control.FOCUS_NONE
		lb.flat = true
		var lr := K.rich("[color=#%s]Last line:[/color] %s + %s · [color=#%s]%s[/color]" % [K.GREY.to_html(false),
			_hand_name("patterns", last_result["pattern"]), _hand_name("forms", last_result["form"]), K.GOLD.to_html(false), K.num(last_result["score"])], 22, false, -1)
		lb.custom_minimum_size = Vector2(0, 34)
		lb.add_child(lr)
		lb.pressed.connect(func(): _show_detection(last_result, false))
		pv.add_child(K.box(lb, Color(0, 0, 0, 0.3), 4, 8))
	var head := K.hbox(8)
	head.add_child(K.grow(K.label(("Across" if line["dir"] == "across" else "Down") + " line", 28, K.GREY)))
	head.add_child(K.box(K.label("target %d" % line["target"], 30, K.WHITE), K.PANEL_INNER, 6, 10))
	pv.add_child(head)
	# Expression: digit slot, operator slot, digit slot … = target
	var row := K.hbox(4)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var ops: Array = run.ops_for(sel_line)
	var slot := int(clamp(440.0 / (cells.size() * 1.8 - 0.8), 44, 74))
	for i in cells.size():
		var c: Vector2i = cells[i]
		var d: int = run.digit_at(c)
		var db := K.button(str(d) if d >= 0 else "·", K.CARD_FACE if d >= 0 else K.PANEL_INNER, int(slot * 0.62), Vector2(slot, slot + 14))
		K.style_button(db, K.CARD_FACE if run.is_locked(c) else (Color("fff8e3") if d >= 0 else K.PANEL_INNER), int(slot * 0.62), K.ODD if d % 2 == 1 else (K.EVEN if d >= 0 else K.GREY))
		if c == sel_cell:
			for st in ["normal", "hover"]:
				var sb: StyleBoxFlat = db.get_theme_stylebox(st).duplicate()
				sb.set_border_width_all(4)
				sb.border_color = Color.WHITE
				db.add_theme_stylebox_override(st, sb)
		db.pressed.connect(func():
			sel_cell = c
			refresh())
		row.add_child(db)
		if i < cells.size() - 1:
			var ob := K.button(OP_TEXT[ops[i]], K.ORANGE if i == sel_gap else K.PANEL_INNER, int(slot * 0.6), Vector2(slot * 0.8, slot + 14))
			K.use_op_font(ob)
			ob.pressed.connect(func():
				if sel_gap == i:
					# Second tap cycles through the allowed operators.
					var allowed: Array = run.allowed_ops()
					run.set_op(sel_line, i, allowed[(allowed.find(ops[i]) + 1) % allowed.size()])
					Game.save()
				sel_gap = i
				refresh())
			row.add_child(ob)
	pv.add_child(row)
	# Operator keys: write into the highlighted operator slot
	var orow := K.hbox(8)
	orow.alignment = BoxContainer.ALIGNMENT_CENTER
	for o in OPS:
		var ob := K.button(OP_TEXT[o], K.ORANGE, 50, Vector2(92, 70))
		K.use_op_font(ob)
		ob.disabled = run.rules["banned_ops"].has(o)
		ob.pressed.connect(_set_gap_op.bind(o))
		orow.add_child(ob)
	pv.add_child(orow)
	# Live value
	var pr := pv_cache
	var status := ""
	var col := K.GREY
	var filled: int = pr.get("filled", 0)
	if not pr.has("tiles"):
		status = "Write %d more digit%s" % [cells.size() - filled, "" if cells.size() - filled == 1 else "s"]
	elif pr.get("banned", false):
		status = "Uses a forbidden operator"
		col = K.RED
	elif not pr["ok"]:
		status = "Not a whole number: %s" % pr.get("error", "")
		col = K.RED
	elif pr["hit"]:
		status = "= %d  ✓ on target" % pr["value"]
		col = K.GREEN
	else:
		status = "= %d  (needs %d)" % [pr["value"], line["target"]]
		col = K.RED
	pv.add_child(K.center(K.label(status, 32, col)))
	# Scoring combination
	pv.add_child(_combo_box(pr))
	var sp: Dictionary = g.specials.get(sel_cell, {})
	if not sp.is_empty():
		pv.add_child(K.box(K.rich("[color=#%s]%s cell[/color]: %s" % [_special_color(sp).lightened(0.3).to_html(false), _special_name(sp), K.effect_bbcode(_special_effect(sp))], 22, false), Color(0, 0, 0, 0.3), 8, 10))
	var fill := K.spacer()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pv.add_child(fill)
	var ready: bool = pr.get("hit", false) and pr.get("ok", false) and not pr.get("banned", false) and pr.get("boss_error", "") == ""
	var submit := K.button("Submit line", K.BLUE, 36, Vector2(0, 96))
	submit.disabled = not ready or run.plays_left <= 0
	submit.pressed.connect(_on_submit)
	pv.add_child(submit)
	var h := K.hbox(10)
	var rw := K.button("Rewrite target (%d)" % run.rewrites_left, K.RED, 26, Vector2(0, 76))
	rw.disabled = run.rewrites_left <= 0
	rw.pressed.connect(_on_rewrite)
	h.add_child(K.grow(rw))
	var cl := K.button("Clear line", K.PANEL_INNER, 26, Vector2(200, 76))
	cl.pressed.connect(_clear_line)
	h.add_child(cl)
	pv.add_child(h)
	return p


## The scoring combination the line would make: Pattern + Form, base Chips × Mult, estimate.
func _combo_box(pr: Dictionary) -> Control:
	var v := K.vbox(6)
	if not pr.has("pattern"):
		v.add_child(K.para("Fill the line to see its scoring combination.", 24, K.GREY))
		return K.box(v, Color(0, 0, 0, 0.3), 12, 12)
	var name := "%s + %s" % [_hand_name("patterns", pr["pattern"]), _hand_name("forms", pr["form"])]
	var nh := K.hbox(8)
	nh.add_child(K.grow(K.label(name, 30)))
	nh.add_child(K.box(K.label("lvl %d/%d" % [pr["pattern_level"], pr["form_level"]], 20, K.INK), K.GOLD if pr["pattern_level"] + pr["form_level"] > 2 else K.CARD_FACE, 3, 8))
	v.add_child(nh)
	if pr.has("analysis"):
		v.add_child(_trait_flow(pr["analysis"], 18))
		if not pr["analysis"]["contains"].is_empty():
			v.add_child(K.rich("[color=#%s]Also contains:[/color] %s" % [K.GREY.to_html(false), _names(pr["analysis"]["contains"])], 20, false))
	var h := K.hbox(6)
	var ch := K.label(K.num(pr["chips"]), 36)
	ch.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(K.grow(K.box(ch, K.BLUE, 4, 10)))
	h.add_child(K.label("×", 34, K.RED))
	h.add_child(K.grow(K.box(K.label(K.num(pr["mult"]), 36), K.RED, 4, 10)))
	v.add_child(h)
	if pr.get("boss_error", "") != "":
		v.add_child(K.para("Boss rule: " + pr["boss_error"], 24, K.RED))
	elif pr.has("estimate"):
		var tag := "Scores" if pr.get("hit", false) else "Would score"
		v.add_child(K.center(K.rich("%s [color=#%s]%s[/color] with your Relics" % [tag, K.GOLD.to_html(false), K.num(pr["estimate"])], 28, true, -1)))
	return K.box(v, Color(0, 0, 0, 0.3), 12, 12)


func _on_rewrite() -> void:
	if busy or sel_line < 0:
		return
	var r: Dictionary = Game.run.rewrite(sel_line)
	if r.get("ok", false):
		toast("New target: %d → %d" % [r["from"], r["to"]])
	_act(r)


# ── Special cells ───────────────────────────────────────────────────────────────

const SPECIAL_INFO := {
	"weighted": ["+C", "weighted"], "charged": ["+M", "charged"], "iron_c": ["×", "iron_c"], "crystal_c": ["×2", "crystal_c"],
	"gold_m": ["$", "gold_m"], "echo_m": ["↻", "echo_m"], "etched": ["+C", "etched"], "prismatic": ["+M", "prismatic"], "fractal": ["×", "fractal"],
}


func _special_key(sp: Dictionary) -> String:
	for k in ["coating", "mark", "finish"]:
		if sp.has(k):
			return sp[k]
	return ""


func _special_short(sp: Dictionary) -> String:
	return SPECIAL_INFO.get(_special_key(sp), ["?"])[0]


func _special_color(sp: Dictionary) -> Color:
	return {"weighted": K.BLUE, "charged": K.RED, "iron_c": Color("8f9ba6"), "crystal_c": Color("4fc3d9"), "gold_m": K.GOLD,
		"echo_m": K.RED.darkened(0.2), "etched": K.BLUE.darkened(0.2), "prismatic": K.PURPLE, "fractal": K.PURPLE.darkened(0.2)}.get(_special_key(sp), K.GREY)


func _special_name(sp: Dictionary) -> String:
	return Game.run_entry("tile_mods", _special_key(sp)).get("name", _special_key(sp)).split(" (")[0]


func _special_effect(sp: Dictionary) -> String:
	return Game.run_entry("tile_mods", _special_key(sp)).get("effect", "")


# ── Scoring playback ────────────────────────────────────────────────────────────

func _on_submit() -> void:
	if busy or sel_line < 0:
		return
	var run = Game.run
	var line_cells: Array = run.grid.lines[sel_line]["cells"]
	var r: Dictionary = run.submit(sel_line)
	if not r.get("ok", false):
		toast(r.get("error", "not allowed"))
		return
	busy = true
	sel_card = ""
	refresh()
	await get_tree().process_frame
	await _playback(r, line_cells, r.get("held_cells", []))
	busy = false
	last_result = r
	sel_line = -1
	_act(r)
	if Game.run and Game.run.phase == "round":
		_show_detection.call_deferred(r, false)


## The node that "fires" for a scoring event: a grid cell (scored or held) or a Relic.
func _node_for(e: Dictionary, line_cells: Array, held_cells: Array) -> Control:
	var src: String = e.get("source", "")
	var tile_node: Control = null
	if e.has("tile_index"):
		var i: int = e["tile_index"]
		var cells: Array = held_cells if e.get("held", false) else line_cells
		if i < cells.size():
			tile_node = cell_nodes.get(cells[i])
	if src in ["tile", "coating", "finish", "held"]:
		return tile_node
	var id := src.split(":")[0]
	for k in Game.run.modifiers.size():
		if k < mod_nodes.size() and Game.run.modifiers[k].id == id:
			return mod_nodes[k]
	return tile_node


func _playback(r: Dictionary, line_cells: Array, held_cells: Array) -> void:
	var chips := 0.0
	var mult := 0.0
	hand_title.text = "%s + %s" % [_hand_name("patterns", r["pattern"]), _hand_name("forms", r["form"])]
	_pop(hand_title)
	_show_detection(r, true)
	await get_tree().create_timer(_step(0.9 + 0.35 * _tier(r))).timeout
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
		if e.has("chips_to"):
			# Boss or Rule Variant adjusts the totals (Halving, Equilibrium …)
			chips = e["chips_to"]
			mult = e["mult_to"]
			chips_lbl.text = K.num(chips)
			mult_lbl.text = K.num(mult)
			_pop(chips_lbl, 1.3)
			_pop(mult_lbl, 1.3)
			var kind := "bosses" if e["source"].begins_with("boss:") else "bags"
			popup(Game.run_entry(kind, e["source"].split(":")[1]).get("name", ""), K.PURPLE, chips_lbl.get_global_rect().get_center() + Vector2(60, -50), 26)
			await get_tree().create_timer(_step(0.5)).timeout
			continue
		var n := _node_for(e, line_cells, held_cells)
		var at := Vector2(SIDE_W + 600, 500)
		if n and is_instance_valid(n):
			var rect := n.get_global_rect()
			at = Vector2(rect.get_center().x, rect.position.y - 22)
			if n is Token:
				(n as Token).juice_up()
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
	_show_detection(r, false)
	await get_tree().create_timer(_step(0.4)).timeout
	if r.get("completion", false):
		toast("Grid complete: +$3 and +1 Play")
	if r.has("rewritten"):
		toast("The Eraser rewrote %d targets" % r["rewritten"].size())
	if r.has("level_down"):
		toast("%s lost a level" % _hand_name("patterns", r["level_down"]))


func _result_bbcode(r: Dictionary) -> String:
	return "%s + %s\n[color=#%s]%s[/color] × [color=#%s]%s[/color] = %s" % [_hand_name("patterns", r["pattern"]), _hand_name("forms", r["form"]),
		K.BLUE.to_html(false), K.num(r["chips"]), K.RED.to_html(false), K.num(r["mult"]), K.num(r["score"])]


# ── Hand detection card ─────────────────────────────────────────────────────────

const FORM_POWER := {"simple": 0, "sum": 0, "blend": 0, "difference": 1, "product": 1, "quotient": 2, "triad": 2, "spectrum": 4}


## 0 ordinary, 1 strong, 2 powerful: Pattern rank plus how rare the Form is.
func _tier(r: Dictionary) -> int:
	var power: int = r.get("analysis", {}).get("rank", 0) + FORM_POWER.get(r.get("form", ""), 0)
	return 2 if power >= 9 else (1 if power >= 5 else 0)


func _names(ids: Array) -> String:
	return ", ".join(ids.map(func(id): return _hand_name("patterns", id)))


## The expression as typed: digits coloured by parity, operators in orange (clear operator font), value in gold.
func _expr_row(numbers: Array, ops: Array, value, size: int) -> Control:
	var h := K.hbox(8)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in numbers.size():
		h.add_child(K.label(str(numbers[i]), size, (K.ODD if numbers[i] % 2 == 1 else K.EVEN).lightened(0.35)))
		if i < ops.size():
			h.add_child(K.use_op_font(K.label(OP_TEXT[ops[i]], size, K.ORANGE)))
	h.add_child(K.use_op_font(K.label("=", size, K.GOLD)))
	h.add_child(K.label(str(value), size, K.GOLD))
	return h


## Recognised traits as small chips that wrap.
func _trait_flow(a: Dictionary, size := 20) -> Control:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 6)
	f.add_theme_constant_override("v_separation", 6)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for t in a["traits"]:
		f.add_child(K.box(K.label(t, size), K.PANEL_INNER, 4, 8))
	return f


## One breakdown row's effect: "+30 Chips  +4 Mult  ×1.5  +$3".
func _row_bbcode(row: Dictionary) -> String:
	if row.has("chips_to"):
		return "[color=#%s]%s[/color] × [color=#%s]%s[/color] → [color=#%s]%s[/color] × [color=#%s]%s[/color]" % [
			K.BLUE.to_html(false), K.num(row["chips_from"]), K.RED.to_html(false), str(row["mult_from"]),
			K.BLUE.to_html(false), K.num(row["chips_to"]), K.RED.to_html(false), str(row["mult_to"])]
	var parts := []
	if row["chips"] != 0:
		parts.append("[color=#%s]+%s Chips[/color]" % [K.BLUE.lightened(0.2).to_html(false), K.num(row["chips"])])
	if row["mult"] != 0:
		parts.append("[color=#%s]+%s Mult[/color]" % [K.RED.lightened(0.2).to_html(false), K.num(row["mult"])])
	if not is_equal_approx(row["x_mult"], 1.0):
		parts.append("[bgcolor=#%s] ×%s [/bgcolor]" % [K.RED.to_html(false), str(snappedf(row["x_mult"], 0.01))])
	if row["dollars"] != 0:
		parts.append("[color=#%s]+$%d[/color]" % [K.GOLD.to_html(false), row["dollars"]])
	if row["triggers"] > 1:
		parts.append("[color=#%s](×%d)[/color]" % [K.GREY.to_html(false), row["triggers"]])
	return "  ".join(parts)


## The detection card over the expression builder. live = the reveal at the start of scoring
## (hand, expression, what was recognised, base); otherwise the full breakdown with every
## activated Relic and bonus and the final score. Tap it to dismiss.
func _show_detection(r: Dictionary, live: bool) -> void:
	if not live:
		await get_tree().process_frame
	if is_instance_valid(detect_card):
		detect_card.queue_free()
	if builder_node == null or not is_instance_valid(builder_node) or not r.has("analysis"):
		return
	var a: Dictionary = r["analysis"]
	var tier := _tier(r)
	var col: Color = [K.BLUE, K.ORANGE, K.GOLD][tier]
	var card := PanelContainer.new()
	var sbx := K.sb(K.PANEL_DARK.darkened(0.15), 16, 16)
	sbx.set_border_width_all(5 if tier > 0 else 3)
	sbx.border_color = col
	card.add_theme_stylebox_override("panel", sbx)
	card.set_meta("tip", true)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and not busy:
			card.queue_free())
	var v := K.vbox(10)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(v)
	v.add_child(K.center(K.label(["HAND DETECTED", "STRONG HAND", "POWERFUL HAND!"][tier], 22, col)))
	var title := "%s + %s" % [_hand_name("patterns", r["pattern"]), _hand_name("forms", r["form"])]
	var name := K.rich(("[wave amp=%d freq=3]%s[/wave]" % [20 + tier * 15, title]) if tier > 0 else title, [40, 46, 52][tier], true, 460)
	name.add_theme_color_override("default_color", col.lightened(0.5) if tier > 0 else K.WHITE)
	v.add_child(name)
	v.add_child(K.center(K.label("Pattern lvl %d  ·  Form lvl %d" % [r.get("pattern_level", 1), r.get("form_level", 1)], 20, K.GREY)))
	v.add_child(K.box(_expr_row(r["numbers"], r["ops"], r["value"], 40), Color(0, 0, 0, 0.35), 8, 10))
	v.add_child(K.label("Recognised", 20, K.GREY))
	v.add_child(_trait_flow(a))
	if not a["contains"].is_empty():
		v.add_child(K.rich("[color=#%s]Also contains:[/color] %s" % [K.GREY.to_html(false), _names(a["contains"])], 22, false, 430))
	var b: Dictionary = r["base"]
	var base_row := K.hbox(6)
	base_row.add_child(K.grow(K.label("Base", 24)))
	base_row.add_child(K.box(K.label(K.num(b["chips"]), 28), K.BLUE, 3, 8))
	base_row.add_child(K.label("×", 26, K.RED))
	base_row.add_child(K.box(K.label(K.num(b["mult"]), 28), K.RED, 3, 8))
	v.add_child(base_row)
	v.add_child(K.label("%s %d×%d  +  %s %d×%d" % [_hand_name("patterns", r["pattern"]), b["pattern_chips"], b["pattern_mult"],
		_hand_name("forms", r["form"]), b["form_chips"], b["form_mult"]], 18, K.GREY))
	if not live:
		var bd: Dictionary = r["breakdown"]
		var rows := K.vbox(4)
		rows.add_child(_bd_row("Digits", "[color=#%s]+%d Chips[/color]" % [K.BLUE.lightened(0.2).to_html(false), bd["digits"]], K.CARD_FACE))
		for row in bd["relics"]:
			rows.add_child(_bd_row(row["label"], _row_bbcode(row), K.PURPLE.lightened(0.3)))
		for row in bd["bonuses"]:
			rows.add_child(_bd_row(row["label"], _row_bbcode(row), K.GREEN.lightened(0.2)))
		if bd["relics"].is_empty():
			rows.add_child(K.label("No Relics triggered", 18, K.GREY))
		v.add_child(rows)
		var fin := K.hbox(6)
		fin.alignment = BoxContainer.ALIGNMENT_CENTER
		fin.add_child(K.box(K.label(K.num(r["chips"]), 30), K.BLUE, 3, 8))
		fin.add_child(K.label("×", 28, K.RED))
		fin.add_child(K.box(K.label(K.num(snappedf(r["mult"], 0.01)), 30), K.RED, 3, 8))
		fin.add_child(K.label("=", 28))
		fin.add_child(K.label(K.num(r["score"]), 46, K.GOLD))
		v.add_child(fin)
		v.add_child(K.center(K.label("tap to close", 16, K.GREY)))
	fx.add_child(card)
	detect_card = card
	var rect := builder_node.get_global_rect()
	card.custom_minimum_size = Vector2(rect.size.x, 0)
	card.reset_size()
	card.position = Vector2(rect.position.x, rect.position.y + max(0.0, (rect.size.y - card.size.y) / 2.0))
	if card.size.y > rect.size.y:
		card.position.y = max(10.0, rect.end.y - card.size.y)
	card.pivot_offset = card.size / 2.0
	if live:
		card.scale = Vector2(0.6, 0.6)
		card.modulate.a = 0.0
		var tw := card.create_tween().set_parallel()
		tw.tween_property(card, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(card, "modulate:a", 1.0, 0.15)
		if tier >= 1:
			_shake(4.0 + tier * 5.0)
		if tier == 2:
			_burst(rect.get_center() + Vector2(0, -120), col)
			_flash(col)


func _bd_row(label: String, bbcode: String, col: Color) -> Control:
	var h := K.hbox(8)
	var l := K.label(label, 20, col)
	l.custom_minimum_size = Vector2(170, 0)
	l.clip_text = true
	h.add_child(l)
	h.add_child(K.rich(bbcode, 20, false, 270))
	return h


## A ring of sparks flying out from a point (powerful hands).
func _burst(at: Vector2, col: Color) -> void:
	if Token.reduced_motion:
		return
	for i in 22:
		var sp := ColorRect.new()
		sp.size = Vector2(10, 10)
		sp.color = col.lerp(Color.WHITE, randf() * 0.5)
		sp.position = at
		sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fx.add_child(sp)
		var dir := Vector2.from_angle(TAU * i / 22.0 + randf() * 0.2) * randf_range(160, 320)
		var tw := sp.create_tween().set_parallel()
		tw.tween_property(sp, "position", at + dir, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(sp, "modulate:a", 0.0, 0.7).set_delay(0.2)
		tw.tween_property(sp, "rotation", randf_range(-4, 4), 0.7)
		tw.chain().tween_callback(sp.queue_free)


## A quick full-screen flash in a colour.
func _flash(col: Color) -> void:
	if Token.reduced_motion:
		return
	var f := ColorRect.new()
	f.color = Color(col, 0.35)
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.add_child(f)
	var tw := f.create_tween()
	tw.tween_property(f, "color:a", 0.0, 0.5)
	tw.tween_callback(f.queue_free)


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
		var c: Token
		if it["kind"] == "modifier":
			c = _relic_token(it["id"], Game.run_entry("modifiers", it["id"]), Vector2(210, 240))
		else:
			c = _upgrade_token(it["id"], Vector2(210, 240))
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
	left.add_child(_stat_row("Lines solved", str(run.stats.get("lines", 0)), K.BLUE))
	left.add_child(_stat_row("Digits written", str(run.stats.get("digits_entered", 0)), K.BLUE))
	left.add_child(_stat_row("Rewrites used", str(run.stats.get("rewrites_used", 0)), K.RED))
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
		var by_name: String = {"small": "Minor Challenge", "big": "Major Challenge"}.get(by, Game.run_entry("bosses", by).get("name", by))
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
		Token.reduced_motion = not rm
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


## Run info: tabs for hands (every Pattern and Form with level, Chips, Mult, times played) and Challenges.
func _open_run_info() -> void:
	var run = Game.run
	var v := _overlay_box("", 1560, ["Combinations", "Challenges"], _info_tab, func(i):
		_info_tab = i
		_open_run_info())
	if _info_tab == 0:
		v.add_child(K.para("Detected automatically from the digits and operators of each line. The highest-ranked matching Pattern scores (bottom of the list is highest); others still count as \"contains\" for Relics. One Form always applies.", 22, K.GREY))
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


## A row of small digit tiles (the digits a Rule Variant allows).
func _digit_strip(digits: Array, size: int) -> Control:
	var h := K.hbox(6)
	for d in range(1, 10):
		var t := Token.new()
		t.kind = "cell"
		t.title = str(d)
		t.custom_minimum_size = Vector2(size, size)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.dimmed = not digits.has(d)
		if not digits.has(d):
			t.modulate = Color(1, 1, 1, 0.25)
		h.add_child(t)
	return h


## Collection: every catalog item; ones not built yet show as locked "?" cards.
func _open_collection() -> void:
	var kinds := [["Relics", "modifiers"], ["Upgrades", "celestials"], ["Bosses", "bosses"], ["Rule Variants", "bags"]]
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
		var c: Token
		var size := Vector2(150, 170)
		if not _built(kind, e["id"]):
			c = Token.new()
			c.kind = "locked"
			c.custom_minimum_size = size
		elif kind == "modifiers":
			c = _relic_token(e["id"], e, size)
		elif kind == "celestials":
			c = _upgrade_token(e["id"], size)
		elif kind == "bosses":
			c = Token.new()
			c.kind = "chip"
			c.accent = K.boss_color(e["id"])
			c.glyph = e["name"].replace("The ", "").substr(0, 1)
			c.custom_minimum_size = Vector2(140, 140)
		else:
			c = Token.new()
			c.kind = "rule"
			c.accent = _bag_color(e["id"])
			c.glyph = e["name"].substr(0, 1)
			c.custom_minimum_size = Vector2(140, 140)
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
	return ["Minor Challenge", "Major Challenge", Game.run_entry("bosses", Game.run.boss_id).get("name", "Boss")][b]


func _blind_color(b: int) -> Color:
	return [K.BLUE, K.GOLD.darkened(0.1), K.boss_color(Game.run.boss_id) if Game.run else K.RED][b]


func _hand_name(kind: String, id: String) -> String:
	return Game.run_entry(kind, id).get("name", id)
