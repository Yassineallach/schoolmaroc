extends Node
## Loads and shows ads within AdLimits. The game asks, and always hears back exactly once.

signal changed  # a button for a rewarded ad may have to come or go

enum {EARNED, EARLY, FAILED}  # what became of a rewarded ad

var provider: AdProvider
var log: AdLog
var slots := {}
var _allowed := false
var _any_loaded := false
var _showing: AdSlot
var _then := Callable()
var _reward_key := ""
var _came_up := false
var _counted := false
var _earned := false
var _closed_at := -1.0
var _went_away := false  # the game lay behind the ad
var _silence := 0.0  # how long the game has run without word from the SDK
var _tick := 0.0
var _away_since := -1.0
var _was_paused := false
var _was_mute := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	use(AndroidAds.new() if AndroidAds.exists() else AdProvider.new())


## Starts anew with a provider. The tests bring one of their own.
func use(p: AdProvider, file := "user://ads.json") -> void:
	if _showing:
		_hold(false)
	_showing = null
	provider = p
	log = AdLog.new(p, file)
	slots = {}
	for place: String in AdConfig.UNITS:
		if AdConfig.unit(place):
			slots[place] = AdSlot.new(place)
	_allowed = false
	_any_loaded = false
	_tick = p.uptime()
	provider.event.connect(func(what: String, place: String) -> void:
		if provider == p:
			_on_event(what, place))
	provider.start()


func _process(_dt: float) -> void:
	var now := provider.uptime()
	var step := clampf(now - _tick, 0.0, 0.1)
	_tick = now
	if _showing:
		_watch(now, step)
	if not _allowed:
		return
	for slot: AdSlot in slots.values():
		var was := slot.state
		if slot.wants(now):
			slot.ask()
			provider.load_ad(slot.place, AdConfig.unit(slot.place), slot.rewarded)
		if was == AdSlot.READY and slot.state != was:
			changed.emit()


func _on_event(what: String, place: String) -> void:
	var now := provider.uptime()
	match what:
		"started":
			_allowed = true
			return
		"stopped":  # consent was taken back
			_allowed = false
			changed.emit()
			return
		"privacy":
			changed.emit()
			return
	var slot: AdSlot = slots.get(place)
	if slot == null:
		return
	if slot.state == AdSlot.LOADING:
		if what == "loaded":
			_any_loaded = true
			slot.loaded(now)
			changed.emit()
		elif what == "load_failed":
			slot.failed(now, _any_loaded)
	elif slot == _showing:
		match what:
			"shown":
				_came_up = true
				_count()
			"earned":
				_earned = true
				if _closed_at >= 0:
					_settle(EARNED)
			"closed":
				_count()
				if _earned or not slot.rewarded:
					_settle(EARNED)
				else:
					_closed_at = now
			"show_failed":
				_settle(FAILED)


func _count() -> void:
	if not _counted:
		_counted = true
		log.count_ad("rewarded" if _showing.rewarded else "full")


## Frees the game when the SDK does not say how the ad ended.
func _watch(now: float, step: float) -> void:
	if _closed_at >= 0:
		if now - _closed_at >= AdLimits.LATE_REWARD:
			_settle(EARLY)
		return
	_silence += step
	if _came_up and not _went_away:
		if _silence >= AdLimits.NEVER_GONE:
			_settle(EARNED if _earned else EARLY)
	elif _went_away and _away_since < 0 and _silence >= AdLimits.NEVER_CLOSED:
		_settle(EARNED if _earned else EARLY)
	elif not _went_away and _silence >= AdLimits.NEVER_SHOWN:
		_settle(FAILED)


func _notification(what: int) -> void:
	if provider == null:
		return
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_away_since = provider.uptime()
		if _showing:
			_went_away = true
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_silence = 0.0
		if _showing == null and _away_since >= 0 and provider.uptime() - _away_since >= AdLimits.NEW_SESSION:
			log.session = 0
		_away_since = -1.0


func is_showing() -> bool:
	return _showing != null


func _show(place: String, then: Callable) -> void:
	_showing = slots[place]
	_showing.state = AdSlot.SHOWING
	_then = then
	_came_up = false
	_counted = false
	_earned = false
	_closed_at = -1.0
	_went_away = false
	_silence = 0.0
	_hold(true)
	changed.emit()
	provider.show_ad(place)


## Lets the game go on, whatever happened to the ad.
func _settle(result: int) -> void:
	var slot := _showing
	var then := _then
	_showing = null
	_then = Callable()
	slot.used(provider.uptime())
	if _counted:
		log.mark("rewarded" if slot.rewarded else "full")
	_hold(false)
	if slot.rewarded and result == EARNED:
		log.count_reward(slot.place, _reward_key)
	if then.is_valid():
		then.call(result)
	changed.emit()


## Stops the game and its sound, or puts both back as they were.
func _hold(on: bool) -> void:
	if on:
		_was_paused = get_tree().paused
		_was_mute = AudioServer.is_bus_mute(0)
		DisplayServer.tts_stop()
	get_tree().paused = on or _was_paused
	AudioServer.set_bus_mute(0, on or _was_mute)


## Whether to show the button of a rewarded ad. "key" is what the limit counts by.
func offers(place: String, key: String) -> bool:
	return _allowed and _showing == null and slots.has(place) and slots[place].is_ready(provider.uptime()) \
			and log.rewarded_today() < AdLimits.REWARDED_PER_DAY and log.rewards_left(place, key) > 0


## Shows a rewarded ad and calls then(EARNED, EARLY or FAILED).
func rewarded(place: String, key: String, then: Callable) -> void:
	if not offers(place, key):
		then.call(FAILED)
		return
	_reward_key = key
	_show(place, then)


func round_done() -> void:
	log.count_round()


## Shows an interstitial if one is due and loaded, and calls "go" afterwards or at once.
func interstitial(place: String, first_run: bool, go: Callable) -> void:
	if why_not(place, first_run):
		go.call()
	else:
		_show(place, func(_result: int) -> void: go.call())


## The limit that forbids an interstitial now, or "".
func why_not(place: String, first_run: bool) -> String:
	if not _allowed or _showing or not slots.has(place) or not slots[place].is_ready(provider.uptime()):
		return "no ad"
	if first_run:
		return "first run"
	if log.age() < AdLimits.FIRST_DAY and place != "island_done":
		return "first day"
	if log.session >= AdLimits.PER_SESSION:
		return "session"
	if log.full_today() >= AdLimits.PER_DAY:
		return "day"
	if log.since("full") < AdLimits.GAP + log.session * AdLimits.GAP_GROWS:
		return "time"
	if log.rounds < AdLimits.GAP_ROUNDS + log.session * AdLimits.GAP_ROUNDS_GROW:
		return "rounds"
	if log.since("rewarded") < AdLimits.AFTER_REWARDED:
		return "rewarded"
	return ""


func privacy_required() -> bool:
	return provider.privacy_required()


func show_privacy() -> void:
	provider.show_privacy()
