extends Node
## Tests the ads with a made-up network and clock: requests, waits, limits, rewards, and that
## the real game always goes on. The numbers follow the seven tests of the brief.
## Run: godot --headless -s tests/drive_main.gd -- node=ads

const Fake := preload("res://tests/fake_ads.gd")
const MIN := 60.0

var passed := 0
var failed := 0
var fake: Fake
var file := "user://ads_test_%d.json" % OS.get_process_id()
var answers: Array[int] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL ", what)


func _run() -> void:
	await _frames()
	Save.path = "user://ads_save_%d.json" % OS.get_process_id()
	Save.settings.merge({"reduced_motion": true, "sounds": 0.0, "music": 0.0, "ambience": 0.0, "frame_rate": 0.0}, true)
	Engine.max_fps = 0
	for t in RuleBook.ORDER:
		Save.rules_seen[t] = true
	desktop()
	Ads.set_process(false)
	no_fill(1.0, 1)
	no_fill(8.0, 2)
	await real_time()
	comes_back()
	loading()
	rewards()
	watchdog()
	limits()
	long_play()
	Ads.set_process(true)
	pieces()
	await hint_button()
	await hidden_button()
	await results()
	await privacy()
	for path in [file, Save.path]:
		DirAccess.remove_absolute(path)
	print("ads: %d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed else 0)


func _frames(n := 4) -> void:
	for _i in n:
		await get_tree().process_frame


func _main() -> Control:
	return get_tree().root.get_node("Main")


## A new launch. "known" keeps what the limits have counted, and the clock.
func _launch(known := false, epoch := 0.0, clock := 1000.0) -> void:
	if not known:
		DirAccess.remove_absolute(file)
	fake = Fake.new()
	fake.clock = clock
	if epoch:
		fake.epoch = epoch
	Ads.use(fake, file)


func _wait(secs: float, step := 0.5, speed := 1.0) -> void:
	for _i in roundi(secs / step):
		fake.pass_time(step)
		Ads._process(step * speed)


func _state() -> bool:
	return not get_tree().paused and not AudioServer.is_bus_mute(0) and not Ads.is_showing()


func desktop() -> void:
	check(not AndroidAds.exists() and Ads.provider.get_script() == AdProvider, "a desktop has no ad network")
	check(not Ads.offers("hint_piece", "1-1") and not Ads.privacy_required(), "and shows nothing about ads")
	answers.clear()
	Ads.interstitial("after_pane", false, func() -> void: answers.append(0))
	check(answers == [0], "the game goes on at once there")
	check(AdConfig.TEST_ADS and AdConfig.app_id().contains("~"), "test ads are on")
	for place: String in AdConfig.UNITS:
		check(AdConfig.unit(place).contains("/"), "%s has an ad unit" % place)


## Tests 1 and 2
func no_fill(speed: float, number: int) -> void:
	_launch()
	fake.fills = false
	Engine.time_scale = speed
	_wait(20 * MIN, 0.25, speed)
	Engine.time_scale = 1.0
	for place: String in AdConfig.UNITS:
		check(fake.requests[place] == 6, "test %d: %s asks 6 times in 20 minutes, not %d" % [number, place, fake.requests[place]])
	var at: Array = fake.asked_at["after_pane"]
	var gaps := []
	for i in range(1, at.size()):
		gaps.append(at[i] - at[i - 1] - fake.takes)
	check(gaps == [30.0, 60.0, 120.0, 240.0, 480.0], "test %d: the waits are %s" % [number, gaps])
	print("test %d: requests in 20 min without ads at speed %d: %s, waits %s s" % [number, speed, fake.requests, gaps])
	_wait(5 * 3600.0, 1.0, speed)
	check(fake.requests.values().max() == 6, "test %d: and no more for the rest of the launch" % number)


## The real clock, with the game a hundred times as fast, then paused.
func real_time() -> void:
	_launch()
	fake.real = true
	fake.fills = false
	fake.takes = 0.0
	Ads.set_process(true)
	Engine.time_scale = 100.0
	var from := Time.get_ticks_msec()
	while Time.get_ticks_msec() - from < 3000:
		get_tree().paused = Time.get_ticks_msec() - from > 1500
		await get_tree().process_frame
		fake.answer()
	Engine.time_scale = 1.0
	get_tree().paused = false
	Ads.set_process(false)
	print("test 2: requests in 3 real seconds at 100 times the speed: %s" % fake.requests)
	check(fake.requests.values().max() == 1, "test 2: game speed and pausing do not shorten a wait")


## Test 3
func comes_back() -> void:
	_launch()
	fake.fills = false
	_wait(4 * MIN)
	var before := fake.requests.duplicate()
	fake.fills = true
	_wait(30 * MIN)
	var more := {}
	for place: String in fake.requests:
		more[place] = fake.requests[place] - before[place]
		check(more[place] == 1 and Ads.slots[place].is_ready(fake.clock), "test 3: %s loads once when ads come back" % place)
	check(fake.twice == 0, "test 3: never two loads at a time")
	print("test 3: loads after ads came back: %s" % more)
	Ads.slots.after_pane.used(fake.clock)
	fake.fills = false
	var at := fake.clock
	_wait(MIN)
	var asked: Array = fake.asked_at.after_pane.filter(func(t: float) -> bool: return t >= at)
	check(asked.size() == 2 and asked[1] - asked[0] - fake.takes == 30.0, "a load that worked resets the wait to 30 s")


func loading() -> void:
	_launch()
	check(fake.requests.is_empty(), "nothing loads before the SDK has started")
	_wait(50 * MIN)
	check(fake.requests.values() == [1, 1, 1, 1], "a loaded ad is kept")
	_wait(8 * MIN)
	check(fake.requests.values() == [2, 2, 2, 2] and fake.twice == 0, "and replaced once before it is an hour old")
	fake.pass_time(3 * 3600.0)
	check(not Ads.offers("hint_piece", "1-1"), "an ad that got old while the phone slept is not offered")
	fake.event.emit("stopped", "")
	var n: int = fake.requests.after_pane
	_wait(2 * 3600.0, 5.0)
	check(fake.requests.after_pane == n and not Ads.offers("hint_piece", "1-1"), "no request without consent")
	_launch()
	fake.fills = true
	_wait(5)
	fake.fills = false
	Ads.slots.after_pane.used(fake.clock)
	_wait(2 * 3600.0)
	var at: Array = fake.asked_at.after_pane
	check(at.size() > 8 and at[-1] - at[-2] - fake.takes == 600.0, "once an ad has loaded it tries on, every 10 minutes")


func _ask(place := "hint_piece", key := "1-1") -> int:
	answers.clear()
	Ads.rewarded(place, key, func(r: int) -> void: answers.append(r))
	return answers[0] if answers.size() == 1 else -1


## Tests 4 and 5
func rewards() -> void:
	_launch()
	_wait(5)
	check(_ask() == Ads.EARNED and _state() and Ads.log.rewards_left("hint_piece", "1-1") == 1, "a rewarded ad seen to its end counts once")
	_wait(5)
	fake.plays = "early"
	check(_ask() == -1 and Ads.is_showing(), "test 4: an early close waits a moment for a late reward")
	_wait(1)
	check(answers == [Ads.EARLY] and _state(), "test 4: then there is no reward and the game goes on")
	check(Ads.log.rewards_left("hint_piece", "1-1") == 1, "test 4: and no use is lost")
	print("test 4: closed early -> no reward: %s, game runs: %s" % [answers == [Ads.EARLY], _state()])
	_wait(5)
	fake.plays = "late"
	_ask()
	_wait(1)
	check(answers == [Ads.EARNED] and _state(), "a reward that comes after the close still counts, once")
	_wait(5)
	fake.plays = "fail"
	var before: int = fake.requests.find_hidden
	check(_ask("find_hidden", "0") == Ads.FAILED and _state(), "test 5: a rewarded ad that fails to show gives nothing back but the game")
	_wait(5)
	check(fake.requests.find_hidden == before + 1, "test 5: and loads again once")
	print("test 5: rewarded failed to show -> game runs: %s" % _state())
	fake.plays = "earn"
	check(_ask() == Ads.FAILED, "a third piece on the same pane is refused")
	check(_ask("hint_piece", "1-2") == Ads.EARNED, "another pane has its own")


func watchdog() -> void:
	for kind in ["silent", "stuck"]:
		_launch()
		_wait(5)
		fake.plays = kind
		_ask()
		check(get_tree().paused and AudioServer.is_bus_mute(0) and answers.is_empty(), "the game and its sound stop during an ad")
		var from := fake.clock
		while Ads.is_showing() and fake.clock < from + 300:
			_wait(0.05, 0.05)
		check(answers.size() == 1 and _state(), "%s SDK: the game goes on by itself" % kind)
		print("test 5: SDK %s -> game runs again after %d s" % [kind, fake.clock - from])
	_launch()
	_wait(5)
	fake.plays = "stuck"
	_ask()
	Ads.notification(NOTIFICATION_APPLICATION_PAUSED)
	_wait(10 * MIN)
	check(Ads.is_showing(), "a long ad is not cut off")
	Ads.notification(NOTIFICATION_APPLICATION_RESUMED)
	_wait(3, 0.05)
	check(answers == [Ads.EARLY] and _state(), "back in the game without a word from the SDK, it goes on")
	get_tree().paused = true
	AudioServer.set_bus_mute(0, true)
	_wait(5)
	fake.plays = "earn"
	_ask()
	check(get_tree().paused and AudioServer.is_bus_mute(0), "a game that was paused and silent stays so")
	get_tree().paused = false
	AudioServer.set_bus_mute(0, false)


func _rounds(n: int) -> void:
	for _i in n:
		Ads.round_done()


func _full(place := "after_pane", first := false) -> bool:
	var before := fake.shown.size()
	answers.clear()
	Ads.interstitial(place, first, func() -> void: answers.append(0))
	check(answers == [0] and _state(), "the game goes on after an interstitial, shown or not")
	return fake.shown.size() > before


## An account a day old, with rounds enough and an ad ready.
func _old_hand() -> void:
	_launch()
	Ads.log.first_seen -= 2 * 86400.0
	_rounds(20)
	_wait(5)


## Test 6
func limits() -> void:
	_launch()
	_rounds(20)
	_wait(5)
	check(not _full("island_done", true), "test 6: none in the first run")
	check(Ads.why_not("after_pane", false) == "first day" and Ads.why_not("island_done", false) == "", "test 6: on the first day only after a finished run")
	Ads.log.first_seen = fake.unix() - 86400.0
	check(Ads.why_not("after_pane", false) == "", "test 6: after 24 hours everywhere")
	Ads.log.first_seen += 1
	check(Ads.why_not("after_pane", false) == "first day", "test 6: but not a second sooner")
	_old_hand()
	for n in 4:
		check(_full(), "test 6: interstitial %d of the session" % (n + 1))
		var gap := (6 + n) * MIN
		if n == 3:
			break
		_rounds(3 + n)
		_wait(gap - 1)
		check(Ads.why_not("after_pane", false) == "time", "test 6: not before %d minutes" % (6 + n))
		_wait(1)
		check(Ads.why_not("after_pane", false) == "rounds", "test 6: %d rounds are too few" % (3 + n))
		_rounds(1)
		check(Ads.why_not("after_pane", false) == "", "test 6: due after %d minutes and %d rounds" % [6 + n, 4 + n])
	_rounds(30)
	_wait(50 * MIN)
	check(Ads.why_not("after_pane", false) == "session", "test 6: 4 in a session")
	Ads.notification(NOTIFICATION_APPLICATION_PAUSED)
	_wait(29 * MIN)
	Ads.notification(NOTIFICATION_APPLICATION_RESUMED)
	check(Ads.why_not("after_pane", false) == "session", "test 6: a short break is the same session")
	Ads.notification(NOTIFICATION_APPLICATION_PAUSED)
	_wait(30 * MIN)
	Ads.notification(NOTIFICATION_APPLICATION_RESUMED)
	check(Ads.why_not("after_pane", false) == "", "test 6: half an hour away starts a new one")
	_old_hand()
	_ask()
	_wait(10 * MIN - 1)
	check(Ads.why_not("after_pane", false) == "rewarded", "test 6: none for 10 minutes after a rewarded ad")
	_wait(1)
	check(Ads.why_not("after_pane", false) == "", "test 6: then they return")
	_old_hand()
	_full()
	_rounds(20)
	_launch(true, fake.epoch, fake.clock + 4 * MIN)
	_wait(5)
	check(Ads.why_not("after_pane", false) == "time", "test 6: the 5 minutes hold across a restart")
	_launch(true, fake.epoch - 86400.0 * 9, fake.clock)
	_wait(6 * MIN)
	check(Ads.why_not("after_pane", false) != "time", "a phone clock set back does not block for days")
	_launch()
	for n in 12:
		_wait(5)
		check(_ask("hint_piece", "p%d" % n) == Ads.EARNED, "test 6: rewarded ad %d of the day" % (n + 1))
	_wait(5)
	check(not Ads.offers("hint_piece", "p99") and not Ads.offers("find_hidden", "9"), "test 6: 12 rewarded ads in a day")
	_launch(true, fake.epoch, fake.clock)
	_wait(5)
	check(not Ads.offers("hint_piece", "p99"), "test 6: also after a restart")
	_wait(86400.0, 10.0)
	check(Ads.offers("hint_piece", "p99"), "test 6: a new day starts anew")
	check(_ask("find_hidden", "9") == Ads.EARNED, "test 6: one hidden pane of an island")
	_wait(5)
	check(not Ads.offers("find_hidden", "9") and Ads.offers("find_hidden", "8"), "test 6: and no second one there")


## Test 6 again: 5 days of play with restarts, checked from the outside by what was shown.
func long_play() -> void:
	seed(7)
	_launch()
	var first := fake.unix()
	var all: Array[Dictionary] = []
	var restored := 0
	for day in 5:
		for launch in 5:
			_launch(true, fake.epoch, fake.clock + 10) if day + launch else null
			for n in 45:
				_wait(randf_range(20, 150), 5.0)
				Ads.round_done()
				restored += 1
				var before := fake.shown.size()
				var place := "island_done" if n % 9 == 8 else "after_pane"
				if n % 13 == 5:
					_ask("hint_piece", "%d-%d-%d" % [day, launch, n])
				Ads.interstitial(place, restored <= 9, func() -> void: pass)
				for s in fake.shown.slice(before):
					s.merge({"launch": day * 5 + launch, "round": restored})
					all.append(s)
			_wait(30, 5.0)
		_wait(maxf(0, first + (day + 1) * 86400.0 - fake.unix()), 60.0)
	var bad := 0
	var last := {}
	var rewarded := -INF
	var in_launch := {}
	var in_day := {}
	for s in all:
		var day := "%s %s" % [floori(s.unix / 86400.0), AdConfig.REWARDED.has(s.place)]
		in_day[day] = in_day.get(day, 0) + 1
		if AdConfig.REWARDED.has(s.place):
			rewarded = s.unix
			bad += int(in_day[day] > 12)
			continue
		var n: int = in_launch.get(s.launch, 0)
		in_launch[s.launch] = n + 1
		bad += int(n >= 4 or in_day[day] > 10 or s.round <= 9 or s.unix - rewarded < 10 * MIN)
		bad += int(s.unix - first < 86400.0 and s.place != "island_done")
		if last:
			bad += int(s.unix - last.unix < (5 + n) * MIN or s.round - last.round < 3 + n)
		last = s
	var full := all.filter(func(s: Dictionary) -> bool: return not AdConfig.REWARDED.has(s.place)).size()
	print("test 6: 5 days, %d rounds: %d interstitials (most in a day %d, in a session %d), %d rewarded, %d limits broken" % [restored, full,
			in_day.keys().filter(func(k: String) -> bool: return k.ends_with("false")).map(func(k: String) -> int: return in_day[k]).max(),
			in_launch.values().max(), all.size() - full, bad])
	check(bad == 0 and full > 20, "test 6: no limit is broken in long play")


## The piece given away is right on every pane, whatever the player has done, and one undo takes it back.
func pieces() -> void:
	seed(3)
	var bad := 0
	var given := 0
	var slowest := 0
	for id: String in Levels.panes:
		var pane := Levels.pane(id)
		if pane.solution.size() != pane.height:
			continue
		var answer := pane.regions(pane.solution_cuts())
		var s := BoardState.new(pane)
		for _i in 6:
			s.begin()
			s.set_cut(randi() % pane.edges.size(), true)
			s.paint(randi() % pane.cells.size(), randi() % 4)
			s.commit()
		while true:
			var from := Time.get_ticks_usec()
			var piece := s.spare_piece(answer)
			slowest = maxi(slowest, Time.get_ticks_usec() - from)
			if piece < 0:
				break
			var cuts := s.cuts.duplicate()
			var colours := s.colours.duplicate()
			var before := s.missing(answer)
			s.place_piece(answer, piece)
			given += 1
			var lead := pane.regions(s.cuts)
			var members := range(answer.size()).filter(func(i: int) -> bool: return answer[i] == piece)
			var whole := members.all(func(i: int) -> bool: return lead[i] == lead[members[0]] and s.colours[i] == s.colours[members[0]] and s.colours[i] >= 0)
			var after := s.missing(answer)
			var set_cuts := s.cuts.duplicate()
			s.undo()
			var back := s.cuts == cuts and s.colours == colours
			s.redo()
			if not whole or lead.count(lead[members[0]]) != members.size() or after >= before or after < 2 or not back or s.cuts != set_cuts:
				bad += 1
				if bad < 5:
					print("  ", id, " piece ", piece, " whole ", whole, " left ", before, ">", after, " undone ", back)
	print("pieces given on all panes: %d, wrong: %d, slowest search %.1f ms" % [given, bad, slowest / 1000.0])
	check(bad == 0 and given > 3000, "every piece given is right, can be undone, and never the last two")


func _click(at: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		get_viewport().push_input(e, true)


func _back() -> void:
	_main().notification(NOTIFICATION_WM_GO_BACK_REQUEST)


func _sheet() -> Sheet:
	for s: Sheet in get_tree().get_nodes_in_group("sheets"):
		if not s._closing and s.asks:
			return s
	return null


func _press(text: String) -> void:
	for b: Button in _sheet().find_children("*", "Button", true, false):
		if b.text == Words.of(text):
			b.pressed.emit()
			return
	check(false, "no button " + text)


## Lets the made-up network answer while the real game runs.
func _live(secs := 5.0) -> void:
	var step := 0.25 if secs < MIN else 5.0
	for _i in ceili(secs / step):
		fake.pass_time(step)
		await get_tree().process_frame


func _solve() -> PuzzleScreen:
	var page := _main()._page as PuzzleScreen
	page.state.begin()
	page.state.cuts = page.pane.solution_cuts()
	page.state.commit()
	page._on_changed()
	await _frames()
	check(page._done.visible, "%s is restored" % page.pane.id)
	return page


## Test 7 at the hint button, and tests 4 and 5 there
func hint_button() -> void:
	_launch()
	_main()._drop_title()
	_main().open_pane("2-7")
	await _frames()
	var page := _main()._page as PuzzleScreen
	check(not page._hint.visible, "no button while its ad is not loaded")
	await _live()
	check(page._hint.visible, "the button comes with the ad")
	var before := page.state.cuts.duplicate()
	page._hint.pressed.emit()
	await _frames()
	for at in [Vector2(4, 4), Vector2(1276, 4), Vector2(640, 6), Vector2(4, 716)]:
		_click(at)
		await _frames(2)
	check(_sheet() != null and fake.shown.is_empty(), "test 7: taps outside the hint pop-up do nothing")
	_back()
	await _frames(8)
	check(_sheet() == null and _main()._page == page and fake.shown.is_empty() and _state(), "test 7: back says no thanks, and the pane is still there")
	page._hint.pressed.emit()
	await _frames()
	_press("No thanks")
	await _frames(8)
	check(_sheet() == null and fake.shown.is_empty() and page.state.cuts == before, "No thanks shows no ad")
	for how: String in ["early", "fail", "silent"]:
		fake.plays = how
		await _live()
		page._hint.pressed.emit()
		await _frames()
		_press("Watch an ad")
		await _live(45 if how == "silent" else 5)
		check(_state() and _main()._page == page and page.state.cuts == before, "tests 4 and 5: an ad that goes \"%s\" gives no piece, and the game goes on" % how)
		check(page._status.visible, "and the player is told")
	fake.plays = "open"
	await _live()
	page._hint.pressed.emit()
	await _frames()
	_press("Watch an ad")
	await _frames()
	_back()
	await _frames()
	check(get_tree().paused and AudioServer.is_bus_mute(0) and _main()._page == page, "back in the game behind an ad does nothing")
	check(page.state.cuts == before, "no piece before the SDK says it was earned")
	fake.finish("hint_piece")
	await _frames()
	var answer := page.pane.regions(page.pane.solution_cuts())
	check(_state() and page.state.cuts != before and page.state.first_wrong(answer).is_empty(), "then one right piece is set")
	page._undo.pressed.emit()
	await _frames()
	check(page.state.cuts == before, "undo takes it out")
	fake.plays = "earn"
	await _live()
	page._hint.pressed.emit()
	await _frames()
	_press("Watch an ad")
	await _live()
	check(not page._hint.visible and fake.held.hint_piece, "after two pieces the button is gone, though an ad is ready")
	print("test 7: hint pop-up: outside taps ignored, back closes it, game runs: %s" % _state())


## Test 7 at the hidden pane button
func hidden_button() -> void:
	_launch()
	for id in Levels.visible_ids(0):
		Save.solved[id] = true
	_main()._show_world()
	_main()._open_journal()
	await _live()
	var journal := _main()._page as Journal
	journal._here = 0
	journal._fill()
	await _frames()
	check(is_instance_valid(journal._reveal) and journal._reveal.visible, "the journal offers a hidden pane")
	journal._reveal.pressed.emit()
	await _frames()
	_click(Vector2(4, 4))
	_click(Vector2(1276, 716))
	await _frames()
	check(_sheet() != null, "test 7: taps outside the journal pop-up do nothing")
	_back()
	await _frames(8)
	check(_sheet() == null and _main()._page == journal and Save.found.is_empty(), "test 7: back says no thanks there too")
	fake.plays = "early"
	journal._reveal.pressed.emit()
	await _frames()
	_press("Watch an ad")
	await _live()
	check(Save.found.is_empty() and journal._told.visible and _state(), "test 4: closed early shows no hidden pane")
	fake.plays = "earn"
	journal._reveal.pressed.emit()
	await _frames()
	_press("Watch an ad")
	await _live()
	check(Save.found.size() == 1 and Levels.hidden_ids(0).has(Save.found.keys()[0]), "a hidden pane is found")
	check(not is_instance_valid(journal._reveal) or not journal._reveal.is_visible_in_tree(), "once for each island")
	print("test 7: journal pop-up: outside taps ignored, back closes it, game runs: %s" % _state())
	Save.solved.clear()
	Save.found.clear()


## The interstitials in the real game
func results() -> void:
	Save.told = Story.FIRST_NOTE
	_launch()
	Ads.log.first_seen -= 2 * 86400.0
	_rounds(20)
	var ids := Levels.visible_ids(0)
	var need := Levels.gate_need(0)
	for id in ids.slice(0, need - 1):
		Save.solved[id] = true
	_main().open_pane(ids[need - 1])
	await _live()
	var page := await _solve()
	check(page._new_stage, "the first island is restored")
	page.left.emit()
	await _frames()
	check(fake.shown.is_empty() and _main()._page == null, "no ad when the first run ends")
	_main().open_pane(ids[need])
	await _frames()
	_back()
	await _frames()
	check(fake.shown.is_empty() and _main()._page == null, "none when a pane is left unfinished")
	_main().open_pane(ids[need])
	await _frames()
	fake.plays = "open"
	page = await _solve()
	check(fake.shown.is_empty(), "none while the results are up")
	_back()
	await _frames()
	check(fake.shown.size() == 1 and fake.shown[0].place == "island_done" and _main()._page == page and get_tree().paused, "one when the results are left, and the last pane in sight finishes the run")
	fake.finish("island_done")
	await _frames()
	check(_state() and _main()._page == null, "then the island")
	_main().open_pane(ids[need])
	await _frames()
	_rounds(20)
	await _live(20 * MIN)
	_back()
	await _frames()
	check(fake.shown.size() == 1, "none for a pane restored before")
	for how: String in ["fail", "silent", "open"]:
		fake.plays = how
		_rounds(20)
		await _live(15 * MIN)
		Ads.log.session = 0
		var id := Levels.next_id()
		_main().open_pane(id)
		await _frames()
		page = await _solve()
		var next := Levels.after(id)
		var n := fake.shown.size()
		page.next_wanted.emit(next)
		check(fake.shown.size() == n + 1 and fake.shown[-1].place == "after_pane", "an ad on the way to the next pane")
		if how == "open":
			fake.finish("after_pane")
		await _live(45 if how == "silent" else 3)
		check(_state() and (_main()._page as PuzzleScreen).pane.id == next, "test 5: \"%s\", and the next pane opens" % how)
	print("test 5: interstitial failed or silent -> the next pane opens: %s" % _state())
	fake.plays = "earn"
	Ads.log.session = 0
	_rounds(20)
	await _live(20 * MIN)
	for id in Levels.visible_ids(1).slice(0, Levels.gate_need(1) - 1):
		Save.solved[id] = true
	_main().open_pane(Levels.visible_ids(1)[Levels.gate_need(1) - 1])
	await _frames()
	page = await _solve()
	page.left.emit()
	await _frames()
	check(fake.shown[-1].place == "island_done" and _state() and _main()._page == null, "a finished island has its own ad unit")
	var n := fake.shown.size()
	fake.fills = false
	_rounds(20)
	Ads.log.session = 0
	fake.pass_time(2 * 3600.0)
	_main().open_pane(Levels.next_id())
	await _frames()
	page = await _solve()
	page.left.emit()
	check(fake.shown.size() == n and _main()._page == null, "an ad that is not ready is skipped at once")


func privacy() -> void:
	_launch()
	for needed in [false, true]:
		fake.needs_privacy = needed
		SettingsSheet.open(_main())
		await _frames()
		var found := _main().find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == Words.of("Privacy choices"))
		check(found.size() == int(needed), "privacy choices %s in the settings" % ("stand" if needed else "do not stand"))
		if found:
			found[0].pressed.emit()
			check(fake.privacy_shown == 1, "and open the form")
		_back()
		await _frames(8)
