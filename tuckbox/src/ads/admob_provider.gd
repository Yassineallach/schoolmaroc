class_name AdmobProvider
extends AdProvider
## Google's ads, through the small Android library in addons/boxwards_ads.

const LIBRARY := "BoxwardsAds"

var _library: Object


static func is_here() -> bool:
	return OS.has_feature("android") and Engine.has_singleton(LIBRARY)


func _init() -> void:
	_library = Engine.get_singleton(LIBRARY)
	for news: Signal in [consented, started, loaded, load_failed, shown, show_failed, earned, closed]:
		_library.connect(news.get_name(), news.emit, CONNECT_DEFERRED)  # they come from other threads


func ask_consent() -> void:
	_library.askConsent(AdConfig.app_id(), AdConfig.TEST_REGION if AdConfig.TEST_ADS else "", ",".join(AdConfig.TEST_DEVICES))


func start() -> void:
	_library.start(AdConfig.app_id(), AdConfig.MAX_RATING, ",".join(AdConfig.TEST_DEVICES))


func load_ad(placement: String) -> void:
	_library.load(placement, AdConfig.unit_id(placement), AdConfig.is_rewarded(placement))


func show_ad(placement: String) -> void:
	_library.show(placement)


func discard(placement: String) -> void:
	_library.discard(placement)


func needs_privacy_button() -> bool:
	return _library.needsPrivacyButton()


func show_privacy() -> void:
	_library.showPrivacy()
