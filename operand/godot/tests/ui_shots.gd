## Drives the real UI through each screen and saves screenshots (run under xvfb-run).
## godot --path . res://tests/ui_shots.tscn -- <out dir>
extends Node

const Layout = preload("res://tests/layout_check.gd")

var out_dir := "user://shots"
var faults := []
var ui

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	Game.run = null
	# The intro is shot on its own below; keep it from opening by itself.
	Game.settings["intro_done"] = true
	ui = load("res://ui/main.tscn").instantiate()
	if args.size() > 1:
		ui.test_edges = Vector2(float(args[1]), 0)     # pretend camera cutout on the left
	add_child(ui)
	await get_tree().create_timer(0.8).timeout
	await _shot("1_menu")
	ui._open_run_setup()
	await _shot("1b_run_setup")
	ui._close_overlay(false)
	await _continue_check()
	Game.new_run("draft", "SHOTS001")
	ui._reset_round_ui()
	ui.refresh()
	await get_tree().create_timer(0.8).timeout
	await _shot("2_blind_select")
	Game.run.start_blind()
	ui._reset_round_ui()
	ui.refresh()
	await get_tree().create_timer(0.8).timeout
	await _shot("3_round")
	ui._open_intro()
	await get_tree().create_timer(2.2).timeout
	await _shot("3a_intro")
	for i in ui.INTRO.size() - 1:
		var x = _mascot()
		x.finish_talking()
		x.button.pressed.emit()
		await get_tree().process_frame
	await get_tree().create_timer(2.6).timeout
	await _shot("3a2_intro_last")
	_mascot().button.pressed.emit()
	await get_tree().process_frame
	if ui.overlay != null:
		faults.append("intro: Let's go did not close the intro")
	# Make one cell special Iron and hold a digit there, to show held effects.
	var run = Game.run
	# Write the hidden fill of the longest line through the keypad handlers.
	var order: Array = run.open_lines()
	order.sort_custom(func(a, b): return run.grid.lines[a]["cells"].size() > run.grid.lines[b]["cells"].size())
	var li: int = order[0]
	ui._select_line(li)
	var cells: Array = run.grid.lines[li]["cells"]
	for k in cells.size():
		ui.sel_cell = cells[k]
		if k < cells.size() - 1:
			ui._write(run.grid.solution[cells[k]])
	ui.refresh()
	await _shot("3b_line_partial")
	ui.sel_cell = cells[-1]
	ui._write(run.grid.solution[cells[-1]])
	# A digit no operators can fit first: the line shows as a miss.
	var right: int = run.grid.solution[cells[-1]]
	for d in run.rules["digits"]:
		ui.sel_cell = cells[-1]
		ui._write(d)
		if not run.best_ops(li)["found"]:
			break
	ui.refresh()
	await _shot("4_line_miss")
	ui.sel_cell = cells[-1]
	ui._write(right)
	# Give three line cells a finish each, so the finish shimmer shows.
	var fin := ["etched", "prismatic", "fractal"]
	for k in mini(3, cells.size()):
		var sp: Dictionary = run.grid.specials.get(cells[k], {}).duplicate()
		sp["finish"] = fin[k]
		run.grid.specials[cells[k]] = sp
	ui.refresh()
	await _shot("4_line_ready")
	ui._set_flame(0.8)
	await _shot("4a_flame")
	ui._set_flame(0.0)
	var score_before: int = run.score
	var money_before: int = run.money
	ui._on_submit()
	await get_tree().create_timer(0.9).timeout
	# Mid-count, the round score and money must not include this Play yet.
	var K = load("res://ui/kit.gd")
	if ui.score_lbl.text != K.num(score_before):
		faults.append("scoring: round score shows %s before the count ends (expected %s)" % [ui.score_lbl.text, K.num(score_before)])
	if ui.counter_nodes.has("money") and ui.counter_nodes["money"].text != "$%d" % money_before:
		faults.append("scoring: money shows %s before the count ends" % ui.counter_nodes["money"].text)
	await _shot("4b_scoring")
	while ui.busy:
		await get_tree().process_frame
	await get_tree().create_timer(0.6).timeout
	if ui.score_lbl.text != K.num(run.score):
		faults.append("scoring: round score shows %s after the count (expected %s)" % [ui.score_lbl.text, K.num(run.score)])
	await _shot("5_after_play")
	# Jump to cash out and shop with a scripted state.
	run.score = run.requirement
	run._check_round_end()
	ui.refresh()
	await get_tree().create_timer(1.6).timeout
	await _shot("6_cash_out")
	run.cash_out()
	run.money = 30
	for i in run.shop["items"].size():
		run.buy(i)
	run.reroll()
	ui.refresh()
	await get_tree().create_timer(0.8).timeout
	ui._toggle_card("shop:0")
	await _shot("7_shop")
	ui._toggle_card("thm:0")
	await _shot("7_shop_theorem_tip")
	ui._toggle_card("pack:0")
	await _shot("7_shop_pack_tip")
	# Open a Pack: the choice screen
	run.money = 50
	run.shop["packs"][0]["sold"] = false
	run.open_pack(0)
	ui.refresh()
	await get_tree().create_timer(0.4).timeout
	await _shot("7_pack_open")
	run.skip_pack()
	ui._close_overlay(false)
	ui.refresh()
	ui._toggle_card("mod:0")
	await _shot("7a_relic_tip")
	ui._open_run_info()
	await _shot("7b_run_info")
	ui._close_overlay()
	run.phase = "lost"
	run.stats["defeated_by"] = "small"
	ui.refresh()
	await get_tree().create_timer(2.0).timeout
	await _shot("8_game_over")
	ui._close_overlay(false)
	Game.run = null
	ui.refresh()
	ui._open_collection()
	await _shot("9_collection")
	ui._open_settings()
	await _shot("9a_settings")
	ui._open_audio_settings()
	await _shot("9b_audio_settings")
	ui._open_settings(ui._settings_tabs().find("Graphics"))
	await _shot("9c_graphics_settings")
	ui._open_credits()
	await _shot("9d_credits")
	ui._open_stats()
	await _shot("9e_stats")
	ui._open_usage(0)
	await _shot("9f_item_stats")
	ui._seeded_on = true
	ui._setup_tab = 0
	ui._open_run_setup()
	await _shot("9g_run_setup_seeded")
	ui._seeded_on = false
	print("music: ", Sound.desired_track, " players: ", Sound.music.size())
	await _extra_screens()
	await _ad_screens()
	var f := FileAccess.open(out_dir.path_join("layout.txt"), FileAccess.WRITE)
	f.store_string("\n".join(faults) + "\n")
	print("LAYOUT FAULTS: %d" % faults.size())
	get_tree().quit(1 if faults.size() > 0 else 0)


## Crowded and late-game states: full Relic and Tool slots, the 7 × 7 grid of Ante 3+, a Boss,
## a long cash-out, the win screen, every Collection tab and the other menus.
func _extra_screens() -> void:
	ui._close_overlay(false)
	Game.new_run("draft", "SHOTS002")
	var run = Game.run
	run.money = 999
	run.phase = "shop"
	var guard := 0
	while (run.modifiers.size() < run.params["mod_slots"] or run.consumables.size() < run.params["consumable_slots"]) and guard < 60:
		guard += 1
		for i in run.shop["items"].size():
			run.buy(i)
		run.reroll()
	print("filled: %d Relics, %d Tools" % [run.modifiers.size(), run.consumables.size()])
	run.phase = "blind_select"
	run.ante = 3
	run.blind = 2
	run.choose_boss()
	run.params["boss_rerolls"] = 1   # Counterproof: the Boss panel shows its reroll button
	ui._reset_round_ui()
	ui.refresh()
	await get_tree().create_timer(0.8).timeout
	await _shot("10_blind_select_full")
	run.start_blind()
	ui._reset_round_ui()
	ui.refresh()
	await get_tree().create_timer(0.8).timeout
	await _shot("11_boss_round_7x7")
	ui._toggle_card("cons:0")
	await _shot("11a_tool_tip")
	ui._toggle_card("cons:1")
	await _shot("11a2_last_tool_tip")
	ui._toggle_card("mod:0")
	await _shot("11a3_first_relic_tip")
	# A Relic burning away (as when sold), slowed so the shot catches three stages
	ui._toggle_card("mod:0")
	await get_tree().process_frame   # let the rebuilt row lay out before copying its Relics
	await get_tree().process_frame
	for k in 3:
		ui._dissolve_ghost(ui.mod_nodes[k], Color(1.0, 0.85, 0.45), Color(0.95, 0.35, 0.3), 1.6 + k * 0.6)
		ui.mod_nodes[k].modulate.a = 0.0   # in play the sold Relic is gone; only the ghost shows
	await _shot("11a4_dissolve")
	ui.refresh()
	ui._toggle_card("mod:4")
	await _shot("11b_last_relic_tip")
	ui._toggle_card("mod:4")
	ui.toast("A fairly long message to check that toasts fit on the screen")
	await _shot("11c_toast")
	# Choosing targets for a grid Tool: banner, purple outlines, two cells chosen
	var keep: Array = run.consumables.duplicate()
	run.consumables[0] = {"id": "probability", "kind": "tool"}
	ui._start_targeting(0)
	var Tools = load("res://core/tools.gd")
	var n := 0
	for c in run.grid.white_cells():
		if n < 2 and Tools.valid_target(run, "probability", c):
			ui._target_tap_cell(c)
			n += 1
	await get_tree().create_timer(0.3).timeout
	await _shot("11c2_targeting_cells")
	ui._cancel_targeting()
	run.consumables[0] = {"id": "swap_targets", "kind": "tool"}
	ui._start_targeting(0)
	ui._target_tap_lines([0])
	await get_tree().create_timer(0.3).timeout
	await _shot("11c3_targeting_lines")
	ui._cancel_targeting()
	run.consumables = keep
	ui.refresh()
	# Late-game sizes: long numbers everywhere in the sidebar.
	run.money = 123456
	run.score = 987654321
	ui.shown_score = 987654321.0
	ui.refresh()
	ui._say(ui.chips_lbl, ui.K.num(123456789))
	ui._say(ui.mult_lbl, ui.K.num(98765432))
	ui._say(ui.hand_title, "Progression + All Divide + a very long extra name")
	await _shot("11d_big_numbers")
	run.money = 999
	run.score = run.requirement
	run.plays_left = 4
	run.rewrites_left = 3
	run._check_round_end()
	ui.refresh()
	await get_tree().create_timer(6.0).timeout
	await _shot("12_cash_out_long")
	run.cash_out()
	ui.refresh()
	await get_tree().create_timer(0.8).timeout
	ui._toggle_card("shop:0")
	await _shot("13_shop_full")
	ui._toggle_card("shop:0")
	ui._open_options()
	await _shot("14_options_in_run")
	ui._open_run_info()
	await _shot("14a_run_info_full")
	ui._close_overlay(false)
	run.phase = "won"
	run.won = true
	ui.refresh()
	await get_tree().create_timer(2.0).timeout
	await _shot("15_victory")
	ui._close_overlay(false)
	Game.run = null
	ui.refresh()
	ui._open_options()
	await _shot("16_options_menu")
	ui._open_stats()
	await _shot("16a_stats")
	Game.profile["achievements"] = ["a_first", "a_ante4", "a_spectrum", "a_10k", "a_debt"]
	ui._open_achievements()
	await _shot("16b_achievements")
	for id in ["pigeonhole", "discount", "parallax", "power_set"]:
		Game.discover("theorems", id)
	for id in ["probability", "copy", "retarget", "construct", "gild"]:
		Game.discover("tools", id)
	for id in ["orbit_p", "modifier_p", "toolkit_p"]:
		Game.discover("packs", id)
	for id in ["economy_l", "double_l", "orbit_l"]:
		Game.discover("lemmas", id)
	for id in ["unity", "fractalize", "divide_by_zero"]:
		Game.discover("anomalies", id)
	for t in 9:
		ui._coll_tab = t
		ui._coll_page = 0
		ui._open_collection()
		await _shot("17_collection_tab%d" % t)
		if t in [0, 7]:
			Game.discover("modifiers", "composition")
			ui._coll_pick = 0
			ui._open_collection()
			await _shot("17_collection_tab%d_picked" % t)
			ui._coll_pick = -1
	# Trials: the list, then a Blindfold round (hidden targets show "?") and a Constant Relic
	ui._close_overlay(false)
	Game.run = null
	ui.refresh()
	ui._open_trials()
	await _shot("18_trials")
	ui._close_overlay(false)
	Game.new_trial("c_xray", "TRIALS01")
	Game.run.start_blind()
	ui._reset_round_ui()
	ui.refresh()
	await get_tree().create_timer(0.8).timeout
	if Game.run.trial_state["hidden"].is_empty():
		faults.append("trials: the Blindfold shot has no hidden target to show")
	await _shot("18a_blindfold_round")
	Game.new_trial("c_nonperish", "TRIALS02")
	var r2 = Game.run
	r2.phase = "shop"
	r2.money = 50
	r2.shop["items"] = [{"kind": "modifier", "id": "successor", "cost": 3, "sold": false}]
	r2.buy(0)
	ui.refresh()
	await get_tree().create_timer(0.6).timeout
	ui._toggle_card("mod:0")
	await _shot("18b_constant_relic")
	# Chaos Rules: the Minor Challenge shows its extra Boss rule, on the panel and in the round
	Game.new_run("chaos", "CHAOSSHOT")
	ui._reset_round_ui()
	ui.refresh()
	await get_tree().create_timer(0.8).timeout
	await _shot("19_chaos_select")
	# The longest Boss rule, to prove the sidebar still fits
	Game.run.chaos_id = "long_line"
	Game.run.chaos = load("res://content/registry.gd").make("bosses", Game.run.entry("bosses", "long_line"))
	Game.run.start_blind()
	ui.refresh()
	await get_tree().create_timer(0.6).timeout
	await _shot("19a_chaos_round")
	await _lemma_screens()


## Lemmas: the Skip offer, a skip, held Lemmas, a free Pack at the Challenge choice, and a
## shop changed by Lemmas (free Relic with a finish, a second Theorem, everything free).
func _lemma_screens() -> void:
	var Lemmas = load("res://core/lemmas.gd")
	Game.new_run("draft", "LEMMASHOT")
	var run = Game.run
	run.blind_lemmas = [{"id": "orbital_l", "pattern": "fibonacci"}, {"id": "investment_l"}]
	ui._reset_round_ui()
	ui.refresh()
	await get_tree().create_timer(0.8).timeout
	await _shot("20_skip_offer")
	ui._toggle_card("offer:0")
	await _shot("20a_offer_tip")
	ui._toggle_card("offer:0")
	run.skip_blind()
	for id in ["double_l", "d6_l", "coupon_l", "theorem_l", "juggle_l", "rare_l"]:
		run.lemmas.append({"id": id})
	ui.refresh()
	await get_tree().create_timer(0.8).timeout
	await _shot("20b_after_skip")
	ui._toggle_card("lemma:1")
	await _shot("20c_held_tip")
	ui._toggle_card("lemma:1")
	# A free Mega Pack at the Challenge choice
	run.lemmas.insert(0, {"id": "modifier_l"})
	run.lemma_events += Lemmas.fire(run, "select")
	ui.refresh()
	await get_tree().create_timer(0.8).timeout
	await _shot("20d_free_pack")
	run.skip_pack()
	ui._close_overlay(false)
	# The shop after them
	run.lemmas.append({"id": "prismatic_l"})
	run.start_blind()
	run.score = run.requirement
	run._check_round_end()
	run.cash_out()
	ui.refresh()
	await get_tree().create_timer(0.9).timeout
	await _shot("20e_lemma_shop")
	ui._toggle_card("thm:1")
	await _shot("20f_second_theorem_tip")
	await _anomaly_screens()


## Anomalies: held in a run, used on the grid (marks and coatings show on cells), in the shop,
## and an Anomaly Pack.
func _anomaly_screens() -> void:
	Game.new_run("anomalous", "ANOMSHOT")
	var run = Game.run
	run.start_blind()
	run.consumables.append({"id": "duplicate", "kind": "anomaly"})
	run.consumables[0] = {"id": "unity", "kind": "anomaly"}
	run.use_consumable(0)
	var g = run.grid
	var marks := ["orbit_m", "insight_m"]
	for c in g.white_cells():
		if marks.is_empty():
			break
		if not g.specials.has(c) and not run.is_locked(c):
			g.specials[c] = {"coating": "gilded", "mark": marks.pop_front()}
	ui._reset_round_ui()
	ui.refresh()
	await get_tree().create_timer(0.8).timeout
	await _shot("21_anomaly_round")
	ui._toggle_card("cons:0")
	await _shot("21a_anomaly_tip")
	ui._toggle_card("cons:0")
	ui._start_targeting(0)
	var Tools = load("res://core/tools.gd")
	for c in g.white_cells():
		if Tools.valid_target(run, "duplicate", c):
			ui._target_tap_cell(c)
			break
	await get_tree().create_timer(0.3).timeout
	await _shot("21b_anomaly_targeting")
	ui._cancel_targeting()
	run.phase = "shop"
	run.money = 40
	run.shop["items"] = [{"kind": "anomaly", "id": "singularity", "base_cost": 4, "cost": 4, "sold": false},
		{"kind": "anomaly", "id": "echo_mark", "base_cost": 4, "cost": 4, "sold": false}]
	run.shop["packs"] = [{"id": "anomaly_p", "size": "jumbo", "base_cost": 6, "cost": 6, "sold": false}]
	ui.refresh()
	await get_tree().create_timer(0.8).timeout
	await _shot("21c_anomaly_shop")
	run.consumables = []
	run.open_pack(0)
	ui.refresh()
	await get_tree().create_timer(0.5).timeout
	await _shot("21d_anomaly_pack")
	run.skip_pack()
	ui._close_overlay(false)
	# Inverse items, the Legendary Relics, Hilbert switching a Boss off, Genius inside a Pack
	var Reg = load("res://content/registry.gd")
	run.modifiers = []
	for id in ["gauss", "hilbert", "cantor", "factor", "identity", "order"]:
		run.modifiers.append(Reg.make("modifiers", run.entry("modifiers", id)))
	run.modifiers[3].state["finish"] = "inverse"
	run.consumables = [{"id": "charge", "kind": "tool"}, {"id": "planet_parity", "kind": "celestial", "finish": "inverse"}]
	run.phase = "blind_select"
	run.blind = 2
	ui.refresh()
	await get_tree().create_timer(0.8).timeout
	await _shot("22_inverse_hilbert")
	ui._toggle_card("mod:3")
	await _shot("22a_inverse_tip")
	ui._toggle_card("mod:3")
	run.pack_open = {"id": "toolkit_p", "size": "normal", "choices": ["charge", "genius", "recall"], "taken": [], "picks_left": 1}
	ui.refresh()
	await get_tree().create_timer(0.5).timeout
	await _shot("22b_genius_in_pack")
	run.skip_pack()
	ui._close_overlay(false)
	# A Cell Pack: special cells to collect; then Run Info lists the collection
	run.phase = "shop"
	run.pack_open = {"id": "tile_p", "size": "jumbo", "choices": [{"coating": "charged"}, {"coating": "gilded", "mark": "orbit_m"}, {"finish": "prismatic"}, {"mark": "echo_m"}, {"coating": "crystal_c", "finish": "etched"}], "taken": [], "picks_left": 1}
	ui.refresh()
	await get_tree().create_timer(0.6).timeout
	await _shot("23_cell_pack")
	run.pick_from_pack(1)
	run.cell_specials.append({"finish": "fractal"})
	ui._close_overlay(false)
	ui._open_run_info()
	await _shot("23a_run_info_cells")
	ui._close_overlay(false)
	# Many Relics (Inverse ones take no slot): the top row must still fit; a growing Relic's tip
	run.modifiers = []
	for id in ["gauss", "hilbert", "cantor", "composition", "unit", "fizz", "variance", "shard_count", "absorption"]:
		run.modifiers.append(Reg.make("modifiers", run.entry("modifiers", id)))
	for k in range(5, 9):
		run.modifiers[k].state["finish"] = "inverse"
	run.modifiers[7].state["x"] = 2.5
	run.phase = "blind_select"
	run.pack_open = {}
	ui.refresh()
	await get_tree().create_timer(0.6).timeout
	ui._toggle_card("mod:7")
	await _shot("24_many_relics")
	ui._toggle_card("mod:7")
	# Bosses you can see: The Mask (locked primes as ?), The Fixed Point (PIN), The Permutation
	# (face-down Relics) and The Null Function (one Relic dimmed)
	for bid in ["mask", "fixed_point", "permutation", "null_function"]:
		Game.new_run("draft", "BOSSSHOT_" + bid)
		var br = Game.run
		for id in ["unit", "factor", "identity", "order"]:
			br.modifiers.append(Reg.make("modifiers", br.entry("modifiers", id)))
		br.boss_id = bid
		br.boss = Reg.make("bosses", br.entry("bosses", bid))
		br.blind = 2
		br.start_blind()
		var li0: int = br.open_lines()[0]
		for c in br.grid.lines[li0]["cells"]:
			if not br.is_locked(c):
				br.grid.tiles[c] = {"value": br.grid.solution[c]}
		br.grid.lines[li0]["done"] = true
		br._best_cache = {}
		ui._reset_round_ui()
		ui.refresh()
		await get_tree().create_timer(0.6).timeout
		await _shot("25_boss_" + bid)
	# Rigor stickers: Constant, Transient (and one switched off), Leased; in the shop and owned
	Game.profile["rigor_unlocked"] = 8
	ui._rigor_choice = 8
	ui._setup_tab = 0
	ui._open_run_setup()
	await _shot("26_run_setup_rigor8")
	ui._close_overlay(false)
	Game.new_run("draft", "STICKERS", 8)
	var sr = Game.run
	for id in ["unit", "factor", "identity", "order"]:
		sr.modifiers.append(Reg.make("modifiers", sr.entry("modifiers", id)))
	sr.modifiers[0].state["constant"] = true
	sr.modifiers[1].state["transient"] = 3
	sr.modifiers[2].state["transient"] = 0
	sr.modifiers[2].state["disabled"] = true
	sr.modifiers[3].state["leased"] = true
	sr.phase = "shop"
	sr.money = 30
	sr.shop["items"] = [{"kind": "modifier", "id": "successor", "base_cost": 4, "cost": 1, "sold": false, "sticker": "transient", "leased": true},
		{"kind": "modifier", "id": "leading_digit", "base_cost": 5, "cost": 5, "sold": false, "sticker": "constant"}]
	ui.refresh()
	await get_tree().create_timer(0.8).timeout
	ui._toggle_card("shop:0")
	await _shot("26a_stickers")
	ui._toggle_card("shop:0")


## Save a run mid-round, go back to the menu, and continue it through the real buttons.
func _continue_check() -> void:
	Game.new_run("draft", "CONTINUE1")
	Game.run.start_blind()
	var li: int = Game.run.open_lines()[0]
	var c: Vector2i = Game.run.grid.lines[li]["cells"][0]
	Game.run.set_digit(c, Game.run.grid.solution[c])
	var money: int = Game.run.money
	Game.save()
	Game.store.flush()
	Game.run = null
	ui.refresh()
	await get_tree().process_frame
	ui._open_run_setup_fresh()
	await get_tree().process_frame
	await _shot("1c_continue")
	var cont: Button = null
	for b in _buttons(ui.overlay):
		if b.text == "PLAY":
			cont = b
	if cont == null:
		faults.append("continue: no PLAY button on the Continue tab")
		return
	cont.pressed.emit()
	await get_tree().create_timer(0.8).timeout   # the screen wipe changes the screen half way
	if Game.run == null or Game.run.seed_text != "CONTINUE1" or Game.run.phase != "round" or Game.run.digit_at(c) != Game.run.grid.solution[c] or Game.run.money != money:
		faults.append("continue: the saved run did not come back as it was")
	Game.run = null
	ui._close_overlay(false)
	ui.refresh()


func _buttons(n: Node) -> Array:
	var out := []
	if n == null:
		return out
	if n is Button:
		out.append(n)
	for ch in n.get_children():
		out += _buttons(ch)
	return out


func _mascot():
	for c in ui.overlay.get_children():
		if c.has_meta("mascot"):
			return c
	return null


## The three places where ads show in the interface, with a pretend ad SDK.
func _ad_screens() -> void:
	var fake = preload("res://tests/fake_ads.gd").new()
	fake.privacy = true
	Ads.start(fake, "user://ads_shots.json")
	ui._close_overlay(false)
	Game.run = null
	ui.refresh()
	Game.new_run("draft", "ADSHOT")
	ui._reset_round_ui()
	var run = Game.run
	run.start_blind()
	ui.refresh()
	run.plays_left = 0
	run._check_round_end()
	ui._act({"ok": true})
	await get_tree().create_timer(1.0).timeout
	await _shot("ad_1_continue")
	ui._on_back.call()
	ui._close_overlay(false)
	run.phase = "round"
	run.score = run.requirement
	run._check_round_end()
	run.cash_out()
	ui.refresh()
	await get_tree().create_timer(0.8).timeout
	await _shot("ad_2_shop")
	ui._open_settings(0)
	await _shot("ad_3_settings")


func _shot(name: String) -> void:
	await get_tree().create_timer(0.5).timeout
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("shot ", name)
	for msg in Layout.check(ui, get_viewport().get_visible_rect()):
		faults.append("%s: %s" % [name, msg])
