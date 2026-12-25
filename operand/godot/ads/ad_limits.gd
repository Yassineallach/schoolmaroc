## How often ads may show. Counts are kept in their own file, apart from the game's saves.
extends RefCounted

const Config = preload("res://ads/ads_config.gd")
const SaveStore = preload("res://core/save_store.gd")

var path := "user://ads.json"
var clock: Callable                  # ms of real time
var unix := func() -> float: return Time.get_unix_time_from_system()
var today := func() -> String: return Time.get_date_string_from_system()

var data := {}
var rounds := 0                      # since the last interstitial, or since launch
var session_shown := 0
var _gap_from := 0                   # ms: launch, or the last interstitial
var _quiet_until := 0                # ms: after a rewarded ad
var _last_round := ""
var _store = SaveStore.new(false)


func start(clock_ms: Callable) -> void:
	clock = clock_ms
	var d = _store.read(path)
	data = d if d is Dictionary else {}
	if not data.has("first_open"):
		data["first_open"] = unix.call()
		_save()
	_gap_from = clock.call()
	var left: float = Config.QUIET_AFTER_REWARDED_MIN * 60.0 - absf(unix.call() - float(data.get("last_rewarded", 0.0)))
	_quiet_until = _gap_from + int(maxf(left, 0.0) * 1000.0)


func _save() -> void:
	_store.put(path, data)


## A finished Challenge. `key` names it, so one that is continued and finished again counts once.
func note_round(key: String) -> void:
	if key != _last_round:
		_last_round = key
		rounds += 1


## "" when an interstitial may show now, otherwise the limit that stops it.
func interstitial_blocker(placement: String, first_run: bool) -> String:
	var now: int = clock.call()
	if first_run:
		return "first run"
	if placement != "run_end" and unix.call() - float(data["first_open"]) < Config.NEW_PLAYER_HOURS * 3600.0:
		return "first day"
	if session_shown >= Config.INTERSTITIALS_PER_SESSION:
		return "session limit"
	if _day_count("interstitials") >= Config.INTERSTITIALS_PER_DAY:
		return "daily limit"
	if now < _quiet_until:
		return "after a rewarded ad"
	if now - _gap_from < int((Config.INTERSTITIAL_GAP_MIN + Config.GAP_MIN_ADDED * session_shown) * 60000.0):
		return "too soon"
	if rounds < Config.INTERSTITIAL_GAP_ROUNDS + Config.GAP_ROUNDS_ADDED * session_shown:
		return "too few rounds"
	return ""


func rewarded_blocker(placement: String, run_id: String, shop_id := "") -> String:
	if _day_count("rewarded") >= Config.REWARDED_PER_DAY:
		return "daily limit"
	var used: Dictionary = data.get("used", {}) if data.get("run", "") == run_id else {}
	if int(used.get(placement, 0)) >= int(Config.REWARDS_PER_RUN.get(placement, 1 << 30)):
		return "run limit"
	if shop_id != "" and int(used.get(placement + "@" + shop_id, 0)) >= int(Config.REWARDS_PER_SHOP.get(placement, 1 << 30)):
		return "shop limit"
	return ""


func interstitial_shown() -> void:
	session_shown += 1
	rounds = 0
	_count("interstitials")
	_save()


## The gap runs from the end of the ad, not its start.
func interstitial_closed() -> void:
	_gap_from = clock.call()


func rewarded_shown() -> void:
	_count("rewarded")
	rewarded_closed()


func rewarded_closed() -> void:
	_quiet_until = int(clock.call()) + int(Config.QUIET_AFTER_REWARDED_MIN * 60000.0)
	data["last_rewarded"] = unix.call()
	_save()


func reward_given(placement: String, run_id: String, shop_id := "") -> void:
	if data.get("run", "") != run_id:
		data["run"] = run_id
		data["used"] = {}
	var used: Dictionary = data["used"]
	for key in [placement] + ([placement + "@" + shop_id] if shop_id != "" else []):
		used[key] = int(used.get(key, 0)) + 1
	_save()


func _day_count(kind: String) -> int:
	return int(data.get(kind, 0)) if data.get("day", "") == today.call() else 0


func _count(kind: String) -> void:
	if data.get("day", "") != today.call():
		data["day"] = today.call()
		data["interstitials"] = 0
		data["rewarded"] = 0
	data[kind] = int(data.get(kind, 0)) + 1
