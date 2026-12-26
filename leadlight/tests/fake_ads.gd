extends AdProvider
## An ad network and a clock for the tests. It answers as told, and notes what is asked of it.

const DAY := 86400.0

var clock := 1000.0
var epoch := 1_800_000_000.0
var real := false  # use the engine's own clock
var fills := true  # whether loads succeed
var takes := 2.0  # seconds that a load takes
var plays := "earn"  # how a shown ad goes: earn, early, late, fail, silent, stuck or open
var needs_privacy := false
var privacy_shown := 0
var requests := {}
var asked_at := {}
var loading := {}
var twice := 0  # loads asked for while one was running, or while an ad was there
var held := {}
var shown: Array[Dictionary] = []


func start() -> void:
	event.emit("started", "")


func uptime() -> float:
	return super() if real else clock


func unix() -> float:
	return epoch + uptime()


func today() -> String:
	return str(floori(unix() / DAY))


func load_ad(place: String, unit: String, rewarded: bool) -> void:
	assert(unit == AdConfig.unit(place) and rewarded == AdConfig.REWARDED.has(place))
	requests[place] = requests.get(place, 0) + 1
	asked_at.get_or_add(place, []).append(uptime())
	if loading.has(place):
		twice += 1
	loading[place] = uptime() + takes


## Lets time pass, and answers the loads that are due.
func pass_time(secs: float) -> void:
	clock += secs
	answer()


func answer() -> void:
	for place: String in loading.keys():
		if uptime() >= loading[place]:
			loading.erase(place)
			held[place] = fills
			event.emit("loaded" if fills else "load_failed", place)


func show_ad(place: String) -> void:
	held.erase(place)
	shown.append({"place": place, "at": uptime(), "unix": unix()})
	match plays:
		"fail":
			event.emit("show_failed", place)
		"earn", "early", "late":
			event.emit("shown", place)
			finish(place)
		"stuck", "open":
			event.emit("shown", place)


func finish(place: String) -> void:
	if plays in ["earn", "open"] and AdConfig.REWARDED.has(place):
		event.emit("earned", place)
	event.emit("closed", place)
	if plays == "late":
		event.emit("earned", place)


func privacy_required() -> bool:
	return needs_privacy


func show_privacy() -> void:
	privacy_shown += 1
