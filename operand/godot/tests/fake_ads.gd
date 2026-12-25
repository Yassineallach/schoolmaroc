## A pretend ad SDK for tests: the clock moves only when told to, and every answer is chosen.
extends RefCounted

signal consent_done(allowed: bool, privacy: bool)
signal consent_failed(allowed: bool, privacy: bool)
signal sdk_ready
signal loaded(placement: String, token: int)
signal load_failed(placement: String, token: int, why: String)
signal shown(placement: String, token: int)
signal show_failed(placement: String, token: int, why: String)
signal earned(placement: String, token: int)
signal closed(placement: String, token: int)

var time := 1000000              # ms
var consent := "yes"             # yes, no, offline, or wait
var fill := true                 # false: every request fails
var hold_loads := false          # requests get no answer until answer_loads()
var outcome := "watch"           # watch, early, fail, silent (no answer), lost (never says closed)
var privacy := false
var requests := {}               # placement → times of its requests
var open_requests := {}          # placement → tokens not answered yet
var overlapped := false          # two requests for one ad unit at the same moment
var consent_asks := 0
var sdk_starts := 0
var shows := {}                  # "placement: outcome" → times asked to show
var on_open := Callable()        # runs while the ad is on screen


func now_ms() -> int:
	return time


func ask_consent() -> void:
	consent_asks += 1
	match consent:
		"yes": consent_done.emit(true, privacy)
		"no": consent_done.emit(false, privacy)
		"offline": consent_failed.emit(false, false)


func show_privacy() -> void:
	ask_consent()


func start_sdk() -> void:
	sdk_starts += 1
	sdk_ready.emit()


func load_ad(placement: String, _unit: String, _rewarded: bool, token: int) -> void:
	requests[placement] = requests.get(placement, []) + [time]
	if not open_requests.get(placement, []).is_empty():
		overlapped = true
	open_requests[placement] = open_requests.get(placement, []) + [token]
	if not hold_loads:
		answer_loads(placement)


func answer_loads(only := "") -> void:
	for p in open_requests.keys():
		if only != "" and p != only:
			continue
		var tokens: Array = open_requests[p]
		open_requests[p] = []
		for t in tokens:
			if fill:
				loaded.emit(p, t)
			else:
				load_failed.emit(p, t, "no fill")


func count(placement: String) -> int:
	return requests.get(placement, []).size()


func show_ad(placement: String, token: int) -> void:
	shows["%s: %s" % [placement, outcome]] = int(shows.get("%s: %s" % [placement, outcome], 0)) + 1
	if outcome == "silent":
		return
	if outcome == "fail":
		show_failed.emit(placement, token, "test")
		return
	shown.emit(placement, token)
	if on_open.is_valid():
		on_open.call()
	if outcome in ["watch", "lost"] and placement in ["continue", "reroll"]:
		earned.emit(placement, token)
	if outcome != "lost":
		closed.emit(placement, token)
