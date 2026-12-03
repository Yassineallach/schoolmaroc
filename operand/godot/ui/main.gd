## The whole UI, built in code from the run state. Each screen is rebuilt after every action
## (a few dozen nodes, cheap), so the screen always matches core/run.gd exactly.
## Touch-first: tap a cell to pick a line, tap hand tiles to fill it, tap an operator to cycle.
extends Control

const OP_TEXT := {"+": "+", "-": "−", "*": "×", "/": "÷"}
const OPS := ["+", "-", "*", "/"]

const C_BG := Color("1b2230")
const C_PANEL := Color("273142")
const C_PANEL_2 := Color("323e52")
const C_TEXT := Color("eef2f7")
const C_MUTED := Color("9aa7ba")
const C_CHIPS := Color("3d8fe0")
const C_MULT := Color("e5564e")
const C_MONEY := Color("e8b64c")
const C_GOOD := Color("4fbf8a")
const C_CELL := Color("e9edf3")
const C_CELL_SEL := Color("ffe9a8")
const C_CELL_LOCK := Color("b9c4d4")
const C_BLOCK := Color("10151f")

var screen: VBoxContainer
var menu_overlay: Control = null
var toast_label: Label

# Round UI state (not saved: provisional placement is cancelled on reload)
var sel_line := -1
var placement := {}            # Vector2i → uid
var ops: Array = []
var discard_mode := false
var discard_sel: Array = []
var last_result := {}
var info_text := ""
var shown_score := 0.0


func _ready() -> void:
	get_tree().set_auto_accept_quit(false)
	var bg := ColorRect.new()
	bg.color = C_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	margin.add_theme_constant_override("margin_top", 56)
	margin.add_theme_constant_override("margin_bottom", 40)
	add_child(margin)
	screen = VBoxContainer.new()
	screen.add_theme_constant_override("separation", 18)
	margin.add_child(screen)
	toast_label = _label("", 34, C_TEXT)
	toast_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	toast_label.position.y -= 260
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(toast_label)
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if Game.run and Game.run.phase not in ["lost", "won"]:
			Game.save()
		if Game.run == null or menu_overlay != null:
			if what == NOTIFICATION_WM_CLOSE_REQUEST:
				get_tree().quit()
			elif menu_overlay:
				_close_menu()
		else:
			_open_menu()


# ── Screen routing ──────────────────────────────────────────────────────────────

func refresh() -> void:
	for c in screen.get_children():
		c.queue_free()
	var run = Game.run
	if run == null:
		_main_menu()
		return
	match run.phase:
		"blind_select": _blind_select()
		"round": _round()
		"cash_out": _cash_out()
		"shop": _shop()
		"lost": _end_screen(false)
		"won": _end_screen(true)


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

var _bag_choice := "draft"

func _main_menu() -> void:
	screen.add_child(_spacer(140))
	var title := _label("OPERAND", 120, C_TEXT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	screen.add_child(title)
	var sub := _label("A mathematical roguelike", 38, C_MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	screen.add_child(sub)
	screen.add_child(_spacer(80))
	if Game.has_saved_run():
		screen.add_child(_button("Continue", func():
			if Game.load_run():
				_reset_round_ui()
				refresh()
			else:
				toast("Saved run could not be read"), C_GOOD))
	screen.add_child(_label("Bag", 36, C_MUTED))
	var bags := GridContainer.new()
	bags.columns = 2
	bags.add_theme_constant_override("h_separation", 14)
	bags.add_theme_constant_override("v_separation", 14)
	for b in Game.catalog["bags"]:
		if not ResourceLoader.exists("res://content/bags/%s.gd" % b["id"]):
			continue
		var chosen: bool = b["id"] == _bag_choice
		var btn := _button(b["name"], func():
			_bag_choice = b["id"]
			refresh(), C_CHIPS if chosen else C_PANEL_2, 34)
		btn.custom_minimum_size = Vector2(500, 84)
		bags.add_child(btn)
	screen.add_child(bags)
	var desc := _para(Game.run_entry("bags", _bag_choice)["effect"], 34, C_TEXT)
	screen.add_child(desc)
	screen.add_child(_spacer(20))
	screen.add_child(_button("New Run", func():
		Game.new_run(_bag_choice)
		_reset_round_ui()
		refresh(), C_MULT))
	var p: Dictionary = Game.profile
	screen.add_child(_para("Runs %d · Wins %d · Best Ante %d · Best line %s" % [p["runs"], p["wins"], p["best_ante"], _num(p["best_line"])], 30, C_MUTED))


# ── Blind select ────────────────────────────────────────────────────────────────

func _blind_select() -> void:
	var run = Game.run
	screen.add_child(_hud_top())
	screen.add_child(_label("Ante %d" % run.ante, 64, C_TEXT))
	for b in 3:
		var p := _panel(C_PANEL if b == run.blind else C_BG.lightened(0.04))
		var v := VBoxContainer.new()
		p.add_child(v)
		var name: String = ["Small Blind", "Big Blind", Game.run_entry("bosses", run.boss_id)["name"]][b]
		var state := "Current" if b == run.blind else ("Done" if b < run.blind else "Upcoming")
		v.add_child(_label("%s  ·  %s" % [name, state], 42, C_TEXT if b == run.blind else C_MUTED))
		v.add_child(_label("Score at least %s   ·   Reward $%d" % [_num(run.requirement_for(run.ante, b)), run.reward_for(b)], 34, C_MONEY))
		if b == 2:
			v.add_child(_para(Game.run_entry("bosses", run.boss_id)["effect"], 32, C_MULT.lightened(0.3)))
		screen.add_child(p)
	screen.add_child(_spacer(20))
	screen.add_child(_button("Play %s" % ["Small Blind", "Big Blind", "Boss Blind"][run.blind], func():
		_reset_round_ui()
		_act(run.start_blind()), C_MULT))
	screen.add_child(_modifier_row(false))


# ── Round ───────────────────────────────────────────────────────────────────────

func _reset_round_ui() -> void:
	sel_line = -1
	placement = {}
	ops = []
	discard_mode = false
	discard_sel = []
	last_result = {}
	info_text = ""
	shown_score = Game.run.score if Game.run else 0


func _round() -> void:
	var run = Game.run
	screen.add_child(_hud_top())
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 16)
	var score_lbl := _label("", 52, C_TEXT)
	score_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(score_lbl)
	bar.add_child(_label("/ %s" % _num(run.requirement), 40, C_MUTED))
	screen.add_child(bar)
	_animate_score(score_lbl)
	if run.blind == 2:
		var boss: Dictionary = Game.run_entry("bosses", run.boss_id)
		screen.add_child(_para("%s: %s" % [boss["name"], boss["effect"]], 30, C_MULT.lightened(0.3)))
	screen.add_child(_modifier_row(false))
	screen.add_child(_grid_view())
	screen.add_child(_readout())
	screen.add_child(_hand_view())
	screen.add_child(_round_buttons())
	if info_text != "":
		screen.add_child(_para(info_text, 30, C_MUTED))


func _animate_score(lbl: Label) -> void:
	var target := float(Game.run.score)
	lbl.text = "Score " + _num(shown_score)
	if shown_score != target:
		var tw := create_tween()
		tw.tween_method(func(v: float):
			shown_score = v
			if is_instance_valid(lbl):
				lbl.text = "Score " + _num(v), shown_score, target, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _hud_top() -> Control:
	var run = Game.run
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 24)
	h.add_child(_chip("$%d" % run.money, C_MONEY))
	h.add_child(_chip("Ante %d/%d" % [run.ante, run.WIN_ANTE], C_PANEL_2))
	if run.phase == "round":
		h.add_child(_chip("Plays %d" % run.plays_left, C_CHIPS))
		h.add_child(_chip("Discards %d" % run.discards_left, C_MULT))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(sp)
	var menu := _button("≡", _open_menu, C_PANEL_2, 44)
	menu.custom_minimum_size = Vector2(96, 72)
	h.add_child(menu)
	return h


func _grid_view() -> Control:
	var run = Game.run
	var g = run.grid
	var n: int = g.size + 1
	var cell := int(min(128.0, (1080.0 - 56.0 - 6.0 * n) / n))
	var gc := GridContainer.new()
	gc.columns = n
	gc.add_theme_constant_override("h_separation", 6)
	gc.add_theme_constant_override("v_separation", 6)
	var sel_cells: Array = g.lines[sel_line]["cells"] if sel_line >= 0 else []
	for y in n:
		for x in n:
			var c := Vector2i(x, y)
			if g.is_block(c):
				gc.add_child(_clue_cell(c, cell))
			else:
				var b := Button.new()
				b.custom_minimum_size = Vector2(cell, cell)
				b.focus_mode = Control.FOCUS_NONE
				var col := C_CELL
				var text := ""
				var tcol := Color("1b2230")
				if g.tiles.has(c):
					text = str(int(g.tiles[c]["value"]))
					col = C_CELL_LOCK
				elif placement.has(c):
					text = str(int(run.tiles[placement[c]]["value"]))
					tcol = C_CHIPS.darkened(0.3)
				if sel_cells.has(c):
					col = C_CELL_SEL if not g.tiles.has(c) else C_CELL_SEL.darkened(0.2)
				_style_button(b, col, int(cell * 0.5), tcol)
				b.text = text
				b.pressed.connect(_on_cell.bind(c))
				gc.add_child(b)
	var center := CenterContainer.new()
	center.add_child(gc)
	return center


func _clue_cell(c: Vector2i, cell: int) -> Control:
	var g = Game.run.grid
	var p := Panel.new()
	p.custom_minimum_size = Vector2(cell, cell)
	var sb := StyleBoxFlat.new()
	sb.bg_color = C_BLOCK
	sb.set_corner_radius_all(8)
	p.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	p.add_child(v)
	for i in g.lines.size():
		var l: Dictionary = g.lines[i]
		if l["clue"] == c:
			var arrow := "→" if l["dir"] == "across" else "↓"
			var col := C_GOOD if l["done"] else (C_CELL_SEL if i == sel_line else C_TEXT)
			var lb := _label("%s%d" % [arrow, l["target"]], int(cell * (0.26 if l["target"] >= 100 else 0.3)), col)
			lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(lb)
	return p


func _on_cell(c: Vector2i) -> void:
	var g = Game.run.grid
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


func _readout() -> Control:
	var run = Game.run
	var p := _panel(C_PANEL)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	if sel_line < 0:
		var msg := "Tap a cell to choose a line, then tap tiles to fill it."
		if not last_result.is_empty():
			msg = _result_text(last_result)
		v.add_child(_para(msg, 34, C_TEXT))
		return p
	var g = run.grid
	var line: Dictionary = g.lines[sel_line]
	var cells: Array = line["cells"]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in cells.size():
		var c: Vector2i = cells[i]
		var t := "_"
		if g.tiles.has(c):
			t = str(int(g.tiles[c]["value"]))
		elif placement.has(c):
			t = str(int(run.tiles[placement[c]]["value"]))
		row.add_child(_label(t, 56, C_TEXT))
		if i < cells.size() - 1:
			var ob := _button(OP_TEXT[ops[i]], _cycle_op.bind(i), C_MULT if run.rules["banned_ops"].has(ops[i]) else C_PANEL_2, 52)
			ob.custom_minimum_size = Vector2(96, 96)
			row.add_child(ob)
	row.add_child(_label("= %d" % line["target"], 56, C_MONEY))
	v.add_child(row)
	var pv: Dictionary = run.preview(sel_line, placement, ops)
	if pv.has("tiles"):
		var status := ""
		if pv.get("banned", false):
			status = "Uses a forbidden operator"
		elif not pv["ok"]:
			status = "Invalid: %s  ·  submitting is a Miss" % pv.get("error", "")
		elif pv["hit"]:
			status = "✓ %d  ·  %s + %s" % [pv["value"], _hand_name("patterns", pv["pattern"]), _hand_name("forms", pv["form"])]
		else:
			status = "%d ≠ %d  ·  submitting is a Miss (tile chips ×1)" % [pv["value"], line["target"]]
		v.add_child(_para(status, 32, C_GOOD if pv.get("hit", false) and not pv.get("banned", false) else C_MUTED))
	else:
		v.add_child(_label("Fill %d more cell(s)" % (cells.size() - g.locked_in(sel_line).size() - placement.size()), 32, C_MUTED))
	return p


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
	var sorted: Array = run.hand.duplicate()
	sorted.sort_custom(func(a, b): return run.tiles[a]["value"] < run.tiles[b]["value"])
	var w := int(min(118.0, (1080.0 - 56.0 - 10.0 * sorted.size()) / max(sorted.size(), 1)))
	for u in sorted:
		var t: Dictionary = run.tiles[u]
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(w, w * 1.25)
		b.text = str(int(t["value"]))
		var used := placement.values().has(u)
		var col := C_CELL
		if discard_mode and discard_sel.has(u):
			col = C_MULT
		elif used:
			col = C_PANEL_2
		_style_button(b, col, int(w * 0.55), Color("1b2230") if not used else C_MUTED)
		b.pressed.connect(_on_hand.bind(u))
		h.add_child(b)
	return h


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


func _round_buttons() -> Control:
	var run = Game.run
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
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
		return h
	h.add_child(_grow(_button("Discard", func():
		if run.discards_left <= 0:
			toast("No discards left")
			return
		discard_mode = true
		placement = {}
		refresh(), C_MULT)))
	h.add_child(_grow(_button("Clear", func():
		placement = {}
		refresh(), C_PANEL_2)))
	h.add_child(_grow(_button("Play", _on_play, C_CHIPS)))
	return h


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
	var s := "%s + %s: %s Chips × %s Mult = %s" % [_hand_name("patterns", r["pattern"]), _hand_name("forms", r["form"]),
		_num(r["chips"]), _num(r["mult"]), _num(r["score"])]
	if r.get("dollars", 0) != 0:
		s += "  ·  $%d" % r["dollars"]
	if r.get("completion", false):
		s += "\nGrid complete: +$3 and +1 Play"
	if r.has("level_down"):
		s += "\n%s lost a level" % _hand_name("patterns", r["level_down"])
	return s


# ── Modifiers and consumables ───────────────────────────────────────────────────

func _modifier_row(in_shop: bool) -> Control:
	var run = Game.run
	var v := VBoxContainer.new()
	v.add_child(_label("Modifiers %d/%d" % [run.modifiers.size(), run.params["mod_slots"]], 30, C_MUTED))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	for i in run.modifiers.size():
		var m = run.modifiers[i]
		var b := _button(m.data.get("name", m.id), _on_modifier.bind(i, in_shop), _rarity_color(m.data.get("rarity", "common")), 26)
		b.custom_minimum_size = Vector2(190, 90)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		h.add_child(b)
	v.add_child(h)
	if not run.consumables.is_empty():
		var hc := HBoxContainer.new()
		hc.add_theme_constant_override("separation", 10)
		for i in run.consumables.size():
			var c: Dictionary = run.consumables[i]
			var e: Dictionary = Game.run_entry("celestials", c["id"])
			hc.add_child(_button("Use %s" % e["name"], func():
				var r: Dictionary = run.use_consumable(i)
				if r.get("ok", false):
					toast(e["effect"])
				_act(r), C_PANEL_2, 28))
		v.add_child(hc)
	return v


func _on_modifier(i: int, in_shop: bool) -> void:
	var run = Game.run
	var m = run.modifiers[i]
	if in_shop:
		_confirm("%s\n%s\nSell for $%d?" % [m.data["name"], m.data["effect"], run.sell_value(m)], "Sell", func(): _act(run.sell_modifier(i)),
			"Move left", func():
				run.move_modifier(i, i - 1)
				_act({"ok": true}))
	else:
		info_text = "%s: %s" % [m.data["name"], m.data["effect"]]
		refresh()


# ── Cash out and shop ───────────────────────────────────────────────────────────

func _cash_out() -> void:
	var run = Game.run
	screen.add_child(_hud_top())
	screen.add_child(_label("Blind beaten", 64, C_GOOD))
	if not last_result.is_empty():
		screen.add_child(_para(_result_text(last_result), 32, C_MUTED))
	var p := _panel(C_PANEL)
	var v := VBoxContainer.new()
	p.add_child(v)
	for row in run.last_cash_out["rows"]:
		var h := HBoxContainer.new()
		var l := _label(row["label"], 38, C_TEXT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		h.add_child(_label("$%d" % row["dollars"], 38, C_MONEY))
		v.add_child(h)
	screen.add_child(p)
	screen.add_child(_button("Cash out $%d" % run.last_cash_out["total"], func(): _act(run.cash_out()), C_MONEY))


func _shop() -> void:
	var run = Game.run
	screen.add_child(_hud_top())
	screen.add_child(_label("Shop", 64, C_TEXT))
	for i in run.shop["items"].size():
		var it: Dictionary = run.shop["items"][i]
		var kind := "modifiers" if it["kind"] == "modifier" else "celestials"
		var e: Dictionary = Game.run_entry(kind, it["id"])
		var p := _panel(C_PANEL)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 16)
		p.add_child(h)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var title: String = e["name"] + ("  ·  " + e.get("rarity", "").capitalize() if kind == "modifiers" else "  ·  " + e.get("kind", ""))
		v.add_child(_label(title, 38, _rarity_color(e.get("rarity", "")) if kind == "modifiers" else C_CHIPS))
		var d := _para(e["effect"], 32, C_TEXT)
		v.add_child(d)
		h.add_child(v)
		var b := _button("Sold" if it["sold"] else "$%d" % it["cost"], func(): _act(run.buy(i)), C_PANEL_2 if it["sold"] else C_MONEY)
		b.custom_minimum_size = Vector2(170, 110)
		b.disabled = it["sold"]
		h.add_child(b)
		screen.add_child(p)
	var h2 := HBoxContainer.new()
	h2.add_theme_constant_override("separation", 16)
	h2.add_child(_grow(_button("Reroll $%d" % run.shop["reroll_cost"], func(): _act(run.reroll()), C_GOOD)))
	h2.add_child(_grow(_button("Next round", func(): _act(run.leave_shop()), C_MULT)))
	screen.add_child(h2)
	screen.add_child(_modifier_row(true))
	screen.add_child(_para("Tap a Modifier to sell or reorder it.", 28, C_MUTED))


# ── End screens and menu ────────────────────────────────────────────────────────

func _end_screen(victory: bool) -> void:
	var run = Game.run
	screen.add_child(_spacer(160))
	var t := _label("Q.E.D." if victory else "Run over", 110, C_GOOD if victory else C_MULT)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	screen.add_child(t)
	var s := _para("Reached Ante %d · %d line(s) played · best line %s\nSeed %s" % [run.ante, run.stats["lines"], _num(run.stats["best_line"]), run.seed_text], 36, C_TEXT)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	screen.add_child(s)
	screen.add_child(_spacer(40))
	if victory:
		screen.add_child(_button("Continue in Endless", func():
			run.continue_endless()
			_act({"ok": true}), C_GOOD))
	screen.add_child(_button("New run", func():
		Game.run = null
		refresh(), C_MULT))


func _open_menu() -> void:
	if menu_overlay:
		return
	menu_overlay = ColorRect.new()
	menu_overlay.color = Color(0, 0, 0, 0.75)
	menu_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_overlay.add_child(center)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 20)
	v.custom_minimum_size = Vector2(700, 0)
	center.add_child(v)
	v.add_child(_label("Paused  ·  Seed %s" % Game.run.seed_text, 40, C_TEXT))
	v.add_child(_button("Resume", _close_menu, C_CHIPS))
	v.add_child(_button("Save and quit to menu", func():
		Game.save()
		Game.run = null
		_close_menu(), C_PANEL_2))
	add_child(menu_overlay)


func _close_menu() -> void:
	if menu_overlay:
		menu_overlay.queue_free()
		menu_overlay = null
	refresh()


func _confirm(text: String, ok_text: String, on_ok: Callable, alt_text := "", on_alt := Callable()) -> void:
	var overlay := ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.75)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var p := _panel(C_PANEL)
	p.custom_minimum_size = Vector2(860, 0)
	center.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 20)
	p.add_child(v)
	var l := _para(text, 36, C_TEXT)
	v.add_child(l)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	v.add_child(h)
	h.add_child(_grow(_button("Cancel", overlay.queue_free, C_PANEL_2)))
	if alt_text != "":
		h.add_child(_grow(_button(alt_text, func():
			overlay.queue_free()
			on_alt.call(), C_CHIPS)))
	h.add_child(_grow(_button(ok_text, func():
		overlay.queue_free()
		on_ok.call(), C_MULT)))
	add_child(overlay)


# ── Widgets ─────────────────────────────────────────────────────────────────────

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


func _button(text: String, cb: Callable, color: Color, size := 40) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 104)  # well above the 48 dp touch minimum
	_style_button(b, color, size, C_TEXT if color.get_luminance() < 0.6 else Color("1b2230"))
	b.pressed.connect(cb)
	return b


func _style_button(b: Button, color: Color, size: int, text_color: Color) -> void:
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = color.darkened(0.15) if state == "pressed" else (color.darkened(0.4) if state == "disabled" else color)
		sb.set_corner_radius_all(14)
		sb.content_margin_left = 12
		sb.content_margin_right = 12
		b.add_theme_stylebox_override(state, sb)
	b.add_theme_font_size_override("font_size", size)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, text_color)


func _panel(color: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(18)
	sb.set_content_margin_all(22)
	p.add_theme_stylebox_override("panel", sb)
	return p


func _chip(text: String, color: Color) -> Control:
	var p := _panel(color)
	(p.get_theme_stylebox("panel") as StyleBoxFlat).set_content_margin_all(12)
	p.add_child(_label(text, 34, C_TEXT if color.get_luminance() < 0.6 else Color("1b2230")))
	return p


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
