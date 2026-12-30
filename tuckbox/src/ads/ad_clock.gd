class_name AdClock
extends RefCounted
## Real time. Neither the speed of the game nor a pause changes it. Tests put their own in.

## Seconds since the app started.
func ticks() -> float:
	return Time.get_ticks_msec() / 1000.0


## Seconds since 1970, by the phone's clock.
func now() -> float:
	return Time.get_unix_time_from_system()


## Today, where the player is. Later days sort after earlier ones.
func day() -> String:
	return Time.get_date_string_from_system()
