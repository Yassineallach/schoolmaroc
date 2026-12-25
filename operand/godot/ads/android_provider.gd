## Talks to the Android plugin (operand/android-plugin). Tests use tests/fake_ads.gd instead.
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

const Config = preload("res://ads/ads_config.gd")

var _plugin = null


static func available() -> bool:
	return Engine.has_singleton("OperandAds")


func _init() -> void:
	_plugin = Engine.get_singleton("OperandAds")
	_plugin.connect("consent_done", func(a, p): consent_done.emit(a, p))
	_plugin.connect("consent_failed", func(a, p, why):
		_log("consent failed: %s" % why)
		consent_failed.emit(a, p))
	_plugin.connect("sdk_ready", func(): sdk_ready.emit())
	_plugin.connect("loaded", func(n, t): loaded.emit(n, t))
	_plugin.connect("load_failed", func(n, t, why):
		_log("%s failed to load: %s" % [n, why])
		load_failed.emit(n, t, why))
	_plugin.connect("shown", func(n, t): shown.emit(n, t))
	_plugin.connect("show_failed", func(n, t, why):
		_log("%s failed to show: %s" % [n, why])
		show_failed.emit(n, t, why))
	_plugin.connect("earned", func(n, t): earned.emit(n, t))
	_plugin.connect("closed", func(n, t): closed.emit(n, t))


func _log(text: String) -> void:
	if OS.is_debug_build():
		print("Ads: ", text)


## Time since the phone started, sleep included; changing the phone's clock does not move it.
func now_ms() -> int:
	return int(_plugin.nowMs())


func ask_consent() -> void:
	var debug := OS.is_debug_build()
	_plugin.askConsent(Config.DEBUG_CONSENT_REGION if debug else "", ",".join(Config.CONSENT_TEST_DEVICE_IDS) if debug else "")


func show_privacy() -> void:
	_plugin.showPrivacy()


func start_sdk() -> void:
	_plugin.startSdk(Config.app_id(), Config.MAX_AD_RATING, ",".join(Config.TEST_DEVICE_IDS))


func load_ad(placement: String, unit_id: String, is_rewarded: bool, token: int) -> void:
	_log("request " + placement)
	_plugin.loadAd(placement, unit_id, is_rewarded, token)


func show_ad(placement: String, token: int) -> void:
	_plugin.showAd(placement, token)
