extends SceneTree
## The rules for ads, against a fake provider and a clock that the test moves. No real ads.
##   godot --headless --path . --script tests/ads.gd            all of it, in a few seconds
##   godot --headless --path . --script tests/ads.gd -- real 1  20 real minutes without any ads, by
##                                                              the real clock, at a game speed of 1

const MINUTE := 60.0
const HOUR := 3600.0

var _fake: GDScript = load("res://tests/fake_ads.gd")
var _ran := 0
var _failed := 0
var _ads: Node
var _p: AdProvider
var _c: AdClock
var _went := 0  # how often the game went on
var _rewards := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	OS.low_processor_usage_mode = false
	var args := OS.get_cmdline_user_args()
	if args.size() > 1 and args[0] == "real":
		await _real(float(args[1]))
		return
	_no_ads(1.0)
	_no_ads(100.0)
	_ads_come_back()
	_loading()
	_closed_early()
	_fails_to_show()
	_never_stuck()
	_first_day()
	_between()
	_day_limits()
	_rewarded_limits()
	_quiet_hour()
	_consent()
	_clock_changes()
	_kept()
	_config()
	print("%d checks, %d failed" % [_ran, _failed])
	quit(1 if _failed else 0)


func _check(what: String, ok: bool) -> void:
	_ran += 1
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failed += 1


# ---- helpers --------------------------------------------------------------------

func _begin(auto := "load", file := "", consent := true, clock: AdClock = null) -> void:
	if _ads:
		_ads.free()
	paused = false
	_ads = load("res://src/ads/ads.gd").new()
	root.add_child(_ads)
	_c = clock if clock else _fake.Clock.new()
	_p = _fake.new()
	_p.clock = _c
	_p.auto = auto
	_p.consent = consent
	_p.on_show = ["shown", "closed"] as Array[String]
	_went = 0
	_rewards = 0
	_ads.begin(_p, _c, _placements(), file)
	_ads._process(0.0)


func _placements() -> Array[String]:
	var out: Array[String] = []
	out.assign(AdConfig.UNITS.keys())
	return out


## Let time pass with the game running, looking twice a second.
func _pass(sec: float) -> void:
	var steps := ceili(sec * 2.0)
	for i in steps:
		_c.pass_time(sec / steps)
		_ads._process(1.0)


func _between_now(runs := 1, leaving := false) -> bool:
	var before: int = _p.shows.size()
	_ads.between_puzzles(runs, leaving, func() -> void: _went += 1)
	return _p.shows.size() > before


func _watch(placement: String) -> void:
	_ads.watch(placement, func() -> void: _rewards += 1, func() -> void: _went += 1)


func _rounds(count: int) -> void:
	for i in count:
		_ads.round_done()


func _settled() -> bool:
	return not paused and not _ads.is_showing()


## Past the first day, with a session that has gone on long enough for the first ad.
func _old_hand() -> void:
	_begin()
	_ads._diary._first_seen -= 3 * 24 * HOUR
	_pass(AdLimits.FIRST_GAP)
	_rounds(AdLimits.FIRST_ROUNDS)


# ---- tests 1, 2 and 3: loading --------------------------------------------------

func _no_ads(speed: float) -> void:
	print("Tests 1 and 2. No ads for 20 minutes, game speed %d" % speed)
	Engine.time_scale = speed
	_begin("fail")
	_pass(20 * MINUTE)
	Engine.time_scale = 1.0
	var at: Array = _p.requests["puzzle_done"].map(func(t: float) -> String: return "%.1f" % ((t - 100.0) / 60.0))
	print("        asked at minute %s" % ", ".join(at))
	for placement in _placements():
		_check("%s: %d requests, at most 6" % [placement, _p.count(placement)], _p.count(placement) <= 6 and _p.count(placement) > 0)
	_pass(5 * HOUR)
	_check("and none in the 5 hours after that", _placements().all(func(p: String) -> bool: return _p.count(p) == 6))


func _ads_come_back() -> void:
	print("Test 3. Ads come back after failures")
	_begin("fail")
	_pass(2 * MINUTE)
	var before: int = _p.count("puzzle_done")
	_p.auto = "load"
	_pass(50 * MINUTE)
	for placement in _placements():
		_check("%s loads once" % placement, _p.count(placement) == before + 1 and _p.ready.has(placement))


func _loading() -> void:
	print("Loading")
	_begin("")
	_pass(30 * MINUTE)
	_check("no second load while the first has no answer", _p.count("puzzle_done") == 1 and _p.most_open == 1)
	_p.answer("puzzle_done", false)
	_check("a failed load asks for nothing by itself", _p.count("puzzle_done") == 1)
	_ads._process(0.0)
	_pass(29)
	_check("nor for 29 seconds", _p.count("puzzle_done") == 1)
	_pass(2)
	_check("then it does", _p.count("puzzle_done") == 2)

	# With an ad somewhere the tries go on, and the wait stops growing at 10 minutes.
	_begin("")
	_p.answer("world_done", true)
	_p.auto = "fail"
	_p.answer("puzzle_done", false)
	_pass(55 * MINUTE)
	var at: Array = _p.requests["puzzle_done"]
	var gaps := []
	for i in range(1, at.size()):
		gaps.push_back(roundf((at[i] - at[i - 1]) / 30.0) / 2.0)
	_check("waits of 0.5, 1, 2, 4, 8, 10, 10 and 10 minutes: %s" % str(gaps), gaps == [0.5, 1.0, 2.0, 4.0, 8.0, 10.0, 10.0, 10.0])
	_p.auto = "load"
	_pass(10 * MINUTE)
	_p.auto = "fail"
	var count: int = _p.count("puzzle_done")
	_pass(1 * HOUR + 40)
	at = _p.requests["puzzle_done"].slice(count)
	_check("after an ad has loaded the wait starts at 30 seconds again", at.size() > 1 and absf(at[1] - at[0] - 30.0) < 1.0)

	_begin()
	_pass(59 * MINUTE)
	_check("an ad is kept for 59 minutes", _p.count("puzzle_done") == 1 and _p.discarded.is_empty())
	_pass(2 * MINUTE)
	_check("and replaced after an hour", _p.count("puzzle_done") == 2 and _p.discarded.count("puzzle_done") == 1)
	_c.unix += 2 * HOUR  # the phone slept, and the ticks stood still
	_check("an ad from before a long sleep is not shown", not _ads.can_watch("full_solution"))

	_old_hand()
	_between_now()
	_ads._process(0.0)
	_check("closing an ad loads the next one, once", _p.count("puzzle_done") == 2 and _p.count("world_done") == 1)


# ---- tests 4 and 5: when it goes wrong ------------------------------------------

func _closed_early() -> void:
	print("Test 4. A rewarded ad closed early")
	_begin()
	_watch("full_solution")
	_check("no reward, and the game goes on", _rewards == 0 and _went == 1 and _settled())
	_p.on_show = ["shown", "earned", "closed"] as Array[String]
	_ads._process(0.0)
	_watch("full_solution")
	_check("watched to the end: one reward, and the game goes on", _rewards == 1 and _went == 2 and _settled())
	_ads._process(0.0)
	_p.on_show = ["shown", "closed", "earned"] as Array[String]
	_watch("full_solution")
	_check("a reward that is confirmed late still counts", _rewards == 2 and _went == 3 and _settled())
	_p.tell("earned", "full_solution")
	_check("and only once", _rewards == 2)


func _fails_to_show() -> void:
	print("Test 5. An ad fails to show")
	for placement: String in AdConfig.REWARDED:
		_old_hand()
		_ads._diary._seen_one = true
		_p.on_show = ["show_failed"] as Array[String]
		_watch(placement)
		_check("%s: no reward, and the game goes on" % placement, _rewards == 0 and _went == 1 and _settled())
		_ads._process(0.0)
		_check("%s: the next one is loaded, once" % placement, _p.count(placement) == 2)
	for leaving in [false, true]:
		_old_hand()
		_p.on_show = ["show_failed"] as Array[String]
		_between_now(1, leaving)
		_check("%s: the game goes on" % ("world_done" if leaving else "puzzle_done"), _went == 1 and _settled())
		_check("and it does not count as shown", _ads._diary._shown == 0 and _ads._diary._between_today == 0)


func _never_stuck() -> void:
	print("Never stuck")
	_old_hand()
	_p.on_show = [] as Array[String]
	_between_now()
	_check("the game stands still for an ad", paused and _went == 0)
	_between_now()
	_watch("full_solution")
	_check("a second tap in the meantime does nothing", _p.shows.size() == 1 and _went == 0)
	_pass(AdLimits.SHOW_PATIENCE * 2.5)
	_check("one that never opens is given up, and the game goes on once", _went == 1 and _settled())
	_old_hand()
	_p.on_show = ["shown"] as Array[String]
	_between_now()
	_pass(5 * MINUTE)
	_check("a long ad is waited for", paused and _went == 0)
	_ads.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	_pass(AdLimits.CLOSE_PATIENCE * 2.5)
	_check("but not once the game is in front again", _went == 1 and _settled())
	_p.tell("closed", "puzzle_done")
	_check("news that comes late changes nothing", _went == 1 and _settled())
	_begin("fail")
	_ads._diary._first_seen -= 3 * 24 * HOUR
	_pass(6 * MINUTE)
	_rounds(5)
	_check("without a loaded ad the game goes straight on", not _between_now() and _went == 1 and _settled())
	_check("and there is no button for one", not _ads.can_watch("full_solution"))
	_watch("full_solution")
	_check("nor a way to get stuck on it", _went == 2 and _rewards == 0 and _settled())
	var none: Node = load("res://src/ads/ads.gd").new()
	root.add_child(none)
	none.round_done()
	none.between_puzzles(3, true, func() -> void: _went += 1)
	_check("without a provider there is nothing, as on a desktop", _went == 3 and not none.can_watch("full_solution") and not none.needs_privacy_button() and none.quiet_left() == 0.0 and not none.is_processing())
	none.free()


# ---- test 6: every limit --------------------------------------------------------

func _first_day() -> void:
	print("Test 6. The first run and the first day")
	_begin()
	_pass(23 * HOUR)
	_rounds(50)
	_check("nothing during the first run", not _between_now(0, false))
	_check("nor when leaving it", not _between_now(0, true))
	_check("in the first 24 hours nothing between puzzles", not _between_now(1, false))
	_check("only when leaving a finished run", _between_now(1, true) and _p.shows == (["world_done"] as Array[String]))
	_begin()
	_pass(24 * HOUR)
	_rounds(50)
	_check("after 24 hours also between puzzles", _between_now(1, false))
	_begin()
	_pass(25 * HOUR)
	_rounds(50)
	_check("but still not in the first run", not _between_now(0, false) and not _between_now(0, true))


func _between() -> void:
	print("Test 6. Between puzzles")
	_begin()
	_ads._diary._first_seen -= 3 * 24 * HOUR
	_rounds(20)
	_pass(5 * MINUTE - 2)
	_check("not in the first 5 minutes", not _between_now())
	_pass(3)
	_check("then one", _between_now())
	for n in range(1, AdLimits.PER_SESSION):
		var gap := (5 + n) * MINUTE
		_pass(gap - 2)
		_rounds(3 + n)
		_check("after %d shown, not within %d minutes" % [n, 5 + n], not _between_now())
		_pass(3)
		_ads._diary._rounds = 2 + n
		_check("nor with only %d puzzles" % (2 + n), not _between_now())
		_rounds(1)
		_check("but with %d minutes and %d puzzles" % [5 + n, 3 + n], _between_now())
	_pass(3 * HOUR)
	_rounds(100)
	_check("no fifth one in a session", not _between_now() and not _between_now(1, true) and _p.shows.size() == 4)
	_old_hand()
	_p.on_show = ["shown", "earned", "closed"] as Array[String]
	_watch("full_solution")
	_check("not right after a rewarded ad", not _between_now())
	_pass(10 * MINUTE - 2)
	_check("nor for 10 minutes", not _between_now())
	_pass(3)
	_check("then again", _between_now())
	_old_hand()
	_watch("full_solution")
	_check("one that was closed early counts for that as well", not _between_now())


func _day_limits() -> void:
	print("Test 6. In a day")
	var file := "user://test_ads_day.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	var clock: AdClock = _fake.Clock.new()
	var shown := 0
	for session in 4:
		_begin("load", file, true, clock)
		_ads._diary._first_seen = clock.now() - 48 * HOUR
		for i in 6:
			_pass(10 * MINUTE)
			_rounds(10)
			shown += int(_between_now())
	_check("over 4 sessions: %d shown, at most 10" % shown, shown == 10)
	clock.pass_time(24 * HOUR)
	_begin("load", file, true, clock)
	_pass(6 * MINUTE)
	_rounds(3)
	_check("the next day they start again", _between_now())


func _rewarded_limits() -> void:
	print("Test 6. Rewarded ads")
	_begin()
	_p.on_show = ["shown", "earned", "closed"] as Array[String]
	for i in 15:
		if _ads.can_watch("full_solution"):
			_watch("full_solution")
		_pass(1)
	_check("%d in a day, at most 12" % _p.shows.size(), _p.shows.size() == 12 and not _ads.can_watch("full_solution"))
	_c.pass_time(24 * HOUR)
	_ads._process(0.0)
	_check("the next day they are back", _ads.can_watch("full_solution"))
	_begin()
	_check("the quiet hour is not offered before the first ad between puzzles", not _ads.can_watch("quiet_hour"))


func _quiet_hour() -> void:
	print("Test 6. An hour without ads between puzzles")
	_old_hand()
	_between_now()
	_ads._process(0.0)
	_check("it is on offer after the first one", _ads.can_watch("quiet_hour"))
	_watch("quiet_hour")
	_check("closing its ad early changes nothing", _ads.quiet_left() == 0.0)
	_p.on_show = ["shown", "earned", "closed"] as Array[String]
	_ads._process(0.0)
	_watch("quiet_hour")
	_check("watching it gives an hour", _ads.quiet_left() == HOUR)
	_check("in which it is not on offer", not _ads.can_watch("quiet_hour"))
	_rounds(50)
	_pass(HOUR - 5)
	_check("and nothing comes between puzzles", not _between_now() and not _between_now(1, true))
	_pass(6)
	_check("then they are back", _ads.quiet_left() == 0.0 and _between_now())
	_ads._process(0.0)
	_watch("quiet_hour")
	_pass(HOUR + 5)
	_check("no third time in a day", _ads._diary._rewards_today["quiet_hour"] == 2 and not _ads.can_watch("quiet_hour"))
	_check("which does not hold back the whole solution", _ads.can_watch("full_solution"))


func _consent() -> void:
	print("Consent")
	_begin("load", "", false)
	_pass(HOUR)
	_check("without consent nothing starts and nothing is asked for", _p.starts == 0 and _p.requests.is_empty())
	_p.consent = true
	_ads.show_privacy()
	_ads._process(0.0)
	_check("once given, each ad unit loads once", _p.starts == 1 and _placements().all(func(p: String) -> bool: return _p.count(p) == 1) and _p.early == 0)
	_p.consent = false
	_ads.show_privacy()
	_pass(2 * HOUR)
	_check("taken back, the loaded ads go and none are asked for", _p.ready.is_empty() and _p.early == 0 and not _ads.can_watch("full_solution"))
	_p.consent = true
	_ads.show_privacy()
	_ads._process(0.0)
	_check("given again, it goes on without a second start", _p.starts == 1 and _p.count("full_solution") == 2)


func _clock_changes() -> void:
	print("The phone's clock is changed")
	_begin()
	_ads._diary._between_today = 10
	_ads._diary._first_seen -= 3 * 24 * HOUR
	_c.unix -= 30 * HOUR
	_pass(6 * MINUTE)
	_rounds(5)
	_check("back a day gives no new day", not _between_now())
	_c.unix += 24 * HOUR
	_ads._process(0.0)
	_check("but the day after does", _between_now())
	_old_hand()
	_ads._diary.be_quiet()
	_c.unix += 5 * HOUR
	_check("ahead does not cut the quiet hour short", not _between_now() and _ads.quiet_left() == HOUR)


func _kept() -> void:
	print("After a new start")
	var file := "user://test_ads_kept.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	var clock: AdClock = _fake.Clock.new()
	_begin("load", file, true, clock)
	_ads._diary._seen_one = true
	_p.on_show = ["shown", "earned", "closed"] as Array[String]
	_watch("quiet_hour")
	clock.pass_time(20 * MINUTE)
	clock.tick = 5.0  # the ticks begin again
	_begin("load", file, true, clock)
	_check("the quiet hour goes on, with %d minutes left" % roundi(_ads.quiet_left() / 60.0), absf(_ads.quiet_left() - 40 * MINUTE) < 1.0)
	_check("the counts are kept", _ads._diary._rewarded_today == 1 and _ads._diary._rewards_today == {"quiet_hour": 1} and _ads.can_watch("quiet_hour") == false)
	_check("and so is the first day", absf(clock.now() - _ads._diary._first_seen - 20 * MINUTE) < 1.0)
	FileAccess.open(file, FileAccess.WRITE).store_string("not [ a file")
	_begin("load", file, true, clock)
	_check("a broken file only starts the counts over", _ads._diary._rewarded_today == 0 and _ads.can_watch("full_solution"))


func _config() -> void:
	print("The configuration")
	var google := "ca-app-pub-3940256099942544"
	if AdConfig.TEST_ADS:
		_check("test ads are Google's", AdConfig.app_id().begins_with(google) and _placements().all(func(p: String) -> bool: return AdConfig.unit_id(p).begins_with(google)))
	else:
		_check("every placement has an ID of its own", AdConfig.missing().is_empty() and AdConfig.UNITS.values().all(func(id: String) -> bool: return AdConfig.UNITS.values().count(id) == 1 and not id.begins_with(google)))


# ---- by the real clock ----------------------------------------------------------

func _real(speed: float) -> void:
	Engine.max_fps = 30
	Engine.time_scale = speed
	_begin("fail", "", true, AdClock.new())
	var from := Time.get_ticks_msec()
	while Time.get_ticks_msec() - from < 20 * 60 * 1000:
		await process_frame
	Engine.time_scale = 1.0
	for placement in _placements():
		var at: Array = _p.requests[placement].map(func(t: float) -> String: return "%.2f" % ((t - from / 1000.0) / 60.0))
		_check("speed %d, %s: %d requests in 20 real minutes, at minute %s" % [speed, placement, at.size(), ", ".join(at)], at.size() <= 6)
	print("%d checks, %d failed" % [_ran, _failed])
	quit(1 if _failed else 0)
