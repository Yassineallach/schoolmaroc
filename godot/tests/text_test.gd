extends Node
## Opens every screen with the longest contents it can get, in the usual size and with large text, and looks for texts that
## are cut off, run out of the picture or lie on top of each other.
##   godot --headless --path . res://tests/text_test.tscn                    everything
##   godot --headless --path . res://tests/text_test.tscn -- menus,cards     only some parts: menus, after, crews, cards
##   godot --path . res://tests/text_test.tscn -- menus <out_dir> large      pictures of every screen as well, here only with large text

const NAME := "Captain Wobble"

var main
var ui: GameUI
var out := ""
var bad := 0
var looked := 0
var size_name := ""

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var what: PackedStringArray = (a[0] if a.size() > 0 else "menus,after,crews,cards").split(",")
	out = a[1] if a.size() > 1 else ""
	var kept: Dictionary = G.data.duplicate(true)
	seed(4)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(0.8).timeout
	ui = main.ui
	# the tightest shape there is: 16:9. Wider and taller screens only add room.
	get_window().size = Vector2i(1280, 720)
	get_window().content_scale_size = Vector2i(1280, 720)
	await get_tree().process_frame
	print("picture ", ui.root.size)
	G.data.settings.reduce_motion = true             # nothing pops or flies while it is measured
	G.data.name = NAME
	RenderingServer.render_loop_enabled = out == ""
	for large in [false, true]:
		size_name = "large" if large else "usual"
		if a.size() > 2 and a[2] != size_name:
			continue
		G.set_setting("large_text", large)
		if "menus" in what:
			await _menus()
		if "after" in what:
			await _after()
		if "crews" in what:
			await _crews()
		if "cards" in what:
			await _cards()
	# there and back again: nothing keeps the other size
	G.set_setting("large_text", false)
	var odd := ui.root.find_children("*", "Control", true, false).filter(func(c): return c.has_meta("text") and c.get_theme_font_size("font_size") != c.get_meta("text")[0])
	_check("switching back gives every text its usual size", odd.is_empty(), str(odd.size()))
	Goals.day_is = -1
	G.data = kept
	G.write_save()
	RenderingServer.render_loop_enabled = true
	print("TEXT %s  (%d screens looked at)" % ["PASS" if bad == 0 else "%d FAIL" % bad, looked])
	get_tree().quit(1 if bad else 0)

func _check(what: String, good: bool, detail := "") -> void:
	bad += 0 if good else 1
	if not good:
		print("FAIL  %s  %s" % [what, detail])

# ---------------------------------------------------------------- the screens

func _menus() -> void:
	G.data.progress.merge({"xp": 1550, "level": 48, "wins": 123, "shows": 1234, "rounds_qualified": 80}, true)
	G.data.fresh = G.HATS.slice(0, 12).map(func(h): return h.id)
	ui.show_screen("menu")
	await _look("menu", ui.screens.menu)
	# every goal comes up some day
	var days := {}
	for d in 400:
		Goals.day_is = 20000 + d
		G.data.goals = {}
		var new := []
		for g in Goals.rows("daily") + Goals.rows("weekly"):
			if not days.has(g.text):
				days[g.text] = true
				new.append(g.text)
		if new.is_empty():
			continue
		ui.show_screen("menu")
		await _look("menu, day %d" % d, ui.screens.menu, d == 0)
		ui.show_screen("goals")
		await _look("goals, day %d" % d, ui.screens.goals, d == 0)
	ui.show_screen("shows")
	await _look("shows", ui.screens.shows)
	ui.show_screen("practice")
	await _look("practice", ui.screens.practice)
	main.open_customize()
	for look in ["classic", "diver"]:
		G.data.look.skin = look
		for tab in ["skins", "colors", "patterns", "hats", "extras", "emotes"]:
			ui.cust_tab = tab
			for slot in {"colors": ["upper"], "patterns": ["pattern", "pattern_color"], "emotes": ["emote1"]}.get(tab, [""]):
				ui.cust_slot = slot
				ui._fill_customize()
				await _look("customize %s %s %s" % [look, tab, slot], ui.screens.customize, look == "classic")
	G.data.look = G.DEFAULT_LOOK.duplicate()
	main.close_customize()
	for from in ["menu", "pause"]:
		ui.open_settings(from)
		await _look("settings from " + from, ui.screens.settings, from == "menu")
	ui.show_screen("keys")
	await _look("keys", ui.screens.keys)
	ui.show_screen("pause")
	await _look("pause", ui.screens.pause)
	ui.confirm("Reset all progress?", "Levels, trophies and unlocked items will be lost.", Callable())
	await _look("confirm reset", ui.screens.confirm)
	ui.confirm("Quit this show?", "You will get XP for the rounds you completed.", Callable())
	await _look("confirm quit", ui.screens.confirm, false)
	ui.offer_school()
	await _look("offer of the introduction", ui.screens.confirm, false)
	G.data.progress.shows = 0
	ui.school_done()
	await _look("end of the introduction", ui.screens.confirm)
	ui.show_screen("menu")

## The end of a round and of a show.
func _after() -> void:
	main.start_show("raceday")
	main.show.plan[0].id = "lighthouse"
	main._next_round()
	main.intro_t = 0.02
	await _secs(1.2)
	var rnd: Round = main.rnd
	for c in rnd.contestants:
		c.display_name = NAME
	for i in 20:
		rnd.qualify(rnd.contestants[31 - i])
	for c in rnd.contestants:
		if c.status == "active":
			rnd.eliminate(c)
	ui.show_eliminated(true)
	await _look("eliminated", ui.hud.get_node("Elim"))
	ui.show_eliminated(false)
	ui.set_spectate(true, NAME)
	await _look("watching", ui.spec_bar)
	ui.set_spectate(false)
	ui.set_hud(false)
	ui.show_results(rnd, false, "CONTINUE")
	ui.results_verdict()
	await _look("results", ui.screens.results, false)
	ui.screens.results.get_meta("parts").cover.visible = true
	await _look("ranking", ui.screens.results.get_meta("parts").cover)
	var ten: Array = G.rewards().slice(0, 6).map(func(r): return r)
	main.show.won = true
	ui.show_rewards({"lines": [["Show played", 40], ["Rounds qualified x3", 180], ["Reached the final", 100], ["Show winner!", 500], ["Get through 2 rounds that are not races", 150, "daily"], ["Get through 2 rounds in the Moonlight Funfair", 150, "daily"], ["Be one of the first 8 through, 8 times", 500, "weekly"]],
		"xp": 1620, "level": 48, "xp_now": 1200, "levels": 2, "unlocked": ten, "won": true, "practice": false})
	await _secs(2.6)
	await _look("rewards", ui.screens.rewards)
	main.to_menu()

func _crews() -> void:
	for kind in ["pairs", "crews"]:
		main.start_show(kind)
		await _secs(0.4)
		main.player.crew.name = Crew.NAMES.reduce(func(x, y): return x if x.length() > y.length() else y) if "NAMES" in Crew else main.player.crew.name
		ui.show_crew(main.player.crew, main.show.all.size() / main.show.crew - 1)
		await _look("meet your crew: " + kind, ui.screens.crew)
		main.show.plan[0].id = "lighthouse"
		main.crew_go()
		await _look("card of a crew round: " + kind, ui.screens.intro)
		main.intro_t = 0.02
		await _secs(1.0)
		main.rnd.countdown = 0.02
		await _secs(0.5)
		for tip in main.CREW_TIPS + main.MOVE_TIPS:
			ui.clear_toasts()
			ui.toast(tip, 60.0)
			await _look("tip in a crew round: " + tip, ui.hud, tip == main.CREW_TIPS[0], [ui.toast_box])
		ui.clear_toasts()
		var rnd: Round = main.rnd
		for c in rnd.contestants:
			c.display_name = NAME
		for i in 20:
			rnd.qualify(rnd.contestants[31 - i])
		for c in rnd.contestants:
			if c.status == "active":
				rnd.eliminate(c)
		rnd.count_crews()
		ui.set_hud(false)
		ui.show_results(rnd, true, "CONTINUE")
		ui.results_verdict()
		await _look("results: " + kind, ui.screens.results, false)
		ui.screens.results.get_meta("parts").cover.visible = true
		await _look("ranking: " + kind, ui.screens.results.get_meta("parts").cover)
		main.to_menu()
		await _secs(0.1)

## The card and the top row of every round, and the cards of the introduction.
func _cards() -> void:
	for id: String in Courses.all():
		for k in maxi(1, Courses.LAYOUTS.get(id, []).size()):
			main.start_practice("%s:%d" % [id, k])
			await _look("card %s:%d" % [id, k], ui.screens.intro, id == "lighthouse" and k == 1)
			if k > 0:
				continue
			main.intro_t = 0.02
			await _secs(0.5)
			main.rnd.countdown = 0.02
			await _secs(0.5)
			ui.clear_toasts()
			await _look("top row " + id, ui.hud, id == "hothead", [ui.toast_box])
	for tip in main.MOVE_TIPS:
		ui.clear_toasts()
		ui.toast(tip, 60.0)
		await _look("tip: " + tip, ui.hud, tip == main.MOVE_TIPS[0], [ui.toast_box])
	ui.clear_toasts()
	main.start_school()
	main.intro_t = 0.02
	await _secs(1.0)
	main.set_process(false)                          # or the course puts its own lesson back
	main.rnd.process_mode = Node.PROCESS_MODE_DISABLED
	for i in main.rnd.course.STEPS.size():
		for how in 3:
			ui.controls.show_touch = how == 0
			ui.controls.pad = how == 1
			for again in [false, true]:
				main.rnd.course.lesson = {"i": i, "n": main.rnd.course.STEPS.size(), "again": again}
				ui._teach(main.rnd)
				_check("lesson %d" % (i + 1), ui.school.get_meta("parts").head.text == main.rnd.course.STEPS[i].title, "another lesson is shown")
				await _look("lesson %d %s" % [i + 1, ["touch", "pad", "keys"][how]], ui.school, i == 2 and how == 0 and again)
	main.set_process(true)
	main.to_menu()

func _secs(s: float) -> void:
	await get_tree().create_timer(s).timeout

# ---------------------------------------------------------------- looking for trouble

func _look(what: String, part: Control, shoot := true, also := []) -> void:
	looked += 1
	what = "%s: %s" % [size_name, what]
	for i in 3:
		await get_tree().process_frame
	if out != "" and shoot:
		await _secs(0.35)
		RenderingServer.render_loop_enabled = true          # only what is saved gets drawn: that is slow without a graphics chip
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, what.replace(": ", "_").replace(" ", "_").replace(",", "").substr(0, 60)])
		RenderingServer.render_loop_enabled = false
	var screen := Rect2(Vector2.ZERO, ui.root.size)
	var things := []
	for top in [part] + also:
		for c: Control in top.find_children("*", "Control", true, false):
			if not c.is_visible_in_tree() or c.is_queued_for_deletion():
				continue
			var r := c.get_global_rect()
			var text := ""
			if c is Label:
				if c.text == "":
					continue
				text = c.text
				r = _of_text(c, what)
			elif c is Button:
				text = c.text
				if c.autowrap_mode != TextServer.AUTOWRAP_OFF:
					_words(c, c.size.x - c.get_theme_stylebox("normal").get_minimum_size().x - 5.0, what)
			elif not c is PanelContainer:
				continue
			var hole := screen
			var p := c.get_parent()
			while p != null and p != ui.root:
				if p is ScrollContainer:
					hole = p.get_global_rect()
					_check(what, r.position.x > hole.position.x - 2.0 and r.end.x < hole.end.x + 2.0 or p.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED, "too wide for its list: " + _name(c))
					break
				p = p.get_parent()
			if hole == screen:
				_check(what, screen.grow(1.0).encloses(r), "out of the picture: %s %s" % [_name(c), r])
			r = r.intersection(hole)
			if r.has_area():
				things.append([c, r])
	for i in things.size():
		for j in i:
			var a: Control = things[i][0]
			var b: Control = things[j][0]
			if a.is_ancestor_of(b) or b.is_ancestor_of(a):
				continue
			var both: Rect2 = things[i][1].intersection(things[j][1])
			if both.size.x > 3.0 and both.size.y > 3.0:
				_check(what, false, "on top of each other: %s and %s by %s" % [_name(a), _name(b), both.size.round()])

func _name(c: Control) -> String:
	if c is Label or c is Button:
		return "\"%s\"" % c.text.replace("\n", " / ").substr(0, 50)
	var l := c.find_children("*", "Label", true, false)
	return "%s [%s]" % [c.get_class(), l[0].text.substr(0, 30) if l.size() else ""]

## Where the letters of a label really are; complains if some are missing.
func _of_text(l: Label, what: String) -> Rect2:
	var r := l.get_global_rect()
	if l.autowrap_mode != TextServer.AUTOWRAP_OFF:
		_words(l, l.size.x, what)
		_check(what, l.get_visible_line_count() >= l.get_line_count(), "lines missing: " + _name(l))
		return r
	var w := l.get_theme_font("font").get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
	_check(what, w <= l.size.x + 1.0, "cut off: %s needs %d, has %d" % [_name(l), w, l.size.x])
	var x := r.position.x
	if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER:
		x += (r.size.x - w) / 2.0
	elif l.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
		x += r.size.x - w
	var h := minf(r.size.y, l.get_line_count() * l.get_line_height())
	return Rect2(x, r.position.y + (r.size.y - h) / 2.0, w, h)

## A single word that is wider than its place gets broken in the middle.
func _words(c: Control, room: float, what: String) -> void:
	var f := c.get_theme_font("font")
	for word: String in c.text.split(" "):
		var w := f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, c.get_theme_font_size("font_size")).x
		_check(what, w <= room + 1.0, "word too long: \"%s\" needs %d, has %d" % [word, w, room])
