## Ads with a pretend SDK, on the real interface (no real ads, no waiting):
##   godot --headless --path . res://tests/ads_checks.tscn       exit code 1 on failure
extends Node

const Fake = preload("res://tests/fake_ads.gd")
const Ads_ = preload("res://ads/ads.gd")
const Slot = preload("res://ads/ad_slot.gd")
const FILE := "user://ads_test.json"
const NAMES := ["continue", "reroll", "round", "run_end"]
const MIN := 60000

var bad := 0
var ui
var made := []
var fake
var unix_now := 1.8e9
var day := "2027-01-01"


func check(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	bad += 0 if ok else 1


func wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func wipe() -> void:
	for p in [FILE, FILE + ".bak", FILE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


## A separate ads module with its own pretend SDK. `keep`: like a new launch on the same phone.
func make(setup := Callable(), keep := false):
	if not keep:
		wipe()
	var a = Ads_.new()
	add_child(a)
	made.append(a)
	fake = Fake.new()
	if setup.is_valid():
		setup.call(fake)
	a.start(fake, FILE)
	a.limits.unix = func(): return unix_now
	a.limits.today = func(): return day
	if not keep:
		a.limits.data["first_open"] = unix_now
	a.limits.start(fake.now_ms)          # again, now on the pretend clocks
	if not keep:
		a.limits.data["first_open"] = unix_now
	return a


func run_time(a, minutes: float, step_ms := 500) -> void:
	var end: int = fake.time + int(minutes * MIN)
	while fake.time < end:
		fake.time += step_ms
		a.tick()


func most_requests() -> int:
	return NAMES.map(func(n): return fake.count(n)).max()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	check(Ads.provider == null and not Ads.is_processing(), "without the Android plugin the ads module does nothing")
	loading()
	limits()
	outcomes()
	await in_game()
	wipe()
	print("%d failures" % bad)
	get_tree().quit(1 if bad else 0)


func loading() -> void:
	# 1. No ads for 20 minutes.
	var a = make(func(f): f.fill = false)
	run_time(a, 20)
	var times: Array = fake.requests["round"].map(func(t): return (t - 1000000) / 1000)
	print("     requests per ad unit in 20 min: ", NAMES.map(func(n): return fake.count(n)), " at seconds ", times)
	check(most_requests() <= 6 and NAMES.all(func(n): return fake.count(n) == 6), "1. no ads for 20 minutes: 6 requests per ad unit")
	check(times == [0, 30, 90, 210, 450, 930], "   waits of 30 s, then 1, 2, 4 and 8 min")
	run_time(a, 600, 5000)
	check(most_requests() == 6, "   and none in the 10 hours after, until the next launch")
	# 3. Ads come back.
	a = make(func(f): f.fill = false)
	run_time(a, 5)
	var before: Array = NAMES.map(func(n): return fake.count(n))
	fake.fill = true
	run_time(a, 15)
	print("     requests before ads came back ", before, ", after ", NAMES.map(func(n): return fake.count(n)))
	check(range(4).all(func(i): return fake.count(NAMES[i]) == before[i] + 1), "3. ads come back: each ad unit loads once")
	check(a.slots["round"].failures == 0, "   and the wait starts from 30 s again")
	# Once one ad has loaded, the six-try stop no longer applies; the 10 minute wait does.
	a = make()
	fake.fill = false
	a._show("round", func(_e): pass)
	run_time(a, 60)
	var t: Array = fake.requests["round"].slice(2).map(func(x): return (x - 1000000) / 1000)
	check(t == [30, 90, 210, 450, 930, 1530, 2130, 2730, 3330], "after an ad has loaded, retries go on every 10 min at most %s" % [t])
	# One request at a time.
	a = make(func(f): f.hold_loads = true)
	run_time(a, 60)
	check(NAMES.all(func(n): return fake.count(n) == 1) and not fake.overlapped, "a request without an answer is never doubled")
	fake.fill = false
	fake.answer_loads()
	a.tick()
	check(most_requests() == 1, "a failed load starts no request by itself")
	# Old ads.
	a = make()
	run_time(a, 54)
	check(most_requests() == 1 and a.can_reward("reroll", "r"), "an ad 54 minutes old is still good")
	run_time(a, 2)
	check(NAMES.all(func(n): return fake.count(n) == 2) and a.can_reward("reroll", "r"), "after 55 minutes it is replaced, once")
	a = make()
	fake.time += 61 * MIN
	check(not a.can_reward("reroll", "r"), "an old ad is not offered, even before it is replaced")
	# Consent.
	a = make(func(f): f.consent = "no")
	run_time(a, 30)
	check(fake.requests.is_empty() and fake.sdk_starts == 0, "no consent: no SDK start and no requests")
	fake.consent = "yes"
	a.open_privacy()
	check(NAMES.all(func(n): return fake.count(n) == 1), "consent given later: each ad unit loads once")
	fake.consent = "no"
	a.open_privacy()
	check(not a.can_reward("reroll", "r"), "consent taken back: no ads are shown")
	run_time(a, 120)
	check(NAMES.all(func(n): return fake.count(n) == 1), "   and none are requested")
	a = make(func(f): f.consent = "offline")
	run_time(a, 60)
	check(fake.consent_asks == 6 and fake.requests.is_empty(), "consent cannot be checked: 6 tries, no ad requests")


func inter(a, placement := "round", first := false) -> bool:
	var n: int = a.limits.session_shown
	var went_on := [0]
	a.interstitial(placement, first, func(): went_on[0] += 1)
	if went_on[0] != 1:
		check(false, "the game goes on exactly once")
	return a.limits.session_shown > n


func play(a, minutes: float, rounds: int) -> void:
	fake.time += int(minutes * MIN)
	unix_now += minutes * 60.0
	a.tick()
	for i in rounds:
		a.note_round("k%d" % randi())


## 6. Every limit, on both sides of its edge.
func limits() -> void:
	var a = make()
	play(a, 30, 30)
	check(not inter(a, "round", true) and not inter(a, "run_end", true), "6. first run: no interstitials")
	check(not inter(a, "round"), "   first 24 hours: none after a round")
	check(inter(a, "run_end"), "   but one when leaving a finished run")
	a = make()
	unix_now += 23.9 * 3600
	play(a, 5, 3)
	check(not inter(a), "   still none after 23.9 hours")
	unix_now += 0.2 * 3600
	check(inter(a), "   from 24 hours on, yes")
	a = make()
	unix_now += 48 * 3600
	play(a, 4.9, 9)
	check(not inter(a), "   not before 5 minutes")
	play(a, 0.2, 0)
	check(inter(a), "   yes after 5 minutes and 3 rounds")
	var ok := true
	var got := []
	for n in [1, 2, 3]:
		play(a, 5 + n - 0.1, 9)
		ok = ok and not inter(a)                     # a moment too early
		a.limits.rounds = 0
		play(a, 0.2, 3 + n - 1)
		ok = ok and not inter(a)                     # one round short
		play(a, 0, 1)
		got.append(inter(a))
	check(ok and got == [true, true, true], "   each one shown adds 1 minute and 1 round to the next gap")
	play(a, 60, 60)
	check(not inter(a), "   at most 4 in a session")
	# Launch again and again: 10 a day.
	var shown_today := 4
	for launch in 5:
		a = make(Callable(), true)
		for i in 4:
			play(a, 10, 10)
			shown_today += 1 if inter(a) else 0
	check(shown_today == 10, "   at most 10 in a day (got %d over 6 launches)" % shown_today)
	day = "2027-01-02"
	a = make(Callable(), true)
	play(a, 10, 10)
	check(inter(a), "   and again the next day")
	a = make()
	unix_now += 48 * 3600
	play(a, 30, 30)
	a.reward("reroll", "run1", "1/0", func(_e): pass)
	play(a, 9.9, 5)
	check(not inter(a), "   none for 10 minutes after a rewarded ad")
	var b = make(Callable(), true)
	play(b, 0.05, 9)
	b.limits._gap_from -= 10 * MIN
	check(b.limits.interstitial_blocker("round", false) == "after a rewarded ad", "   closing and reopening the game does not end those 10 minutes")
	play(b, 0.1, 0)
	check(inter(b), "   then yes")
	# Rounds: a Challenge that is continued and finished again counts once.
	a = make()
	a.note_round("x")
	a.note_round("x")
	check(a.limits.rounds == 1, "   a continued Challenge counts as one round")
	# Rewarded.
	a = make()
	var got_n := [0]
	var take := func(p, r, s): a.reward(p, r, s, func(e): got_n[0] += 1 if e else 0)
	take.call("continue", "runA", "")
	take.call("continue", "runA", "")
	check(got_n[0] == 1, "   continue: once per run")
	take.call("reroll", "runA", "1/0")
	take.call("reroll", "runA", "1/0")
	check(got_n[0] == 2, "   reroll: once per shop")
	for s in ["1/1", "1/2", "2/0", "2/1"]:
		take.call("reroll", "runA", s)
	check(got_n[0] == 4, "   reroll: 3 per run")
	take.call("continue", "runB", "")
	check(got_n[0] == 5, "   a new run starts afresh")
	for i in 20:
		take.call("continue", "run%d" % i, "")
	check(got_n[0] == 12 and int(a.limits.data["rewarded"]) == 12, "   at most 12 rewarded ads in a day")
	a = make(Callable(), true)
	check(not a.can_reward("continue", "other"), "   also after closing and reopening the game")


## Every way an ad can end, with the game paused and silent meanwhile.
func outcomes() -> void:
	Sound.set_music("music_shop")
	Sound.hold(false)
	var playing := func() -> Array: return Sound.get_children().filter(func(p): return p.playing)
	check(not playing.call().is_empty(), "(music is playing)")
	for how in ["watch", "early", "fail", "silent", "lost"]:
		var a = make(func(f): f.outcome = how)
		var ended := []
		var during := [false]
		fake.on_open = func(): during[0] = get_tree().paused and playing.call().is_empty()
		var n: int = fake.count("continue")
		a.reward("continue", "r", "", func(e): ended.append(e))
		if how == "silent":
			check(ended.is_empty() and get_tree().paused, "   (waiting for an ad that never opens)")
			run_time(a, 0.2)
		elif how == "lost":
			a._notification(NOTIFICATION_APPLICATION_RESUMED)
			run_time(a, 0.1)
		var want: bool = how in ["watch", "lost"]
		check(ended == [want], "rewarded ad '%s': the game goes on once, reward %s" % [how, want])
		check(not get_tree().paused and not playing.call().is_empty(), "   game and sound are back")
		check(how in ["fail", "silent"] or during[0], "   and both were paused during the ad")
		check(fake.count("continue") == n + 1, "   one new request afterwards")
		check((a.limits.rewarded_blocker("continue", "r") == "") != want, "   the once-per-run limit counts only rewards given")
	# A late answer from an ad already given up on changes nothing.
	var a = make(func(f): f.outcome = "silent")
	var ends := []
	var old: int = a.slots["reroll"].token
	a.reward("reroll", "r", "s", func(e): ends.append(e))
	run_time(a, 0.2)
	fake.earned.emit("reroll", old)
	fake.closed.emit("reroll", old)
	check(ends == [false] and a.slots["reroll"].state == Slot.READY, "a late answer from an old ad is ignored")
	# Interstitials.
	for how in ["watch", "fail", "silent", "not loaded"]:
		a = make(func(f):
			f.outcome = how
			f.fill = how != "not loaded")
		unix_now += 48 * 3600
		play(a, 10, 9)
		var went := [0]
		a.interstitial("round", false, func(): went[0] += 1)
		if how == "silent":
			run_time(a, 0.2)
		check(went[0] == 1 and not get_tree().paused, "interstitial '%s': the game goes on once" % how)
		check(a.limits.session_shown == (1 if how == "watch" else 0), "   only an ad that opened is counted")


# ── On the real screens ─────────────────────────────────────────────────────────

func buttons(part: String) -> Array:
	return ui.find_children("*", "Button", true, false).filter(func(b): return part in b.text and b.is_visible_in_tree() and not b.is_queued_for_deletion())


func click(at: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		get_viewport().push_input(e, true)
		await get_tree().process_frame


func tap(part: String) -> void:
	var b := buttons(part)
	if b.is_empty():
		check(false, "a button with '%s'" % part)
		return
	await click(b[0].get_global_rect().get_center())
	await wait(0.15)


## The game's own ads module on a pretend SDK, as a phone would have it.
func ads_on(outcome := "watch") -> void:
	wipe()
	Ads.slots = {}
	Ads.show_now = {}
	Ads._sdk_asked = false
	Ads._sdk_ready = false
	fake = Fake.new()
	fake.outcome = outcome
	Ads.start(fake, FILE)
	Ads.limits.unix = func(): return unix_now
	Ads.limits.today = func(): return day
	Ads.limits.data["first_open"] = unix_now - 48 * 3600


func new_run(bag := "draft") -> void:
	ui._on_back = Callable()
	ui._close_overlay(false)
	Game.run = null
	ui.refresh()
	Game.new_run(bag, "")
	ui._last_phase = ""
	ui._reset_round_ui()
	Game.run.start_blind()
	Game.save()
	ui.refresh()


func lose() -> void:
	Game.run.plays_left = 0
	Game.run._check_round_end()
	ui._act({"ok": true})
	await wait(1.0)


func in_game() -> void:
	Game.settings["intro_done"] = true
	Game.settings["speed"] = 4.0
	Game.run = null
	ui = load("res://ui/main.tscn").instantiate()
	add_child(ui)
	await wait(0.2)
	ads_on()
	new_run()
	var run = Game.run
	# 7 + 4. The pop-up after a loss.
	var losses := int(Game.profile.get("career", {}).get("losses", 0))
	Game.profile["win_streak"] = 3
	run.score = 5
	await lose()
	check(run.phase == "lost" and buttons("Watch ad").size() == 1, "7. a lost Challenge offers one more try")
	check(not Game.has_saved_run() and int(Game.profile["win_streak"]) == 0, "   the loss is already recorded, so closing the game gains nothing")
	await click(Vector2(6, 6))
	await click(Vector2(get_viewport().get_visible_rect().size) - Vector2(6, 6))
	check(buttons("Watch ad").size() == 1, "   taps outside do nothing")
	await tap("Watch ad")
	run = Game.run
	check(run.phase == "round" and run.plays_left == 2 and run.score == 5 and ui.overlay == null, "   the ad gives 2 Plays and the run goes on with its score")
	check(Game.has_saved_run() and int(Game.profile["win_streak"]) == 3 and int(Game.profile.get("career", {}).get("losses", 0)) == losses, "   the loss is taken back")
	check(int(run.rules["plays"]) - run.plays_left == 4, "   Plays used are still counted right")
	await lose()
	check(buttons("Watch ad").is_empty() and not buttons("Main Menu").is_empty(), "   the second loss is Game Over")
	check(int(Game.profile["career"]["losses"]) == losses + 1, "   recorded once")
	for how in ["back", "no", "early", "fail"]:
		ads_on(how)
		new_run()
		await lose()
		if how == "back":
			ui._notification(NOTIFICATION_WM_GO_BACK_REQUEST)
			await wait(0.1)
		else:
			await tap("No thanks" if how == "no" else "Watch ad")
		check(Game.run.phase == "lost" and buttons("Watch ad").is_empty() and not buttons("Start New Run").is_empty(), "%s '%s': no reward, Game Over opens" % [{"early": "4. ad closed", "fail": "5. ad"}.get(how, "7."), how])
		ui._notification(NOTIFICATION_WM_GO_BACK_REQUEST)
		await wait(1.3)
		await tap("Main Menu")
		await wait(0.8)
		check(Game.run == null and ui.overlay == null, "   and the menu can be reached")
	ads_on()
	new_run()
	Ads.slots["continue"].loaded_at -= 61 * MIN
	await lose()
	check(buttons("Watch ad").is_empty() and not buttons("Main Menu").is_empty(), "no ad loaded: straight to Game Over")
	ui._close_overlay(false)
	Game.run = null
	Game.new_trial("c_omelette" if "c_omelette" in preload("res://content/trials.gd").READY else preload("res://content/trials.gd").READY.keys()[0])
	Game.run.phase = "lost"
	check(not Game.run.can_continue(), "Trials offer no extra try")
	# Cash Out → interstitial → shop.
	for first in [true, false]:
		ads_on()
		new_run()
		Game.profile["runs"] = 1 if first else 5
		fake.time += 10 * MIN
		Ads.limits.rounds = 5
		run = Game.run
		run.score = run.requirement
		run._check_round_end()
		ui._act({"ok": true})
		var money: int = run.money + int(run.last_cash_out["total"])
		for i in 60:
			await wait(0.2)
			if not buttons("Cash Out").is_empty() and not buttons("Cash Out")[0].disabled:
				break
		var saved := [""]
		fake.on_open = func():
			Game.store.flush()
			for i in 50:             # the background writer may be busy with it right now
				saved[0] = str(Game.store.read(Game.RUN_PATH).get("phase", ""))
				if saved[0] == "shop":
					break
				OS.delay_msec(20)
			ui._notification(NOTIFICATION_WM_GO_BACK_REQUEST)
		await tap("Cash Out")
		check(Ads.limits.session_shown == (0 if first else 1), "Cash Out %s" % ("in the first run: no ad" if first else "shows the interstitial"))
		check(run.phase == "shop" and run.money == money and ui.overlay == null and not buttons("Next").is_empty(), "   then the shop opens with the money paid once")
		if not first:
			check(saved[0] == "shop", "   the money was saved before the ad opened, and Back during it did nothing")
	# The free reroll.
	ads_on("early")
	ui.refresh()
	await wait(0.2)
	run = Game.run
	var cost: int = run.shop["reroll_cost"]
	var cash: int = run.money
	var items := str(run.shop["items"])
	check(buttons("free reroll").size() == 1, "the shop offers a free reroll")
	await tap("free reroll")
	check(str(run.shop["items"]) == items and buttons("free reroll").size() == 1, "4. ad closed early: no reroll, the shop goes on")
	fake.outcome = "fail"
	await tap("free reroll")
	check(str(run.shop["items"]) == items and not buttons("Next").is_empty(), "5. ad fails to show: the shop goes on")
	fake.outcome = "watch"
	await tap("free reroll")
	check(str(run.shop["items"]) != items and run.money == cash and run.shop["reroll_cost"] == cost and int(run.shop.get("free_rerolls", 0)) == 0, "a watched ad rerolls for free, the next price is unchanged")
	check(buttons("free reroll").is_empty(), "   and the button is gone for this shop")
	# The button appears and goes with the ad, without rebuilding the screen.
	run.blind = 1
	Ads.changed.emit()
	check(buttons("free reroll").size() == 1, "the button appears when an ad is ready")
	Ads.slots["reroll"].loaded_at -= 61 * MIN
	fake.fill = false
	Ads.tick()
	check(buttons("free reroll").is_empty(), "   and goes when it is not")
	await tap("Next")
	check(run.phase == "blind_select", "the next Challenge can be reached")
	# Leaving a finished run.
	for target in ["Start New Run", "Main Menu"]:
		ads_on()
		new_run()
		Game.profile["runs"] = 5
		Ads.slots["continue"].loaded_at -= 61 * MIN
		await lose()
		fake.time += 10 * MIN
		Ads.limits.rounds = 5
		await wait(0.4)
		await tap(target)
		await wait(0.8)
		check(Ads.limits.session_shown == 1 and Game.run == null, "%s after Game Over: the interstitial, then on" % target)
	# Privacy button.
	ui._close_overlay(false)
	ui._open_settings(0)
	check(buttons("Privacy choices").is_empty(), "no privacy button where it is not needed")
	fake.privacy = true
	fake.ask_consent()
	ui._open_settings(0)
	check(buttons("Privacy choices").size() == 1, "Privacy choices is in Settings where it is needed")
	ui._close_overlay()
	# 2. The fastest game speed, through the module's real frame loop.
	var used := {}
	for speed in [1.0, 100.0]:
		ads_on()
		wipe()
		Ads.slots = {}
		Ads.any_loaded = false
		Ads._sdk_asked = false
		Ads._sdk_ready = false
		fake = Fake.new()
		fake.fill = false
		Ads.start(fake, FILE)
		Ads.set_process(true)
		Game.settings["speed"] = 4.0
		Engine.time_scale = speed
		get_tree().paused = speed > 1.0
		var until := Time.get_ticks_msec() + 5000
		while Time.get_ticks_msec() < until:
			fake.time += 4000            # 20 minutes of real time, in 300 or more frames
			Ads._next_tick = 0
			await get_tree().process_frame
			if fake.time > 1000000 + 20 * MIN:
				break
		used[speed] = fake.count("round")
		Engine.time_scale = 1.0
		get_tree().paused = false
	print("     requests at normal speed and at top speed (×100, paused): ", used)
	check(used[1.0] == 6 and used[100.0] == 6, "2. the fastest game speed and pausing change nothing: 6 requests")
	Ads.set_process(false)
