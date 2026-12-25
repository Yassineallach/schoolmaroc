## The whole UI, landscape, laid out for a 1600×720 phone screen (20:9; wider screens get more width). There are no cards: the grid is the play area.
##   left sidebar: Challenge (coin, "Score at least", reward), round score, the selected line's
##                 combination with Chips × Mult, Run info / Options, Plays, Rewrites, lines left in the grid, money, Ante, Round;
##   top: Relic medallions and Upgrade / Tool orbs with slot counts;
##   middle: the grid (tap a cell, write digits) with one bar under it: keypad, Rewrite, Submit.
##   The sidebar also shows the selected line's target and the operators the game found.
## Scoring plays back step by step: each scoring cell or Relic pulses and pops its +Chips / +Mult,
## the sidebar counts update, then the total runs into the round score.
## Static parts are rebuilt from core/run.gd after every action; tokens animate through draw offsets.
extends Control

const K = preload("res://ui/kit.gd")
const Token = preload("res://ui/token_view.gd")
const DragSlider = preload("res://ui/slider.gd")
const DynaText = preload("res://ui/dyna_text.gd")
const Character = preload("res://ui/character.gd")
const FINISH_SHADER = preload("res://ui/fx/finish.gdshader")
const DISSOLVE_SHADER = preload("res://ui/fx/dissolve.gdshader")
const FLAME_SHADER = preload("res://ui/fx/flame.gdshader")
const SCREEN_SHADER = preload("res://ui/fx/screen.gdshader")
const FINISH_MODE := {"etched": 0, "prismatic": 1, "fractal": 2, "inverse": 3}
const Trials = preload("res://content/trials.gd")
const Tools = preload("res://core/tools.gd")
const Lemmas = preload("res://core/lemmas.gd")
const Anomalies = preload("res://core/anomalies.gd")
const Run = preload("res://core/run.gd")

const OP_TEXT := {"+": "+", "-": "−", "*": "×", "/": "÷"}
const OPS := ["+", "-", "*", "/"]
const SIDE_W := 330
const TOKEN := Vector2(92, 104)   # Relic / Upgrade size in the top row
const RELIC_CARD := Vector2(120, 190)   # a card with its name band: every shop item and Pack choice
const PACK_CARD := Vector2(152, 190)    # Packs are 1.27 cards wide, as in the reference
# What x says (docs/02-design.md §13, Mascot). Original lines.
const INTRO := [
	"Hi! I'm x, the unknown. Let's solve a grid together.",
	"Tap a line, then write digits with the keypad. No digit twice in a line!",
	"I find the operators that reach the line's target. Submit scores it as Chips × Mult.",
	"Reach the Challenge score before your Plays run out. Good luck!",
]
const END_LOST := [
	"So close! The numbers will line up next time.",
	"Even good proofs need a few drafts.",
	"Every wrong turn narrows the search.",
	"I'm still unknown. You'll solve me yet!",
]
const END_WON := [
	"Q.E.D.! That was a beautiful proof.",
	"Every Ante solved. I knew you'd find me!",
	"Neatly done. Fancy some Endless Mode?",
]
const MOD_GLYPH := {"fibonacci": "1,1,2", "successor": "n+1", "factor": "×", "identity": "1", "leading_digit": "d₁", "order": "<"}

var bg_mat: ShaderMaterial
var root: HBoxContainer
var fx: Control
var overlay: Control = null
var toast_label: Label
var screen_fx: ColorRect          # whole-screen scanlines / vignette (Settings → Game)
var flame: ColorRect = null       # flames behind Chips × Mult while a line beats the requirement

# Round UI state (digits and operators live in the run and are saved; this is only the cursor)
var sel_line := -1
var sel_cell := Vector2i(-1, -1)
var pv_cache := {}              # run.preview(sel_line) for this rebuild
var builder_node: Control       # the grid area; powerful-hand sparks start from its centre
var shown_score := 0.0
# The run adds a Play's points and dollars the moment it is submitted; the screen holds them
# back until the count reaches them, so the totals never run ahead of the scoring playback.
var pending_score := 0
var pending_money := 0
var busy := false
var sel_card := ""              # "mod:i" | "cons:i" | "shop:i"
var _bag_index := 0
var _last_phase := ""
var _audio_phase := ""          # phase the music and transition sounds last reacted to
var _setup_tab := 0
var _seed_text := ""            # run setup: a seed to replay ("" = random)
var _seeded_on := false          # run setup: the "Seeded run" toggle (the seed box shows when on)
var _info_tab := 0
var _coll_tab := -1   # -1: the Collection menu; otherwise the kind shown
var _coll_page := 0
var _coll_pick := -1

# Nodes for animation, refreshed on each rebuild
var cell_nodes := {}            # Vector2i → Control

# The grid camera (docs/02-design.md §4): the grid is drawn on a "world" layer at a fixed cell
# pitch inside a clipped frame, and the camera (a rectangle in cell units) eases to frame the
# revealed area whenever it grows. Survives rebuilds: each rebuild applies the camera's
# current value. Newly revealed cells draw in out of the fog, staggered along their line.
const CELL_PX := 118.0
const PITCH := 123.0             # cell + 5 px gap
const CAM_MIN := 7.0             # the camera never frames fewer cells than this across
var cam := Rect2()               # current camera, in cells
var cam_goal := Rect2()
var cam_grid := 0                # instance id of the grid the camera belongs to
var cam_world: Control = null
var cam_frame := Vector2.ZERO
var cam_tween: Tween = null
var seen_cells := {}             # Vector2i → true: cells already drawn for this grid
var reveal_at := {}              # Vector2i → time (s) its draw-in starts
var mod_nodes: Array = []       # Token per Relic
var relic_rail: Control = null   # the Relics column (rebuilt with the screen)
var right_rail: Control = null   # Upgrades & Tools, and the keypad in a Challenge
var cons_nodes: Array = []
var shop_nodes: Array = []
var pack_nodes: Array = []       # Pack tokens in the shop
## A Tool waiting for its targets: {"index": slot, "id": tool id, "picked": [cells or lines]}.
var targeting := {}
var theorem_node: Control = null # the Ante's Theorem in the shop
var theorem_nodes: Array = []
var _rigor_choice := 1             # Rigor picked in run setup     # the Theorems on offer (a Theorem Lemma adds a second)
var lemma_nodes: Array = []       # held Lemmas in the top row
var offer_nodes := {}             # Challenge (0, 1) → its Lemma token on the Challenge choice
var hand_title: Label
var chips_lbl: Label
var mult_lbl: Label
var score_lbl: Label
var counter_nodes := {}         # "plays" | "rewrites" | "money" | "ante" → the Label showing it
var _seen := {}                 # last values shown, to announce changes
var _seen_run = null


func _ready() -> void:
	get_tree().set_auto_accept_quit(false)
	Game.unlocked.connect(func(id: String):
		var kind: String = Game.Unlocks.LOCKED[id][0]
		Sound.play("sparkle", 1.4, 0.6)
		toast.call_deferred("Unlocked: %s" % Game.run_entry(kind, id).get("name", id)))
	Game.achieved.connect(func(id: String):
		var e: Dictionary = Game.run_entry("achievements", id)
		Sound.play("sparkle", 1.2, 0.7)
		toast.call_deferred("Achievement: %s" % e.get("name", id)))
	K.on_press = func(): _jiggle(0.5)
	theme = K.make_theme()
	Token.reduced_motion = _setting("reduced_motion", false)
	Token.shadow_alpha = 1.0 if _setting("shadows", true) else 0.0
	Token.smooth_art = _setting("smooth_art", true)
	K.set_high_contrast(_setting("high_contrast", false))
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_mat = ShaderMaterial.new()
	bg_mat.shader = load("res://ui/background.gdshader")
	bg.material = bg_mat
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	margin = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	table = Control.new()
	table.set_anchors_preset(Control.PRESET_FULL_RECT)
	table.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(table)
	table.add_child(margin)
	_fit_notch()
	var watch := Timer.new()         # turning the phone round moves the notch to the other side
	watch.wait_time = 0.5
	watch.autostart = true
	watch.timeout.connect(func():
		if _fit_notch() and not busy and overlay == null:
			refresh())
	add_child(watch)
	root = HBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)
	fx = Control.new()
	fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fx)
	toast_label = K.label("", 32)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.position = Vector2(edge_l + SIDE_W + 30, 320)
	toast_label.size = Vector2(1600 - edge_l - SIDE_W - 60, 50)
	toast_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	toast_label.add_theme_constant_override("outline_size", 10)
	toast_label.modulate.a = 0.0
	add_child(toast_label)
	var top := CanvasLayer.new()
	top.layer = 50
	add_child(top)
	screen_fx = ColorRect.new()
	screen_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen_fx.material = ShaderMaterial.new()
	screen_fx.material.shader = SCREEN_SHADER
	screen_fx.set_meta("layout_ignore", true)
	top.add_child(screen_fx)
	_apply_screen_fx()
	if _setting("fullscreen", false) or _setting("window_mode", "Windowed") != "Windowed" or not _setting("vsync", true):
		_apply_fullscreen()
	refresh()


## The button callback lives in a static var; drop it with the screen so nothing points at a
## freed node while the engine shuts down.
func _exit_tree() -> void:
	K.on_press = Callable()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if Game.run and Game.run.phase not in ["lost", "won"]:
			Game.save()
		if what == NOTIFICATION_WM_CLOSE_REQUEST:
			get_tree().quit()     # the window's X: the run is saved, so just leave
			return
		if Ads.showing():
			return
		if _on_back.is_valid():
			_on_back.call()
			return
		if busy or _wiping:
			return                # a line is scoring or the screen is changing: not now
		if overlay != null and Game.run and Game.run.phase in ["lost", "won"]:
			return
		if not targeting.is_empty():
			_cancel_targeting()
			return
		if overlay != null:
			_close_overlay()
		elif Game.run != null:
			_open_options()


## Keeps the interface out from under a camera cutout: extra space on the left and right, in
## interface units, from the screen's safe area. Returns true when it changed.
var margin: MarginContainer
var edge_l := 0.0
var edge_r := 0.0
var test_edges := Vector2(-1, -1)    # tests: pretend the screen has these cutouts


func _fit_notch() -> bool:
	var e := Vector2.ZERO
	if test_edges.x >= 0.0:
		e = test_edges
	elif OS.has_feature("mobile"):
		var win := Vector2(DisplayServer.window_get_size())
		var safe := Rect2(DisplayServer.get_display_safe_area())
		if win.x > 0.0 and safe.size.x > 0.0:
			var k := get_viewport_rect().size.x / win.x
			# Never more than an eighth of the width, whatever the phone reports.
			var most := get_viewport_rect().size.x / 8.0
			e = Vector2(clampf(safe.position.x * k, 0.0, most), clampf((win.x - safe.end.x) * k, 0.0, most))
	if absf(e.x - edge_l) < 1.0 and absf(e.y - edge_r) < 1.0:
		return false
	edge_l = e.x
	edge_r = e.y
	margin.add_theme_constant_override("margin_left", 10 + int(edge_l))
	margin.add_theme_constant_override("margin_right", 10 + int(edge_r))
	return true


## Keeps the interface exactly the screen's size. The container that holds it grows when its contents
## are too big for a moment (new margins around the old screen), and Godot does not always shrink it
## again, which left the right column off the screen after the phone was turned round. Checked every
## frame, and only corrected once the contents fit: before that it would grow again.
func _process(_delta: float) -> void:
	if margin.size != table.size:
		var least := margin.get_combined_minimum_size()
		if least.x <= table.size.x and least.y <= table.size.y:
			margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


# ── Settings ────────────────────────────────────────────────────────────────────

## A screen wipe between the menu and a run: a panel sweeps in from the left, the screen
## changes behind it, and it sweeps out to the right. Taps are held while it runs. With
## reduced motion the change is immediate.
var _wiping := false


func _wipe(between: Callable) -> void:
	if Token.reduced_motion or not is_inside_tree():
		between.call()
		return
	_wiping = true
	var vs := get_viewport_rect().size
	var layer := CanvasLayer.new()
	layer.layer = 45
	add_child(layer)
	var panel := ColorRect.new()
	panel.color = K.PANEL_DARK
	panel.size = vs + Vector2(40, 0)
	panel.position = Vector2(-vs.x - 40, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.set_meta("layout_ignore", true)
	layer.add_child(panel)
	Sound.play("whoosh_long", 0.9, 0.7)
	var tw := panel.create_tween()
	tw.tween_property(panel, "position:x", 0.0, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_callback(between)
	tw.tween_interval(0.08)
	tw.tween_property(panel, "position:x", vs.x + 40, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		_wiping = false
		layer.queue_free())


## Desktop only: full screen, or a maximized window.
func _apply_fullscreen() -> void:
	if not OS.has_feature("pc") or DisplayServer.get_name() == "headless":
		return
	# Window mode (Settings → Video): Windowed, Fullscreen or Borderless; "fullscreen" is the
	# older on/off setting, still read when no mode was chosen.
	var mode: String = _setting("window_mode", "Fullscreen" if _setting("fullscreen", false) else "Windowed")
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, mode == "Borderless")
	match mode:
		"Fullscreen": DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		"Borderless": DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		_: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if _setting("vsync", true) else DisplayServer.VSYNC_DISABLED)


## Strength of the whole-screen effect from the settings (0 hides it, saving a full-screen pass).
func _apply_screen_fx() -> void:
	var a := float(_setting("screen_fx", 30)) / 100.0
	screen_fx.visible = a > 0.0
	var bloom := float(_setting("bloom", 0)) / 100.0
	(screen_fx.material as ShaderMaterial).set_shader_parameter("amount", a)
	(screen_fx.material as ShaderMaterial).set_shader_parameter("bloom", bloom)
	screen_fx.visible = a > 0.0 or bloom > 0.0


## A finish's shimmer on a cell or Relic (anything drawn by the node itself).
func _finish_material(finish: String, size: Vector2, seed: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = FINISH_SHADER
	m.set_shader_parameter("mode", FINISH_MODE.get(finish, 0))
	m.set_shader_parameter("size", size)
	m.set_shader_parameter("seed", seed)
	return m


## Burns a copy of a token away where it stood (a Tool used, a Relic sold).
func _dissolve_ghost(src: Control, rim := Color(1.0, 0.85, 0.45), scorch := Color(0.95, 0.35, 0.3), seconds := 0.9) -> void:
	if src == null or not is_instance_valid(src) or not (src is Token):
		return
	var t := src as Token
	var g := Token.new()
	g.kind = t.kind
	g.title = t.title
	g.glyph = t.glyph
	g.accent = t.accent
	g.art = t.art
	g.tile = t.tile
	g.show_title = t.show_title
	g.size = t.size
	g.position = t.global_position
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.set_meta("layout_ignore", true)
	var m := ShaderMaterial.new()
	m.shader = DISSOLVE_SHADER
	m.set_shader_parameter("size", t.size)
	m.set_shader_parameter("origin", t.size / 2.0)
	m.set_shader_parameter("rim", rim)
	m.set_shader_parameter("scorch", scorch)
	m.set_shader_parameter("seed", randf())
	g.material = m
	fx.add_child(g)
	var tw := g.create_tween()
	tw.tween_method(func(v: float): m.set_shader_parameter("progress", v), 0.0, 1.0, seconds)
	tw.tween_callback(g.queue_free)


func _setting(key: String, default):
	return Game.setting(key, default)


func _set_setting(key: String, value) -> void:
	Game.set_setting(key, value)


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
	counter_nodes = {}
	mod_nodes = []
	cons_nodes = []
	shop_nodes = []
	pack_nodes = []
	theorem_node = null
	theorem_nodes = []
	lemma_nodes = []
	offer_nodes = {}
	var run = Game.run
	_update_background()
	_update_audio()
	if run == null:
		_dyn_seen = {}     # the next run's titles animate afresh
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
	# Relics in a column beside the main area, and Upgrades & Tools at the top of the right
	# column (the keypad goes under them in a Challenge), so the grid gets the full height.
	relic_rail = _relic_rail()
	root.add_child(relic_rail)
	right_rail = K.vbox(12)
	# One width on every screen (the keypad's), so the columns never shift between the
	# Challenge, the shop and the Challenge choice.
	right_rail.custom_minimum_size.x = 252
	right_rail.add_child(_cons_box())
	root.add_child(right_rail)
	var entering: bool = run.phase != _last_phase
	if busy and run.grid:
		# Scoring playback keeps the grid on screen even if the line just won or lost the round.
		_round(main)
		_after_layout.call_deferred()
		return
	if entering and _last_phase != "" and run.phase in ["cash_out", "lost"]:
		Ads.note_round("%s/%s" % [_run_key(), _shop_key()])
	match run.phase:
		"blind_select": _blind_select(main, entering)
		"round": _round(main)
		"cash_out": _cash_out(main, entering)
		"shop": _shop(main, entering)
		"lost", "won":
			if run.grid:
				_round(main)
			if entering and not _loss.is_empty():
				_open_continue()
			elif entering:
				_open_end(run.phase == "won")
	if run.phase == "round" and entering and overlay == null and not _setting("intro_done", false):
		_open_intro.call_deferred()
	_last_phase = run.phase
	_after_layout.call_deferred()
	if not run.lemma_events.is_empty():
		_show_lemma_events.call_deferred()


## After containers have placed everything: re-show an item tip.
func _after_layout() -> void:
	await get_tree().process_frame
	if Game.run == null:
		targeting = {}
		return
	if not targeting.is_empty():
		var run = Game.run
		var i: int = targeting["index"]
		if run.phase != "round" or busy or i >= run.consumables.size() or run.consumables[i]["id"] != targeting["id"]:
			targeting = {}
		else:
			_targeting_banner()
	if sel_card != "":
		_show_card_tip()


# ── Tools: choosing targets on the grid ─────────────────────────────────────────

const TARGET_HINT := {
	"cells": "tap up to %d cells",
	"digits": "tap up to %d written digits",
	"locked": "tap up to %d locked digits",
	"lines": "tap clues to pick %d line(s)",
	"pair": "tap the cell to change, then its model",
	"special": "tap a cell with a special property",
}


## Use on a Tool that needs targets: the grid waits for taps, then Apply or Cancel.
func _start_targeting(i: int) -> void:
	var run = Game.run
	if run.phase != "round" or busy:
		Sound.play("refuse")
		toast("Use it during a Challenge, on the grid")
		return
	targeting = {"index": i, "id": run.consumables[i]["id"], "picked": []}
	sel_card = ""
	Sound.play("select", 1.1, 0.6)
	refresh()


func _cancel_targeting() -> void:
	targeting = {}
	refresh()


func _target_max() -> int:
	return Tools.spec(targeting["id"])[2]


func _target_tap_cell(c: Vector2i) -> void:
	var run = Game.run
	var id: String = targeting["id"]
	var picked: Array = targeting["picked"]
	if Tools.target_kind(id) == "lines":
		var g = run.grid
		_target_tap_lines(g.lines_at(c).filter(func(li): return g.is_open(li)))
		return
	if picked.has(c):
		picked.erase(c)
		Sound.play("cancel", 1.2, 0.5)
	elif not Tools.valid_target(run, id, c):
		Sound.play("refuse")
		toast({"digits": "Choose a written digit", "locked": "Choose a locked digit"}.get(Tools.target_kind(id), "Not a valid choice"))
		return
	elif picked.size() >= _target_max():
		Sound.play("refuse")
		toast("That's all this Tool takes: tap a chosen one to drop it")
		return
	else:
		picked.append(c)
		Sound.play("select", 1.0 + 0.1 * picked.size(), 0.7)
	refresh()


func _target_tap_lines(open: Array) -> void:
	if open.is_empty():
		Sound.play("refuse")
		return
	var picked: Array = targeting["picked"]
	for li in open:
		if picked.has(li):
			picked.erase(li)
			Sound.play("cancel", 1.2, 0.5)
			refresh()
			return
	if picked.size() >= _target_max():
		Sound.play("refuse")
		toast("That's all this Tool takes: tap a chosen line to drop it")
		return
	picked.append(open[0])
	Sound.play("select", 1.0 + 0.1 * picked.size(), 0.7)
	refresh()


## The banner over the top row while choosing: what to tap, how many so far, Apply, Cancel.
func _targeting_banner() -> void:
	var run = Game.run
	var id: String = targeting["id"]
	var spec: Array = Tools.spec(id)
	var name: String = _item_entry(run.consumables[targeting["index"]]).get("name", id)
	var h := K.hbox(12)
	var hint: String = TARGET_HINT[spec[0]]
	if hint.contains("%d"):
		hint = hint % spec[2]
	# Keep clear of the Upgrades & Tools slots on the right (the left edge of the first one).
	var vw := get_viewport_rect().size.x
	var right := vw - 20.0
	for n in cons_nodes:
		if is_instance_valid(n) and n.is_inside_tree():
			right = minf(right, n.get_global_rect().position.x - 30.0)
	var room: float = right - (edge_l + SIDE_W + 20) - 24 - 2 * 140 - 24 - 24
	var lab := _fitting(K.label("%s: %s  (%d chosen)" % [name, hint, targeting["picked"].size()], 24), maxf(room, 240.0))
	lab.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(lab)
	var apply := K.button("Apply", K.GREEN, 24, Vector2(140, 60))
	apply.disabled = targeting["picked"].size() < spec[1]
	apply.set_meta("sfx", "")
	apply.pressed.connect(func():
		var i: int = targeting["index"]
		var node: Control = cons_nodes[i] if i < cons_nodes.size() else null
		var r: Dictionary = run.use_consumable(i, targeting["picked"])
		if r.get("ok", false):
			Sound.play("tool", 1.0, 0.8)
			Sound.play("dissolve", randf_range(0.95, 1.05), 0.5)
			_dissolve_ghost(node, Color(0.75, 0.9, 1.0), Color(0.45, 0.4, 0.95))
			toast(name + " used")
			targeting = {}
		_act(r))
	h.add_child(apply)
	var cancel := K.button("Cancel", K.ORANGE, 24, Vector2(140, 60))
	cancel.pressed.connect(_cancel_targeting)
	h.add_child(cancel)
	var box := K.box(h, K.PURPLE.darkened(0.45), 8, 12)
	box.set_meta("tip", true)
	fx.add_child(box)
	box.reset_size()
	box.position = Vector2(edge_l + SIDE_W + 20 + maxf(0.0, (right - edge_l - SIDE_W - 20 - box.size.x) / 2.0), 12)


## A line above the best ever scored: saved at once, and announced (not on the very first line
## of a new profile, which would always be a record).
func _check_best_line(score: int) -> void:
	var prev: int = int(Game.profile.get("best_line", 0))
	if score <= prev:
		return
	Game.profile["best_line"] = score
	if prev > 0:
		popup("New best line!", K.GOLD, hand_title.get_global_rect().get_center() + Vector2(0, -60), 30)
		Sound.play("sparkle", 1.1, 0.6)


## Reaching an Ante further than ever before.
func _check_best_ante() -> void:
	var run = Game.run
	if run == null:
		return
	var prev: int = int(Game.profile.get("best_ante", 0))
	if run.ante > prev:
		Game.profile["best_ante"] = run.ante
		if prev > 0:
			toast("Furthest Ante yet: %d" % run.ante)
			Sound.play("sparkle", 1.0, 0.5)


func _act(result: Dictionary) -> void:
	if not result.get("ok", true):
		Sound.play("refuse")
		toast(result.get("error", "not allowed"))
		return
	sel_card = ""
	_check_best_ante()
	Game.save()
	if Game.run and Game.run.phase in ["lost", "won"]:
		if Game.run.can_continue() and Ads.can_reward("continue", _run_key()):
			_loss = Game.loss_snapshot()
		Game.finish_run()       # recorded now, so closing the game at the offer changes nothing
	refresh()


# ── Ads (ads/ads.gd; all of this is idle on desktop) ────────────────────────────

const AdsConfig = preload("res://ads/ads_config.gd")
var _loss := {}                  # what to put back if the player continues a lost run
var _on_back := Callable()       # what the Back button does in the open pop-up


func _run_key() -> String:
	return "%s#%d" % [Game.run.seed_text, int(Game.profile["runs"])]


func _shop_key() -> String:
	return "%d/%d" % [Game.run.ante, Game.run.blind]


func _first_run() -> bool:
	return int(Game.profile["runs"]) <= 1


## Lost, but an ad can buy one more try. Every way out leads to the run or to Game Over.
func _open_continue() -> void:
	var v := _overlay_box("Out of moves!", 640, [], 0, Callable(), false)
	v.add_child(K.para("Keep going in this Challenge? Once per run.", 22, K.WHITE))
	var no := func():
		_on_back = Callable()
		_loss = {}
		_close_overlay(false)
		_open_end(false)
	var yes := func():
		_on_back = Callable()
		Ads.reward("continue", _run_key(), "", func(earned: bool):
			if earned:
				_continue_run()
			else:
				no.call())
	var w := K.button("Watch ad: +%d Plays, +%d Rewrite" % [AdsConfig.CONTINUE_PLAYS, AdsConfig.CONTINUE_REWRITES], K.GREEN, 28, Vector2(0, 76))
	w.one_press = true
	w.pressed.connect(yes)
	v.add_child(w)
	var n := K.button("No thanks", K.RED, 26, Vector2(0, 60))
	n.one_press = true
	n.pressed.connect(no)
	v.add_child(n)
	for b in [w, n]:
		b.arm(0.8)               # a tap meant for the grid must not choose
	_while_shown(w, func(): w.visible = Ads.showing() or Ads.can_reward("continue", _run_key()))
	_on_back = no


func _continue_run() -> void:
	Game.undo_loss(_loss)
	_loss = {}
	Game.run.continue_lost(AdsConfig.CONTINUE_PLAYS, AdsConfig.CONTINUE_REWRITES)
	_close_overlay(false)
	_act({"ok": true})
	toast("+%d Plays, +%d Rewrite" % [AdsConfig.CONTINUE_PLAYS, AdsConfig.CONTINUE_REWRITES])


## Calls `f` whenever ads become ready or not, as long as `node` is on screen.
func _while_shown(node: Node, f: Callable) -> void:
	Ads.changed.connect(f)
	node.tree_exiting.connect(func(): Ads.changed.disconnect(f), CONNECT_ONE_SHOT)


## The shop's free reroll: the button is there only while an ad is ready.
func _reroll_ad_button() -> Button:
	var b := K.button("Watch ad:\nfree reroll", K.PURPLE, 20, Vector2(170, 62))
	b.one_press = true
	b.pressed.connect(func(): Ads.reward("reroll", _run_key(), _shop_key(), func(earned: bool):
		if earned:
			var run = Game.run
			run.shop["free_rerolls"] = int(run.shop.get("free_rerolls", 0)) + 1
			var r: Dictionary = run.reroll()
			Sound.play("reroll")
			_act(r)
		else:
			refresh()
			toast("No reroll: the ad was not finished")))
	return b


func toast(text: String) -> void:
	var vs := get_viewport_rect().size
	toast_label.size = Vector2(vs.x - edge_l - edge_r - SIDE_W - 60, 50)
	toast_label.position = Vector2(edge_l + SIDE_W + 30, vs.y * 0.45)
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


# ── Text that fits ──────────────────────────────────────────────────────────────

## Marks a label to keep its text within max_w by shrinking the font (from its current size).
func _fitting(l: Label, max_w: float) -> Label:
	l.set_meta("fit_w", max_w)
	l.set_meta("fit_base", l.get_theme_font_size("font_size") if l.has_theme_font_size_override("font_size") else 28)
	return K.fit(l, max_w)


## Sets a label's text; a _fitting label re-fits from its base size.
func _say(l: Label, text: String) -> void:
	if not is_instance_valid(l):
		return
	l.text = text
	if l.has_meta("fit_w"):
		l.add_theme_font_size_override("font_size", l.get_meta("fit_base"))
		K.fit(l, l.get_meta("fit_w"))


# ── Audio ───────────────────────────────────────────────────────────────────────

## Music track, ambient tension and the one-shot sound for a change of screen.
## Tracks as the reference picks them: an open Pack plays the pack track (an Orbit Pack its
## own), the shop the shop track, a Boss Challenge the Boss track, and everything else (menu,
## Challenge choice, Challenges, cash out) the round track. A lost run slows the music down.
func _update_audio() -> void:
	var run = Game.run
	var phase: String = "menu" if run == null else run.phase
	var track := "music_round"
	var pitch := 1.0
	if run:
		if not run.pack_open.is_empty():
			track = "music_orbit" if run.pack_open.get("id", "") == "orbit_p" else "music_pack"
		elif phase == "shop":
			track = "music_shop"
		elif phase in ["round", "lost"] and run.blind == 2:
			track = "music_boss"   # lost to a Boss: its track keeps playing, slowed
		if phase == "lost":
			pitch = 0.5
	Sound.set_music(track, pitch)
	if phase == _audio_phase:
		return
	var was := _audio_phase
	_audio_phase = phase
	if was == "":
		return
	match phase:
		"round":
			Sound.play("boss" if run.blind == 2 else "whoosh")
		"cash_out":
			Sound.play("win")
			if run.blind == 2:
				Sound.play("gong", 1.0, 0.7)   # a Boss Challenge beaten
		"shop":
			Sound.play("whoosh", 1.15)
		"lost":
			Sound.play("lose")
			Sound.play("crumple", 1.0, 0.6)   # the run's sheet balled up
		"won":
			Sound.play("victory")


# ── FX ──────────────────────────────────────────────────────────────────────────

## A floating "+N" badge over a point, popping in and drifting up.
func popup(text: String, color: Color, at: Vector2, size := 24) -> void:
	var p := K.box(K.label(text, size), color, 5, 8)
	fx.add_child(p)
	p.reset_size()
	p.position = at - p.size / 2.0
	p.pivot_offset = p.size / 2.0
	p.scale = Vector2(0.3, 0.3)
	var tw := p.create_tween()
	tw.tween_property(p, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(_step(0.45))
	tw.tween_property(p, "position:y", p.position.y - 30, 0.35)
	tw.parallel().tween_property(p, "modulate:a", 0.0, 0.35)
	tw.tween_callback(p.queue_free)


func _pop(c: Control, amount := 1.25) -> void:
	if not is_instance_valid(c):
		return
	c.pivot_offset = c.size / 2.0
	c.scale = Vector2(amount, amount)
	c.create_tween().tween_property(c, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _shake(strength := 8.0) -> void:
	_wobble(strength, 6, 0.04, 0.05)


## A small wobble of the whole table on every button press.
func _jiggle(amount: float) -> void:
	_wobble(amount * 3.0, 1, 0.04, 0.08)


var table: Control               # holds the whole interface; only the wobble moves it
var _wobble_tween: Tween = null


## Moves the whole table about and back, scaled by the Screen shake setting. It moves `table`,
## a plain holder that rests at zero and has no layout of its own. Moving `root` instead (it rests
## inside the margins, further in beside a camera cutout) left the interface off centre.
func _wobble(px: float, moves: int, step: float, back: float) -> void:
	px *= float(_setting("screenshake", 100)) / 100.0
	if Token.reduced_motion or px <= 0.0 or not is_instance_valid(table):
		return
	if _wobble_tween != null:
		_wobble_tween.kill()
	_wobble_tween = table.create_tween()
	for i in moves:
		_wobble_tween.tween_property(table, "position", Vector2(randf_range(-1, 1), randf_range(-1, 1)) * px, step)
	_wobble_tween.tween_property(table, "position", Vector2.ZERO, back)


## Rises a control from below when a panel first appears.
## `sfx` plays as it starts moving ("" for none).
func _rise(c: Control, delay := 0.0, dist := 700.0, sfx := "slide") -> void:
	await get_tree().process_frame
	if not is_instance_valid(c):
		return
	var end := c.position
	c.position.y += dist
	var tw := c.create_tween()
	tw.tween_interval(delay)
	if sfx != "":
		tw.tween_callback(func(): Sound.play(sfx, randf_range(0.95, 1.05), 0.7))
	tw.tween_property(c, "position", end, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ── Dev tools ───────────────────────────────────────────────────────────────────

## Runs one player action by name, the way a tap would, so tests and debug sessions can script
## a run: {"type": "select_line", "line": 3} · {"type": "write", "digit": 5} · "erase" ·
## "submit" · "rewrite" · {"type": "start_blind"} · "cash_out" · {"type": "buy", "index": 0} ·
## "reroll" · "leave_shop" · {"type": "sell", "index": 0} · {"type": "use", "index": 0}.
## Returns the run's result ({"ok": false, "error": …} for an unknown or refused action).
func do_action(a: Dictionary) -> Dictionary:
	var run = Game.run
	if run == null:
		return {"ok": false, "error": "no run"}
	var r := {"ok": true}
	match a.get("type", ""):
		"select_line":
			_select_line(int(a["line"]))
			refresh()
			return r
		"write":
			_write(int(a["digit"]))
			return r
		"erase":
			_erase()
			return r
		"submit":
			await _on_submit()
			return r
		"rewrite":
			_on_rewrite()
			return r
		"start_blind": r = run.start_blind()
		"cash_out": r = run.cash_out()
		"buy": r = run.buy(int(a["index"]))
		"reroll": r = run.reroll()
		"leave_shop": r = run.leave_shop()
		"sell": r = run.sell_modifier(int(a["index"]))
		"use": r = run.use_consumable(int(a["index"]))
		_: return {"ok": false, "error": "unknown action %s" % a.get("type", "")}
	if a["type"] == "start_blind":
		_reset_round_ui()
	_act(r)
	return r


## A message across the middle of the screen on a red band for a few seconds. Debug builds
## only: release builds ignore it.
func dev_print(text: String, hold := 5.7) -> void:
	if not OS.is_debug_build():
		return
	var band := K.box(K.label(text, 30), K.RED, 10, 16)
	band.set_meta("dev", true)
	fx.add_child(band)
	band.reset_size()
	band.position = (get_viewport_rect().size - band.size) / 2.0
	band.pivot_offset = band.size / 2.0
	_pop(band, 1.3)
	var tw := band.create_tween()
	tw.tween_interval(hold)
	tw.tween_property(band, "modulate:a", 0.0, 0.3)
	tw.tween_callback(band.queue_free)


# ── Main menu ───────────────────────────────────────────────────────────────────

var _intro_played := false


func _main_menu(entering: bool) -> void:
	if not _intro_played:
		# The title's first appearance: a soft pad and a breath of air, as the reference opens.
		_intro_played = true
		Sound.play("intro", 0.704, 0.6)
		Sound.play("whoosh", 0.7, 0.2)
	var stack := Control.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(stack)
	# A floating equation of grid tiles: 6 × 7 = 42
	var parts := [["6", "cell"], ["×", "op"], ["7", "cell"], ["=", "op"], ["4", "cell"], ["2", "cell"]]
	var vs := get_viewport_rect().size - Vector2(20 + edge_l + edge_r, 20)
	var x0 := vs.x / 2.0 - 3.0 * 92
	for k in parts.size():
		var t := Token.new()
		t.kind = "cell" if parts[k][1] == "cell" else "relic"
		t.title = parts[k][0]
		t.glyph = parts[k][0]
		t.show_title = false
		t.accent = K.ORANGE
		t.custom_minimum_size = Vector2(82, 82)
		t.size = t.custom_minimum_size
		t.position = Vector2(x0 + k * 92, vs.y * 0.09)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_child(t)
		var bob := t.create_tween().set_loops()
		bob.tween_interval(k * 0.15)
		bob.tween_property(t, "base_off", Vector2(0, -10), 1.1).set_trans(Tween.TRANS_SINE)
		bob.tween_property(t, "base_off", Vector2(0, 0), 1.1).set_trans(Tween.TRANS_SINE)
	var title := K.rich("[wave amp=30 freq=2]OPERAND[/wave]", 136)
	title.add_theme_constant_override("outline_size", 16)
	title.add_theme_color_override("font_outline_color", Color("1a2433"))
	title.position = Vector2(0, vs.y * 0.27)
	title.size = Vector2(vs.x, 180)
	stack.add_child(title)
	var bar := K.panel(K.PANEL_DARK, 12)
	var h := K.hbox(12)
	bar.add_child(h)
	var play := K.button("PLAY", K.BLUE, 42, Vector2(230, 100))
	play.pressed.connect(_open_run_setup_fresh)
	h.add_child(play)
	var opts := K.button("OPTIONS", K.ORANGE, 30, Vector2(200, 100))
	opts.pressed.connect(_open_options)
	h.add_child(opts)
	var quit := K.button("QUIT", K.RED, 30, Vector2(160, 100))
	quit.pressed.connect(func(): get_tree().quit())
	h.add_child(quit)
	# As in the reference: Play, Options, Quit and Collection; Trials are a tab of Play.
	var coll := K.button("COLLECTION", K.GREEN, 24, Vector2(180, 100))
	coll.pressed.connect(_open_collection_menu)
	h.add_child(coll)
	bar.position = Vector2(vs.x / 2.0 - 405, vs.y - 150)
	bar.size = Vector2(810, 0)
	stack.add_child(bar)
	var ver := K.label("v" + str(ProjectSettings.get_setting("application/config/version", "0")), 18, K.GREY)
	ver.position = Vector2(vs.x - 90, vs.y - 28)
	stack.add_child(ver)
	if entering:
		_rise(bar, 0.1, 300)


func _playable_bags() -> Array:
	return Game.catalog["bags"].filter(func(b): return ResourceLoader.exists("res://content/bags/%s.gd" % b["id"]))


func _bag_color(id: String) -> Color:
	var cols := [K.RED, K.BLUE, K.GREEN, K.GOLD, K.PURPLE, K.ORANGE, Color("5aa9b8"), Color("c45a8c")]
	return cols[abs(id.hash()) % cols.size()]


## Opens on Continue when a run is saved (tab 1), otherwise on New Run.
func _open_run_setup_fresh() -> void:
	_setup_tab = 1 if Game.has_saved_run() else 0
	_open_run_setup()


## Seed: type or paste one to replay a run (the same seed gives the same grids, Bosses and
## shops); empty plays a random one.
func _seed_row() -> Control:
	var h := K.hbox(10)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(K.label("Seed", 24, K.GREY))
	var field := LineEdit.new()
	field.placeholder_text = "Random"
	field.text = _seed_text
	field.max_length = 16
	field.custom_minimum_size = Vector2(320, 52)
	field.add_theme_font_size_override("font_size", 26)
	field.add_theme_stylebox_override("normal", K.sb(K.PANEL_DARK, 8, 10))
	field.add_theme_stylebox_override("focus", K.sb(K.PANEL_DARK.lightened(0.1), 8, 10))
	field.text_changed.connect(func(t: String):
		var clean := Game.normalize_seed(t)
		_seed_text = clean
		if clean != t:
			field.text = clean
			field.caret_column = clean.length())
	h.add_child(field)
	var paste := K.button("Paste", K.BLUE, 22, Vector2(110, 52))
	paste.pressed.connect(func():
		_seed_text = Game.normalize_seed(DisplayServer.clipboard_get())
		field.text = _seed_text)
	h.add_child(paste)
	var clear := K.button("Random", K.PANEL_INNER, 22, Vector2(120, 52))
	clear.pressed.connect(func():
		_seed_text = ""
		field.text = "")
	h.add_child(clear)
	return h


## Rigor (difficulty): ‹ level › with its name and what it adds; higher levels unlock by winning.
func _rigor_row() -> Control:
	var top: int = Game.rigor_unlocked()
	_rigor_choice = clampi(_rigor_choice, 1, top)
	var h := K.hbox(10)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	var prev := K.button("‹", K.PANEL_INNER, 26, Vector2(52, 52))
	prev.disabled = _rigor_choice <= 1
	prev.pressed.connect(func():
		_rigor_choice -= 1
		_open_run_setup())
	h.add_child(prev)
	var e: Dictionary = Game.catalog["rigor"][_rigor_choice - 1]
	var tv := K.vbox(0)
	tv.custom_minimum_size = Vector2(620, 0)
	var name := K.label("Rigor %d · %s" % [_rigor_choice, e["name"]], 24, K.PURPLE.lightened(0.35))
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tv.add_child(name)
	var rule := _fitting(K.label("Base rules" if _rigor_choice == 1 else e["effect"] + (" (and every rule below)" if _rigor_choice > 2 else ""), 18, K.GREY), 620)
	rule.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tv.add_child(rule)
	h.add_child(tv)
	var nxt := K.button("›", K.PANEL_INNER, 26, Vector2(52, 52))
	nxt.disabled = _rigor_choice >= top
	nxt.tooltip_text = "" if _rigor_choice < top else ("win at Rigor %d to unlock the next" % top if top < Run.MAX_RIGOR else "")
	nxt.pressed.connect(func():
		_rigor_choice += 1
		_open_run_setup())
	h.add_child(nxt)
	return h


## Small corner badges for Rigor stickers on a Relic token: C (Constant), T and the rounds left
## (Transient), L (Leased).
func _sticker_badges(tok: Control, info: Dictionary) -> void:
	var tags := []
	if info.get("constant", false) or info.get("sticker", "") == "constant":
		tags.append(["C", K.PURPLE])
	if info.has("transient"):
		tags.append(["T%d" % int(info["transient"]) if not info.get("disabled", false) else "OFF", K.ORANGE])
	elif info.get("sticker", "") == "transient":
		tags.append(["T5", K.ORANGE])
	if info.get("leased", false):
		tags.append(["L", K.RED])
	var x := 2.0
	for tg in tags:
		var bx := K.box(K.label(tg[0], 17, K.WHITE), tg[1], 1, 5)
		bx.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bx.position = Vector2(x, 0)
		bx.set_meta("layout_ignore", true)
		tok.add_child(bx)
		x += 32.0


## A small button that copies the run's seed, to share or replay it.
func _copy_seed_button() -> Button:
	var b := K.button("Copy seed", K.BLUE, 18, Vector2(130, 40))
	b.pressed.connect(func():
		if Game.run:
			DisplayServer.clipboard_set(Game.run.seed_text)
			toast("Seed %s copied" % Game.run.seed_text))
	return b


## The Play screen's tabs, as the reference's run setup: New Run, Continue (with a saved run)
## and Trials (the reference's Challenges).
func _setup_tabs() -> Array:
	var tabs: Array = ["New Run"]
	if Game.has_saved_run():
		tabs.append("Continue")
	tabs.append("Trials")
	return tabs


func _open_run_setup() -> void:
	var tabs: Array = _setup_tabs()
	_setup_tab = clampi(_setup_tab, 0, tabs.size() - 1)
	if tabs[_setup_tab] == "Trials":
		_open_trials()
		return
	var v := _overlay_box("", 980, tabs, _setup_tab, func(i):
		_setup_tab = i
		_open_run_setup())
	if _setup_tab == 0:
		var bags := _playable_bags()
		_bag_index = clampi(_bag_index, 0, bags.size() - 1)
		var b: Dictionary = bags[_bag_index]
		var row := K.hbox(14)
		var prev := K.button("‹", K.RED, 46, Vector2(66, 230))
		prev.pressed.connect(func():
			_bag_index = (_bag_index - 1 + bags.size()) % bags.size()
			_open_run_setup())
		row.add_child(prev)
		var back := Token.new()
		back.kind = "rule"
		back.accent = _bag_color(b["id"])
		back.glyph = b["name"].substr(0, 1)
		back.art = "variants/" + b["id"]
		back.custom_minimum_size = Vector2(170, 170)
		back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(back)
		var info := K.panel(K.PANEL_INNER, 14)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var iv := K.vbox(8)
		iv.alignment = BoxContainer.ALIGNMENT_CENTER
		info.add_child(iv)
		iv.add_child(K.center(K.label(b["name"], 36)))
		var eff := K.box(K.rich("[color=#343a46]%s[/color]" % K.effect_bbcode(b["effect"]), 24, true, 460), K.CARD_FACE, 10)
		iv.add_child(eff)
		var lock_text := _lock_text(b["id"])
		if lock_text != "":
			iv.add_child(K.center(K.label("Locked · " + lock_text, 20, K.ORANGE)))
		else:
			iv.add_child(K.center(_digit_strip(Run.new_run(Game.catalog, "PREVIEW", b["id"]).allowed_digits, 34)))
		iv.add_child(K.center(K.label("Rule Variant %d / %d" % [_bag_index + 1, bags.size()], 18, K.GREY)))
		row.add_child(info)
		var nxt := K.button("›", K.RED, 46, Vector2(66, 230))
		nxt.pressed.connect(func():
			_bag_index = (_bag_index + 1) % bags.size()
			_open_run_setup())
		row.add_child(nxt)
		v.add_child(row)
		v.add_child(_rigor_row())
		# As in the reference: a "Seeded run" toggle; the seed box shows only when it is on.
		v.add_child(_toggle_row("Seeded run", _seeded_on, func(on: bool):
			_seeded_on = on
			_open_run_setup()))
		if _seeded_on:
			v.add_child(_seed_row())
		var play := K.button("PLAY", K.BLUE, 34, Vector2(0, 72))
		play.disabled = lock_text != ""
		play.pressed.connect(func(): _replace_saved(func():
			_close_overlay(false)
			_wipe(func():
				Game.new_run(b["id"], Game.normalize_seed(_seed_text) if _seeded_on else "", _rigor_choice)
				_reset_round_ui()
				_last_phase = ""
				refresh())))
		v.add_child(play)
	else:
		var saved = Game.store.read(Game.RUN_PATH)
		if saved is Dictionary:
			# As the reference's Continue: the Rule Variant's picture beside Round, Ante,
			# Money, Best line, Rigor and Seed.
			var row := K.hbox(30)
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			var bag: String = str(saved.get("bag_id", ""))
			var bt := Token.new()
			bt.kind = "rule"
			bt.accent = _bag_color(bag)
			bt.glyph = Game.run_entry("bags", bag).get("name", "?").substr(0, 1)
			bt.art = "variants/" + bag
			bt.custom_minimum_size = Vector2(150, 150)
			bt.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var bv := K.vbox(4)
			bv.add_child(K.center(bt))
			bv.add_child(K.center(K.label(Game.run_entry("bags", bag).get("name", ""), 22)))
			row.add_child(bv)
			var st: Dictionary = saved.get("stats", {})
			var g := GridContainer.new()
			g.columns = 2
			g.add_theme_constant_override("h_separation", 40)
			for r in [["Round", str(int(st.get("rounds", 0)) + 1), K.ORANGE], ["Ante", str(int(saved.get("ante", 1))), K.ORANGE],
					["Money", "$%d" % int(saved.get("money", 0)), K.GOLD], ["Best line", K.num(int(st.get("best_line", 0))), K.WHITE],
					["Rigor", str(int(saved.get("rigor", 1))), K.PURPLE.lightened(0.3)], ["Seed", str(saved.get("seed", "")), K.WHITE]]:
				g.add_child(K.label(r[0], 26, K.GREY))
				g.add_child(K.label(r[1], 26, r[2]))
			row.add_child(g)
			v.add_child(row)
		var cont := K.button("PLAY", K.BLUE, 34, Vector2(0, 72))
		cont.pressed.connect(func():
			_close_overlay(false)
			_wipe(func():
				if Game.load_run():
					_reset_round_ui()
					_last_phase = ""
					refresh()
				else:
					toast("The saved run could not be read")))
		v.add_child(cont)
	_overlay_back(v)


# ── Sidebar ─────────────────────────────────────────────────────────────────────

func _sidebar() -> Control:
	var run = Game.run
	var side := K.panel(K.PANEL_DARK, 8)
	side.custom_minimum_size = Vector2(SIDE_W, 0)
	var v := K.vbox(4)   # tight: a two-line Boss rule and a long line readout must still fit 720
	side.add_child(v)
	v.add_child(_blind_box())
	# Round score
	var rs := K.hbox(6)
	var rl := K.label("Round score", 20)
	rs.add_child(K.grow(rl))
	score_lbl = _fitting(K.label("", 36), 165)
	score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rs.add_child(score_lbl)
	v.add_child(K.box(rs, K.PANEL, 6, 10))
	_animate_score()
	v.add_child(_hand_box())
	if run.phase == "round" and not busy and sel_line >= 0:
		v.add_child(_line_info())
	var fill := K.spacer()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(fill)
	var in_round: bool = run.phase == "round" or (run.phase in ["lost"] and run.grid != null)
	var r1 := K.hbox(6)
	r1.add_child(_counter("Plays", str(run.plays_left) if in_round else str(run.params["plays"]), K.BLUE, "plays"))
	r1.add_child(_counter("Rewrites", str(run.rewrites_left) if in_round else str(run.params["rewrites"]), K.RED, "rewrites"))
	# Lines left in this Ante's grid: they carry over to the next Challenge.
	var grid_left: String = str(run.open_lines().size()) if run.grid != null and run.grid_ante == run.ante else "new"
	r1.add_child(_counter("Grid lines", grid_left, K.ORANGE))
	v.add_child(r1)
	var r2 := K.hbox(8)
	# Ante and Round, as the reference's HUD shows them (Round counts Challenges played).
	var ar := K.vbox(0)
	var ante_lbl := K.label("Ante %d/%d" % [run.ante, run.WIN_ANTE], 26)
	counter_nodes["ante"] = ante_lbl
	ar.add_child(ante_lbl)
	var round_no: int = int(run.stats.get("rounds", 0)) + (1 if run.phase in ["round", "lost"] else 0)
	ar.add_child(K.label("Round %d" % round_no, 20, Color("ffb05c")))
	r2.add_child(K.grow(ar))
	var money := _fitting(K.label("$%d" % (run.money - pending_money), 40, K.GOLD), 165)
	counter_nodes["money"] = money
	money.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	r2.add_child(money)
	v.add_child(K.box(r2, K.PANEL, 6, 12))
	var r3 := K.hbox(6)
	var info := K.button("Run Info", K.RED, 22, Vector2(0, 52))
	info.pressed.connect(func(): if not busy: _open_run_info())
	r3.add_child(K.grow(info))
	var opts := K.button("Options", K.ORANGE, 22, Vector2(0, 52))
	opts.pressed.connect(func(): if not busy: _open_options())
	r3.add_child(K.grow(opts))
	v.add_child(r3)
	_counter_alerts.call_deferred()
	return side


## Announces counter changes the way a scoreboard would: a "+N" / "−N" badge over the number
## and a sound (Plays and Rewrites click like chips, money clinks, a new Ante beats a drum).
func _counter_alerts() -> void:
	var run = Game.run
	if run == null:
		return
	var now := {"money": run.money - pending_money, "ante": run.ante}
	if run.phase == "round":
		now["plays"] = run.plays_left
		now["rewrites"] = run.rewrites_left
	var fresh: bool = _seen_run != run
	_seen_run = run
	var old := _seen
	_seen = now
	if fresh:
		return
	await get_tree().process_frame
	for key in now:
		if not old.has(key) or old[key] == now[key] or not counter_nodes.has(key):
			continue
		var node: Control = counter_nodes[key]
		if not is_instance_valid(node):
			continue
		var delta: int = now[key] - old[key]
		var col: Color = (K.GOLD if key == "money" else K.GREEN) if delta > 0 else K.RED
		var text := ("+" if delta > 0 else "−") + ("$" if key == "money" else "") + str(absi(delta))
		popup(text, col, node.get_global_rect().get_center(), 26)
		_pop(node, 1.3)
		match key:
			"money": Sound.play("coins" if delta >= 10 else "coin")
			"ante":
				Sound.play("select", 0.685, 0.2)
				Sound.play("timpani", 0.8)
			_: Sound.play("chip")


## The shop's sign over the sidebar: a plaque with bouncing gold letters and a floating line
## under it. It pops in when the shop opens.
func _shop_sign() -> Control:
	var v := K.vbox(4)
	var plaque_text := K.label("SHOP", 40, K.GOLD)
	plaque_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var plaque := K.box(plaque_text, K.PANEL_DARK, 4, 8)
	var ps: StyleBoxFlat = plaque.get_theme_stylebox("panel").duplicate()
	ps.set_border_width_all(3)
	ps.border_color = K.GOLD.darkened(0.25)
	plaque.add_theme_stylebox_override("panel", ps)
	plaque.custom_minimum_size = Vector2(180, 0)
	v.add_child(K.center(plaque))
	var wave := "" if Token.reduced_motion else "[wave amp=10 freq=1.2]"
	var line := K.rich("%s[color=#%s]Improve your run![/color]%s" % [wave, K.GOLD.lightened(0.3).to_html(false), "[/wave]" if wave != "" else ""], 24)
	v.add_child(line)
	var p := K.box(v, K.PANEL, 8, 10)
	p.custom_minimum_size = Vector2(0, 150)
	# Motion: the plaque swings gently (a rotation, so the layout never moves) and the line's
	# letters float (a text effect). Both off with reduced motion.
	if not Token.reduced_motion:
		# The swing turns the plaque ±0.04 rad about its centre, which moves its unrotated corner
		# box about 3 px; the turn stays inside the panel's padding, so the layout check skips it.
		plaque.set_meta("layout_ignore", true)
		plaque.resized.connect(func(): plaque.pivot_offset = plaque.size / 2.0)
		var sway := plaque.create_tween().set_loops()
		sway.tween_property(plaque, "rotation", 0.04, 1.2).set_trans(Tween.TRANS_SINE)
		sway.tween_property(plaque, "rotation", -0.04, 1.2).set_trans(Tween.TRANS_SINE)
	if _last_phase != "shop":
		p.pivot_offset = Vector2(SIDE_W / 2.0, 75)
		p.scale = Vector2(0.6, 0.6)
		p.create_tween().tween_property(p, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return p


## A Boss rule in the sidebar: at most two lines, the font shrinking for long rules.
func _rule_text(text: String, col: Color) -> Label:
	var size := 16
	while size > 11 and K.font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > 2 * 270:
		size -= 1
	return K.para(text, size, col)


## The run's Rigor as a small numbered chip in its level's colour, placed before a
## requirement as the reference places the stake chip.
const RIGOR_COLOURS := [Color("e8e8e8"), Color("d9473f"), Color("3aa36a"), Color("2b2b33"), Color("3a74d9"), Color("8d5cd6"), Color("e08a3c"), Color("d8b13a")]


func _rigor_chip(d: int) -> Control:
	var lvl: int = clampi(Game.run.rigor if Game.run else 1, 1, RIGOR_COLOURS.size())
	var col: Color = RIGOR_COLOURS[lvl - 1]
	var l := K.label(str(lvl), int(d * 0.6), Color("2b2b33") if col.get_luminance() > 0.6 else Color.WHITE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var p := PanelContainer.new()
	var sb := K.sb(col, d, 0)
	sb.border_color = col.darkened(0.4)
	sb.set_border_width_all(2)
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = Vector2(d, d)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.tooltip_text = "Rigor %d" % lvl
	p.add_child(l)
	return p


func _with_rigor(amount: Control, d: int) -> Control:
	var h := K.hbox(6)
	h.add_child(_rigor_chip(d))
	h.add_child(amount)
	return h


## Animated headline text (letters pop in once per key, then float), as the reference's.
var _dyn_seen := {}


func _dyn(text: String, size: int, col: Color, key: String, delay := 0.0, amp := 2.0, max_w := 0.0) -> Control:
	var d := DynaText.new()
	d.text = text
	if max_w > 0.0:
		while size > 12 and K.font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > max_w:
			size -= 1
	d.font_size = size
	d.colour = col
	d.float_amp = amp
	d.pop_in = -1.0 if _dyn_seen.has(key) else delay
	_dyn_seen[key] = true
	return d


func _blind_box() -> Control:
	var run = Game.run
	if run.phase not in ["round", "cash_out", "lost"] or run.grid == null:
		if run.phase == "shop":
			return _shop_sign()
		var msg: String = {"blind_select": "Choose your\nnext Challenge", "won": "Q.E.D."}.get(run.phase, "")
		var pv := K.vbox(4)
		pv.alignment = BoxContainer.ALIGNMENT_CENTER
		if run.phase == "blind_select":
			var key := "prompt:%d:%d" % [run.ante, run.blind]
			pv.add_child(K.center(_dyn("Choose your", 28, K.WHITE, key + "a", 0.3)))
			pv.add_child(K.center(_dyn("next Challenge", 32, K.WHITE, key + "b", 0.5)))
		else:
			var t := K.label(msg, 30)
			t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			pv.add_child(t)
		if run.phase == "blind_select" and run.blind <= 2 and int(run.params.get("boss_rerolls", 0)) != 0:
			# Counterproof / Reformulation: under the prompt, as the reference places Reroll Boss.
			var rb := K.button("Reroll Boss  $%d" % Run.BOSS_REROLL_COST, K.RED, 20, Vector2(0, 48))
			var why: String = run.can_reroll_boss()
			rb.disabled = why != ""
			rb.tooltip_text = why
			rb.set_meta("sfx", "")
			rb.pressed.connect(func():
				var r: Dictionary = run.reroll_boss()
				if r.get("ok", false):
					Sound.play("boss", 1.1, 0.7)
					toast("New Boss: %s" % Game.run_entry("bosses", run.boss_id).get("name", ""))
				_act(r))
			pv.add_child(rb)
		var p := K.box(pv, K.PANEL, 8, 10)
		p.custom_minimum_size = Vector2(0, 150)
		return p
	var col := _blind_color(run.blind)
	var v := K.vbox(0)
	var name := _fitting(K.label(_blind_name(run.blind), 26), 270)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(K.box(name, col, 4, 10))
	var body := K.vbox(4)
	if run.has_relic("hilbert") and (run.blind == 2 or run.chaos_id != ""):
		body.add_child(_rule_text("Ability switched off by Hilbert", K.GOLD))
	elif run.blind == 2:
		body.add_child(_rule_text(Game.run_entry("bosses", run.boss_id)["effect"], K.WHITE))
	elif run.chaos_id != "":
		# Chaos Rules: the extra Boss rule, shown like a Boss rule (readable on every panel colour).
		body.add_child(_rule_text(Game.run_entry("bosses", run.chaos_id)["effect"], K.WHITE))
	var row := K.hbox(8)
	var chip := _chip(run.blind, 66)
	row.add_child(chip)
	var req := K.vbox(0)
	req.add_child(K.center(K.label("Score at least", 17)))
	var rq := _fitting(K.label(K.num(run.requirement), 36, K.RED), 170)
	req.add_child(K.center(_with_rigor(rq, 24)))
	req.add_child(K.center(K.rich("Reward: [color=#%s]%s[/color]" % [K.GOLD.to_html(false), "$".repeat(run.reward_for(run.blind))], 18, true, -1)))
	row.add_child(K.grow(K.box(req, K.PANEL_DARK, 4)))
	body.add_child(row)
	var bp := K.box(body, col.darkened(0.5), 6, 10)
	v.add_child(bp)
	return v


func _chip(b: int, size: int) -> Control:
	var c := Token.new()
	c.kind = "chip"
	c.float_motion = true
	c.accent = _blind_color(b)
	c.glyph = ["I", "II", Game.run_entry("bosses", Game.run.boss_id).get("name", "?").replace("The ", "").substr(0, 1)][b]
	if b == 2:
		c.accent = K.boss_color(Game.run.boss_id)
		c.art = "bosses/" + Game.run.boss_id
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
	if pv.has("pattern") and pv.get("hit", false):
		title = "%s + %s" % [_hand_name("patterns", pv["pattern"]), _hand_name("forms", pv["form"])]
		chips = pv["chips"]
		mult = pv["mult"]
	var v := K.vbox(4)
	hand_title = _fitting(K.label(title, 22), 290)
	hand_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hand_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hand_title.custom_minimum_size = Vector2(0, 30)
	v.add_child(hand_title)
	var h := K.hbox(4)
	chips_lbl = _fitting(K.label(K.num(chips), 38), 110)
	chips_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(K.grow(K.box(chips_lbl, K.BLUE, 4, 10)))
	h.add_child(K.label("×", 32, K.RED))
	mult_lbl = _fitting(K.label(K.num(mult), 38), 110)
	h.add_child(K.grow(K.box(mult_lbl, K.RED, 4, 10)))
	v.add_child(h)
	var box := K.box(v, K.PANEL, 6, 10)
	# Flames rise behind the box (drawn behind it, reaching above it) while the line's score
	# beats the requirement; hidden otherwise so it costs nothing.
	flame = ColorRect.new()
	flame.material = ShaderMaterial.new()
	flame.material.shader = FLAME_SHADER
	flame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flame.set_meta("layout_ignore", true)
	flame.visible = false
	# The box lays out its children, so the flame sits in a plain holder that the box fills
	# and draws behind it; inside the holder the flame is free to reach above the box.
	var holder := Control.new()
	holder.show_behind_parent = true
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.set_meta("layout_ignore", true)
	holder.add_child(flame)
	box.add_child(holder)
	return box


## The selected line in the sidebar: its target, the expression with the operators the game
## found, how many combinations hit, the estimated score, and the selected special cell.
func _line_info() -> Control:
	var run = Game.run
	var line: Dictionary = run.grid.lines[sel_line]
	var cells: Array = line["cells"]
	var v := K.vbox(4)
	var head := K.hbox(6)
	head.add_child(K.grow(K.label(("Across" if line["dir"] == "across" else "Down") + " line", 17, K.GREY)))
	head.add_child(K.label("target ?" if run.target_hidden(sel_line) else "target %d" % line["target"], 20, K.WHITE))
	v.add_child(head)
	var best: Dictionary = run.best_ops(sel_line)
	var pr := pv_cache
	var filled: int = pr.get("filled", 0)
	if best["found"]:
		var nums := cells.map(func(c): return run.digit_at(c))
		var size := int(clamp(250.0 / (nums.size() * 2 + 1), 16, 26))
		if best.get("bracketed", false) or int(best.get("off", 0)) > 0:
			# Brackets or a near miss: show the reading the game found, and how close it is.
			var txt: String = "%s = %d" % [best["text"], best["value"]]
			var lab := _fitting(K.label(txt, size, K.GOLD), 280)
			lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(K.box(lab, Color(0, 0, 0, 0.35), 4, 8))
			if int(best["off"]) > 0:
				var pen: float = run.near_mult(int(best["off"]))
				v.add_child(K.center(K.label("within %d of %d%s" % [best["off"], line["target"], "" if pen == 1.0 else " · ×%s score" % str(pen)], 15, K.ORANGE)))
		else:
			v.add_child(K.box(_expr_row(nums, best["ops"], line["target"], size), Color(0, 0, 0, 0.35), 4, 8))
		v.add_child(K.center(K.label("best of %d way%s · scores %s" % [best["ways"], "" if best["ways"] == 1 else "s", K.num(best["score"])], 16, K.GREEN)))
	elif filled < cells.size():
		var left: int = cells.size() - filled
		v.add_child(K.center(K.label("Write %d more digit%s" % [left, "" if left == 1 else "s"], 18, K.GREY)))
	else:
		v.add_child(K.para("No operators reach %d. Change a digit or Rewrite." % line["target"], 17, K.RED))
	var sp: Dictionary = run.grid.specials.get(sel_cell, {})
	if not sp.is_empty():
		# A cell can carry a coating, a mark and a finish together: one compact paragraph.
		var bits := []
		for k in ["coating", "mark", "finish"]:
			if sp.has(k):
				var one := {k: sp[k]}
				bits.append("[color=#%s]%s[/color]: %s" % [_special_color(one).lightened(0.3).to_html(false), _special_name(one), K.effect_bbcode(_special_effect(one))])
		if bits.size() == 1:
			bits[0] = bits[0].replace("[/color]:", " cell[/color]:")
		v.add_child(K.rich(" ".join(bits), 14 if bits.size() == 1 else 11, false))
	return K.box(v, K.PANEL, 6, 10)


func _counter(title: String, value: String, color: Color, key := "") -> Control:
	var v := K.vbox(0)
	v.add_child(K.center(K.label(title, 16)))
	var val := K.label(value, 30, color)
	if key != "":
		counter_nodes[key] = val
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(K.box(val, K.PANEL_DARK, 0, 8))
	return K.grow(K.box(v, K.PANEL, 4, 10))


func _animate_score() -> void:
	var run = Game.run
	var target := float(run.score - pending_score) if run.phase in ["round", "cash_out", "lost", "won"] else 0.0
	if target < shown_score:
		shown_score = target
	_say(score_lbl, K.num(shown_score))
	if shown_score != target:
		var tw := score_lbl.create_tween()
		tw.tween_method(func(v: float):
			shown_score = v
			if is_instance_valid(score_lbl):
				_say(score_lbl, K.num(v)), shown_score, target, 0.5)


# ── Top row: Relics, Upgrades and Tools ─────────────────────────────────────────

## The Relics column: Relics top to bottom in scoring order, sized so the column always fits
## the screen (two narrower columns when there are many), and held Lemmas under them.
func _relic_rail() -> Control:
	var run = Game.run
	var v := K.vbox(6)
	var cap := K.label("Relics %d/%d" % [run.relic_count(), run.params["mod_slots"]], 16)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(cap)
	var n: int = maxi(run.modifiers.size(), 1)
	var lemma_h := 0.0 if run.lemmas.is_empty() else 30.0 * ceili(mini(run.lemmas.size(), 9) / 3.0) + 30.0
	var avail: float = get_viewport_rect().size.y - 20.0 - 30.0 - 24.0 - lemma_h
	var cols := 1
	# Only the card, as in the reference: names were too small to read here; a tap shows them.
	var RAIL := Vector2(TOKEN.x, 124)
	var th: float = minf(RAIL.y, (avail - 8.0 * (n - 1)) / n)
	if th < 92.0 and n > 1:
		cols = 2
		var rows := ceili(n / 2.0)
		th = minf(RAIL.y, (avail - 8.0 * (rows - 1)) / rows)
	th = maxf(th, 40.0)
	var tsize := Vector2(minf(RAIL.x if cols == 1 else 80.0, th * 0.75 + 2.0), th)   # two columns stay narrow enough for 1600 px
	var grid := GridContainer.new()
	grid.columns = cols
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 8)
	grid.custom_minimum_size = Vector2(tsize.x * cols + 6 * (cols - 1), 0)
	var face_down: bool = run.phase == "round" and run.boss_state.get("face_down", false) and run.active_boss() != null
	var off_relic: int = int(run.boss_state.get("off_relic", -1)) if run.active_boss() and run.active_boss().id == "null_function" else -1
	for i in run.modifiers.size():
		var m = run.modifiers[i]
		var c := _relic_token(m.id, m.data, tsize)
		c.show_title = false
		if face_down:
			c.title = "?"                  # The Permutation: shuffled and face down
			c.art = ""                     # and no picture to give it away
			c.glyph = "?"
			c.accent = K.GREY
		if i == off_relic or m.state.get("disabled", false):
			c.modulate = Color(0.45, 0.45, 0.5, 0.8)   # switched off (Null Function, Transient ran out)
		_sticker_badges(c, m.state)
		if m.state.get("finish", "") != "":
			c.material = _finish_material(m.state["finish"], tsize, float(i * 5))
			c.material.set_shader_parameter("origin", tsize / 2.0)
		c.selected = sel_card == "mod:%d" % i
		c.draggable = true
		c.tapped.connect(func(_c): _toggle_card("mod:%d" % i))
		c.dropped.connect(_on_mod_dropped.bind(i))
		mod_nodes.append(c)
		grid.add_child(c)
	var box := K.box(grid, Color(0, 0, 0, 0.28), 3, 10)
	box.custom_minimum_size = Vector2(0, maxf(0.0, avail + 20.0))
	v.add_child(box)
	if not run.lemmas.is_empty():
		# Held Lemmas: small tokens under the Relics, waiting for their moment.
		v.add_child(K.label("Lemmas", 14, K.GREY))
		var lg := GridContainer.new()
		lg.columns = 3
		lg.add_theme_constant_override("h_separation", 4)
		lg.add_theme_constant_override("v_separation", 4)
		for i in mini(run.lemmas.size(), 9):
			var lt := _lemma_token(run.lemmas[i], Vector2(30, 30))
			lt.selected = sel_card == "lemma:%d" % i
			lt.tapped.connect(func(_c): _toggle_card("lemma:%d" % i))
			lemma_nodes.append(lt)
			lg.add_child(lt)
		v.add_child(K.center(lg))
		if run.lemmas.size() > 9:
			v.add_child(K.label("+%d" % (run.lemmas.size() - 9), 14))
	return v


## Upgrades & Tools: the top of the right column.
func _cons_box() -> Control:
	var run = Game.run
	var cv := K.vbox(0)
	var crow := K.hbox(10)
	crow.alignment = BoxContainer.ALIGNMENT_CENTER
	crow.custom_minimum_size = Vector2(TOKEN.x * 2 + 20, TOKEN.y)
	for i in run.consumables.size():
		var c := _item_token(run.consumables[i], TOKEN)
		if run.consumables[i].get("finish", "") != "":
			c.material = _finish_material(run.consumables[i]["finish"], TOKEN, float(i * 11))
			c.material.set_shader_parameter("origin", TOKEN / 2.0)
		c.selected = sel_card == "cons:%d" % i or (not targeting.is_empty() and targeting["index"] == i)
		c.tapped.connect(func(_c): _toggle_card("cons:%d" % i))
		cons_nodes.append(c)
		crow.add_child(c)
	cv.add_child(K.box(crow, Color(0, 0, 0, 0.28), 3, 12))
	var cl := K.label("Upgrades & Tools %d/%d" % [run.cons_count(), run.params["consumable_slots"]], 16)
	cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(cl)
	return cv


## A Relic (the game's Modifier) as a hexagonal medallion.
func _relic_token(id: String, data: Dictionary, size: Vector2) -> Token:
	var c := Token.new()
	c.kind = "relic"
	c.float_motion = true
	c.title = data.get("name", id)
	c.glyph = MOD_GLYPH.get(id, _initials(c.title))
	c.accent = K.rarity_color(data.get("rarity", "common"))
	c.art = "relic_scenes/" + id
	c.custom_minimum_size = size
	return c


## An Upgrade (Planet: levels a Pattern; Moon: levels a Form) as an orb.
## Token for an Upgrade or a Tool, from a consumable or shop entry {"id", "kind"}.
func _item_token(it: Dictionary, size: Vector2) -> Token:
	if it.get("kind", "") == "anomaly":
		var ae: Dictionary = Game.run_entry("anomalies", it["id"])
		var a := Token.new()
		a.kind = "anomaly"
		a.float_motion = true
		a.title = ae.get("name", it["id"])
		a.glyph = _initials(a.title)
		a.accent = ANOMALY_COLOUR
		a.art = "anomalies/" + it["id"]
		a.custom_minimum_size = size
		return a
	if it.get("kind", "") != "tool":
		return _upgrade_token(it["id"], size)
	var e: Dictionary = Game.run_entry("tools", it["id"])
	var c := Token.new()
	c.kind = "tool"
	c.float_motion = true
	c.title = e.get("name", it["id"])
	c.glyph = _initials(c.title)
	c.accent = Color("3aa38f")
	c.art = "tools/" + it["id"]
	c.custom_minimum_size = size
	return c


## Catalog entry for a consumable / shop entry.
func _item_entry(it: Dictionary) -> Dictionary:
	var kind: String = {"modifier": "modifiers", "tool": "tools", "anomaly": "anomalies"}.get(it.get("kind", ""), "celestials")
	return Game.run_entry(kind, it["id"])


const ANOMALY_COLOUR := Color("9b6cff")


## Badge text and colour for a consumable or shop entry.
func _item_badge(it: Dictionary, e: Dictionary) -> Array:
	match it.get("kind", ""):
		"tool": return ["Tool", Color("3aa38f")]
		"anomaly": return ["Anomaly", ANOMALY_COLOUR]
		"cell": return ["Cell", Color("b08d4f")]
		"modifier": return [e.get("rarity", "").capitalize(), K.rarity_color(e.get("rarity", ""))]
	return [e.get("kind", ""), K.BLUE]


## A short message for what a Tool did.
func _tool_result_text(r: Dictionary) -> String:
	if r.get("nope", false):
		return "Nope! Nothing this time"
	if r.has("note"):
		return r["note"]
	if r.get("new_grid", false):
		return "A new grid: +1 Play, −$5"
	if r.has("dollars"):
		return ("+$%d" if int(r["dollars"]) >= 0 else "−$%d") % absi(int(r["dollars"]))
	if r.has("created"):
		return "Created: " + ", ".join(r["created"].map(func(id):
			for kind in ["tools", "celestials", "modifiers"]:
				var e: Dictionary = Game.run_entry(kind, id)
				if not e.is_empty():
					return e["name"]
			return id))
	if r.has("finish") and r.has("relic"):
		var fname: String = str(r["finish"]).capitalize()
		return "%s gained %s %s finish" % [Game.run_entry("modifiers", r["relic"]).get("name", ""), "an" if fname.begins_with("I") or fname.begins_with("E") else "a", fname]
	if r.get("levelled", "") == "all":
		return "Every Pattern and Form levelled up"
	if r.has("levelled"):
		return "%s levelled up" % _level_name(r["levelled"])
	if r.has("relic"):
		return "%s kept, %d other Relic%s gone" % [Game.run_entry("modifiers", r["relic"]).get("name", ""), r.get("destroyed", 0), "" if r.get("destroyed", 0) == 1 else "s"]
	return "Done"


func _upgrade_token(id: String, size: Vector2) -> Token:
	var e: Dictionary = Game.run_entry("celestials", id)
	var c := Token.new()
	c.kind = "upgrade"
	c.float_motion = true
	c.title = e.get("name", id)
	c.glyph = "moon" if id.begins_with("moon_") else "planet"
	c.accent = Color("6fb4ff") if id.begins_with("planet_") else Color("cfd6e6")
	c.art = "upgrades/" + id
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
	# The column reads top to bottom (left to right within a row when there are two columns).
	var vc := card.visual_center()
	var to := 0
	for k in mod_nodes.size():
		var oc: Vector2 = mod_nodes[k].get_global_rect().get_center()
		if k != i and (oc.y < vc.y - 20.0 or (absf(oc.y - vc.y) <= 20.0 and oc.x < vc.x)):
			to += 1
	if to != i:
		Sound.play("slide", 1.1, 0.7)
		Game.run.move_modifier(i, to)
		sel_card = ""
		Game.save()
	refresh()


## Sells a Relic: a quick paper scrunch with the coin.
func _sell(i: int) -> void:
	var node: Control = mod_nodes[i] if i < mod_nodes.size() else null
	var r: Dictionary = Game.run.sell_modifier(i)
	if r.get("ok", true):
		Sound.play("scrunch", randf_range(0.95, 1.05), 0.8)
		_dissolve_ghost(node)
	_act(r)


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
			effect = m.effect_text()
			badge = m.data.get("rarity", "").capitalize()
			badge_col = K.rarity_color(m.data.get("rarity", ""))
			if m.state.get("finish", "") != "":
				badge = str(m.state["finish"]).capitalize() + " · " + badge
			if run.phase == "round" and run.boss_state.get("face_down", false) and run.active_boss() != null:
				name = "?"
				effect = "Face down: The Permutation shuffled your Relics. They show again when the Challenge ends."
				badge = "Hidden"
			if m.state.has("transient"):
				badge = ("Switched off · " if m.state.get("disabled", false) else "Transient %d · " % int(m.state["transient"])) + badge
			if m.state.get("leased", false):
				badge = "Leased −$3/round · " + badge
			if Run.is_constant(m):
				badge = "Constant · " + badge   # cannot be sold or destroyed
			else:
				buttons.append(["Sell\n$%d" % run.sell_value(m), K.GREEN, func(): _sell(i)])
		"cons":
			if i >= cons_nodes.size():
				return
			var it: Dictionary = run.consumables[i]
			var e: Dictionary = _item_entry(it)
			card = cons_nodes[i]
			name = e["name"]
			effect = e["effect"]
			var is_tool: bool = it["kind"] == "tool" or it["kind"] == "anomaly"
			var bd: Array = _item_badge(it, e)
			badge = bd[0]
			badge_col = bd[1]
			if it.get("finish", "") == "inverse":
				badge = "Inverse · " + badge   # takes no slot
			buttons.append(["Use", K.RED, func():
				if is_tool and Tools.chooses_targets(it["id"]):
					_start_targeting(i)
					return
				var r: Dictionary = run.use_consumable(i)
				if r.get("ok", false):
					if it["kind"] == "anomaly":
						Sound.play("whoosh", 0.8, 0.6)
					toast(_tool_result_text(r) if is_tool else e["effect"])
					Sound.play("dissolve", randf_range(0.95, 1.05), 0.6)   # the used item fades away
					_dissolve_ghost(card, Color(0.75, 0.9, 1.0), Color(0.45, 0.4, 0.95))
				_act(r)])
		"shop":
			if i >= shop_nodes.size():
				return
			var it: Dictionary = run.shop["items"][i]
			var e: Dictionary = _item_entry(it)
			if it["kind"] == "cell":
				var cell_parts := []
				for k in ["coating", "mark", "finish"]:
					if it["cell"].has(k):
						cell_parts.append("%s: %s" % [_special_name({k: it["cell"][k]}), _special_effect({k: it["cell"][k]})])
				e = {"name": "Special cell", "effect": " ".join(cell_parts) + " Joins your cells: on this grid and every new one."}
			name = e["name"]
			effect = e["effect"]
			var bd: Array = _item_badge(it, e)
			badge = bd[0]
			badge_col = bd[1]
			if it.get("finish", "") != "":
				badge = str(it["finish"]).capitalize() + " · " + badge
			if it.get("sticker", "") != "":
				badge = {"constant": "Constant", "transient": "Transient (5 rounds)"}[it["sticker"]] + " · " + badge
			if it.get("leased", false):
				badge = "Leased −$3/round · " + badge
			# Buying is the gold Buy button that shows under the selected item (and Buy & Use beside it).
		"lemma", "offer":
			var l: Dictionary
			if parts[0] == "lemma":
				if i >= lemma_nodes.size():
					return
				l = run.lemmas[i]
				card = lemma_nodes[i]
			else:
				if not offer_nodes.has(i):
					return
				l = run.blind_lemmas[i]
				card = offer_nodes[i]
			var e: Dictionary = Game.run_entry("lemmas", l["id"])
			name = e.get("name", l["id"])
			effect = _lemma_effect(l)
			badge = "Lemma · " + LEMMA_WHEN.get(Lemmas.when(l["id"]), "")
			badge_col = _lemma_colour(l["id"])
		"thm":
			var t: Dictionary = run.shop.get("theorem2" if i == 1 else "theorem", {})
			if t.is_empty() or i >= theorem_nodes.size():
				return
			var e: Dictionary = Game.run_entry("theorems", t["id"])
			card = theorem_nodes[i]
			name = e.get("name", "")
			effect = e.get("effect", "")
			var req: String = e.get("requires", "—")
			badge = "Theorem" if req in ["—", ""] else "Needs " + req
			badge_col = K.PURPLE
		"pack":
			if i >= pack_nodes.size():
				return
			var pk: Dictionary = run.shop["packs"][i]
			var spec: Array = Run.PACK_SIZES[pk["id"]][pk["size"]]
			card = pack_nodes[i]
			name = "%s · %s" % [Game.run_entry("packs", pk["id"]).get("name", ""), str(pk["size"]).capitalize()]
			effect = "Choose %d of %d %s." % [spec[1], spec[0], {"orbit_p": "Upgrades (used at once)", "toolkit_p": "Tools (grid Tools are kept for a Challenge)", "anomaly_p": "Anomalies (grid Anomalies are kept for a Challenge)", "tile_p": "special cells (placed on this grid and every new one)"}.get(pk["id"], "Relics")]
			badge = "Pack"
			badge_col = PACK_COLOUR.get(pk["id"], K.PURPLE)
	if card == null or not is_instance_valid(card):
		return
	var tip := _tip_box(name, effect, badge, badge_col)
	tip.set_meta("tip", true)
	fx.add_child(tip)
	tip.reset_size()
	var r := card.get_global_rect()
	if parts[0] in ["shop", "thm", "pack"] and card.get_parent() and card.get_parent().get_parent() is Control:
		r = (card.get_parent().get_parent() as Control).get_global_rect()   # include the price tag above it
	var below := r.position.y < 260
	var vw := get_viewport_rect().size.x
	tip.position = Vector2(clamp(r.get_center().x - tip.size.x / 2.0, edge_l + SIDE_W + 20, vw - 20 - tip.size.x),
		r.end.y + 10 if below else r.position.y - tip.size.y - 28)
	if parts[0] in ["shop", "thm", "pack"]:
		# As in the reference, a shop item's tip opens to its left, level with it.
		var vh := get_viewport_rect().size.y
		var x := r.position.x - 12.0 - tip.size.x
		if x < edge_l + SIDE_W + 20.0:
			x = r.end.x + 12.0   # no room on the left: to its right instead
		tip.position = Vector2(clampf(x, edge_l + SIDE_W + 20.0, vw - 10.0 - tip.size.x), clampf(r.get_center().y - tip.size.y / 2.0, 10.0, vh - 10.0 - tip.size.y))
	var rail: bool = parts[0] in ["mod", "cons", "lemma"]
	var bw := 0.0
	if rail and not buttons.is_empty():
		bw = 84.0 + 6.0
	var rx: float = r.position.x
	if parts[0] in ["mod", "lemma"] and is_instance_valid(relic_rail):
		rx = relic_rail.get_global_rect().position.x    # left of the whole column (two columns)
	if rail:
		# The Relics and Upgrades columns are at the right: the tip opens to their left, toward
		# the grid, with Sell / Use between the tip and the column.
		var vh2 := get_viewport_rect().size.y
		tip.position = Vector2(maxf(edge_l + SIDE_W + 20.0, rx - 12.0 - bw - tip.size.x),
			clampf(r.get_center().y - tip.size.y / 2.0, 10.0, vh2 - 10.0 - tip.size.y))
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bx := r.end.x + 6
	if rail:
		bx = rx - 6 - 84
	for k in buttons.size():
		var b := K.button(buttons[k][0], buttons[k][1], 20, Vector2(84, 60))
		b.set_meta("sfx", {"Buy": "", "Sell": "coin", "Use": "tool"}.get(str(buttons[k][0]).split("\n")[0], "button"))
		b.pressed.connect(buttons[k][2])
		b.set_meta("tip", true)
		fx.add_child(b)
		b.reset_size()
		if parts[0] == "shop":
			b.custom_minimum_size = Vector2(r.size.x, 58)
			b.reset_size()
			b.position = Vector2(r.position.x, r.end.y + 8)
			tip.position.y = r.position.y - tip.size.y - 52
		else:
			# Beside the token: to its right, or to its left when there is no room on screen.
			if bx + b.size.x > vw - 10:
				bx = r.position.x - 6 - b.size.x
			b.position = Vector2(bx, r.position.y + 10 + k * 66)
		b.position.x = clampf(b.position.x, 10, vw - 10 - b.size.x)
		b.position.y = clampf(b.position.y, 10, get_viewport_rect().size.y - 10 - b.size.y)
	tip.position.y = clampf(tip.position.y, 10, get_viewport_rect().size.y - 10 - tip.size.y)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE


## A tip laid out as the reference's card popup: a light frame around a dark panel with the
## name, the effect on a white box, and one badge per property (rarity or type last); a
## finish or sticker also gets an info box beside it saying what it does.
func _tip_box(name: String, effect: String, badge: String, badge_col: Color) -> Control:
	var frame := K.panel(Color("b8c4cc"), 4)
	var p := K.panel(K.PANEL_DARK, 8)
	frame.add_child(p)
	var v := K.vbox(6)
	p.add_child(v)
	v.add_child(K.center(K.label(name, 26)))
	var eff := K.box(K.rich("[color=#343a46]%s[/color]" % K.effect_bbcode(effect), 20, true, 270), K.CARD_FACE, 8)
	v.add_child(eff)
	var infos := []
	if badge != "":
		var parts := badge.split(" · ")
		var row := K.hbox(6)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		for k in parts.size():
			var part: String = parts[k]
			var key := _badge_key(part)
			var col: Color = badge_col if k == parts.size() - 1 else BADGE_COLOUR.get(key, K.PANEL_INNER)
			row.add_child(K.box(K.label(part, 17), col, 3, 12))
			if key != "":
				var tm: Dictionary = Game.run_entry("tile_mods", key)
				if not tm.is_empty():
					infos.append([str(tm.get("name", part)).get_slice(" (", 0), tm.get("effect", "")])
		v.add_child(row)
	if infos.is_empty():
		return frame
	var h := K.hbox(8)
	h.add_child(frame)
	var iv := K.vbox(6)
	for inf in infos:
		var ib := K.vbox(2)
		ib.add_child(K.center(K.label(inf[0], 20, K.PANEL_DARK)))
		ib.add_child(K.rich("[color=#343a46]%s[/color]" % K.effect_bbcode(inf[1]), 17, true, 200))
		iv.add_child(K.box(ib, Color("d4dde3"), 6, 8))
	h.add_child(iv)
	return h


const BADGE_COLOUR := {"etched": Color("4f86c6"), "prismatic": Color("d0504a"), "fractal": Color("8d5cd6"),
	"inverse": Color("3c3456"), "constant_s": Color("8d5cd6"), "transient_s": Color("e08a3c"), "leased_s": Color("c9a23a")}


## The catalog key for a badge word (finishes and stickers), or "" for others.
func _badge_key(part: String) -> String:
	var w := part.get_slice(" ", 0).to_lower()
	match w:
		"etched", "prismatic", "fractal", "inverse": return w
		"constant": return "constant_s"
		"transient", "switched": return "transient_s"
		"leased": return "leased_s"
	return ""


# ── Challenge select ────────────────────────────────────────────────────────────

## Width left for the main area between the sidebar and the Relics and right columns.
func _main_width() -> float:
	var sep: int = root.get_theme_constant("separation")
	var w: float = get_viewport_rect().size.x - 20.0 - edge_l - edge_r - SIDE_W - sep
	for rail in [relic_rail, right_rail]:
		if rail:
			w -= rail.get_combined_minimum_size().x + sep
	return w


func _blind_select(main: VBoxContainer, entering: bool) -> void:
	var run = Game.run
	var h := K.hbox(16)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	var card_w: float = clampf((_main_width() - 32.0) / 3.0 - 10.0, 180.0, 300.0)
	for b in 3:
		var current: bool = b == run.blind
		var col := _blind_color(b)
		var p := K.panel(K.PANEL_DARK if current else K.PANEL_DARK.lerp(Color.BLACK, 0.2), 10)
		p.custom_minimum_size = Vector2(card_w, 0)
		p.size_flags_vertical = Control.SIZE_SHRINK_END
		var v := K.vbox(8)
		p.add_child(v)
		var state := "Select" if current else ("Skipped" if run.skipped.has(b) else ("Defeated" if b < run.blind else "Upcoming"))
		var sb := K.button(state, K.ORANGE if current else K.PANEL_INNER, 28, Vector2(0, 62))
		sb.disabled = not current
		sb.pressed.connect(func():
			_reset_round_ui()
			_act(run.start_blind())
			if run.area_new.size() > 0 and run.blind > 0:
				toast("%d new line%s open up" % [run.area_new.size(), "" if run.area_new.size() == 1 else "s"])
			if not run.start_rewritten.is_empty():
				toast("This Challenge's rules made %d clue%s impossible: rewritten for free" % [run.start_rewritten.size(), "" if run.start_rewritten.size() == 1 else "s"]))
		v.add_child(sb)
		var inner := K.vbox(8)
		inner.add_child(K.box(K.center(_dyn(_blind_name(b), 28, K.WHITE if current else K.GREY, "bname:%d:%d:%s" % [run.ante, b, run.boss_id], 0.2 + b * 0.1, 1.5 if current else 0.0, card_w - 60.0)), col, 4, 10))
		var offers: bool = b < 2 and b >= run.blind and b < run.blind_lemmas.size()
		inner.add_child(K.center(_chip(b, 84 if offers else 100)))
		var effect: String = "" if b < 2 else Game.run_entry("bosses", run.boss_id)["effect"]
		if b == 2 and run.has_relic("hilbert"):
			effect = "Ability switched off by Hilbert"
		if b < 2 and run.bag_id == "chaos":
			# Chaos Rules: the current Challenge shows its rule; later ones roll when they come up.
			effect = "Chaos: " + Game.run_entry("bosses", run.chaos_id)["effect"] if b == run.blind and run.chaos_id != "" else "Chaos: a random Boss rule"
		if effect != "" or not offers:
			var e := K.para(effect, 18)
			e.custom_minimum_size = Vector2(0, 46)
			inner.add_child(e)
		var req := K.vbox(0)
		req.add_child(K.center(K.label("Score at least", 18)))
		req.add_child(K.center(_with_rigor(K.label(K.num(run.requirement_for(run.ante, b)), 40, K.RED), 28)))
		req.add_child(K.center(K.rich("Reward: [color=#%s]%s+[/color]" % [K.GOLD.to_html(false), "$".repeat(run.reward_for(b))], 22, true, -1)))
		inner.add_child(K.box(req, Color(0, 0, 0, 0.35), 6, 10))
		if offers:
			inner.add_child(_skip_offer(b, current, card_w))
		elif b == 2 and run.blind <= 2:
			# Under the Boss, as in the reference: beating it raises the Ante.
			var up := K.vbox(0)
			up.add_child(K.center(_dyn("Up the Ante", 22, K.ORANGE, "upante:%d" % run.ante, 1.2)))
			up.add_child(K.center(K.label("Raise all Challenges", 17, K.WHITE)))
			up.add_child(K.center(K.label("Refresh Challenges", 17, K.WHITE)))
			inner.add_child(K.box(up, Color(0, 0, 0, 0.12), 6, 8))
		v.add_child(K.box(inner, col.darkened(0.55), 8, 10))
		if not current:
			p.modulate = Color(0.75, 0.75, 0.75, 0.85)
		h.add_child(p)
		if entering:
			# The three Challenges are dealt out together: one riffle, not three slides.
			_rise(p, b * 0.08, 700.0, "fan" if b == 0 else "")
	main.add_child(h)
	if not run.pack_open.is_empty() and overlay == null:
		_open_pack_screen.call_deferred()     # a free Pack from a Lemma


# ── Lemmas ───────────────────────────────────────────────────────────────────────

const LEMMA_WHEN := {"now": "acts at once", "select": "acts when Challenges are shown",
	"round_start": "acts in the next Challenge", "cash_out": "pays after a Boss",
	"shop_start": "acts in the next shop", "shop_relic": "acts in the next shop",
	"shop_modify": "acts in the next shop", "shop_theorem": "acts in the next shop",
	"shop_final": "acts in the next shop", "lemma_added": "acts on the next Lemma"}


func _lemma_colour(id: String) -> Color:
	if Lemmas.PACK.has(id):
		return PACK_COLOUR[Lemmas.PACK[id]]
	match id:
		"speed_l", "garbage_l", "handy_l", "economy_l", "investment_l": return K.GOLD
		"coupon_l", "d6_l", "theorem_l": return K.GREEN
		"uncommon_l", "rare_l", "topup_l": return K.RED
		"etched_l", "prismatic_l", "fractal_l", "double_l": return K.PURPLE
		"boss_l": return K.ORANGE
	return K.BLUE


func _lemma_token(l: Dictionary, size: Vector2) -> Token:
	var e: Dictionary = Game.run_entry("lemmas", l["id"])
	var t := Token.new()
	t.kind = "lemma"
	t.title = e.get("name", l["id"])
	t.glyph = _initials(t.title.trim_suffix(" Lemma"))
	t.accent = _lemma_colour(l["id"])
	t.art = "lemmas/" + l["id"]
	t.show_title = size.y >= 80
	t.custom_minimum_size = size
	return t


## A Lemma's effect text, with its Pattern named (Orbital Lemma).
func _lemma_effect(l: Dictionary) -> String:
	var eff: String = Game.run_entry("lemmas", l["id"]).get("effect", "")
	if l.has("pattern"):
		eff = eff.replace("a random Pattern", _hand_name("patterns", l["pattern"]))
	return eff


## On the Minor and Major Challenge, as in the reference: "or", the Lemma for skipping it
## (tap it for what it does), and a grey Skip button.
func _skip_offer(b: int, current: bool, _card_w := 300.0) -> Control:
	var run = Game.run
	var l: Dictionary = run.blind_lemmas[b]
	var v := K.vbox(2)
	v.add_child(K.center(K.label("or", 20, K.WHITE)))
	var row := K.hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var tok := _lemma_token(l, Vector2(60, 60))
	tok.selected = sel_card == "offer:%d" % b
	tok.tapped.connect(func(_c): _toggle_card("offer:%d" % b))
	offer_nodes[b] = tok
	row.add_child(tok)
	# Blue while it works: in grey, as the reference has it, it looked switched off.
	var sk := K.button("Skip", K.BLUE if current else K.PANEL_INNER, 20, Vector2(100, 48))
	sk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sk.one_press = true
	sk.disabled = not current
	sk.set_meta("sfx", "")
	sk.pressed.connect(func():
		Sound.play("button", 0.9, 0.8)
		Sound.play("slide", 1.0, 0.7)
		_act(run.skip_blind()))
	row.add_child(sk)
	v.add_child(row)
	return K.box(v, Color(0, 0, 0, 0.3), 6, 8)


## What Lemmas just did: one toast, a sound for money, a dull one for "Nope".
func _show_lemma_events() -> void:
	var run = Game.run
	if run == null or run.lemma_events.is_empty():
		return
	var parts := []
	var money := false
	var nope := false
	for ev in run.lemma_events:
		if ev["id"] == "":
			parts.append(ev.get("text", ""))   # a cell mark (Orbit, Insight)
		else:
			parts.append("%s: %s" % [Game.run_entry("lemmas", ev["id"]).get("name", ev["id"]), ev.get("text", "")])
		money = money or int(ev.get("dollars", 0)) > 0
		nope = nope or ev.get("nope", false)
	run.lemma_events = []
	if parts.size() > 3:
		parts = parts.slice(0, 3) + ["…"]
	toast("  ·  ".join(parts))
	if money:
		Sound.play("coin", 1.0, 0.8)
	Sound.play("cancel" if nope else "sparkle", 1.3 if nope else 1.1, 0.5)


# ── Round: the grid ─────────────────────────────────────────────────────────────

func _reset_round_ui() -> void:
	sel_line = -1
	sel_cell = Vector2i(-1, -1)
	shown_score = 0.0
	sel_card = ""


func _current_preview() -> Dictionary:
	var run = Game.run
	if run.phase != "round" or sel_line < 0 or not run.grid.is_open(sel_line):
		return {}
	return run.preview(sel_line)


func _round(main: VBoxContainer) -> void:
	var playing: bool = Game.run.phase == "round" or busy
	var mid := K.hbox(10)
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var gv := K.vbox(6)
	gv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.add_child(gv)
	builder_node = gv
	main.add_child(mid)
	# Measure what sits above the grid and beside it (the keypad column) once in the tree
	# (theme applied), so the cells take exactly the space that is left.
	var used_h := 0.0
	for c in main.get_children():
		if c != mid:
			used_h += c.get_combined_minimum_size().y + main.get_theme_constant("separation")
	var sep: int = root.get_theme_constant("separation")
	if playing and right_rail:
		right_rail.add_child(_keypad())
	var used_w := 20.0 + edge_l + edge_r + SIDE_W + sep
	for rail in [relic_rail, right_rail]:
		if rail:
			used_w += rail.get_combined_minimum_size().x + sep
	var vs := get_viewport_rect().size
	gv.add_child(_grid_view(vs.y - 20.0 - used_h, vs.x - used_w))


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
	var cells: Array = run.grid.lines[i]["cells"]
	if cell != Vector2i(-1, -1) and cells.has(cell):
		sel_cell = cell
		return
	sel_cell = cells[0]
	for c in cells:
		if not run.is_locked(c) and run.digit_at(c) < 0:
			sel_cell = c
			return


## The grid in the space under the top row and between the sidebar and the keypad column
## (`height` × `width`, measured by _round): a clipped frame of fog with the revealed area drawn
## on a world layer that the camera pans and zooms.
var stuck := {}                 # lines no digits can solve any more (li → true)


func _grid_view(height: float, width: float) -> Control:
	stuck = Game.run.stuck_lines()   # once per drawing, not once per clue
	var run = Game.run
	var g = run.grid
	var fsize := Vector2(maxf(100.0, width - 16.0), maxf(100.0, height - 16.0))
	var goal := _cam_goal_for(g.view_rect())
	var now := Time.get_ticks_msec() / 1000.0
	if g.get_instance_id() != cam_grid:
		# A new grid (a new Ante, or a loaded run): the camera starts on it; its lines draw in.
		cam_grid = g.get_instance_id()
		seen_cells = {}
		reveal_at = {}
		if cam_tween:
			cam_tween.kill()
		cam = goal
		cam_goal = goal
	elif goal != cam_goal:
		cam_goal = goal
		if cam_tween:
			cam_tween.kill()
		if Token.reduced_motion:
			cam = goal
		else:
			cam_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			cam_tween.tween_method(_set_cam, cam, goal, _step(0.45))
	_mark_reveals(g, now)
	var sel_cells: Array = g.lines[sel_line]["cells"] if sel_line >= 0 else []
	var status: String = run.line_status(sel_line) if sel_line >= 0 else ""
	var frame := Control.new()
	frame.custom_minimum_size = fsize
	frame.clip_contents = true
	var world := Control.new()
	world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(world)
	# Build every cell the camera can show on its way from `cam` to `cam_goal`, plus a margin.
	var lo := Vector2i(999, 999)
	var hi := Vector2i(-999, -999)
	for r in [cam, cam_goal]:
		var half: Vector2 = fsize / (2.0 * PITCH * _cam_scale(r, fsize))
		var ctr: Vector2 = r.position + r.size / 2.0
		lo = Vector2i(mini(lo.x, floori(ctr.x - half.x) - 1), mini(lo.y, floori(ctr.y - half.y) - 1))
		hi = Vector2i(maxi(hi.x, ceili(ctr.x + half.x) + 1), maxi(hi.y, ceili(ctr.y + half.y) + 1))
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var c := Vector2i(x, y)
			var node: Control
			if g.is_visible(c):
				node = _cell_button(c, int(CELL_PX), sel_cells.has(c), status)
			elif g.is_block(c) and _shows_clue(g, c):
				node = _clue_cell(c, int(CELL_PX))
			else:
				node = _fog_cell(int(CELL_PX))
			if reveal_at.has(c) and now < float(reveal_at[c]) + _step(0.3):
				var fog := _fog_cell(int(CELL_PX))      # the cell rises out of the fog
				fog.position = Vector2(c) * PITCH
				fog.size = Vector2(CELL_PX, CELL_PX)
				world.add_child(fog)
				_draw_in(node, float(reveal_at[c]), now)
			node.position = Vector2(c) * PITCH
			node.size = Vector2(CELL_PX, CELL_PX)
			world.add_child(node)
	cam_world = world
	cam_frame = fsize
	_apply_cam()
	var panel := K.panel(Color(0, 0, 0, 0.32), 8, false)
	panel.add_child(frame)
	var center := K.center(panel)
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return center


## What the camera should frame: the revealed area with its fog border, at least CAM_MIN cells
## across (so it does not zoom in and out with every line), centred on that area.
func _cam_goal_for(view: Rect2i) -> Rect2:
	var r := Rect2(view)
	var sz := Vector2(maxf(r.size.x, CAM_MIN), maxf(r.size.y, CAM_MIN))
	return Rect2(r.get_center() - sz / 2.0, sz)


func _cam_scale(r: Rect2, fsize: Vector2) -> float:
	if r.size.x <= 0 or r.size.y <= 0:
		return 1.0
	return minf(1.0, minf(fsize.x / (r.size.x * PITCH), fsize.y / (r.size.y * PITCH)))


func _set_cam(r: Rect2) -> void:
	cam = r
	_apply_cam()


func _apply_cam() -> void:
	if not is_instance_valid(cam_world):
		return
	var s := _cam_scale(cam, cam_frame)
	cam_world.scale = Vector2(s, s)
	var ctr: Vector2 = (cam.position + cam.size / 2.0) * PITCH - Vector2(PITCH - CELL_PX, PITCH - CELL_PX) / 2.0
	cam_world.position = cam_frame / 2.0 - ctr * s


## Gives cells of newly revealed lines a draw-in start time: line by line, each line from the
## cell where it joins what was already shown, outward. Its clue cell fades in with its first cell.
func _mark_reveals(g, now: float) -> void:
	var k := 0
	for li in g.lines.size():
		if not g.is_revealed(li):
			continue
		var cells: Array = g.lines[li]["cells"]
		if cells.all(func(c): return seen_cells.has(c)) and seen_cells.has(g.lines[li]["clue"]):
			continue
		var order: Array = cells.duplicate()
		var j0 := 0
		for j in cells.size():
			if seen_cells.has(cells[j]):
				j0 = j
				break
		order.sort_custom(func(a, b): return absi(cells.find(a) - j0) < absi(cells.find(b) - j0))
		var base: float = now + minf(0.4, k * 0.08)
		k += 1
		for j in order.size():
			var c: Vector2i = order[j]
			if not seen_cells.has(c):
				if not Token.reduced_motion:
					reveal_at[c] = base + j * 0.05
				seen_cells[c] = true
		var clue: Vector2i = g.lines[li]["clue"]
		if not seen_cells.has(clue):
			if not Token.reduced_motion:
				reveal_at[clue] = base
			seen_cells[clue] = true


## Plays a cell's draw-in from wherever it has got to: grows from small and fades in.
func _draw_in(node: Control, t0: float, now: float) -> void:
	var dur := _step(0.3)
	var p := clampf((now - t0) / dur, 0.0, 1.0)
	node.pivot_offset = Vector2(CELL_PX, CELL_PX) / 2.0
	node.scale = Vector2.ONE * lerpf(0.35, 1.0, p)
	node.modulate.a = p
	var tw := node.create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var wait := maxf(0.0, t0 - now)
	var left := dur * (1.0 - p)
	tw.tween_property(node, "scale", Vector2.ONE, left).set_delay(wait)
	tw.tween_property(node, "modulate:a", 1.0, left).set_delay(wait)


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
		s = K.sb(K.CARD_FACE, 9, 0)
		s.border_width_bottom = 4
		s.border_color = Color("b9ad95")
	elif d >= 0:
		s = K.sb(Color("fff8e3"), 9, 0)
		s.border_width_bottom = 4
		s.border_color = K.GOLD.darkened(0.2)
	else:
		s = K.sb(Color(1, 1, 1, 0.2), 9, 0)
		s.set_border_width_all(2)
		s.border_color = Color(1, 1, 1, 0.38)
	var sp: Dictionary = g.specials.get(c, {})
	if not sp.is_empty() and not locked and d < 0:
		s.bg_color = _special_color(sp).darkened(0.35)
		s.bg_color.a = 0.75
	if on_line:
		s.set_border_width_all(3)
		s.border_color = {"hit": K.GREEN, "miss": K.RED}.get(status, K.GOLD)
	if c == sel_cell and run.phase == "round" and targeting.is_empty():
		s.set_border_width_all(5)
		s.border_color = Color.WHITE
	if not targeting.is_empty():
		# Choosing targets for a Tool: valid cells get a purple edge, chosen ones a thick one.
		var tid: String = targeting["id"]
		var picked: bool = targeting["picked"].has(c)
		if Tools.target_kind(tid) == "lines":
			picked = targeting["picked"].any(func(li): return g.lines[li]["cells"].has(c))
		if picked:
			s.set_border_width_all(6)
			s.border_color = Color("e7b6ff")
		elif Tools.target_kind(tid) == "lines" or Tools.valid_target(run, tid, c):
			s.set_border_width_all(3)
			s.border_color = K.PURPLE
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(st, s)
	b.add_theme_font_size_override("font_size", int(cell * 0.6))
	var ink: Color = K.ODD if d % 2 == 1 else K.EVEN
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, ink)
	b.text = str(d) if d >= 0 else ""
	var ab = run.active_boss()
	if ab and ab.id == "mask" and run.grid.tiles.has(c) and d in [2, 3, 5, 7]:
		b.text = "?"                       # The Mask hides locked primes
	if c == run.pinned_cell():
		# The Fixed Point: every Play must include this cell.
		var pin := K.box(K.label("PIN", max(10, int(cell * 0.18)), K.INK), K.GOLD, 1, 4)
		pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pin.position = Vector2(cell - 6 - cell * 0.42, cell - 6 - cell * 0.28)
		b.add_child(pin)
	if not sp.is_empty():
		var badge := K.box(K.label(_special_short(sp), max(12, int(cell * 0.22))), _special_color(sp), 1, 6)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.position = Vector2(3, 3)
		b.add_child(badge)
	if sp.has("finish"):
		b.material = _finish_material(sp["finish"], Vector2(cell, cell), float(c.x * 7 + c.y * 13))
	b.pressed.connect(_on_cell.bind(c))
	cell_nodes[c] = b
	return b


## A block shows clues only for revealed lines; everything else outside the area is fog.
func _shows_clue(g, c: Vector2i) -> bool:
	if not g.staged:
		return true
	for i in g.lines.size():
		if g.lines[i]["clue"] == c and g.is_revealed(i):
			return true
	return false


## Unrevealed grid: no hint of what lies there (cell, block or the grid's edge).
func _fog_cell(cell: int) -> Control:
	var p := Panel.new()
	p.custom_minimum_size = Vector2(cell, cell)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := K.sb(Color(1, 1, 1, 0.04), 9, 0)
	p.add_theme_stylebox_override("panel", s)
	return p


func _clue_cell(c: Vector2i, cell: int) -> Control:
	var run = Game.run
	var g = run.grid
	var p := Button.new()
	p.focus_mode = Control.FOCUS_NONE
	p.custom_minimum_size = Vector2(cell, cell)
	var s := K.sb(K.PANEL_DARK, 9, 0)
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
		if l["clue"] != c or not g.is_revealed(i):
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
		if stuck.has(i):
			# Locked digits leave no way to hit this clue: only a Rewrite can rescue the line.
			col = K.RED
			mark = "✕"
		if i == sel_line and st not in ["done"] and not stuck.has(i):
			col = K.GOLD if st not in ["hit", "miss"] else col
		var shown: String = "?" if run.target_hidden(i) else str(l["target"])   # Blindfold Trial
		var lb := K.label("%s%s%s" % [arrow, shown, mark], int(cell * (0.25 if l["target"] >= 100 else 0.3)), col)
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(lb)
	if mine.is_empty():
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		s.bg_color = Color(0, 0, 0, 0.0)
	else:
		p.pressed.connect(func():
			if busy or run.phase != "round":
				return
			var open: Array = mine.filter(func(i): return g.is_open(i))
			if open.is_empty():
				return
			if not targeting.is_empty():
				_target_tap_lines(open)
				return
			_select_line(open[(open.find(sel_line) + 1) % open.size()])
			refresh())
	return p


func _on_cell(c: Vector2i) -> void:
	if busy or Game.run.phase != "round":
		return
	if not targeting.is_empty():
		_target_tap_cell(c)
		return
	var g = Game.run.grid
	var open: Array = g.lines_at(c).filter(func(i): return g.is_open(i))
	if open.is_empty():
		Sound.play("refuse")
		toast("Both lines through this cell are solved")
		return
	Sound.play("select", randf_range(0.96, 1.04), 0.7)
	if c == sel_cell and open.size() > 1:
		# Tapping the selected cell again switches between its across and down line.
		_select_line(open[(open.find(sel_line) + 1) % open.size()], c)
	elif open.has(sel_line):
		sel_cell = c
	else:
		_select_line(open[0], c)
	refresh()


# ── Entering digits and operators ───────────────────────────────────────────────

## The controls, in a column right of the grid: digits 1–9 as a 3 × 3 pad, then erase and
## Rewrite, then Submit. Rewrite and Submit stay in place (disabled) during scoring so the
## column never changes size.
func _keypad() -> Control:
	var run = Game.run
	var v := K.vbox(8)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var pad := GridContainer.new()
	pad.columns = 3
	pad.add_theme_constant_override("h_separation", 6)
	pad.add_theme_constant_override("v_separation", 6)
	for d in range(1, 10):
		var b := K.button(str(d), K.CARD_FACE, 38, Vector2(76, 76))
		K.style_button(b, K.CARD_FACE, 38, K.ODD if d % 2 == 1 else K.EVEN)
		b.disabled = not run.rules["digits"].has(d) or _used_in_lines(d)
		b.set_meta("sfx", "")
		b.pressed.connect(_write.bind(d))
		pad.add_child(b)
	v.add_child(pad)
	var acting: bool = run.phase == "round" and not busy and targeting.is_empty()
	var row := K.hbox(6)
	var clr := K.button("⌫", K.PANEL_INNER, 32, Vector2(76, 70))
	clr.set_meta("sfx", "")
	clr.disabled = not acting
	clr.pressed.connect(_erase)
	row.add_child(clr)
	var rw := K.button("Rewrite\n%d left" % run.rewrites_left, K.RED, 19, Vector2(0, 70))
	rw.disabled = not acting or run.rewrites_left <= 0 or sel_line < 0
	rw.set_meta("sfx", "")
	rw.pressed.connect(_on_rewrite)
	row.add_child(K.grow(rw))
	v.add_child(row)
	var pr := pv_cache
	var ready: bool = pr.get("hit", false) and pr.get("ok", false) and pr.get("boss_error", "") == ""
	var sb := K.button("Submit", K.BLUE, 30, Vector2(0, 84))
	sb.one_press = true
	sb.disabled = not acting or not ready or run.plays_left <= 0
	sb.set_meta("sfx", "")
	sb.pressed.connect(_on_submit)
	v.add_child(sb)
	var box := K.box(v, Color(0, 0, 0, 0.3), 6, 12)
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return box


## True when the digit is already in a line through the selected cell (each digit once per line).
func _used_in_lines(d: int) -> bool:
	var run = Game.run
	if run.phase != "round" or sel_cell == Vector2i(-1, -1) or run.grid.is_block(sel_cell):
		return false
	var masked: bool = run.active_boss() != null and run.active_boss().id == "mask" and d in [2, 3, 5, 7]
	for li in run.grid.lines_at(sel_cell):
		for o in run.grid.lines[li]["cells"]:
			if o != sel_cell and run.digit_at(o) == d:
				if masked and run.grid.tiles.has(o):
					continue      # The Mask: a hidden locked prime must not show through the keypad
				return true
	return false


func _write(d: int) -> void:
	if busy or sel_line < 0:
		return
	var run = Game.run
	var r: Dictionary = run.set_digit(sel_cell, d)
	if not r["ok"]:
		Sound.play("refuse")
		toast(r["error"])
		return
	Sound.play("tile", 0.8 + 0.05 * d)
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
	if run.digit_at(sel_cell) >= 0 and not run.is_locked(sel_cell):
		Sound.play("erase", randf_range(0.95, 1.05), 0.8)
	run.clear_digit(sel_cell)
	Game.save()
	refresh()


## Hardware keys: digits, Backspace, Enter to submit, arrows to move along the line.
func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not e.pressed or Game.run == null or Game.run.phase != "round" or overlay != null or not targeting.is_empty():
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
	elif key in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN] and sel_line >= 0:
		var cells: Array = Game.run.grid.lines[sel_line]["cells"]
		var step := 1 if key in [KEY_RIGHT, KEY_DOWN] else -1
		sel_cell = cells[clampi(cells.find(sel_cell) + step, 0, cells.size() - 1)]
		refresh()
	else:
		return
	get_viewport().set_input_as_handled()


# ── Expression builder ──────────────────────────────────────────────────────────

func _on_rewrite() -> void:
	if busy or sel_line < 0:
		return
	var r: Dictionary = Game.run.rewrite(sel_line)
	if r.get("ok", false):
		Sound.play("rewrite")
		toast("New target: %d → %d" % [r["from"], r["to"]] + ("  ·  +$%d" % r["dollars"] if int(r.get("dollars", 0)) > 0 else ""))
	_act(r)


# ── Special cells ───────────────────────────────────────────────────────────────

const SPECIAL_INFO := {
	"weighted": ["+C", "weighted"], "charged": ["+M", "charged"], "iron_c": ["×", "iron_c"], "crystal_c": ["×2", "crystal_c"],
	"gold_m": ["$", "gold_m"], "echo_m": ["↻", "echo_m"], "etched": ["+C", "etched"], "prismatic": ["+M", "prismatic"], "fractal": ["×", "fractal"],
	"gilded": ["$3", "gilded"], "probable": ["%", "probable"], "zero": ["0", "zero"], "variable_c": ["?", "variable_c"], "orbit_m": ["O", "orbit_m"], "insight_m": ["T", "insight_m"],
}


func _special_key(sp: Dictionary) -> String:
	for k in ["coating", "mark", "finish"]:
		if sp.has(k):
			return sp[k]
	return ""


func _special_short(sp: Dictionary) -> String:
	var out: String = SPECIAL_INFO.get(_special_key(sp), ["?"])[0]
	if sp.has("coating") and sp.has("mark"):
		out += SPECIAL_INFO.get(sp["mark"], [""])[0]   # e.g. a Unity cell: coating and Echo Mark
	return out


func _special_color(sp: Dictionary) -> Color:
	return {"weighted": K.BLUE, "charged": K.RED, "iron_c": Color("8f9ba6"), "crystal_c": Color("4fc3d9"), "gold_m": K.GOLD,
		"echo_m": K.RED.darkened(0.2), "etched": K.BLUE.darkened(0.2), "prismatic": K.PURPLE, "fractal": K.PURPLE.darkened(0.2),
		"gilded": K.GOLD.darkened(0.15), "probable": K.GREEN, "zero": Color("6d7378"), "variable_c": Color("4aa3a0"), "orbit_m": K.BLUE.lightened(0.2), "insight_m": K.PURPLE.lightened(0.2)}.get(_special_key(sp), K.GREY)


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
		Sound.play("refuse")
		toast(r.get("error", "not allowed"))
		return
	busy = true
	sel_card = ""
	pending_score = int(r.get("score", 0))
	pending_money = int(r.get("dollars", 0))
	refresh()
	await get_tree().process_frame
	await _playback(r, line_cells, r.get("held_cells", []))
	pending_score = 0
	pending_money = 0
	busy = false
	sel_line = -1
	_act(r)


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
	var req := float(Game.run.requirement)
	# Pitch of the scoring sounds: 0.8 + 0.2 × percent, percent starting at 0.3 and
	# rising 0.08 a step, so a long chain climbs gently rather than leaping.
	var percent := 0.3
	_say(hand_title, "%s + %s" % [_hand_name("patterns", r["pattern"]), _hand_name("forms", r["form"])])
	_pop(hand_title)
	_hand_fx(r)
	await get_tree().create_timer(_step(0.4 + 0.3 * _tier(r))).timeout
	for e in r["events"]:
		if e.get("source", "") == "base":
			chips = e["chips"]
			mult = e["mult"]
			_set_hand_numbers(chips, mult, req)
			_pop(chips_lbl)
			_pop(mult_lbl)
			Sound.play("chip", 0.8 + percent * 0.2)
			await get_tree().create_timer(_step(0.75)).timeout
			continue
		if e.has("chips_to"):
			# Boss or Rule Variant adjusts the totals (Halving, Equilibrium …)
			chips = e["chips_to"]
			mult = e["mult_to"]
			_set_hand_numbers(chips, mult, req)
			_pop(chips_lbl, 1.3)
			_pop(mult_lbl, 1.3)
			Sound.play("mult", 0.8 + percent * 0.2)
			var kind := "bosses" if e["source"].begins_with("boss:") else "bags"
			var by: PackedStringArray = str(e["source"]).split(":")     # "cap" (Bounded Above) names no one
			popup(Game.run_entry(kind, by[1]).get("name", "") if by.size() > 1 else "Capped by your money", K.PURPLE, chips_lbl.get_global_rect().get_center() + Vector2(50, -40), 20)
			if e["source"] == "rule:equilibrium":
				_balanced()
			percent += 0.08
			await get_tree().create_timer(_step(0.81)).timeout
			continue
		var n := _node_for(e, line_cells, held_cells)
		var at := Vector2(edge_l + SIDE_W + 420, 330)
		if n and is_instance_valid(n):
			var rect := n.get_global_rect()
			at = Vector2(rect.get_center().x, rect.position.y - 16)
			if n is Token:
				(n as Token).juice_up()
			else:
				_pop(n, 1.18)
		var pitch := 0.8 + percent * 0.2
		var wait := 0.81
		if e.has("chips"):
			chips += e["chips"]
			_pop(chips_lbl)
			popup("+%d" % e["chips"], K.BLUE, at)
			Sound.play("chip", pitch)
			wait = 0.75
		if e.has("mult"):
			mult += e["mult"]
			_pop(mult_lbl)
			popup("+%d Mult" % e["mult"], K.RED, at + Vector2(0, -36 if e.has("chips") else 0))
			Sound.play("mult", pitch)
		if e.has("dollars"):
			popup("+$%d" % e["dollars"], K.GOLD, at + Vector2(0, 36))
			Sound.play("coin", pitch)
			Sound.play("gold", 1.2, 0.4)   # a cell paying out rings like the reference's gold seal
		if e.has("x_mult"):
			mult *= e["x_mult"]
			_pop(mult_lbl, 1.4)
			popup("×%s Mult" % str(e["x_mult"]), K.RED, at)
			Sound.play("xmult", pitch, 0.7)
		var esrc: String = e.get("source", "")
		if esrc == "finish" or esrc.ends_with(":finish"):
			# Cell and Relic finishes each have their own sound over the Chips / Mult one.
			Sound.play("fractal" if e.has("x_mult") else ("prismatic" if e.has("mult") else "etched"), 1.0, 0.6)
		_set_hand_numbers(chips, mult, req)
		percent += 0.08
		await get_tree().create_timer(_step(wait)).timeout
	_say(chips_lbl, K.num(r["chips"]))
	_say(mult_lbl, K.num(r["mult"]))
	# The total shows, then after a beat it runs into the round score.
	await get_tree().create_timer(_step(0.4)).timeout
	hand_title.set_meta("fit_base", 30)
	_say(hand_title, K.num(r["score"]))
	_pop(hand_title, 1.5)
	Sound.play("click", 0.9, 0.6)
	_check_best_line(int(r["score"]))
	if r["score"] >= Game.run.requirement:
		Sound.play("burst", 1.0, 0.8)   # one line beat the whole requirement
	if r["score"] >= Game.run.requirement / 2:
		_shake(6.0)
	await get_tree().create_timer(_step(0.8)).timeout
	Sound.play("score")
	pending_score = 0
	_animate_score()   # the line's total now runs into the round score
	Sound.set_ambient("ambient_organ", 0.0)
	Sound.set_score_fire(0.0)
	_set_flame(0.0)
	if r.has("shattered"):
		for c in r["shattered"]:
			var cn: Control = cell_nodes.get(c)
			if cn and is_instance_valid(cn):
				var at := cn.get_global_rect().get_center()
				popup("Shattered!", Color("4fc3d9"), at + Vector2(0, -30), 22)
				_burst(at, Color("bfeff7"))
			Sound.play("shatter", randf_range(0.95, 1.05), 0.8)
			await get_tree().create_timer(_step(0.25)).timeout
	if r.has("rewritten"):
		Sound.play("slice")
		toast("The Eraser rewrote %d targets" % r["rewritten"].size())
	if not r.get("grown", []).is_empty():
		toast("The grid grows: %d new line%s" % [r["grown"].size(), "" if r["grown"].size() == 1 else "s"])
	if r.has("level_down"):
		Sound.play("negative", 1.0, 0.8)
		toast("%s lost a level" % _hand_name("patterns", r["level_down"]))


## Equilibrium Rules made Chips and Mult equal: a gong, "Balanced!", and both boxes turn
## purple for a few seconds before easing back to blue and red.
func _balanced() -> void:
	Sound.play("gong", 0.94, 0.3)
	Sound.play("gong", 0.94 * 1.5, 0.2)
	Sound.play("tool", 1.5, 0.8)
	popup("Balanced!", K.PURPLE.lightened(0.3), chips_lbl.get_global_rect().get_center() + Vector2(90, -90), 40)
	var purple := Color(0.8, 0.45, 0.85)
	for pair in [[chips_lbl, K.BLUE], [mult_lbl, K.RED]]:
		var lbl: Label = pair[0]
		var box := lbl.get_parent() as PanelContainer
		if box == null or not is_instance_valid(box):
			continue
		var st := (box.get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
		box.add_theme_stylebox_override("panel", st)
		var base: Color = pair[1]
		var tw := box.create_tween()
		tw.tween_method(func(c: Color): st.bg_color = c, base, purple, 0.3)
		tw.tween_interval(3.7)
		tw.tween_method(func(c: Color): st.bg_color = c, purple, base, 2.0)


## Flame height 0..1 behind Chips × Mult (0 hides it).
func _set_flame(v: float) -> void:
	if flame == null or not is_instance_valid(flame):
		return
	v = clampf(v, 0.0, 1.0)
	var box := flame.get_parent() as Control   # the holder, filling the box
	flame.position = Vector2(8, -box.size.y * 0.9)
	flame.size = Vector2(box.size.x - 16, box.size.y * 1.6)
	flame.material.set_shader_parameter("size", flame.size)
	flame.visible = v > 0.0 and not Token.reduced_motion
	flame.material.set_shader_parameter("intensity", v)


## Updates the Chips and Mult boxes and the score swell under them.
func _set_hand_numbers(chips: float, mult: float, req: float) -> void:
	_say(chips_lbl, K.num(chips))
	_say(mult_lbl, K.num(mult))
	var heat := Sound.score_intensity(chips * mult, req)
	Sound.set_ambient("ambient_organ", heat * (Sound.volume("music") + 100.0) / 200.0, 0.7)
	Sound.set_score_fire(heat)
	_set_flame(heat / 0.3)


# ── Hand detection card ─────────────────────────────────────────────────────────

const FORM_POWER := {"simple": 0, "mixed": 0, "sum": 1, "product": 2, "difference": 2, "quotient": 3}


## 0 ordinary, 1 strong, 2 powerful: Pattern rank plus how rare the Form is.
func _tier(r: Dictionary) -> int:
	var power: int = r.get("analysis", {}).get("rank", 0) + FORM_POWER.get(r.get("form", ""), 0)
	return 2 if power >= 6 else (1 if power >= 4 else 0)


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


## No card is shown for a detected hand: the sidebar names it and the grid and Relics play
## the scoring back. Strong hands (high rank or rare Form) shake the table; powerful ones
## also flash and throw sparks from the grid.
func _hand_fx(r: Dictionary) -> void:
	if not r.has("analysis") or builder_node == null or not is_instance_valid(builder_node):
		return
	var tier := _tier(r)
	var col: Color = [K.BLUE, K.ORANGE, K.GOLD][tier]
	if tier >= 1:
		_shake(4.0 + tier * 5.0)
	if tier == 2:
		Sound.play("sparkle")
		_burst(builder_node.get_global_rect().get_center(), col)
		_flash(col)


## A ring of sparks flying out from a point (powerful hands).
func _burst(at: Vector2, col: Color) -> void:
	if Token.reduced_motion:
		return
	for i in 22:
		var sp := ColorRect.new()
		sp.size = Vector2(8, 8)
		sp.color = col.lerp(Color.WHITE, randf() * 0.5)
		sp.position = at
		sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fx.add_child(sp)
		var dir := Vector2.from_angle(TAU * i / 22.0 + randf() * 0.2) * randf_range(110, 230)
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
	var p := K.panel(K.PANEL_DARK, 12)
	p.custom_minimum_size = Vector2(640, 0)
	var v := K.vbox(8)
	p.add_child(v)
	var total: int = run.last_cash_out["total"]
	var cash := K.button("Cash Out: $%d" % total, K.ORANGE, 36, Vector2(0, 80))
	cash.one_press = true
	cash.set_meta("sfx", "coin")
	cash.pressed.connect(func():
		var r: Dictionary = run.cash_out()
		Game.save()              # the money is safe before any ad opens
		Ads.interstitial("round", _first_run(), func(): _act(r)))
	v.add_child(cash)
	var rows: Array = run.last_cash_out["rows"]
	var dollar_labels := []
	for k in rows.size():
		var row: Dictionary = rows[k]
		var h := K.hbox(10)
		if k == 0:
			h.add_child(_chip(run.blind, 54))
			var lv := K.vbox(0)
			lv.add_child(K.label("Score at least", 18))
			lv.add_child(_with_rigor(K.label(K.num(run.requirement), 30, K.RED), 24))
			h.add_child(K.grow(lv))
		else:
			h.add_child(K.grow(_cash_row_text(row)))
		var d := K.label(_dollar_text(row["dollars"], row["dollars"]), 30 if row["dollars"] <= 9 else 22, K.GOLD)
		h.add_child(d)
		dollar_labels.append(d)
		var rb := K.box(h, K.PANEL, 8, 10)
		v.add_child(rb)
		if k == 0:
			var dots := K.label("· · · · · · · · · · · · · · · · · · · · · · · ·", 16, K.GREY)
			dots.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(dots)
			if entering:
				dots.modulate.a = 0.0
				dots.set_meta("reveal", true)
		if entering:
			rb.modulate.a = 0.0
			d.text = ""
	holder.add_child(p)
	main.add_child(holder)
	if entering:
		cash.modulate.a = 0.0
		cash.disabled = true
		_rise(p, 0.0, 600)
		_reveal_cash_out(v, rows, dollar_labels, cash, total)


## A cash-out row's left side, worded and coloured as the reference's rows: the count of
## Plays (blue) or Rewrites (red) left with the pay for each, the interest (gold) with its
## rate and cap, a Relic's name in orange, a Lemma with its picture.
func _cash_row_text(row: Dictionary) -> Control:
	var h := K.hbox(8)
	match row.get("kind", ""):
		"plays", "rewrites":
			h.add_child(K.label(str(row["count"]), 30, K.BLUE if row["kind"] == "plays" else K.RED))
			h.add_child(K.label("Remaining %s ($%d each)" % ["Plays" if row["kind"] == "plays" else "Rewrites", int(row["each"])], 20))
		"interest":
			h.add_child(K.label(str(row["dollars"]), 30, K.GOLD))
			h.add_child(K.label("interest per $5 ($%d max)" % int(row["cap"]), 20))
		"relic":
			h.add_child(K.label(row["label"], 24, K.ORANGE))
		_:
			if row.has("lemma"):
				h.add_child(_lemma_token({"id": row["lemma"]}, Vector2(40, 40)))
			h.add_child(K.label(row["label"], 22))
	for c in h.get_children():
		if c is Label:
			c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return h


## "$$$" for a row: one symbol per dollar up to 12, then the amount in brackets.
func _dollar_text(shown: int, dollars: int) -> String:
	return "$".repeat(mini(shown, 12)) + ("" if dollars <= 12 or shown < dollars else " ($%d)" % dollars)


## Rows land one by one, each a little higher in pitch (0.95, then +0.06 a row); a row's
## dollars tick in one at a time with a coin sound (faster when there are many, a single
## clink above 60), then the Cash Out button arrives.
func _reveal_cash_out(v: VBoxContainer, rows: Array, labels: Array, cash: Button, total: int) -> void:
	var pitch := 0.95
	var boxes := v.get_children().filter(func(c): return c != cash and not c.has_meta("reveal"))
	await get_tree().create_timer(_step(0.45)).timeout
	for k in rows.size():
		if not is_instance_valid(cash):
			return
		if k == 1:
			for c in v.get_children():
				if c.has_meta("reveal"):
					c.create_tween().tween_property(c, "modulate:a", 1.0, 0.2)
			await get_tree().create_timer(_step(0.6)).timeout
		await get_tree().create_timer(_step(0.4)).timeout
		if not is_instance_valid(cash) or not is_instance_valid(boxes[k]):
			return
		var rb: Control = boxes[k]
		rb.modulate.a = 1.0
		_pop(rb, 1.06)
		Sound.play("cancel", pitch)
		Sound.play("select", 1.5 * pitch, 0.2)
		var dollars: int = rows[k]["dollars"]
		var lbl: Label = labels[k]
		if dollars > 60:
			await get_tree().create_timer(_step(0.38)).timeout
			if not is_instance_valid(lbl):
				return
			lbl.text = "$%d" % dollars
			Sound.play("coins", randf_range(0.95, 1.05), 0.8)
		else:
			var gap := 0.18 - (0.13 if dollars > 20 else (0.1 if dollars > 9 else 0.0))
			for i in dollars:
				await get_tree().create_timer(_step(gap)).timeout
				if not is_instance_valid(lbl):
					return
				lbl.text = _dollar_text(i + 1, dollars)
				Sound.play("coin", randf_range(0.9, 1.1), 0.7 - (0.2 if dollars > 20 else 0.0))
		pitch += 0.06
	await get_tree().create_timer(_step(0.9)).timeout
	if not is_instance_valid(cash):
		return
	cash.disabled = false
	cash.create_tween().tween_property(cash, "modulate:a", 1.0, 0.15)
	_pop(cash, 1.15)
	Sound.play("coin", pitch, 1.0)
	if total >= 20:
		Sound.play("coins", 1.0, 0.6)


func _shop(main: VBoxContainer, entering: bool) -> void:
	var run = Game.run
	var holder := VBoxContainer.new()
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	holder.alignment = BoxContainer.ALIGNMENT_END
	var p := K.panel(K.PANEL_DARK, 12)
	var rows := K.vbox(10)
	p.add_child(rows)
	# Top row: Next Round and Reroll beside the items for sale.
	var top := K.hbox(16)
	var bcol := K.vbox(10)
	var nx := K.button("Next\nRound", K.RED, 30, Vector2(170, 126))
	nx.one_press = true
	nx.pressed.connect(func(): _act(run.leave_shop()))
	bcol.add_child(nx)
	var rr := K.button("Reroll\n$%d" % run.shop["reroll_cost"], K.GREEN, 30, Vector2(170, 112))
	rr.set_meta("sfx", "")
	var free_rr: bool = int(run.shop.get("free_rerolls", 0)) > 0   # Entropy
	if free_rr:
		rr.text = "Reroll\nFree"
	rr.disabled = not free_rr and not run.can_afford(run.shop["reroll_cost"])   # greyed when it cannot be paid
	rr.pressed.connect(func():
		var r: Dictionary = run.reroll()
		if r.get("ok", false):
			Sound.play("reroll")
		_act(r))
	bcol.add_child(rr)
	var ad := _reroll_ad_button()
	var fit := func():          # the column keeps its height with or without the ad button
		ad.visible = Ads.can_reward("reroll", _run_key(), _shop_key())
		nx.custom_minimum_size.y = 90 if ad.visible else 126
		rr.custom_minimum_size.y = 76 if ad.visible else 112
	fit.call()
	_while_shown(ad, fit)
	bcol.add_child(ad)
	top.add_child(bcol)
	var items := K.hbox(22)
	items.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	items.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in run.shop["items"].size():
		items.add_child(_shop_item(i, entering))
	var ibox := K.box(items, Color(0, 0, 0, 0.22), 8, 12)
	ibox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(ibox)
	rows.add_child(top)
	# Lower row: this Ante's Theorem, then the two Packs.
	var low := K.hbox(16)
	low.alignment = BoxContainer.ALIGNMENT_CENTER
	low.add_child(_shop_theorem(entering))
	var packs := K.hbox(22)
	for i in run.shop.get("packs", []).size():
		packs.add_child(_shop_pack(i, entering))
	if run.shop.get("packs", []).is_empty():
		packs.add_child(K.label("No Packs here", 20, K.GREY))
	low.add_child(K.box(packs, Color(0, 0, 0, 0.22), 8, 12))
	rows.add_child(low)
	holder.add_child(p)
	main.add_child(holder)
	if entering:
		_rise(p, 0.0, 700, "fan")
	if not run.pack_open.is_empty() and overlay == null:
		_open_pack_screen.call_deferred()


## Price above, token, a button under it (and an optional button beside it).
func _shop_column(price: int, token: Control, under: Control, beside: Control = null) -> Control:
	var col := K.vbox(6)
	var pl := K.label("$%d" % price if price > 0 else "Free", 28, K.GOLD if price > 0 else K.GREEN)
	pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(K.center(K.box(pl, K.PANEL, 2, 8)))
	col.add_child(K.center(token))
	col.add_child(K.center(under) if under else K.spacer(0, 50))
	if beside == null:
		return col
	var h := K.hbox(8)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(col)
	h.add_child(beside)
	return h


## Buttons that pop in just after their item when the shop opens.
func _pop_late(b: Control, entering: bool) -> void:
	if entering and b:
		b.modulate.a = 0.0
		b.create_tween().tween_property(b, "modulate:a", 1.0, 0.2).set_delay(0.43)


func _shop_item(i: int, entering: bool) -> Control:
	var run = Game.run
	var it: Dictionary = run.shop["items"][i]
	var size := RELIC_CARD
	var c: Token
	if it["kind"] == "modifier":
		c = _relic_token(it["id"], Game.run_entry("modifiers", it["id"]), size)
		if it.get("finish", "") != "":
			c.material = _finish_material(it["finish"], size, float(i * 7))
			c.material.set_shader_parameter("origin", size / 2.0)
		_sticker_badges(c, it)
	elif it["kind"] == "cell":
		c = _special_cell(it["cell"], 112)   # Tile Market
	else:
		c = _item_token(it, size)
	c.selected = sel_card == "shop:%d" % i
	c.dimmed = it["sold"]
	if it["sold"]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.tapped.connect(func(_c): _toggle_card("shop:%d" % i))
	shop_nodes.append(c)
	var shown: bool = c.selected   # as in the reference, Buy shows only on the selected item
	var buy: Button = null
	if not it["sold"] and shown:
		# Buy sits under the selected item, greyed when it cannot work (money, slots).
		buy = K.button("Buy", K.GOLD, 22, Vector2(130, 50))
		buy.one_press = true
		buy.set_meta("sfx", "")
		var why: String = run.buy_blocker(i)
		buy.disabled = why != ""
		buy.tooltip_text = why
		buy.pressed.connect(func():
			var r: Dictionary = run.buy(i)
			if r.get("ok", false):
				Sound.play("buy")
			_act(r))
		_pop_late(buy, entering)
	var bu: Control = null
	var usable: bool = it["kind"] == "celestial" or (it["kind"] in ["tool", "anomaly"] and not Tools.needs_targets(it["id"]))
	if not it["sold"] and usable and not shown:
		bu = K.spacer(80, 0)   # keeps the row from shifting when Buy & Use appears
	if not it["sold"] and shown and (it["kind"] == "celestial" or (it["kind"] in ["tool", "anomaly"] and not Tools.needs_targets(it["id"]))):
		# Upgrades, and Tools that need no grid, can be bought and used at once: no slot needed.
		var bub := K.button("Buy\n& Use", K.RED, 18, Vector2(80, 84))
		bu = bub
		bub.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bub.one_press = true
		bub.set_meta("sfx", "")
		bub.disabled = not run.can_afford(it["cost"])
		bub.pressed.connect(func():
			var r: Dictionary = run.buy_and_use(i)
			if r.get("ok", false):
				Sound.play("buy")
				Sound.play("tool", 1.0, 0.7)
				toast(_tool_result_text(r))
			_act(r))
		_pop_late(bu, entering)
	return _shop_column(it["cost"], c, buy, bu)


func _level_name(key: String) -> String:
	var parts := key.split(":")
	return _hand_name(parts[0] + "s", parts[1])


## Text that reads bottom to top, as the reference labels its voucher slot.
func _vertical_label(text: String, size: int, col: Color) -> Control:
	var lab := K.label(text, size, col)
	var ts: Vector2 = lab.get_combined_minimum_size()
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(ts.y, ts.x)
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lab.rotation = -PI / 2.0
	lab.position = Vector2(0, ts.x)
	holder.add_child(lab)
	return holder


## This Ante's Theorem: one per Ante, it stays until redeemed.
func _shop_theorem(entering: bool) -> Control:
	var run = Game.run
	var box := K.hbox(10)
	box.add_child(_vertical_label("Ante %d Theorem" % run.ante, 22, K.GREY))
	var t0: Dictionary = run.shop.get("theorem", {})
	if t0.is_empty():
		box.add_child(K.label("Every Theorem\nfound", 20, K.GREY))
		return K.box(box, Color(0, 0, 0, 0.35), 8, 12)
	for which in 2:
		var t: Dictionary = run.shop.get("theorem2" if which == 1 else "theorem", {})
		if not t.is_empty():
			box.add_child(_shop_theorem_one(t, which, entering))
	return K.box(box, Color(0, 0, 0, 0.35), 8, 12)


func _shop_theorem_one(t: Dictionary, which: int, entering: bool) -> Control:
	var run = Game.run
	var e: Dictionary = Game.run_entry("theorems", t["id"])
	var tok := Token.new()
	tok.kind = "theorem"
	tok.title = e.get("name", t["id"])
	tok.glyph = _initials(tok.title)
	tok.art = "theorems/" + t["id"]
	tok.custom_minimum_size = RELIC_CARD
	tok.float_motion = true
	tok.dimmed = t["sold"]
	tok.selected = sel_card == "thm:%d" % which
	if t["sold"]:
		tok.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tok.tapped.connect(func(_c): _toggle_card("thm:%d" % which))
	if which == 0:
		theorem_node = tok
	while theorem_nodes.size() <= which:
		theorem_nodes.append(null)
	theorem_nodes[which] = tok
	var btn: Button = null
	if not t["sold"] and tok.selected:
		btn = K.button("Redeem", K.GREEN, 20, Vector2(120, 50))
		btn.one_press = true
		btn.set_meta("sfx", "")
		btn.disabled = not run.can_afford(t["cost"])
		btn.pressed.connect(func():
			var r: Dictionary = run.redeem_theorem(which)
			if r.get("ok", false):
				Sound.play("buy")
				Sound.play("sparkle", 1.0, 0.6)
				toast("%s redeemed" % e.get("name", ""))
			_act(r))
		_pop_late(btn, entering)
	return _shop_column(t["cost"], tok, btn)


const PACK_COLOUR := {"orbit_p": Color("2f6fd0"), "modifier_p": Color("c2443c"), "toolkit_p": Color("2c8c7a"), "anomaly_p": Color("3b2a66"), "tile_p": Color("b08d4f")}


func _pack_token(id: String, size_word: String, size: Vector2) -> Token:
	var tok := Token.new()
	tok.kind = "pack"
	tok.title = Game.run_entry("packs", id).get("name", id)
	tok.glyph = {"modifier_p": "hex", "toolkit_p": "tool", "anomaly_p": "shard", "tile_p": "cell"}.get(id, "orb")
	tok.accent = PACK_COLOUR.get(id, K.PURPLE)
	tok.art = "packs/" + id
	tok.tile = {"size": size_word}
	tok.custom_minimum_size = size
	tok.float_motion = true
	return tok


func _shop_pack(i: int, entering: bool) -> Control:
	var run = Game.run
	var pk: Dictionary = run.shop["packs"][i]
	var tok := _pack_token(pk["id"], pk["size"], PACK_CARD)
	tok.dimmed = pk["sold"]
	tok.selected = sel_card == "pack:%d" % i
	if pk["sold"]:
		tok.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tok.tapped.connect(func(_c): _toggle_card("pack:%d" % i))
	pack_nodes.append(tok)
	var btn: Button = null
	if not pk["sold"] and tok.selected:
		btn = K.button("Open", K.GREEN, 20, Vector2(120, 50))
		btn.one_press = true
		btn.set_meta("sfx", "")
		btn.disabled = not run.can_afford(pk["cost"])
		btn.pressed.connect(func():
			_pack_pick = -1
			var r: Dictionary = run.open_pack(i)
			if r.get("ok", false):
				Sound.play("buy")
				Sound.play("fan", 1.0, 0.8)
			_act(r))
		_pop_late(btn, entering)
	return _shop_column(pk["cost"], tok, btn)


## An opened Pack, laid out as the reference's pack screens: the choices in a row; under them
## the Pack's name and "Choose N" with a grey Skip beside it. Tap a choice to see what it
## does and its button (Select for a Relic, Use for an item used at once, Keep for a grid
## Tool), as the reference shows the button only on the selected card.
var _pack_pick := -1


func _open_pack_screen() -> void:
	var run = Game.run
	if run == null or run.pack_open.is_empty():
		return
	var po: Dictionary = run.pack_open
	var pname: String = Game.run_entry("packs", po["id"]).get("name", po["id"])
	var v := _overlay_box("", 1200, [], 0, Callable(), false)
	var row := K.hbox(18)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var orbit: bool = po["id"] == "orbit_p"
	if po["id"] == "tile_p":
		_cell_pack_row(row, po)
	else:
		for j in po["choices"].size():
			row.add_child(_pack_choice(po, j, orbit))
	v.add_child(row)
	var bottom := K.hbox(16)
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_child(K.spacer(130, 0))
	var title := K.vbox(2)
	var pk := "pack:%s:%d:%d" % [po["id"], po["choices"].size(), Game.run.stats.get("purchased", 0)]
	title.add_child(K.center(_dyn("%s · %s" % [pname, str(po["size"]).capitalize()], 34, K.WHITE, pk + "a", 0.5)))
	title.add_child(K.center(_dyn("Choose %d" % po["picks_left"], 24, K.WHITE, pk + "b:%d" % po["picks_left"], 0.7)))
	var tb := K.box(title, K.PANEL_DARK, 8, 14)
	tb.custom_minimum_size = Vector2(420, 0)
	bottom.add_child(tb)
	var skip := K.button("Skip", K.BLUE, 26, Vector2(130, 84))
	skip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	skip.pressed.connect(func():
		_pack_pick = -1
		Game.run.skip_pack()
		_close_overlay(false)
		Game.save()
		refresh())
	bottom.add_child(skip)
	v.add_child(bottom)


func _pack_choice(po: Dictionary, j: int, orbit: bool) -> Control:
	var run = Game.run
	var id: String = po["choices"][j]
	var hidden_card: bool = Anomalies.HIDDEN.has(id) and po["id"] != "anomaly_p"   # Genius / Singularity
	var is_orb: bool = orbit and not hidden_card
	var toolkit: bool = po["id"] == "toolkit_p" or po["id"] == "anomaly_p" or hidden_card
	var ckind := "anomaly" if Anomalies.is_ready(id) else "tool"
	var kind := "celestials" if is_orb else (("anomalies" if ckind == "anomaly" else "tools") if toolkit else "modifiers")
	var e: Dictionary = Game.run_entry(kind, id)
	var col := K.vbox(6)
	col.custom_minimum_size = Vector2(200, 0)
	var tok: Token
	if is_orb:
		tok = _upgrade_token(id, RELIC_CARD)
	elif toolkit:
		tok = _item_token({"id": id, "kind": ckind}, RELIC_CARD)
	else:
		tok = _relic_token(id, e, RELIC_CARD)
	var taken: bool = po["taken"].has(j)
	tok.dimmed = taken
	var picked: bool = _pack_pick == j and not taken
	tok.selected = picked
	if not taken:
		tok.tapped.connect(func(_c):
			_pack_pick = -1 if _pack_pick == j else j
			_open_pack_screen())
	col.add_child(K.center(tok))
	if not picked:
		col.add_child(K.spacer(0, 120))   # room for the description and button, so nothing shifts
		return col
	col.add_child(K.box(K.rich("[color=#343a46]%s[/color]" % K.effect_bbcode(e.get("effect", "")), 17, true, 190), K.CARD_FACE, 6))
	var keep: bool = toolkit and Tools.needs_targets(id)
	var label := "Keep" if keep else ("Use" if is_orb or toolkit else "Select")
	var take := K.button(label, K.RED if label == "Use" else K.GREEN, 22, Vector2(140, 52))
	take.one_press = true
	take.set_meta("sfx", "")
	var no_slot: bool = (not is_orb and not toolkit and not run.relic_room()) or (keep and not run.cons_room())
	take.disabled = no_slot
	if no_slot:
		take.tooltip_text = "no free slot"
	take.pressed.connect(func():
		_pack_pick = -1
		var r: Dictionary = run.pick_from_pack(j)
		if r.get("ok", false):
			if is_orb:
				Sound.play("tool", 1.0, 0.8)
				toast("%s levelled up" % _level_name(r["levelled"]))
			elif toolkit:
				Sound.play("tool", 1.0, 0.8)
				toast("Kept for a Challenge" if r.get("kept", false) else _tool_result_text(r))
			else:
				Sound.play("card", 1.0, 0.9)
		else:
			Sound.play("refuse")
			toast(r.get("error", ""))
		_close_overlay(false)
		Game.save()
		refresh())
	col.add_child(K.center(take))
	return col


## A special cell on its own (Cell Pack choices): a blank tile with the grid's badge and finish.
func _special_cell(sp: Dictionary, size: float) -> Token:
	var t := Token.new()
	t.kind = "cell"
	t.title = ""
	t.float_motion = true
	t.custom_minimum_size = Vector2(size, size)
	if sp.has("coating") or sp.has("mark"):
		var badge := K.box(K.label(_special_short(sp), int(size * 0.2)), _special_color(sp), 1, 6)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.position = Vector2(6, 6)
		t.add_child(badge)
	if sp.has("finish"):
		t.material = _finish_material(sp["finish"], Vector2(size, size), size)
		t.material.set_shader_parameter("origin", Vector2(size, size) / 2.0)
	return t


## Each part of a special cell, as "Name: effect" lines.
func _special_lines(sp: Dictionary) -> String:
	var out := []
	for k in ["coating", "mark", "finish"]:
		if sp.has(k):
			var one := {k: sp[k]}
			out.append("[color=#%s]%s[/color]: %s" % [_special_color(one).lightened(0.35).to_html(false), _special_name(one), K.effect_bbcode(_special_effect(one))])
	return "\n".join(out)


## Cell Pack choices: each a special cell; tap one for what it does and Select.
func _cell_pack_row(row: HBoxContainer, po: Dictionary) -> void:
	var run = Game.run
	for j in po["choices"].size():
		var sp: Dictionary = po["choices"][j]
		var col := K.vbox(6)
		col.custom_minimum_size = Vector2(200, 0)
		var taken: bool = po["taken"].has(j)
		var picked: bool = _pack_pick == j and not taken
		var cell := _special_cell(sp, 104)
		cell.modulate.a = 0.45 if taken else 1.0
		cell.selected = picked
		if not taken:
			cell.tapped.connect(func(_c):
				_pack_pick = -1 if _pack_pick == j else j
				_open_pack_screen())
		col.add_child(K.center(cell))
		if not picked:
			col.add_child(K.spacer(0, 120))
			row.add_child(col)
			continue
		col.add_child(K.rich(_special_lines(sp), 17, true, 200))
		var take := K.button("Select", K.GREEN, 22, Vector2(140, 52))
		take.one_press = true
		take.set_meta("sfx", "")
		take.pressed.connect(func():
			_pack_pick = -1
			var r: Dictionary = run.pick_from_pack(j)
			if r.get("ok", false):
				Sound.play("card", 1.0, 0.9)
				toast("Added to your cells" + (": on this grid now" if r.get("placed", false) and run.phase == "round" else ""))
			else:
				Sound.play("refuse")
				toast(r.get("error", ""))
			_close_overlay(false)
			Game.save()
			refresh())
		col.add_child(K.center(take))
		row.add_child(col)


# ── End of run ──────────────────────────────────────────────────────────────────

func _open_end(victory: bool) -> void:
	var run = Game.run
	var v := _overlay_box("", 1040, [], 0, Callable(), false)
	var t := K.rich("[wave amp=24 freq=2][color=#%s]%s[/color][/wave]" % [(K.GREEN if victory else K.RED).to_html(false), "Q.E.D." if victory else "Game Over"], 64)
	v.add_child(t)
	var cols := K.hbox(14)
	var left := K.vbox(5)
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
	left.add_child(_stat_row("New discoveries", str(run.stats.get("new_collection", 0)), K.WHITE))
	var seed_row := K.hbox(8)
	seed_row.add_child(K.grow(_stat_row("Seed", run.seed_text, K.WHITE)))
	var cs := _copy_seed_button()
	cs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	seed_row.add_child(cs)
	left.add_child(seed_row)
	cols.add_child(left)
	var right := K.vbox(5)
	right.custom_minimum_size = Vector2(330, 0)
	right.add_child(_stat_row("Ante", str(run.ante), K.ORANGE))
	right.add_child(_stat_row("Round", str(run.stats["rounds"] + (0 if victory else 1)), K.ORANGE))
	if not victory:
		var by: String = run.stats.get("defeated_by", "")
		var by_name: String = {"small": "Minor Challenge", "big": "Major Challenge"}.get(by, Game.run_entry("bosses", by).get("name", by))
		var dv := K.vbox(4)
		dv.add_child(K.center(K.label("Defeated by", 20, K.GREY)))
		dv.add_child(K.center(_chip(run.blind, 80)))
		dv.add_child(K.center(K.label(by_name, 24)))
		right.add_child(K.box(dv, K.PANEL, 8, 10))
	cols.add_child(right)
	v.add_child(cols)
	var h := K.hbox(12)
	if victory:
		var endless := K.button("Endless Mode", K.BLUE, 26, Vector2(0, 60))
		endless.pressed.connect(func():
			run.continue_endless()
			_close_overlay(false)
			_act({"ok": true}))
		h.add_child(K.grow(endless))
	var nr := K.button("Start New Run", K.RED, 26, Vector2(0, 60))
	nr.pressed.connect(func(): Ads.interstitial("run_end", _first_run(), func():
		_close_overlay(false)
		Game.run = null
		refresh()
		_open_run_setup()))
	h.add_child(K.grow(nr))
	var mm := K.button("Main Menu", K.RED, 26, Vector2(0, 60))
	for b in h.get_children() + [mm]:
		if b is Button:
			(b as Button).arm(1.2)
	mm.pressed.connect(func(): Ads.interstitial("run_end", _first_run(), func():
		_close_overlay(false)
		_wipe(func():
			Game.run = null
			refresh())))
	h.add_child(K.grow(mm))
	v.add_child(h)
	_end_quip(victory)


## x comments on the run from the free space left of the end panel.
func _end_quip(victory: bool) -> void:
	var lines := END_WON if victory else END_LOST
	var text: String = lines[absi(hash(Game.run.seed_text)) % lines.size()]
	var x := Character.new(Vector2(84, 84))
	x.set_meta("mascot", true)
	overlay.add_child(x)
	var vs := get_viewport_rect().size
	var side := (vs.x - 1040.0) / 2.0          # free width left of the panel
	x.add_speech_bubble(text, "top", minf(side - edge_l - 32.0, 300.0))
	await get_tree().process_frame
	if not is_instance_valid(x):
		return
	var w := maxf(x.size.x, x.bubble.size.x)
	x.position = Vector2(edge_l + 16.0 + (w - x.size.x) / 2.0, vs.y - x.size.y - 24.0)
	x.say_stuff(10)


func _stat_row(name: String, value: String, col: Color, big := false) -> Control:
	var h := K.hbox(8)
	h.add_child(K.grow(K.label(name, 20)))
	h.add_child(K.box(K.label(value, 24 if big else 21, col), K.PANEL_DARK, 3, 8))
	return K.box(h, K.PANEL, 5, 10)


# ── Overlays ────────────────────────────────────────────────────────────────────

## Dimmed full-screen layer with a centred panel and optional tabs; returns the content box.
## First round of the first run: x walks through the basics, one bubble per page. A tap on
## the dimmed screen shows the whole page at once; the button moves on.
func _open_intro() -> void:
	_close_overlay(false)
	_set_setting("intro_done", true)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay = dim
	overlay.set_meta("closable", true)
	add_child(overlay)
	var x := Character.new(Vector2(110, 110))
	x.set_meta("mascot", true)
	overlay.add_child(x)
	var vs := get_viewport_rect().size
	x.position = Vector2(edge_l + SIDE_W + 70.0, vs.y / 2.0 - x.size.y / 2.0 - 40.0)
	dim.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and is_instance_valid(x):
			x.finish_talking())
	var page := [0]
	var show_page := []          # holds the page function so the button can call it again
	show_page.append(func():
		var last: bool = page[0] == INTRO.size() - 1
		x.add_speech_bubble(INTRO[page[0]], "right")
		x.add_button("Let's go" if last else "Next", K.GREEN if last else K.BLUE, func():
			if last:
				_close_overlay(false)
				return
			page[0] += 1
			show_page[0].call())
		x.say_stuff(clampi(INTRO[page[0]].length() / 6, 6, 14)))
	show_page[0].call()


func _overlay_box(title: String, width: int, tabs: Array = [], active := 0, on_tab := Callable(), closable := true) -> VBoxContainer:
	# A tap inside an open overlay rebuilds it: then it must not zoom in again.
	var rebuilding := overlay != null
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
			var tb := K.button(tabs[i], K.RED if i == active else K.PANEL_INNER, 22, Vector2(160, 52))
			tb.pressed.connect(func(): if on_tab.is_valid(): on_tab.call(i))
			th.add_child(tb)
		outer.add_child(th)
		outer.add_child(K.spacer(0, 6))
	var p := K.panel(K.PANEL, 14)
	p.custom_minimum_size = Vector2(width, 0)
	outer.add_child(p)
	var v := K.vbox(10)
	p.add_child(v)
	if title != "":
		v.add_child(K.center(K.label(title, 38)))
	overlay.set_meta("closable", closable)
	add_child(overlay)
	if not rebuilding:
		p.pivot_offset = Vector2(width / 2.0, 150)
		p.scale = Vector2(0.85, 0.85)
		p.create_tween().tween_property(p, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return v


func _overlay_back(v: VBoxContainer) -> void:
	var b := K.button("Back", K.ORANGE, 26, Vector2(0, 58))
	b.pressed.connect(_close_overlay)
	v.add_child(b)


func _close_overlay(do_refresh := true) -> void:
	if overlay:
		overlay.queue_free()
		overlay = null
	if do_refresh:
		refresh()


## Options, as the reference lists them: Settings, the seed (only for a seed the player
## chose, with Copy), Start new run, Main menu, Stats, Collection; red buttons, orange Back.
func _open_options() -> void:
	var v := _overlay_box("", 540)
	var st := K.button("Settings", K.RED, 26, Vector2(0, 60))
	st.pressed.connect(_open_settings)
	v.add_child(st)
	if Game.run and Game.run.seeded:
		var sr := K.hbox(10)
		sr.alignment = BoxContainer.ALIGNMENT_CENTER
		sr.add_child(K.label("Seed:", 20))
		sr.add_child(K.box(K.label(Game.run.seed_text, 20), K.RED, 4, 10))
		var cp := K.button("Copy", K.BLUE, 18, Vector2(90, 40))
		cp.pressed.connect(func():
			DisplayServer.clipboard_set(Game.run.seed_text)
			toast("Seed copied"))
		sr.add_child(cp)
		v.add_child(sr)
	if Game.run:
		var nr := K.button("Start new run", K.RED, 26, Vector2(0, 60))
		nr.pressed.connect(func(): _confirm_give_up(func():
			Game.finish_run()
			Game.run = null
			_close_overlay(false)
			refresh()
			_open_run_setup(), _open_options))
		v.add_child(nr)
		var mm := K.button("Main menu", K.RED, 26, Vector2(0, 60))
		mm.pressed.connect(func():
			Game.save()
			_close_overlay(false)
			_wipe(func():
				Game.run = null
				refresh()))
		v.add_child(mm)
	var sts := K.button("Stats", K.RED, 26, Vector2(0, 60))
	sts.pressed.connect(_open_stats)
	v.add_child(sts)
	var coll := K.button("Collection", K.RED, 26, Vector2(0, 60))
	coll.pressed.connect(_open_collection_menu)
	v.add_child(coll)
	if Game.run == null:
		# On the main menu only, as in the reference.
		var cr := K.button("Credits", K.RED, 26, Vector2(0, 60))
		cr.pressed.connect(_open_credits)
		v.add_child(cr)
	_overlay_back(v)


## A new run takes the saved run's place, so that is asked first.
func _replace_saved(start: Callable) -> void:
	var saved = Game.store.read(Game.RUN_PATH) if Game.has_saved_run() else null
	if saved is Dictionary:
		_confirm_give_up(start, _open_run_setup, saved)
	else:
		start.call()


## Asks before a run is lost: `yes` ends it, `no` goes back to where the player was.
func _confirm_give_up(yes: Callable, no: Callable, saved := {}) -> void:
	var ante: int = int(saved.get("ante", 1)) if not saved.is_empty() else Game.run.ante
	var v := _overlay_box("End this run?", 620)
	var streak := int(Game.profile.get("win_streak", 0))
	var text := "Your run at Ante %d will be over for good." % ante
	if saved.is_empty() and streak > 0 and not Game.run.won:
		text += " Your win streak of %d ends too." % streak
	v.add_child(K.para(text, 22, K.WHITE))
	var h := K.hbox(12)
	var n := K.button("Keep playing" if saved.is_empty() else "Keep it", K.BLUE, 26, Vector2(0, 64))
	n.pressed.connect(no)
	h.add_child(K.grow(n))
	var y := K.button("End it", K.RED, 26, Vector2(0, 64))
	y.pressed.connect(yes)
	h.add_child(K.grow(y))
	v.add_child(h)


## Who and what made OPERAND, and the licences the game must show.
func _open_credits() -> void:
	var v := _overlay_box("", 900)
	v.add_child(K.center(_dyn("OPERAND", 48, K.WHITE, "credits", 0.2)))
	for row in [["Game", "Original design, rules, content and code made for OPERAND."],
			["Art", "Item, mascot and Boss pictures made for OPERAND; drawn effects and shaders in code."],
			["Sound and music", "Every sound effect and the five music tracks are generated for OPERAND (tools/make-sounds.py)."],
			["Font", "Digits, B and C made for OPERAND. Other letters: Pixelify Sans, (c) 2021 The Pixelify Sans Project Authors, SIL Open Font License 1.1."],
			["Engine", "Made with the Godot Engine (godotengine.org), MIT licence; its notice is below."]]:
		var r := K.hbox(14)
		var l := K.label(row[0], 22, K.GOLD)
		l.custom_minimum_size = Vector2(190, 0)
		r.add_child(l)
		r.add_child(K.grow(K.para(row[1], 18, K.WHITE)))
		v.add_child(K.box(r, K.PANEL_DARK, 4, 10))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0, clampf(get_viewport_rect().size.y - 560.0, 100.0, 260.0))
	var lic := K.para(Engine.get_license_text(), 14, K.GREY)
	lic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(lic)
	v.add_child(K.box(scroll, Color(0, 0, 0, 0.3), 6, 10))
	var back := K.button("Back", K.ORANGE, 26, Vector2(0, 58))
	back.pressed.connect(_open_options)
	v.add_child(back)


## Settings, with the reference's tabs: Game, Video (computers only), Graphics and Audio.
func _settings_tabs() -> Array:
	return ["Game", "Video", "Graphics", "Audio"] if OS.has_feature("pc") else ["Game", "Graphics", "Audio"]


func _open_settings(tab := 0) -> void:
	var tabs := _settings_tabs()
	tab = clampi(tab, 0, tabs.size() - 1)
	var v := _overlay_box("", 620, tabs, tab, _open_settings)
	match tabs[tab]:
		"Game":
			var speeds := [0.5, 1.0, 2.0, 4.0]
			var cur := speeds.find(float(_setting("speed", 1.0)))
			v.add_child(_cycle_row("Game speed", speeds.map(func(x): return ("%s×" % str(x)).replace(".0×", "×")), maxi(cur, 0), func(i: int):
				_set_setting("speed", speeds[i])
				_open_settings(tab)))
			v.add_child(_slider_row("Screen shake", int(_setting("screenshake", 100)), K.RED, Callable(), func(x: int):
				_set_setting("screenshake", x)
				_shake(8.0)))
			v.add_child(_toggle_row("High contrast digits", _setting("high_contrast", false), func(on: bool):
				_set_setting("high_contrast", on)
				K.set_high_contrast(on)))
			v.add_child(_toggle_row("Reduced motion", _setting("reduced_motion", false), func(on: bool):
				_set_setting("reduced_motion", on)
				Token.reduced_motion = on))
			if Ads.privacy_needed():
				var pc := K.button("Privacy choices", K.BLUE, 24, Vector2(0, 56))
				pc.pressed.connect(Ads.open_privacy)
				v.add_child(pc)
		"Video":
			var modes := ["Windowed", "Fullscreen", "Borderless"]
			var cur_mode: String = _setting("window_mode", "Fullscreen" if _setting("fullscreen", false) else "Windowed")
			v.add_child(_cycle_row("Window mode", modes, maxi(modes.find(cur_mode), 0), func(i: int):
				_set_setting("window_mode", modes[i])
				_set_setting("fullscreen", modes[i] != "Windowed")
				_apply_fullscreen()
				_open_settings(tab)))
			v.add_child(_toggle_row("VSync", _setting("vsync", true), func(on: bool):
				_set_setting("vsync", on)
				_apply_fullscreen()))
		"Graphics":
			v.add_child(_toggle_row("Shadows", _setting("shadows", true), func(on: bool):
				_set_setting("shadows", on)
				Token.shadow_alpha = 1.0 if on else 0.0))
			var smooth := ["Smooth", "Crisp"]
			v.add_child(_cycle_row("Pixel smoothing", smooth, 0 if _setting("smooth_art", true) else 1, func(i: int):
				_set_setting("smooth_art", i == 0)
				Token.smooth_art = i == 0
				_open_settings(tab)))
			v.add_child(_slider_row("Screen effect", int(_setting("screen_fx", 30)), K.BLUE, func(x: int):
				(screen_fx.material as ShaderMaterial).set_shader_parameter("amount", x / 100.0)
				screen_fx.visible = x > 0 or float(_setting("bloom", 0)) > 0.0, func(x: int):
				_set_setting("screen_fx", x)
				_apply_screen_fx()))
			var blooms := ["Off", "Low", "High"]
			var bcur: int = {0: 0, 40: 1, 100: 2}.get(int(_setting("bloom", 0)), 0)
			v.add_child(_cycle_row("Bloom", blooms, bcur, func(i: int):
				_set_setting("bloom", [0, 40, 100][i])
				_apply_screen_fx()
				_open_settings(tab)))
		"Audio":
			for row in [["master", "Main volume"], ["music", "Music volume"], ["sfx", "Sound effects volume"]]:
				var key: String = row[0]
				v.add_child(_slider_row(row[1], int(Sound.volume(key)), K.RED,
					func(x: int): Sound.set_volume(key, x),
					func(x: int):
						_set_setting("vol_" + key, x)
						Sound.play("chip", 1.0, 0.6)))
	var back := K.button("Back", K.ORANGE, 26, Vector2(0, 58))
	back.pressed.connect(_open_options)
	v.add_child(back)


## Audio tab (kept for callers that open it directly).
func _open_audio_settings() -> void:
	_open_settings(_settings_tabs().find("Audio"))


## A labelled 0–100 slider. on_change runs while dragging, on_release when the finger lifts.
func _slider_row(label: String, value: int, col: Color, on_change: Callable, on_release: Callable) -> Control:
	var v := K.vbox(4)
	v.add_child(K.center(K.label(label, 22)))
	var sl := DragSlider.new()
	sl.value = value
	sl.colour = col
	if on_change.is_valid():
		sl.changed.connect(on_change)
	if on_release.is_valid():
		sl.released.connect(on_release)
	v.add_child(K.center(sl))
	return v


## Label on the left, a square check box on the right; tapping flips it.
func _toggle_row(label: String, on: bool, on_flip: Callable) -> Control:
	var h := K.hbox(14)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(K.label(label, 22))
	var b := K.button("✓" if on else "", K.RED if on else Color(0, 0, 0, 0.55), 30, Vector2(56, 56))
	K.use_op_font(b)
	var state := [on]
	b.pressed.connect(func():
		state[0] = not state[0]
		b.text = "✓" if state[0] else ""
		K.style_button(b, K.RED if state[0] else Color(0, 0, 0, 0.55), 30)
		on_flip.call(state[0]))
	h.add_child(b)
	return h


## Label above, then ‹ value › arrows that step through the options (wrapping round).
func _cycle_row(label: String, options: Array, current: int, on_pick: Callable) -> Control:
	var v := K.vbox(4)
	v.add_child(K.center(K.label(label, 22)))
	var h := K.hbox(8)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	var left := K.button("‹", K.RED, 34, Vector2(60, 56))
	left.pressed.connect(func(): on_pick.call((current - 1 + options.size()) % options.size()))
	h.add_child(left)
	var val := K.label(str(options[current]), 26)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	val.custom_minimum_size = Vector2(200, 0)
	var box := K.box(val, Color(0, 0, 0, 0.55), 8, 10)
	h.add_child(box)
	var right := K.button("›", K.RED, 34, Vector2(60, 56))
	right.pressed.connect(func(): on_pick.call((current + 1) % options.size()))
	h.add_child(right)
	v.add_child(h)
	return v


## Stats, as the reference's high scores: best line, furthest round and Ante, most played
## Pattern, most money, win streak; then a progress box and Item stats (the reference's card
## stats).
func _open_stats() -> void:
	var p: Dictionary = Game.profile
	var v := _overlay_box("", 760)
	var plays: Dictionary = p.get("pattern_plays", {})
	var top := ""
	var top_n := 0
	for id in plays:
		if int(plays[id]) > top_n:
			top_n = int(plays[id])
			top = id
	var top_name: String = "None" if top == "" else "%s (%d)" % [_hand_name("patterns", top), top_n]
	for row in [["Best line", K.num(int(p["best_line"])), K.WHITE], ["Furthest round", str(p.get("furthest_round", 0)), K.ORANGE],
			["Furthest Ante", str(int(p["best_ante"])), K.ORANGE], ["Most played Pattern", top_name, K.WHITE],
			["Most money", "$%s" % K.num(p.get("most_money", 0)), K.GOLD],
			["Win streak", "%d (best %d)" % [int(p.get("win_streak", 0)), int(p.get("best_streak", 0))], K.WHITE]]:
		v.add_child(_stat_row(str(row[0]), str(row[1]), row[2]))
	# Progress
	var found := 0
	var total := 0
	for k in COLL_KINDS:
		for e in Game.catalog[k[1]]:
			total += 1
			if _built(k[1], e["id"]) and _met(k[1], e["id"]):
				found += 1
	var pr := K.vbox(4)
	pr.add_child(K.center(K.label("Progress", 24)))
	for row in [["Collection", found, total], ["Trials", p.get("trials_won", []).size(), Game.catalog["challenges"].size()],
			["Rigor", Game.rigor_unlocked(), Run.MAX_RIGOR], ["Achievements", p.get("achievements", []).size(), Game.catalog["achievements"].size()]]:
		var r := K.hbox(10)
		var l := K.label(row[0], 20)
		l.custom_minimum_size = Vector2(170, 0)
		r.add_child(l)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.max_value = maxi(int(row[2]), 1)
		bar.value = int(row[1])
		bar.custom_minimum_size = Vector2(330, 22)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var fill := StyleBoxFlat.new()
		fill.bg_color = K.BLUE
		fill.set_corner_radius_all(6)
		var bgs := StyleBoxFlat.new()
		bgs.bg_color = Color(0, 0, 0, 0.45)
		bgs.set_corner_radius_all(6)
		bar.add_theme_stylebox_override("fill", fill)
		bar.add_theme_stylebox_override("background", bgs)
		r.add_child(bar)
		r.add_child(K.label("%d%%" % int(100.0 * int(row[1]) / maxi(int(row[2]), 1)), 20))
		pr.add_child(r)
	v.add_child(K.box(pr, K.PANEL_DARK, 8, 12))
	var hb := K.hbox(10)
	var us := K.button("Item stats", K.RED, 24, Vector2(0, 56))
	us.pressed.connect(func(): _open_usage(0))
	hb.add_child(K.grow(us))
	var ach := K.button("Achievements", K.RED, 24, Vector2(0, 56))
	ach.pressed.connect(_open_achievements)
	hb.add_child(K.grow(ach))
	v.add_child(hb)
	var back := K.button("Back", K.ORANGE, 26, Vector2(0, 58))
	back.pressed.connect(_open_options)
	v.add_child(back)


## Item stats, as the reference's card stats: tabs per kind, the most used first, each with
## a bar for how often it was used (Relics: Challenges won while held).
func _open_usage(tab: int) -> void:
	var kinds := [["Relics", ["modifiers"]], ["Consumables", ["tools", "anomalies"]], ["Upgrades", ["celestials"]], ["Theorems", ["theorems"]]]
	var v := _overlay_box("", 900, kinds.map(func(k): return k[0]), tab, _open_usage)
	var usage: Dictionary = Game.profile.get("usage", {})
	var rows := []
	for kind in kinds[tab][1]:
		for e in Game.catalog[kind]:
			if int(usage.get(e["id"], 0)) > 0:
				rows.append([e["name"], int(usage[e["id"]])])
	rows.sort_custom(func(a, b): return a[1] > b[1])
	if rows.is_empty():
		v.add_child(K.center(K.label("Nothing used yet", 24, K.GREY)))
	var most: int = rows[0][1] if not rows.is_empty() else 1
	var list := K.vbox(4)
	for row in rows.slice(0, 10):
		var r := K.hbox(10)
		var l := K.label(row[0], 20)
		l.custom_minimum_size = Vector2(260, 0)
		r.add_child(l)
		var bar := ColorRect.new()
		bar.color = K.BLUE if tab != 0 else K.RED
		bar.custom_minimum_size = Vector2(maxf(6.0, 460.0 * row[1] / most), 22)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(bar)
		r.add_child(K.label(str(row[1]), 20, K.GOLD))
		list.add_child(r)
	v.add_child(list)
	var back := K.button("Back", K.ORANGE, 26, Vector2(0, 58))
	back.pressed.connect(_open_stats)
	v.add_child(back)


## Every Achievement: earned ones bright with a tick, the rest dim, each with what it asks.
func _open_achievements() -> void:
	var have: Array = Game.profile.get("achievements", [])
	var v := _overlay_box("Achievements", 1240)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 6)
	for e in Game.catalog["achievements"]:
		var got: bool = have.has(e["id"])
		var row := K.vbox(0)
		row.custom_minimum_size = Vector2(390, 0)
		row.add_child(K.label(("✓ " if got else "") + e["name"], 18, K.GOLD if got else K.GREY))
		row.add_child(_fitting(K.label(e["effect"], 14, K.WHITE if got else K.GREY.darkened(0.2)), 380))
		var box := K.box(row, K.PANEL_INNER if got else K.PANEL_DARK, 4, 6)
		g.add_child(box)
	v.add_child(K.center(g))
	var back := K.button("Back", K.ORANGE, 26, Vector2(0, 58))
	back.pressed.connect(_open_stats)
	v.add_child(back)


## Run info: tabs for hands (every Pattern and Form with level, Chips, Mult, times played) and Challenges.
func _open_run_info() -> void:
	var run = Game.run
	# Tabs as the reference's Run Info: hands (our Combinations), Blinds, Vouchers, and Stake
	# when it is above the first.
	var tabs := ["Combinations", "Challenges", "Theorems"]
	if run.rigor > 1:
		tabs.append("Rigor")
	_info_tab = clampi(_info_tab, 0, tabs.size() - 1)
	var v := _overlay_box("", 1300, tabs, _info_tab, func(i):
		_info_tab = i
		_open_run_info())
	var sh := K.hbox(10)
	sh.alignment = BoxContainer.ALIGNMENT_CENTER
	sh.add_child(K.label("Seed %s · Rigor %d" % [run.seed_text, run.rigor], 20, K.GREY))
	sh.add_child(_copy_seed_button())
	v.add_child(sh)
	if not run.cell_specials.is_empty():
		# Cells from Cell Packs: placed again on every new grid.
		var cells: Array = run.cell_specials.map(func(sp):
			var parts := []
			for k in ["coating", "mark", "finish"]:
				if sp.has(k):
					parts.append(_special_name({k: sp[k]}))
			return " + ".join(parts))
		v.add_child(K.box(K.para("Your cells (on every new grid): " + ", ".join(cells), 17, K.WHITE), Color("b08d4f").darkened(0.55), 6, 10))
	if run.trial_id != "":
		var te: Dictionary = Game.run_entry("challenges", run.trial_id)
		v.add_child(K.box(K.para("Trial: %s. %s" % [te.get("name", ""), te.get("effect", "")], 17, K.WHITE), K.PURPLE.darkened(0.45), 6, 10))
	if _info_tab == 0:
		v.add_child(K.para("Write digits only: the game finds the operators that hit the target and keeps the best-scoring way. No digit repeats in a line.\nThe grid lasts the whole Ante, so save lines for later. A ✕ on a clue means no digits fit any more: Rewrite it.\nA line scores its highest Pattern (the lowest in this list that fits) and one Form.", 19, K.WHITE))
		var h := K.hbox(16)
		for kind in ["patterns", "forms"]:
			var col := K.vbox(3)
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col.add_child(K.label(kind.capitalize(), 20, K.GREY))
			var prefix: String = "pattern:" if kind == "patterns" else "form:"
			for e in Game.catalog[kind]:
				var lv: int = run.levels.get(prefix + e["id"], 1)
				if e.get("secret", false) and lv == 1:
					continue
				var b: Dictionary = run.scoring.levelled(e, lv)
				var r := K.hbox(6)
				r.add_child(K.box(K.label("lvl.%d" % lv, 17, K.INK), K.CARD_FACE if lv == 1 else K.GOLD, 1, 6))
				r.add_child(K.grow(K.label(e["name"], 20)))
				r.add_child(K.box(K.label(str(b["chips"]), 18), K.BLUE, 1, 5))
				r.add_child(K.label("×", 15, K.RED))
				r.add_child(K.box(K.label(str(b["mult"]), 18), K.RED, 1, 5))
				if kind == "patterns":
					var played := K.label("#%d" % int(run.stats.get("played_" + e["id"], 0)), 17, K.GOLD)
					played.custom_minimum_size = Vector2(32, 0)
					r.add_child(played)
				col.add_child(K.box(r, K.PANEL_DARK, 2, 6))
			h.add_child(col)
		v.add_child(h)
	elif _info_tab == 2:
		_run_info_theorems(v)
	elif _info_tab == 3:
		_run_info_rigor(v)
	else:
		var h := K.hbox(14)
		for b in 3:
			var bv := K.vbox(6)
			# The state on top, coloured as the reference's Run Info: Defeated grey, Skipped
			# blue, Current red, Upcoming orange.
			var state := "Skipped" if run.skipped.has(b) else ("Defeated" if b < run.blind or (b == run.blind and run.phase in ["cash_out", "shop"]) else ("Current" if b == run.blind else "Upcoming"))
			var scol: Color = {"Defeated": K.PANEL_INNER, "Skipped": K.BLUE, "Current": K.RED, "Upcoming": K.ORANGE}[state]
			bv.add_child(K.box(K.center(K.label(state, 22)), scol, 4, 8))
			bv.add_child(K.box(K.center(K.label(_blind_name(b), 24)), _blind_color(b), 4, 10))
			bv.add_child(K.center(_chip(b, 90)))
			bv.add_child(K.center(K.label("Score at least", 18)))
			bv.add_child(K.center(_with_rigor(K.label(K.num(run.requirement_for(run.ante, b)), 34, K.RED), 26)))
			bv.add_child(K.center(K.label("$".repeat(run.reward_for(b)), 22, K.GOLD)))
			if b == 2:
				bv.add_child(K.para(Game.run_entry("bosses", run.boss_id)["effect"], 17))
			var p := K.box(bv, K.PANEL_DARK, 10, 10)
			p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(p)
		v.add_child(h)
	_overlay_back(v)


## Run Info, Theorems tab: every redeemed Theorem as a card with what it does.
func _run_info_theorems(v: VBoxContainer) -> void:
	var run = Game.run
	if run.theorems.is_empty():
		v.add_child(K.center(K.label("No Theorems redeemed yet", 24, K.GREY)))
		return
	var g := GridContainer.new()
	g.columns = 6
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 10)
	for id in run.theorems:
		var e: Dictionary = Game.run_entry("theorems", id)
		var col := K.vbox(4)
		col.custom_minimum_size = Vector2(190, 0)
		var tok := Token.new()
		tok.kind = "theorem"
		tok.title = e.get("name", id)
		tok.glyph = _initials(tok.title)
		tok.art = "theorems/" + id
		tok.custom_minimum_size = Vector2(110, 130)
		tok.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(K.center(tok))
		col.add_child(K.rich(K.effect_bbcode(e.get("effect", "")), 17, true, 190))
		g.add_child(col)
	v.add_child(K.center(g))


## Run Info, Rigor tab: the chosen level and every lower one, since they add up.
func _run_info_rigor(v: VBoxContainer) -> void:
	var run = Game.run
	var levels: Array = Game.catalog.get("rigor", [])
	for k in mini(run.rigor, levels.size()):
		var e: Dictionary = levels[k]
		var r := K.hbox(10)
		r.add_child(K.box(K.label("%d" % (k + 1), 22), K.PURPLE if k + 1 == run.rigor else K.PANEL_INNER, 2, 10))
		r.add_child(K.label(e.get("name", ""), 22))
		r.add_child(K.grow(K.para(e.get("effect", ""), 18, K.WHITE)))
		v.add_child(K.box(r, K.PANEL_DARK, 4, 10))


## A row of small digit tiles (the digits a Rule Variant allows).
func _digit_strip(digits: Array, size: int) -> Control:
	var h := K.hbox(4)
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
## Trials: fixed-rule runs. Ready ones start a run; the others say what they still need.
func _open_trials() -> void:
	var tabs: Array = _setup_tabs()
	_setup_tab = tabs.size() - 1
	var v := _overlay_box("", 1100, tabs, _setup_tab, func(i):
		_setup_tab = i
		_open_run_setup())
	v.add_child(K.para("Fixed-rule runs. Beat Ante 8 to complete one.", 18, K.GREY))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0, minf(470.0, get_viewport_rect().size.y - 250.0))
	var list := K.vbox(6)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	v.add_child(scroll)
	var ready_first: Array = Game.catalog["challenges"].duplicate()
	ready_first.sort_custom(func(a, b): return Trials.is_ready(a["id"]) and not Trials.is_ready(b["id"]))
	for t in ready_first:
		var id: String = t["id"]
		var row := K.hbox(10)
		var txt := K.vbox(2)
		txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var name_l := K.label(t["name"] + ("  ✓" if Game.trial_won(id) else ""), 22, K.GREEN if Game.trial_won(id) else K.WHITE)
		txt.add_child(name_l)
		txt.add_child(K.para(t["effect"], 18, K.GREY, HORIZONTAL_ALIGNMENT_LEFT))
		if not Trials.is_ready(id):
			txt.add_child(K.para("Not ready yet: needs %s." % Trials.NEEDS.get(id, "more of the game"), 15, K.ORANGE, HORIZONTAL_ALIGNMENT_LEFT))
		row.add_child(txt)
		if Trials.is_ready(id):
			var go := K.button("Play", K.BLUE, 22, Vector2(120, 56))
			go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			go.pressed.connect(func(): _replace_saved(func():
				_close_overlay(false)
				_wipe(func():
					if Game.new_trial(id):
						_reset_round_ui()
						_last_phase = ""
						refresh()
						toast("Trial: " + t["name"]))))
			row.add_child(go)
		list.add_child(K.box(row, K.PANEL_INNER if Trials.is_ready(id) else K.PANEL_DARK, 8, 10))
	_overlay_back(v)


const COLL_KINDS := [["Relics", "modifiers"], ["Upgrades", "celestials"], ["Tools", "tools"], ["Theorems", "theorems"], ["Anomalies", "anomalies"], ["Packs", "packs"], ["Lemmas", "lemmas"], ["Bosses", "bosses"], ["Rule Variants", "bags"]]


## The Collection opens on a menu, as the reference's: one button per kind with how many are
## discovered; Relics first and larger, the consumables grouped.
func _open_collection_menu() -> void:
	_coll_tab = -1
	_open_collection()


func _coll_count(kind: String) -> String:
	var all: Array = Game.catalog[kind]
	var found := 0
	for e in all:
		if _built(kind, e["id"]) and _met(kind, e["id"]):
			found += 1
	return "%d/%d" % [found, all.size()]


func _info_text(text: String, col: Color) -> Control:
	var l := K.para(text, 20, col)
	l.custom_minimum_size = Vector2(300, 0)
	return l


func _open_collection() -> void:
	if _coll_tab < 0:
		var mv := _overlay_box("", 640)
		var make := func(i: int, col: Color, h: float) -> Button:
			var b := K.button("%s   %s" % [COLL_KINDS[i][0], _coll_count(COLL_KINDS[i][1])], col, 24, Vector2(0, h))
			b.pressed.connect(func():
				_coll_tab = i
				_coll_page = 0
				_coll_pick = -1
				_open_collection())
			return b
		mv.add_child(make.call(0, K.RED, 84))
		var cons := K.vbox(6)
		for i in [1, 2, 4]:
			cons.add_child(make.call(i, [K.BLUE, Color("3aa38f"), ANOMALY_COLOUR][[1, 2, 4].find(i)], 54))
		var ch := K.hbox(10)
		ch.add_child(_vertical_label("Consumables", 18, K.GREY))
		cons.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ch.add_child(cons)
		mv.add_child(K.box(ch, Color(0, 0, 0, 0.3), 8, 10))
		for i in [3, 5, 6, 8]:
			mv.add_child(make.call(i, K.RED, 54))
		mv.add_child(make.call(7, K.RED, 70))
		var mb := K.button("Back", K.ORANGE, 26, Vector2(0, 58))
		mb.pressed.connect(func(): _close_overlay(Game.run != null))
		mv.add_child(mb)
		return
	var v := _overlay_box("", 1100)
	var kind: String = COLL_KINDS[_coll_tab][1]
	var all: Array = Game.catalog[kind]
	var per := 15 if kind == "modifiers" else 12   # Relics: 3 rows of 5, as the reference's Jokers
	var pages := int(ceil(all.size() / float(per)))
	_coll_page = clampi(_coll_page, 0, max(pages - 1, 0))
	var built := 0
	var found := 0
	for e in all:
		if _built(kind, e["id"]):
			built += 1
			if _met(kind, e["id"]):
				found += 1
	var head := K.hbox(16)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(K.label(COLL_KINDS[_coll_tab][0], 34))
	head.add_child(K.label("%d of %d discovered" % [found, all.size()], 20, K.GREY))
	v.add_child(head)
	var g := GridContainer.new()
	g.columns = 5 if kind == "modifiers" else 6
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 10)
	for k in range(_coll_page * per, min(all.size(), (_coll_page + 1) * per)):
		var e: Dictionary = all[k]
		var c: Token
		var size := Vector2(104, 146 if kind == "modifiers" else 114)
		if not _built(kind, e["id"]) or not _met(kind, e["id"]):
			c = Token.new()
			c.kind = "locked"
			c.custom_minimum_size = size
			c.dimmed = not _built(kind, e["id"])   # dark: not in the game yet; plain "?": not met yet
		elif kind == "modifiers":
			c = _relic_token(e["id"], e, size)
		elif kind == "celestials":
			c = _upgrade_token(e["id"], size)
		elif kind == "tools":
			c = _item_token({"id": e["id"], "kind": "tool"}, size)
		elif kind == "theorems":
			c = Token.new()
			c.kind = "theorem"
			c.title = e["name"]
			c.glyph = _initials(e["name"])
			c.art = "theorems/" + e["id"]
			c.custom_minimum_size = size
		elif kind == "packs":
			c = _pack_token(e["id"], "", size)
		elif kind == "lemmas":
			c = _lemma_token({"id": e["id"]}, size)
		elif kind == "anomalies":
			c = _item_token({"id": e["id"], "kind": "anomaly"}, size)
		elif kind == "bosses":
			c = Token.new()
			c.kind = "chip"
			c.accent = K.boss_color(e["id"])
			c.glyph = e["name"].replace("The ", "").substr(0, 1)
			c.art = "bosses/" + e["id"]
			c.custom_minimum_size = Vector2(100, 100)
		else:
			c = Token.new()
			c.kind = "rule"
			c.accent = _bag_color(e["id"])
			c.glyph = e["name"].substr(0, 1)
			c.art = "variants/" + e["id"]
			c.custom_minimum_size = Vector2(100, 100)
		c.selected = k == _coll_pick
		c.tapped.connect(func(_c):
			_coll_pick = -1 if _coll_pick == k else k
			_open_collection())
		g.add_child(c)
	# The picked item's description has its own place beside the grid, so the panel keeps its
	# size whatever is tapped and still fits a phone's height.
	var body := K.hbox(16)
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(g)
	var info := CenterContainer.new()
	info.custom_minimum_size = Vector2(330, 0)
	body.add_child(info)
	v.add_child(body)
	if _coll_pick < 0:
		info.add_child(K.label("Tap one to see\nwhat it does", 20, K.GREY))
	if _coll_pick >= 0 and _coll_pick < all.size():
		var e: Dictionary = all[_coll_pick]
		if _built(kind, e["id"]) and _lock_text(e["id"]) != "":
			info.add_child(_info_text("Locked · " + _lock_text(e["id"]), K.ORANGE))
		elif _built(kind, e["id"]) and _met(kind, e["id"]):
			info.add_child(_tip_box(e["name"], e.get("effect", ""), e.get("rarity", e.get("kind", "")).capitalize(), K.rarity_color(e.get("rarity", ""))))
		elif _built(kind, e["id"]):
			info.add_child(_info_text("Not discovered yet: meet it in a run", K.GREY))
		else:
			info.add_child(K.label("Not in the game yet", 22, K.GREY))
	var nav := K.hbox(12)
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	var pv := K.button("‹", K.RED, 32, Vector2(72, 52))
	pv.pressed.connect(func():
		_coll_page = (_coll_page - 1 + pages) % pages
		_coll_pick = -1
		_open_collection())
	nav.add_child(pv)
	nav.add_child(K.label("Page %d/%d" % [_coll_page + 1, pages], 22))
	var nx := K.button("›", K.RED, 32, Vector2(72, 52))
	nx.pressed.connect(func():
		_coll_page = (_coll_page + 1) % pages
		_coll_pick = -1
		_open_collection())
	nav.add_child(nx)
	v.add_child(nav)
	var back := K.button("Back", K.ORANGE, 26, Vector2(0, 58))
	back.pressed.connect(_open_collection_menu)   # back to the Collection menu
	v.add_child(back)


## Discovered: met in a run (owned, on sale, faced or played).
## "" when the item is open; otherwise its unlock condition and progress, e.g. "Play 200 lines (37/200)".
func _lock_text(id: String) -> String:
	if not Game.Unlocks.is_locked(id, Game.profile.get("unlocked", [])):
		return ""
	var pr: Array = Game.Unlocks.progress(id, Game.unlock_ctx())
	var t: String = Game.Unlocks.LOCKED[id][1]
	return t + (" (%s/%s)" % [K.num(pr[0]), K.num(pr[1])] if int(pr[1]) > 1 else "")


func _met(kind: String, id: String) -> bool:
	return Game.is_discovered(kind, id)


func _built(kind: String, id: String) -> bool:
	if kind == "celestials":
		return true   # every Planet and Moon works (a level-up)
	if kind == "theorems":
		return Run.THEOREMS_READY.has(id)
	if kind == "tools":
		return Tools.is_ready(id)
	if kind == "packs":
		return Run.PACKS_READY.has(id)
	if kind == "lemmas":
		return Lemmas.is_ready(id)
	if kind == "anomalies":
		return Anomalies.is_ready(id)
	return ResourceLoader.exists("res://content/%s/%s.gd" % [kind, id])


# ── Helpers ─────────────────────────────────────────────────────────────────────

func _blind_name(b: int) -> String:
	return ["Minor Challenge", "Major Challenge", Game.run_entry("bosses", Game.run.boss_id).get("name", "Boss")][b]


func _blind_color(b: int) -> Color:
	return [K.BLUE, K.GOLD.darkened(0.1), K.boss_color(Game.run.boss_id) if Game.run else K.RED][b]


func _hand_name(kind: String, id: String) -> String:
	return Game.run_entry(kind, id).get("name", id)
