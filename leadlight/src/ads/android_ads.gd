class_name AndroidAds
extends AdProvider
## Passes calls on to the Android plugin in addons/ads.

const SINGLETON := "LeadlightAds"

var _sdk: Object


static func exists() -> bool:
	return OS.has_feature("android") and Engine.has_singleton(SINGLETON)


func _init() -> void:
	_sdk = Engine.get_singleton(SINGLETON)
	_sdk.connect("ad_event", func(what: String, place: String) -> void: event.emit(what, place))


func start() -> void:
	_sdk.start(AdConfig.app_id(), AdConfig.MOST_MATURE)


func load_ad(place: String, unit: String, rewarded: bool) -> void:
	_sdk.loadAd(place, unit, rewarded)


func show_ad(place: String) -> void:
	_sdk.showAd(place)


func privacy_required() -> bool:
	return _sdk.privacyRequired()


func show_privacy() -> void:
	_sdk.showPrivacy()


## Goes on while the phone sleeps, unlike the engine's own ticks.
func uptime() -> float:
	return _sdk.uptime() / 1000.0
