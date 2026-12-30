class_name AdSlot
extends RefCounted
## Loads the ads of one ad unit: one at a time, and after a failure only once the wait is over.

enum State { EMPTY, LOADING, READY, SHOWING, GIVEN_UP }

var placement: String
var state := State.EMPTY
var _provider: AdProvider
var _clock: AdClock
var _failures := 0  # loads that failed in a row
var _try_at := 0.0  # ticks
var _loaded_ticks := 0.0
var _loaded_now := 0.0


func _init(of: String, provider: AdProvider, clock: AdClock) -> void:
	placement = of
	_provider = provider
	_clock = clock


## Call this often. It asks for an ad when there is none and it is time to.
func tend() -> void:
	if state == State.READY and _is_old():
		_provider.discard(placement)
		_empty()
	if state == State.EMPTY and _clock.ticks() >= _try_at:
		state = State.LOADING  # first, since the answer may come at once
		_provider.load_ad(placement)


func is_ready() -> bool:
	return state == State.READY and not _is_old()


func on_loaded() -> void:
	if state != State.LOADING:
		return
	state = State.READY
	_failures = 0
	_loaded_ticks = _clock.ticks()
	_loaded_now = _clock.now()


## `any_loaded` is whether any ad unit has had an ad since the app started. Where Google has no
## ads at all, asking on and on would be for nothing.
func on_load_failed(any_loaded: bool) -> void:
	if state != State.LOADING:
		return
	_failures += 1
	if not any_loaded and _failures >= AdLimits.TRIES:
		state = State.GIVEN_UP
		return
	state = State.EMPTY
	_try_at = _clock.ticks() + AdLimits.WAITS[mini(_failures, AdLimits.WAITS.size()) - 1]


func on_showing() -> void:
	state = State.SHOWING


## The ad has closed, or failed to show. Either way it is used up.
func on_used() -> void:
	if state == State.SHOWING:
		_empty()


## Ads may no longer be asked for.
func drop() -> void:
	if state == State.READY:
		_provider.discard(placement)
		_empty()


func _empty() -> void:
	state = State.EMPTY
	_try_at = _clock.ticks()


## The ticks may stand still while the phone sleeps, so ask its clock as well.
func _is_old() -> bool:
	return _clock.ticks() - _loaded_ticks >= AdLimits.EXPIRES or _clock.now() - _loaded_now >= AdLimits.EXPIRES
