class_name AdSlot
extends RefCounted
## The loading of one ad unit: one request at a time, and longer waits after each failure.

enum {EMPTY, LOADING, READY, SHOWING}

var place := ""
var rewarded := false
var state := EMPTY
var requests := 0
var _failures := 0
var _next_at := 0.0
var _loaded_at := 0.0
var _given_up := false


func _init(name: String) -> void:
	place = name
	rewarded = AdConfig.REWARDED.has(name)


func is_ready(now: float) -> bool:
	return state == READY and now - _loaded_at < AdLimits.LIFE


## Whether an ad has to be requested now. An old one counts as none.
func wants(now: float) -> bool:
	if state == READY and not is_ready(now):
		state = EMPTY
		_next_at = now
	return state == EMPTY and not _given_up and now >= _next_at


func ask() -> void:
	state = LOADING
	requests += 1


func loaded(now: float) -> void:
	state = READY
	_loaded_at = now
	_failures = 0


func failed(now: float, any_loaded: bool) -> void:
	state = EMPTY
	_failures += 1
	_given_up = _failures >= AdLimits.TRIES and not any_loaded
	_next_at = now + AdLimits.WAITS[mini(_failures, AdLimits.WAITS.size()) - 1]


## After the ad has closed or could not be shown.
func used(now: float) -> void:
	state = EMPTY
	_next_at = now
