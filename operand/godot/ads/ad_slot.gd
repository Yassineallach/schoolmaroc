## One ad unit: when it may ask for an ad. There is one request at a time, and a new one only after
## the ad was closed, failed to show or grew too old, or after the wait that follows a failed load.
extends RefCounted

const Config = preload("res://ads/ads_config.gd")

enum {OFF, LOADING, READY, SHOWING, WAITING}

var placement := ""
var state := OFF
var token := 0            # which request the ad SDK's answers belong to
var failures := 0         # failed loads in a row
var retry_at := 0         # ms
var loaded_at := 0        # ms


func _init(name: String) -> void:
	placement = name


func rewarded() -> bool:
	return placement in Config.REWARDED


func fresh(now: int) -> bool:
	return state == READY and now - loaded_at < int(Config.AD_LIFETIME_MIN * 60000.0)


## Starts a request; the caller sends it.
func begin_load() -> void:
	state = LOADING
	token += 1


func on_loaded(now: int) -> void:
	state = READY
	failures = 0
	loaded_at = now


func on_load_failed(now: int) -> void:
	failures += 1
	state = WAITING
	retry_at = now + int(Config.RETRY_WAIT_S[mini(failures, Config.RETRY_WAIT_S.size()) - 1]) * 1000


## True when a request is due: a wait is over, or the loaded ad is too old to show.
func due(now: int, any_loaded: bool) -> bool:
	if state == READY:
		return not fresh(now)
	return state == WAITING and now >= retry_at and (any_loaded or failures < Config.TRIES_WITHOUT_ANY_AD)
