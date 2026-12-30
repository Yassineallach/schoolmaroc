extends AdProvider
## Ads that come, fail and close when a test says so.

var consent := true
var must_choose := false  # the law where the player is asks for a "Privacy choices" button
var auto := "load"  # what happens to a request at once: "load", "fail", or "" to leave it open
var requests := {}  # placement -> the times it was asked for
var open := {}  # requests without an answer
var most_open := 0  # for one ad unit
var ready := {}
var on_show: Array[String] = []  # what an ad does when it is shown, by the names of the signals
var shows: Array[String] = []
var discarded: Array[String] = []
var starts := 0
var early := 0  # requests before consent
var privacy_asked := 0
var clock: AdClock


func ask_consent() -> void:
	consented.emit(consent)


func start() -> void:
	starts += 1
	started.emit()


func load_ad(placement: String) -> void:
	if not consent:
		early += 1
	requests.get_or_add(placement, []).push_back(clock.ticks())
	open[placement] = open.get(placement, 0) + 1
	most_open = maxi(most_open, open[placement])
	if auto == "load":
		answer(placement, true)
	elif auto == "fail":
		answer(placement, false)


func answer(placement: String, good: bool) -> void:
	open[placement] -= 1
	if good:
		ready[placement] = true
		loaded.emit(placement)
	else:
		load_failed.emit(placement, "No fill")


func show_ad(placement: String) -> void:
	shows.push_back(placement)
	var had: bool = ready.get(placement, false)
	ready.erase(placement)
	if not had:
		show_failed.emit(placement, "No ad is loaded")
		return
	for news in on_show:
		tell(news, placement)


func tell(news: String, placement: String) -> void:
	if news == "show_failed":
		show_failed.emit(placement, "It broke")
	else:
		emit_signal(news, placement)


func discard(placement: String) -> void:
	discarded.push_back(placement)
	ready.erase(placement)


func needs_privacy_button() -> bool:
	return must_choose


func show_privacy() -> void:
	privacy_asked += 1
	consented.emit(consent)


func count(placement: String) -> int:
	return requests.get(placement, []).size()


## A clock that a test moves.
class Clock extends AdClock:
	var tick := 100.0
	var unix := 1_800_000_000.0  # 2027-01-15, 08:00 in Greenwich

	func ticks() -> float:
		return tick

	func now() -> float:
		return unix

	func day() -> String:
		return Time.get_date_string_from_unix_time(int(unix))

	func pass_time(sec: float) -> void:
		tick += sec
		unix += sec
