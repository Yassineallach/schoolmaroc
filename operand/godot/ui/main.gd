## The whole UI, built in code from the run state, landscape 1920×1080.
## Layout follows the reference game's table: a left sidebar (blind, round score, hand readout with
## Chips × Mult, Plays/Discards/money/Ante/Round), Modifiers and consumables along the top, the play
## area in the middle (here: the grid and the line being built), the hand and draw pile at the bottom.
## Each screen is rebuilt after every action so it always matches core/run.gd.
extends Control

const OP_TEXT := {"+": "+", "-": "−", "*": "×", "/": "÷"}
const OPS := ["+", "-", "*", "/"]

const C_BG := Color("1b2230")
const C_SIDE := Color("141a26")
const C_PANEL := Color("273142")
const C_PANEL_2 := Color("323e52")
const C_TEXT := Color("eef2f7")
const C_MUTED := Color("9aa7ba")
const C_CHIPS := Color("3d8fe0")
const C_MULT := Color("e5564e")
const C_MONEY := Color("e8b64c")
const C_GOOD := Color("4fbf8a")
const C_ORANGE := Color("e08a3a")
const C_CELL := Color("e9edf3")
const C_CELL_SEL := Color("ffe9a8")
const C_CELL_LOCK := Color("b9c4d4")
const C_BLOCK := Color("10151f")
const C_INK := Color("1b2230")

const SIDE_W := 440
const MAIN_W := 1920 - 32 - SIDE_W - 16
const TOP_H := 176

var root: HBoxContainer
var overlay: Control = null
var toast_label: Label

# Round UI state (not saved: a provisional placement is dropped on reload)
var sel_line := -1
var placement := {}            # Vector2i → uid
var ops: Array = []
var discard_mode := false
var discard_sel: Array = []
var last_result := {}
var shown_score := 0.0
var _bag_index := 0


func _ready() -> void:
	get_tree().set_auto_accept_quit(false)
	var bg := ColorRect.new()
	bg.color = C_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	add_child(margin)
	root = HBoxContainer.new()
	root.add_theme_constant_override("separation", 16)
	margin.add_child(root)
	toast_label = _label("", 34, C_TEXT)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.position = Vector2(SIDE_W + 32, 230)
	toast_label.size = Vector2(MAIN_W, 60)
	toast_label.add_theme_color_override("font_outline_color", Color.BLACK)
	toast_label.add_theme_constant_override("outline_size", 10)
	add_child(toast_label)
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if Game.run and Game.run.phase not in ["lost", "won"]:
			Game.save()
		if overlay != null:
			_close_overlay()
		elif Game.run == null:
			if what == NOTIFICATION_WM_CLOSE_REQUEST:
				get_tree().quit()
		else:
			_open_options()


# ── Routing ─────────────────────────────────────────────────────────────────────

func refresh() -> void:
	for c in root.get_children():
		c.queue_free()
	var run = Game.run
	if run == null:
		_main_menu()
		return
	root.add_child(_sidebar())
	var main := VBoxContainer.new()
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.add_theme_constant_override("separation", 12)
	root.add_child(main)
	main.add_child(_top_row())
	match run.phase:
		"blind_select": _blind_select(main)
		"round": _round(main)
		"cash_out": _cash_out(main)
		"shop": _shop(main)
		"lost": _end_panel(main, false)
		"won": _end_panel(main, true)


func _act(result: Dictionary) -> void:
	if not result.get("ok", true):
		toast(result.get("error", "not allowed"))
		return
	Game.save()
	if Game.run and Game.run.phase in ["lost", "won"]:
		Game.finish_run()
	refresh()


func toast(text: String) -> void:
	toast_label.text = text
	toast_label.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(1.6)
	tw.tween_property(toast_label, "modulate:a", 0.0, 0.5)


# ── Main menu ───────────────────────────────────────────────────────────────────

func _main_menu() -> void:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 18)
	root.add_child(v)
	v.add_child(_spacer(150))
	v.add_child(_center(_label("OPERAND", 150, C_TEXT)))
	v.add_child(_center(_label("A mathematical roguelike", 40, C_MUTED)))
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(fill)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 24)
	var play := _button("Play", _open_run_setup, C_CHIPS, 44)
	play.custom_minimum_size = Vector2(300, 120)
	h.add_child(play)
	if Game.has_saved_run():
		var cont := _button("Continue", func():
			if Game.load_run():
				_reset_round_ui()
				refresh()
			else:
				toast("The saved run could not be read"), C_GOOD, 44)
		cont.custom_minimum_size = Vector2(300, 120)
		h.add_child(cont)
	var stats := _button("Stats", _open_stats, C_ORANGE, 44)
	stats.custom_minimum_size = Vector2(240, 120)
	h.add_child(stats)
	var quit := _button("Quit", func(): get_tree().quit(), C_MULT, 44)
	quit.custom_minimum_size = Vector2(240, 120)
	h.add_child(quit)
	v.add_child(_padded(h, C_SIDE))
	v.add_child(_spacer(20))


func _playable_bags() -> Array:
	return Game.catalog["bags"].filter(func(b): return ResourceLoader.exists("res://content/bags/%s.gd" % b["id"]))


func _open_run_setup() -> void:
	var bags := _playable_bags()
	_bag_index = clampi(_bag_index, 0, bags.size() - 1)
	var b: Dictionary = bags[_bag_index]
	var v := _overlay_box("New Run", 1000)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	var prev := _button("‹", func():
		_bag_index = (_bag_index - 1 + bags.size()) % bags.size()
		_open_run_setup(), C_MULT, 60)
	prev.custom_minimum_size = Vector2(110, 230)
	row.add_child(prev)
	var card := _panel(C_PANEL_2)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var cv := VBoxContainer.new()
	cv.alignment = BoxContainer.ALIGNMENT_CENTER
	cv.add_theme_constant_override("separation", 12)
	card.add_child(cv)
	cv.add_child(_center(_label(b["name"], 48, C_TEXT)))
	var eff := _para(b["effect"], 32, C_TEXT)
	eff.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(eff)
	cv.add_child(_center(_label("%d / %d" % [_bag_index + 1, bags.size()], 26, C_MUTED)))
	row.add_child(card)
	var next := _button("›", func():
		_bag_index = (_bag_index + 1) % bags.size()
		_open_run_setup(), C_MULT, 60)
	next.custom_minimum_size = Vector2(110, 230)
	row.add_child(next)
	v.add_child(row)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	h.add_child(_grow(_button("Back", _close_overlay, C_PANEL_2)))
	h.add_child(_grow(_button("Play", func():
		_close_overlay(false)
		Game.new_run(b["id"])
		_reset_round_ui()
		refresh(), C_CHIPS)))
	v.add_child(h)


func _open_stats() -> void:
	var p: Dictionary = Game.profile
	var v := _overlay_box("Stats", 760)
	for row in [["Runs", p["runs"]], ["Wins", p["wins"]], ["Best Ante", p["best_ante"]], ["Best line", _num(p["best_line"])]]:
		v.add_child(_kv(str(row[0]), str(row[1]), C_TEXT))
	v.add_child(_button("Back", _close_overlay, C_PANEL_2))


# ── Sidebar ─────────────────────────────────────────────────────────────────────

func _sidebar() -> Control:
	var run = Game.run
	var side := _panel(C_SIDE)
	side.custom_minimum_size = Vector2(SIDE_W, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	side.add_child(v)
	v.add_child(_blind_box())
	# Round score
	var rs := HBoxContainer.new()
	rs.add_theme_constant_override("separation", 10)
	var rl := _label("Round\nscore", 24, C_TEXT)
	rl.custom_minimum_size = Vector2(110, 0)
	rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rs.add_child(rl)
	var score_lbl := _label("", 46, C_TEXT)
	score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rs.add_child(_grow(_boxed(score_lbl, C_BLOCK)))
	v.add_child(_boxed(rs, C_PANEL, 8))
	_animate_score(score_lbl)
	v.add_child(_hand_box())
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(fill)
	# Buttons and counters
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var bcol := VBoxContainer.new()
	bcol.add_theme_constant_override("separation", 10)
	var info := _button("Run\ninfo", _open_run_info, C_MULT, 28)
	info.custom_minimum_size = Vector2(118, 150)
	bcol.add_child(info)
	var opts := _button("Options", _open_options, C_ORANGE, 26)
	opts.custom_minimum_size = Vector2(118, 110)
	bcol.add_child(opts)
	h.add_child(bcol)
	var g := VBoxContainer.new()
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("separation", 10)
	var in_round: bool = run.phase == "round"
	var r1 := HBoxContainer.new()
	r1.add_theme_constant_override("separation", 10)
	r1.add_child(_counter("Plays", str(run.plays_left) if in_round else "-", C_CHIPS))
	r1.add_child(_counter("Discards", str(run.discards_left) if in_round else "-", C_MULT))
	g.add_child(r1)
	var money := _label("$%d" % run.money, 52, C_MONEY)
	money.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	g.add_child(_boxed(money, C_PANEL))
	var r2 := HBoxContainer.new()
	r2.add_theme_constant_override("separation", 10)
	r2.add_child(_counter("Ante", "%d/%d" % [run.ante, run.WIN_ANTE], C_MONEY))
	var round_no: int = run.stats["rounds"] + (1 if in_round else 0)
	r2.add_child(_counter("Round", str(round_no), C_MONEY))
	g.add_child(r2)
	h.add_child(g)
	v.add_child(h)
	return side


func _blind_box() -> Control:
	var run = Game.run
	if run.phase in ["blind_select", "shop", "lost", "won"]:
		var msg: String = {"blind_select": "Choose your next Blind", "shop": "Shop: improve your run",
			"lost": "Run over", "won": "Victory"}[run.phase]
		var t := _label(msg, 32, C_TEXT)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var p := _boxed(t, C_PANEL_2)
		p.custom_minimum_size = Vector2(0, 250)
		return p
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	var col := _blind_color(run.blind)
	var name := _label(_blind_name(run.blind), 34, C_TEXT)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_boxed(name, col))
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 4)
	if run.blind == 2:
		var e := _para(Game.run_entry("bosses", run.boss_id)["effect"], 24, C_TEXT)
		e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(e)
	var req := VBoxContainer.new()
	req.add_child(_center(_label("Score at least", 22, C_TEXT)))
	req.add_child(_center(_label(_num(run.requirement), 50, C_MULT)))
	req.add_child(_center(_label("Reward: " + "$".repeat(run.reward_for(run.blind)), 24, C_MONEY)))
	body.add_child(_boxed(req, C_BLOCK))
	var bp := _boxed(body, col.darkened(0.55))
	bp.custom_minimum_size = Vector2(0, 190)
	v.add_child(bp)
	return v


func _hand_box() -> Control:
	var run = Game.run
	var title := ""
	var chips := "0"
	var mult := "0"
	var pv := _current_preview()
	if not pv.is_empty() and pv.get("ok", false) and pv.get("hit", false):
		var b: Dictionary = run.base_for(pv["pattern"], pv["form"])
		title = "%s + %s  lvl %d/%d" % [_hand_name("patterns", pv["pattern"]), _hand_name("forms", pv["form"]), b["pattern_level"], b["form_level"]]
		chips = _num(b["chips"])
		mult = _num(b["mult"])
	elif not last_result.is_empty() and run.phase == "round":
		title = _hand_name("patterns", last_result["pattern"]) + " + " + _hand_name("forms", last_result["form"]) if last_result.get("hit", false) else "Miss"
		chips = _num(last_result["chips"])
		mult = _num(last_result["mult"])
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	var t := _label(title, 28, C_TEXT)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.custom_minimum_size = Vector2(0, 44)
	t.clip_text = true
	v.add_child(t)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var cl := _label(chips, 46, C_TEXT)
	cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(_grow(_boxed(cl, C_CHIPS)))
	h.add_child(_label("×", 44, C_MULT))
	var ml := _label(mult, 46, C_TEXT)
	h.add_child(_grow(_boxed(ml, C_MULT)))
	v.add_child(h)
	return _boxed(v, C_BLOCK, 10)


func _counter(title: String, value: String, color: Color) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.add_child(_center(_label(title, 22, C_TEXT)))
	var val := _label(value, 40, color)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_boxed(val, C_BLOCK, 2))
	return _grow(_boxed(v, C_PANEL, 6))


func _animate_score(lbl: Label) -> void:
	var target := float(Game.run.score) if Game.run.phase in ["round", "cash_out", "lost", "won"] else 0.0
	if target < shown_score:
		shown_score = target
	lbl.text = _num(shown_score)
	if shown_score != target:
		var tw := lbl.create_tween()  # dies with the label when the screen is rebuilt
		tw.tween_method(func(v: float):
			shown_score = v
			if is_instance_valid(lbl):
				lbl.text = _num(v), shown_score, target, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


# ── Top row: Modifiers and consumables ──────────────────────────────────────────

func _top_row() -> Control:
	var run = Game.run
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	var in_shop: bool = run.phase == "shop"
	var mv := VBoxContainer.new()
	mv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mv.add_theme_constant_override("separation", 2)
	var mrow := HBoxContainer.new()
	mrow.alignment = BoxContainer.ALIGNMENT_CENTER
	mrow.add_theme_constant_override("separation", 10)
	mrow.custom_minimum_size = Vector2(0, TOP_H - 40)
	for i in run.modifiers.size():
		var m = run.modifiers[i]
		mrow.add_child(_item_card(m.data.get("name", m.id), _rarity_color(m.data.get("rarity", "common")), Vector2(150, TOP_H - 40), _on_modifier.bind(i, in_shop)))
	mv.add_child(_boxed(mrow, C_SIDE, 6))
	mv.add_child(_label("Modifiers %d/%d" % [run.modifiers.size(), run.params["mod_slots"]], 22, C_MUTED))
	h.add_child(mv)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 2)
	var crow := HBoxContainer.new()
	crow.alignment = BoxContainer.ALIGNMENT_CENTER
	crow.add_theme_constant_override("separation", 10)
	crow.custom_minimum_size = Vector2(330, TOP_H - 40)
	for i in run.consumables.size():
		var e: Dictionary = Game.run_entry("celestials", run.consumables[i]["id"])
		crow.add_child(_item_card(e.get("name", "?"), C_CHIPS.darkened(0.2), Vector2(150, TOP_H - 40), _on_consumable.bind(i)))
	cv.add_child(_boxed(crow, C_SIDE, 6))
	var cl := _label("%d/%d" % [run.consumables.size(), run.params["consumable_slots"]], 22, C_MUTED)
	cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cv.add_child(cl)
	h.add_child(cv)
	return h


func _item_card(title: String, color: Color, size: Vector2, cb: Callable) -> Control:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = size
	b.text = title
	b.autowrap_mode = TextServer.AUTOWRAP_WORD
	b.clip_text = true
	_style_button(b, C_PANEL_2, 21, C_TEXT, color)
	b.pressed.connect(cb)
	return b


func _on_modifier(i: int, in_shop: bool) -> void:
	var run = Game.run
	var m = run.modifiers[i]
	var text := "%s  ·  %s\n%s" % [m.data["name"], m.data.get("rarity", "").capitalize(), m.data["effect"]]
	if in_shop:
		_confirm(text, "Sell $%d" % run.sell_value(m), func(): _act(run.sell_modifier(i)),
			"Move left" if i > 0 else "", func():
				run.move_modifier(i, i - 1)
				_act({"ok": true}))
	else:
		_confirm(text, "", Callable())


func _on_consumable(i: int) -> void:
	var run = Game.run
	var e: Dictionary = Game.run_entry("celestials", run.consumables[i]["id"])
	_confirm("%s  ·  %s\n%s" % [e["name"], e.get("kind", ""), e["effect"]], "Use", func():
		var r: Dictionary = run.use_consumable(i)
		if r.get("ok", false):
			toast(e["effect"])
		_act(r))


# ── Blind select ────────────────────────────────────────────────────────────────

func _blind_select(main: VBoxContainer) -> void:
	var run = Game.run
	var h := HBoxContainer.new()
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_theme_constant_override("separation", 24)
	for b in 3:
		var current: bool = b == run.blind
		var col := _blind_color(b)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 14)
		var state := "Select" if current else ("Defeated" if b < run.blind else "Upcoming")
		var sb := _button(state, func():
			_reset_round_ui()
			_act(run.start_blind()), C_ORANGE if current else C_PANEL_2, 34)
		sb.disabled = not current
		v.add_child(sb)
		var name := _label(_blind_name(b), 36, C_TEXT)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(_boxed(name, col))
		var effect: String = "" if b < 2 else Game.run_entry("bosses", run.boss_id)["effect"]
		var e := _para(effect, 26, C_TEXT)
		e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		e.custom_minimum_size = Vector2(0, 110)
		v.add_child(e)
		var req := VBoxContainer.new()
		req.add_child(_center(_label("Score at least", 24, C_TEXT)))
		req.add_child(_center(_label(_num(run.requirement_for(run.ante, b)), 54, C_MULT)))
		req.add_child(_center(_label("Reward: " + "$".repeat(run.reward_for(b)), 28, C_MONEY)))
		v.add_child(_boxed(req, C_BLOCK))
		var p := _panel(col.darkened(0.55) if current else C_PANEL.darkened(0.2))
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.add_child(v)
		if not current:
			p.modulate = Color(1, 1, 1, 0.6)
		h.add_child(p)
	main.add_child(h)


# ── Round ───────────────────────────────────────────────────────────────────────

func _reset_round_ui() -> void:
	sel_line = -1
	placement = {}
	ops = []
	discard_mode = false
	discard_sel = []
	last_result = {}
	shown_score = 0.0


func _current_preview() -> Dictionary:
	var run = Game.run
	if run.phase != "round" or sel_line < 0:
		return {}
	var pv: Dictionary = run.preview(sel_line, placement, ops)
	return pv if pv.has("tiles") else {}


func _round(main: VBoxContainer) -> void:
	var mid := HBoxContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 16)
	mid.add_child(_grid_view())
	mid.add_child(_line_panel())
	main.add_child(mid)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 16)
	bottom.add_child(_grow(_hand_view()))
	bottom.add_child(_deck_view())
	main.add_child(bottom)


func _grid_view() -> Control:
	var run = Game.run
	var g = run.grid
	var n: int = g.size + 1
	var avail := 1080.0 - 32.0 - TOP_H - 12.0 - 160.0 - 24.0
	var cell := int(min(104.0, (avail - 5.0 * (n - 1)) / n))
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
			var col := C_CELL
			var text := ""
			var tcol := C_INK
			if g.tiles.has(c):
				text = str(int(g.tiles[c]["value"]))
				col = C_CELL_LOCK
			elif placement.has(c):
				text = str(int(run.tiles[placement[c]]["value"]))
				tcol = C_CHIPS.darkened(0.3)
			if sel_cells.has(c):
				col = C_CELL_SEL if not g.tiles.has(c) else C_CELL_SEL.darkened(0.2)
			_style_button(b, col, int(cell * 0.55), tcol)
			b.text = text
			b.pressed.connect(_on_cell.bind(c))
			gc.add_child(b)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_child(gc)
	return center


func _clue_cell(c: Vector2i, cell: int) -> Control:
	var g = Game.run.grid
	var p := Button.new()
	p.focus_mode = Control.FOCUS_NONE
	p.custom_minimum_size = Vector2(cell, cell)
	_style_button(p, C_BLOCK, 10, C_TEXT)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	var mine: Array = []
	for i in g.lines.size():
		var l: Dictionary = g.lines[i]
		if l["clue"] == c:
			mine.append(i)
			var arrow := "→" if l["dir"] == "across" else "↓"
			var col := C_GOOD if l["done"] else (C_CELL_SEL if i == sel_line else C_TEXT)
			var lb := _label("%s%d" % [arrow, l["target"]], int(cell * (0.27 if l["target"] >= 100 else 0.32)), col)
			lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(lb)
	if mine.is_empty():
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	else:
		p.pressed.connect(func():
			if discard_mode:
				return
			var open: Array = mine.filter(func(i): return g.is_open(i))
			if open.is_empty():
				return
			var k := open.find(sel_line)
			_select_line(open[(k + 1) % open.size()])
			refresh())
	return p


func _on_cell(c: Vector2i) -> void:
	var g = Game.run.grid
	if discard_mode:
		return
	if placement.has(c):
		placement.erase(c)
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
	placement = {}
	var allowed: Array = OPS.filter(func(o): return not Game.run.rules["banned_ops"].has(o))
	ops = []
	for k in Game.run.grid.lines[i]["cells"].size() - 1:
		ops.append(allowed[0])
	discard_mode = false


## Right of the grid: the line being built (tiles and tappable operators), its status, and the actions.
func _line_panel() -> Control:
	var run = Game.run
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(560, 0)
	v.add_theme_constant_override("separation", 14)
	var p := _panel(C_PANEL)
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var pv := VBoxContainer.new()
	pv.alignment = BoxContainer.ALIGNMENT_CENTER
	pv.add_theme_constant_override("separation", 16)
	p.add_child(pv)
	if discard_mode:
		pv.add_child(_para("Tap up to %d tiles in your hand to discard them." % run.MAX_DISCARD, 30, C_TEXT))
	elif sel_line < 0:
		var msg := "Tap a cell or a clue to choose a line, then tap tiles in your hand to fill it."
		if not last_result.is_empty():
			msg = _result_text(last_result) + "\n\n" + msg
		pv.add_child(_para(msg, 28, C_TEXT))
	else:
		var g = run.grid
		var line: Dictionary = g.lines[sel_line]
		var cells: Array = line["cells"]
		pv.add_child(_center(_label(("Across" if line["dir"] == "across" else "Down") + "  ·  target %d" % line["target"], 26, C_MUTED)))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		for i in cells.size():
			var c: Vector2i = cells[i]
			var t := "_"
			if g.tiles.has(c):
				t = str(int(g.tiles[c]["value"]))
			elif placement.has(c):
				t = str(int(run.tiles[placement[c]]["value"]))
			row.add_child(_label(t, 50, C_TEXT))
			if i < cells.size() - 1:
				var ob := _button(OP_TEXT[ops[i]], _cycle_op.bind(i), C_PANEL_2, 44)
				ob.custom_minimum_size = Vector2(76, 88)
				row.add_child(ob)
		row.add_child(_label("= %d" % line["target"], 50, C_MONEY))
		pv.add_child(row)
		var pr := _current_preview()
		var status := ""
		var good := false
		if pr.is_empty():
			status = "Fill %d more cell(s)" % (cells.size() - g.locked_in(sel_line).size() - placement.size())
		elif pr.get("banned", false):
			status = "Uses a forbidden operator"
		elif not pr["ok"]:
			status = "Invalid: %s. Playing it is a Miss." % pr.get("error", "")
		elif pr["hit"]:
			status = "✓ %d" % pr["value"]
			good = true
		else:
			status = "%d ≠ %d. Playing it is a Miss (tile chips × 1)." % [pr["value"], line["target"]]
		var st := _para(status, 28, C_GOOD if good else C_MUTED)
		st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pv.add_child(st)
	v.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	if discard_mode:
		h.add_child(_grow(_button("Cancel", func():
			discard_mode = false
			discard_sel = []
			refresh(), C_PANEL_2)))
		h.add_child(_grow(_button("Discard %d" % discard_sel.size(), func():
			var sel := discard_sel.duplicate()
			discard_mode = false
			discard_sel = []
			_act(run.discard(sel)), C_MULT)))
	else:
		h.add_child(_grow(_button("Play line", _on_play, C_CHIPS)))
		h.add_child(_grow(_button("Clear", func():
			placement = {}
			refresh(), C_PANEL_2)))
		h.add_child(_grow(_button("Discard", func():
			if run.discards_left <= 0:
				toast("No discards left")
				return
			discard_mode = true
			placement = {}
			refresh(), C_MULT)))
	v.add_child(h)
	return v


func _cycle_op(i: int) -> void:
	var allowed: Array = OPS.filter(func(o): return not Game.run.rules["banned_ops"].has(o))
	var k := allowed.find(ops[i])
	ops[i] = allowed[(k + 1) % allowed.size()]
	refresh()


func _hand_view() -> Control:
	var run = Game.run
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 10)
	h.custom_minimum_size = Vector2(0, 150)
	var sorted: Array = run.hand.duplicate()
	sorted.sort_custom(func(a, b): return run.tiles[a]["value"] < run.tiles[b]["value"])
	for u in sorted:
		var t: Dictionary = run.tiles[u]
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(108, 140)
		b.text = str(int(t["value"]))
		var used := placement.values().has(u)
		var col := C_CELL
		if discard_mode and discard_sel.has(u):
			col = C_MULT
		elif used:
			col = C_PANEL_2
		var edge := Color.TRANSPARENT
		if t.has("coating") or t.has("finish") or t.has("mark"):
			edge = C_MONEY
		_style_button(b, col, 64, C_INK if not used else C_MUTED, edge)
		b.pressed.connect(_on_hand.bind(u))
		h.add_child(b)
	return _boxed(h, C_SIDE, 5)


func _deck_view() -> Control:
	var run = Game.run
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.custom_minimum_size = Vector2(130, 150)
	v.add_child(_center(_label("Bag", 24, C_MUTED)))
	v.add_child(_center(_label("%d/%d" % [run.draw_pile.size(), run.tiles.size()], 36, C_TEXT)))
	return _boxed(v, C_PANEL_2)


func _on_hand(u: int) -> void:
	if discard_mode:
		if discard_sel.has(u):
			discard_sel.erase(u)
		elif discard_sel.size() < Game.run.MAX_DISCARD:
			discard_sel.append(u)
		refresh()
		return
	if placement.values().has(u):
		for c in placement:
			if placement[c] == u:
				placement.erase(c)
				break
		refresh()
		return
	if sel_line < 0:
		toast("Tap a grid cell first")
		return
	var g = Game.run.grid
	for c in g.lines[sel_line]["cells"]:
		if not g.tiles.has(c) and not placement.has(c):
			placement[c] = u
			refresh()
			return
	toast("This line is full")


func _on_play() -> void:
	if sel_line < 0:
		toast("Choose a line first")
		return
	var r: Dictionary = Game.run.play(sel_line, placement, ops)
	if r.get("ok", false):
		last_result = r
		sel_line = -1
		placement = {}
	_act(r)


func _result_text(r: Dictionary) -> String:
	if not r.get("hit", false):
		return "Miss: %d tile chips × 1 = %s" % [r["chips"], _num(r["score"])]
	var s := "%s + %s: %s × %s = %s" % [_hand_name("patterns", r["pattern"]), _hand_name("forms", r["form"]),
		_num(r["chips"]), _num(r["mult"]), _num(r["score"])]
	if r.get("dollars", 0) != 0:
		s += "  ·  $%d" % r["dollars"]
	if r.get("completion", false):
		s += "\nGrid complete: +$3 and +1 Play"
	if r.has("level_down"):
		s += "\n%s lost a level" % _hand_name("patterns", r["level_down"])
	return s


# ── Cash out and shop ───────────────────────────────────────────────────────────

func _cash_out(main: VBoxContainer) -> void:
	var run = Game.run
	var p := _panel(C_PANEL)
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	v.add_child(_button("Cash out: $%d" % run.last_cash_out["total"], func(): _act(run.cash_out()), C_ORANGE, 44))
	v.add_child(_center(_label("%s defeated" % _blind_name(run.blind), 40, C_GOOD)))
	if not last_result.is_empty():
		var lr := _para("Last line: " + _result_text(last_result), 26, C_MUTED)
		lr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(lr)
	for row in run.last_cash_out["rows"]:
		v.add_child(_kv(row["label"], "$%d" % row["dollars"], C_MONEY))
	main.add_child(p)


func _shop(main: VBoxContainer) -> void:
	var run = Game.run
	var p := _panel(C_PANEL)
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	p.add_child(h)
	var bcol := VBoxContainer.new()
	bcol.add_theme_constant_override("separation", 16)
	var nx := _button("Next\nround", func(): _act(run.leave_shop()), C_MULT, 36)
	nx.custom_minimum_size = Vector2(230, 220)
	bcol.add_child(nx)
	var rr := _button("Reroll\n$%d" % run.shop["reroll_cost"], func(): _act(run.reroll()), C_GOOD, 36)
	rr.custom_minimum_size = Vector2(230, 180)
	bcol.add_child(rr)
	h.add_child(bcol)
	var items := HBoxContainer.new()
	items.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	items.alignment = BoxContainer.ALIGNMENT_CENTER
	items.add_theme_constant_override("separation", 20)
	for i in run.shop["items"].size():
		var it: Dictionary = run.shop["items"][i]
		var kind := "modifiers" if it["kind"] == "modifier" else "celestials"
		var e: Dictionary = Game.run_entry(kind, it["id"])
		var col := _rarity_color(e.get("rarity", "")) if kind == "modifiers" else C_CHIPS
		var v := VBoxContainer.new()
		v.custom_minimum_size = Vector2(300, 0)
		v.add_theme_constant_override("separation", 10)
		var price := _label("$%d" % it["cost"], 36, C_MONEY)
		price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(_boxed(price, C_BLOCK, 4))
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 8)
		cv.add_child(_center(_label(e["name"], 32, C_TEXT)))
		var sub: String = e.get("rarity", "").capitalize() if kind == "modifiers" else e.get("kind", "")
		cv.add_child(_center(_label(sub, 22, col)))
		var d := _para(e["effect"], 26, C_TEXT)
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(d)
		var card := _boxed(cv, C_PANEL_2, 14, col)
		card.custom_minimum_size = Vector2(0, 300)
		v.add_child(card)
		var buy := _button("Sold" if it["sold"] else "Buy", func(): _act(run.buy(i)), C_PANEL_2 if it["sold"] else C_CHIPS, 32)
		buy.disabled = it["sold"]
		v.add_child(buy)
		items.add_child(v)
	h.add_child(items)
	main.add_child(p)
	main.add_child(_label("Tap a Modifier above to sell or reorder it.", 24, C_MUTED))


# ── End of run ──────────────────────────────────────────────────────────────────

func _end_panel(main: VBoxContainer, victory: bool) -> void:
	var run = Game.run
	var p := _panel(C_PANEL)
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 20)
	p.add_child(v)
	v.add_child(_center(_label("Q.E.D." if victory else "Run over", 110, C_GOOD if victory else C_MULT)))
	for row in [["Reached Ante", str(run.ante)], ["Lines played", str(run.stats["lines"])],
			["Best line", _num(run.stats["best_line"])], ["Bag", Game.run_entry("bags", run.bag_id).get("name", run.bag_id)], ["Seed", run.seed_text]]:
		v.add_child(_kv(row[0], row[1], C_TEXT))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	if victory:
		h.add_child(_grow(_button("Endless mode", func():
			run.continue_endless()
			_act({"ok": true}), C_GOOD)))
	h.add_child(_grow(_button("New run", func():
		Game.run = null
		refresh()
		_open_run_setup(), C_CHIPS)))
	h.add_child(_grow(_button("Main menu", func():
		Game.run = null
		refresh(), C_PANEL_2)))
	v.add_child(h)
	main.add_child(p)


# ── Overlays ────────────────────────────────────────────────────────────────────

func _overlay_box(title: String, width: int) -> VBoxContainer:
	_close_overlay(false)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay = dim
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var p := _panel(C_SIDE)
	p.custom_minimum_size = Vector2(width, 0)
	center.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	p.add_child(v)
	if title != "":
		v.add_child(_center(_label(title, 44, C_TEXT)))
	add_child(overlay)
	return v


func _close_overlay(do_refresh := true) -> void:
	if overlay:
		overlay.queue_free()
		overlay = null
	if do_refresh:
		refresh()


func _open_options() -> void:
	var v := _overlay_box("Options", 700)
	v.add_child(_center(_label("Seed %s" % Game.run.seed_text, 30, C_MUTED)))
	v.add_child(_button("Resume", _close_overlay, C_CHIPS))
	v.add_child(_button("Save and quit to menu", func():
		Game.save()
		Game.run = null
		_close_overlay(), C_PANEL_2))


## Run info: the level, Chips and Mult of every Pattern and Form, plus the Boss of this Ante.
func _open_run_info() -> void:
	var run = Game.run
	var v := _overlay_box("Run info", 1500)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 30)
	for kind in ["patterns", "forms"]:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 4)
		col.add_child(_label(kind.capitalize(), 30, C_MUTED))
		var prefix: String = "pattern:" if kind == "patterns" else "form:"
		for e in Game.catalog[kind]:
			var lv: int = run.levels.get(prefix + e["id"], 1)
			if e.get("secret", false) and lv == 1:
				continue
			var b: Dictionary = run.scoring.levelled(e, lv)
			var r := HBoxContainer.new()
			r.add_theme_constant_override("separation", 10)
			var ln := _label("lvl %d" % lv, 24, C_MONEY)
			ln.custom_minimum_size = Vector2(90, 0)
			r.add_child(ln)
			r.add_child(_grow(_label(e["name"], 24, C_TEXT)))
			var c := _label(str(b["chips"]), 24, C_CHIPS)
			c.custom_minimum_size = Vector2(70, 0)
			c.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			r.add_child(c)
			r.add_child(_label("×", 24, C_MUTED))
			var m := _label(str(b["mult"]), 24, C_MULT)
			m.custom_minimum_size = Vector2(50, 0)
			r.add_child(m)
			col.add_child(r)
		h.add_child(col)
	v.add_child(h)
	var boss: Dictionary = Game.run_entry("bosses", run.boss_id)
	v.add_child(_para("Boss this Ante: %s. %s" % [boss.get("name", ""), boss.get("effect", "")], 26, C_MULT.lightened(0.3)))
	v.add_child(_button("Back", _close_overlay, C_PANEL_2))


func _confirm(text: String, ok_text: String, on_ok: Callable, alt_text := "", on_alt := Callable()) -> void:
	var v := _overlay_box("", 900)
	v.add_child(_para(text, 32, C_TEXT))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	v.add_child(h)
	h.add_child(_grow(_button("Back" if ok_text == "" else "Cancel", _close_overlay, C_PANEL_2)))
	if alt_text != "":
		h.add_child(_grow(_button(alt_text, func():
			_close_overlay(false)
			on_alt.call(), C_CHIPS)))
	if ok_text != "":
		h.add_child(_grow(_button(ok_text, func():
			_close_overlay(false)
			on_ok.call(), C_MULT)))


# ── Widgets ─────────────────────────────────────────────────────────────────────

func _blind_name(b: int) -> String:
	return ["Small Blind", "Big Blind", Game.run_entry("bosses", Game.run.boss_id).get("name", "Boss")][b]


func _blind_color(b: int) -> Color:
	return [C_CHIPS, C_MONEY.darkened(0.15), C_MULT][b]


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


## A label that wraps to its container width (only inside a VBox or a sized panel).
func _para(text: String, size: int, color: Color) -> Label:
	var l := _label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _kv(k: String, val: String, color: Color) -> Control:
	var h := HBoxContainer.new()
	h.add_child(_grow(_label(k, 32, C_TEXT)))
	h.add_child(_label(val, 32, color))
	return h


func _button(text: String, cb: Callable, color: Color, size := 34) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 88)  # above the 48 dp touch minimum on phones
	_style_button(b, color, size, C_TEXT if color.get_luminance() < 0.6 else C_INK)
	b.pressed.connect(cb)
	return b


func _style_button(b: Button, color: Color, size: int, text_color: Color, edge := Color.TRANSPARENT) -> void:
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = color.darkened(0.15) if state == "pressed" else (color.darkened(0.35) if state == "disabled" else color)
		sb.set_corner_radius_all(12)
		sb.content_margin_left = 8
		sb.content_margin_right = 8
		sb.shadow_color = Color(0, 0, 0, 0.35)
		sb.shadow_offset = Vector2(0, 4) if state != "pressed" else Vector2.ZERO
		sb.shadow_size = 1
		if edge.a > 0:
			sb.set_border_width_all(4)
			sb.border_color = edge
		b.add_theme_stylebox_override(state, sb)
	b.add_theme_font_size_override("font_size", size)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		b.add_theme_color_override(k, text_color)


func _panel(color: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(16)
	sb.set_content_margin_all(18)
	p.add_theme_stylebox_override("panel", sb)
	return p


## A child inside a small rounded box.
func _boxed(c: Control, color: Color, margin := 10, edge := Color.TRANSPARENT) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(margin)
	if edge.a > 0:
		sb.set_border_width_all(4)
		sb.border_color = edge
	p.add_theme_stylebox_override("panel", sb)
	p.add_child(c)
	return p


func _padded(c: Control, color: Color) -> Control:
	return _boxed(c, color, 20)


func _center(c: Control) -> Control:
	var cc := CenterContainer.new()
	cc.add_child(c)
	return cc


func _grow(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c


func _spacer(h: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c


func _rarity_color(r: String) -> Color:
	return {"common": C_CHIPS, "uncommon": C_GOOD, "rare": C_MULT, "legendary": Color("a36fd6")}.get(r, C_PANEL_2)


func _hand_name(kind: String, id: String) -> String:
	return Game.run_entry(kind, id).get("name", id)


func _num(v) -> String:
	var n := int(round(float(v)))
	var s := str(abs(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out
