class_name AdDiary
extends RefCounted
## Remembers what has been shown and says whether another ad is allowed. It has a file of its
## own, apart from the player's progress.

var path := ""  # empty keeps nothing
var _clock: AdClock

# Kept.
var _first_seen := 0.0
var _day := ""
var _between_today := 0
var _rewarded_today := 0
var _rewards_today := {}  # placement -> how many earned
var _rewarded_at := 0.0
var _quiet_from := 0.0
var _seen_one := false

# Of this session, by ticks.
var _shown := 0
var _rounds := 0
var _since := 0.0
var _rewarded_ticks := -INF
var _quiet_until := -INF


func _init(clock: AdClock, file := "") -> void:
	_clock = clock
	path = file
	_since = clock.ticks()
	_first_seen = clock.now()
	_day = clock.day()
	var kept := ConfigFile.new()
	if path == "":
		return
	if kept.load(path) != OK:
		_save()  # the first day begins now
		return
	_first_seen = kept.get_value("ads", "first_seen", _first_seen)
	_day = kept.get_value("ads", "day", _day)
	_between_today = kept.get_value("ads", "between_today", 0)
	_rewarded_today = kept.get_value("ads", "rewarded_today", 0)
	_rewards_today = kept.get_value("ads", "rewards_today", {})
	_rewarded_at = kept.get_value("ads", "rewarded_at", 0.0)
	_quiet_from = kept.get_value("ads", "quiet_from", 0.0)
	_seen_one = kept.get_value("ads", "seen_one", false)
	_first_seen = minf(_first_seen, clock.now())  # the phone's clock was ahead that day


func _save() -> void:
	if path == "":
		return
	var kept := ConfigFile.new()
	for key in ["first_seen", "day", "between_today", "rewarded_today", "rewards_today", "rewarded_at", "quiet_from", "seen_one"]:
		kept.set_value("ads", key, get("_" + key))
	if kept.save(path + ".new") == OK:
		DirAccess.rename_absolute(path + ".new", path)
	else:
		push_warning("Could not save the ad counts")


## A new day starts new counts. Turning the clock back does not, but the next day after it does.
func _turn_page() -> void:
	var today := _clock.day()
	if today < _day:
		_day = today
	elif today > _day:
		_day = today
		_between_today = 0
		_rewarded_today = 0
		_rewards_today = {}


# ---- ads between puzzles --------------------------------------------------------

func round_done() -> void:
	_rounds += 1


## `runs` is how many runs the player had finished before this moment, `leaving_run` whether
## this is the end of one.
func may_show_between(runs: int, leaving_run: bool) -> bool:
	_turn_page()
	if runs < AdLimits.FREE_RUNS:
		return false
	if _clock.now() - _first_seen < AdLimits.NEWCOMER and not leaving_run:
		return false
	if _shown >= AdLimits.PER_SESSION or _between_today >= AdLimits.PER_DAY:
		return false
	if _rounds < AdLimits.FIRST_ROUNDS + _shown * AdLimits.MORE_ROUNDS:
		return false
	if _clock.ticks() - _since < AdLimits.FIRST_GAP + _shown * AdLimits.MORE_GAP:
		return false
	return not is_quiet() and not _is_within(_rewarded_ticks + AdLimits.AFTER_REWARDED, _rewarded_at, AdLimits.AFTER_REWARDED)


func on_between_shown() -> void:
	_turn_page()
	_shown += 1
	_between_today += 1
	_seen_one = true
	_save()


## The time and the rounds to the next one count from when this one closed.
func on_between_closed() -> void:
	_rounds = 0
	_since = _clock.ticks()


func has_seen_one() -> bool:
	return _seen_one


# ---- ads the player asks for ----------------------------------------------------

func may_reward(placement: String) -> bool:
	_turn_page()
	if _rewarded_today >= AdLimits.REWARDED_PER_DAY:
		return false
	return _rewards_today.get(placement, 0) < AdLimits.REWARDS_PER_DAY.get(placement, AdLimits.REWARDED_PER_DAY)


func on_rewarded_shown() -> void:
	_turn_page()
	_rewarded_today += 1
	on_rewarded_closed()


func on_rewarded_closed() -> void:
	_rewarded_ticks = _clock.ticks()
	_rewarded_at = _clock.now()
	_save()


func on_earned(placement: String) -> void:
	_rewards_today[placement] = _rewards_today.get(placement, 0) + 1
	_save()


func be_quiet() -> void:
	_quiet_from = _clock.now()
	_quiet_until = _clock.ticks() + AdLimits.QUIET
	_save()


func is_quiet() -> bool:
	return _is_within(_quiet_until, _quiet_from, AdLimits.QUIET)


## How much of the quiet hour is left, in seconds.
func quiet_left() -> float:
	return maxf(_quiet_until - _clock.ticks(), AdLimits.QUIET - (_clock.now() - _quiet_from)) if is_quiet() else 0.0


## By the ticks, or after a new start by the phone's clock.
func _is_within(until_ticks: float, from: float, length: float) -> bool:
	var gone := _clock.now() - from
	return _clock.ticks() < until_ticks or gone >= 0.0 and gone < length
