extends Node
## All the game knows about ads. It asks for one with between_puzzles() or watch(), and its
## Callable is called once, whatever happens to the ad. Without a provider, as on a desktop, there
## are no ads and nothing is stored.

const FILE := "user://ads.cfg"

var _provider: AdProvider
var _clock: AdClock
var _diary: AdDiary
var _slots := {}  # placement -> AdSlot
var _starting := false
var _started := false
var _allowed := false  # by the player's choice of consent
var _any_loaded := false

# The ad being shown.
var _showing := ""
var _after := Callable()  # what the game does next
var _opened := false
var _in_front := false  # the game is, though the ad has not said that it closed
var _waited := 0.0
var _last_tick := 0.0

# The last rewarded ad. Google may say that the reward is earned a little after the ad has closed.
var _earned := false
var _promised := ""  # its placement
var _reward := Callable()


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	set_process(false)
	if AdmobProvider.is_here() and not AdConfig.placements().is_empty():
		begin(AdmobProvider.new(), AdClock.new(), AdConfig.placements(), FILE)


func begin(provider: AdProvider, clock: AdClock, placements: Array[String], file := "") -> void:
	_provider = provider
	_clock = clock
	_diary = AdDiary.new(clock, file)
	_last_tick = clock.ticks()
	for placement in placements:
		_slots[placement] = AdSlot.new(placement, provider, clock)
	provider.consented.connect(_on_consented)
	provider.started.connect(_on_started)
	provider.loaded.connect(_on_loaded)
	provider.load_failed.connect(_on_load_failed)
	provider.shown.connect(_on_shown)
	provider.show_failed.connect(_on_show_failed)
	provider.earned.connect(_on_earned)
	provider.closed.connect(_on_closed)
	set_process(true)
	provider.ask_consent()


# ---- for the game ---------------------------------------------------------------

func round_done() -> void:
	if _diary:
		_diary.round_done()


## Between two puzzles, after the player has chosen where to go. Shows an ad if one is ready
## and allowed, and then goes `on`. `runs` is how many runs were finished before this puzzle.
func between_puzzles(runs: int, leaving_run: bool, on: Callable) -> void:
	if is_showing():
		return  # one tap can arrive twice, and the first one is being seen to
	var placement := "world_done" if leaving_run else "puzzle_done"
	if _is_ready(placement) and _diary.may_show_between(runs, leaving_run):
		_show(placement, on)
	else:
		on.call()


## Whether to show the button for a rewarded ad.
func can_watch(placement: String) -> bool:
	if not _is_ready(placement) or not _diary.may_reward(placement):
		return false
	return placement != "quiet_hour" or _diary.has_seen_one() and not _diary.is_quiet()


## `reward` is called if it was earned, `on` in any case, once the ad is gone.
func watch(placement: String, reward := Callable(), on := Callable()) -> void:
	if is_showing():
		return
	if not can_watch(placement):
		if on.is_valid():
			on.call()
		return
	_earned = false
	_promised = placement
	_reward = reward
	_show(placement, on)


func is_showing() -> bool:
	return _showing != ""


## How much is left of the time without ads between puzzles, in seconds.
func quiet_left() -> float:
	return _diary.quiet_left() if _diary else 0.0


func needs_privacy_button() -> bool:
	return _provider != null and _provider.needs_privacy_button()


func show_privacy() -> void:
	if _provider:
		_provider.show_privacy()


# ---- loading --------------------------------------------------------------------

func _process(_delta: float) -> void:
	# The game's own delta grows with its speed, so take the time from the clock.
	var tick := _clock.ticks()
	var passed := minf(tick - _last_tick, 0.25)  # behind an ad the game stands still, which is not waiting
	_last_tick = tick
	if _started and _allowed:
		for slot: AdSlot in _slots.values():
			slot.tend()
	if _showing == "":
		return
	if not _opened or _in_front:
		_waited += passed
		if _waited > (AdLimits.CLOSE_PATIENCE if _opened else AdLimits.SHOW_PATIENCE):
			push_warning("The ad for %s was given up" % _showing)
			_finish()


func _on_consented(allowed: bool) -> void:
	_allowed = allowed
	if not allowed:
		for slot: AdSlot in _slots.values():
			slot.drop()
	elif not _starting:
		_starting = true
		_provider.start()


func _on_started() -> void:
	_started = true


func _on_loaded(placement: String) -> void:
	_any_loaded = true
	_slots[placement].on_loaded()
	if not _allowed:
		_slots[placement].drop()


func _on_load_failed(placement: String, _why: String) -> void:
	_slots[placement].on_load_failed(_any_loaded)


# ---- showing --------------------------------------------------------------------

func _is_ready(placement: String) -> bool:
	return _showing == "" and _allowed and _slots.has(placement) and _slots[placement].is_ready()


func _show(placement: String, on: Callable) -> void:
	_showing = placement
	_after = on
	_opened = false
	_in_front = false
	_waited = 0.0
	get_tree().paused = true  # the music and the effects stop with it
	_slots[placement].on_showing()
	_provider.show_ad(placement)


func _on_shown(placement: String) -> void:
	if AdConfig.is_rewarded(placement):
		_diary.on_rewarded_shown()
	else:
		_diary.on_between_shown()
	if placement == _showing:
		_opened = true
		_waited = 0.0


func _on_show_failed(placement: String, _why: String) -> void:
	_slots[placement].on_used()
	if placement == _showing:
		_finish()


func _on_closed(placement: String) -> void:
	_slots[placement].on_used()
	if placement == _showing:
		_finish()


func _on_earned(placement: String) -> void:
	if _earned or placement != _promised:
		return
	_earned = true
	_diary.on_earned(placement)
	if placement == "quiet_hour":
		_diary.be_quiet()
	if _showing == "":
		_give()


## Back to the game, whatever happened to the ad.
func _finish() -> void:
	var placement := _showing
	_showing = ""
	_slots[placement].on_used()
	if _opened:
		if AdConfig.is_rewarded(placement):
			_diary.on_rewarded_closed()
		else:
			_diary.on_between_closed()
	get_tree().paused = false
	var on := _after
	_after = Callable()
	if AdConfig.is_rewarded(placement) and _earned:
		_give()
	if on.is_valid():
		on.call()


func _give() -> void:
	var reward := _reward
	_reward = Callable()
	if reward.is_valid():  # the screen that asked may be gone by now
		reward.call()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED:
		_in_front = true
	elif what == NOTIFICATION_APPLICATION_PAUSED:
		_in_front = false
