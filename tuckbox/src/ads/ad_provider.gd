class_name AdProvider
extends RefCounted
## What the game needs from an ad network. One is Google's, on Android. Tests have a fake one.
## Placements are named as in AdConfig.

signal consented(allowed: bool)  # whether ads may be asked for. It can change later
signal started
signal loaded(placement: String)
signal load_failed(placement: String, why: String)
signal shown(placement: String)
signal show_failed(placement: String, why: String)
signal earned(placement: String)
signal closed(placement: String)


func ask_consent() -> void:
	pass


func start() -> void:
	pass


func load_ad(_placement: String) -> void:
	pass


func show_ad(_placement: String) -> void:
	pass


## Let go of a loaded ad that is too old to be shown.
func discard(_placement: String) -> void:
	pass


## Whether the law where the player is asks for a way to change their mind.
func needs_privacy_button() -> bool:
	return false


func show_privacy() -> void:
	pass
