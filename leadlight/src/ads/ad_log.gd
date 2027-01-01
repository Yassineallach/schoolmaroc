class_name AdLog
extends RefCounted
## What the limits count, in a file of its own beside the saved game.

var path := "user://ads.json"
var first_seen := 0.0
var rounds := 0  # panes restored since the last interstitial
var session := 0  # interstitials since the session began
var used := {}  # placement -> pane or island -> rewards given
var _clock: AdProvider
var _day := ""
var _full := 0
var _rewarded := 0
var _last := {"full": -1.0, "rewarded": -1.0}  # by the phone's clock, for the next launch
var _seen := {}  # the same by uptime, for this one


func _init(clock: AdProvider, file := "user://ads.json") -> void:
	_clock = clock
	path = file
	var json := JSON.new()
	var text := FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
	var d: Dictionary = json.data if text and json.parse(text) == OK and json.data is Dictionary else {}
	first_seen = _number(d, "first_seen", _clock.unix())
	rounds = int(_number(d, "rounds", 0))
	_day = str(d.get("day", ""))
	_full = int(_number(d, "full", 0))
	_rewarded = int(_number(d, "rewarded", 0))
	_last.full = _number(d, "last_full", -1)
	_last.rewarded = _number(d, "last_rewarded", -1)
	used = d.used if d.get("used") is Dictionary else {}
	if d.is_empty():
		_write()


static func _number(d: Dictionary, key: String, other: float) -> float:
	return d[key] if d.get(key) is float else other


func _write() -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"first_seen": first_seen, "rounds": rounds, "day": _day, "full": _full,
				"rewarded": _rewarded, "last_full": _last.full, "last_rewarded": _last.rewarded, "used": used}))


func _turn_day() -> void:
	if _day != _clock.today():
		_day = _clock.today()
		_full = 0
		_rewarded = 0


func full_today() -> int:
	_turn_day()
	return _full


func rewarded_today() -> int:
	_turn_day()
	return _rewarded


func age() -> float:
	return _clock.unix() - first_seen


## Seconds since the last ad of a kind, "full" or "rewarded".
func since(kind: String) -> float:
	if _seen.has(kind):
		return _clock.uptime() - _seen[kind]
	if _last[kind] < 0:
		return INF
	if _last[kind] > _clock.unix():  # the phone's clock was set back
		_last[kind] = _clock.unix()
	return _clock.unix() - _last[kind]


func count_ad(kind: String) -> void:
	_turn_day()
	if kind == "full":
		_full += 1
		session += 1
		rounds = 0
	else:
		_rewarded += 1
	mark(kind)


## Waits run from when the ad has gone.
func mark(kind: String) -> void:
	_seen[kind] = _clock.uptime()
	_last[kind] = _clock.unix()
	_write()


func count_round() -> void:
	rounds += 1
	_write()


func rewards_left(place: String, key: String) -> int:
	return AdLimits.PER_KEY[place] - int(used.get(place, {}).get(key, 0))


func count_reward(place: String, key: String) -> void:
	if not used.has(place):
		used[place] = {}
	used[place][key] = int(used[place].get(key, 0)) + 1
	_write()


## A game that starts from the beginning may use its rewards again.
func forget_rewards() -> void:
	used = {}
	_write()
