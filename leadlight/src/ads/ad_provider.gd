class_name AdProvider
extends RefCounted
## What the ads of the game need from an ad network. This one has none, for desktop.

## "started", "stopped", "privacy", or for a placement "loaded", "load_failed", "shown",
## "show_failed", "earned" and "closed".
signal event(what: String, place: String)


## Asks for consent and starts the SDK. "started" follows once ads may be requested.
func start() -> void:
	pass


func load_ad(_place: String, _unit: String, _rewarded: bool) -> void:
	pass


func show_ad(_place: String) -> void:
	pass


func privacy_required() -> bool:
	return false


func show_privacy() -> void:
	pass


## Seconds that no clock setting, pause or game speed can change.
func uptime() -> float:
	return Time.get_ticks_usec() / 1_000_000.0


func unix() -> float:
	return Time.get_unix_time_from_system()


func today() -> String:
	return Time.get_date_string_from_system()
