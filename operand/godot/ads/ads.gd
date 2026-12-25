## Ads, apart from the game's rules (autoload "Ads"). Off wherever the Android plugin is missing
## (desktop, the editor): then no ad is ever ready and every interstitial is skipped at once.
##
## The game uses:
##   interstitial(placement, first_run, then)            always calls `then`, ad or no ad
##   can_reward(placement, run_id, shop_id)              show the button only when true
##   reward(placement, run_id, shop_id, done)            always calls done(earned)
##   note_round(key) · privacy_needed() · open_privacy() · signal changed
## IDs and limits: ads_config.gd. Requests: ad_slot.gd. Counts: ad_limits.gd.
extends Node

## An ad became ready or stopped being so, or the privacy button's state changed.
signal changed

const Config = preload("res://ads/ads_config.gd")
const Slot = preload("res://ads/ad_slot.gd")
const Limits = preload("res://ads/ad_limits.gd")
const AndroidProvider = preload("res://ads/android_provider.gd")

var provider = null
var slots := {}                 # placement → Slot
var limits = null
var any_loaded := false         # since launch
var show_now := {}              # the ad on screen: slot, token, done, earned, opened, deadline

var _allowed := false           # consent lets us ask for ads
var _privacy := false
var _sdk_asked := false
var _sdk_ready := false
var _consent_failures := 0
var _consent_retry_at := -1
var _tree_was_paused := false
var _next_tick := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	if AndroidProvider.available():
		start(AndroidProvider.new())
		set_process(true)


func start(p, save_path := "user://ads.json") -> void:
	provider = p
	limits = Limits.new()
	limits.path = save_path
	limits.start(provider.now_ms)
	for name in Config.UNIT_IDS:
		if Config.unit_id(name) != "":
			slots[name] = Slot.new(name)
	provider.consent_done.connect(_on_consent)
	provider.consent_failed.connect(_on_consent_failed)
	provider.sdk_ready.connect(_on_sdk_ready)
	provider.loaded.connect(_on_loaded)
	provider.load_failed.connect(_on_load_failed)
	provider.shown.connect(_on_shown)
	provider.show_failed.connect(_on_show_failed)
	provider.earned.connect(_on_earned)
	provider.closed.connect(_on_closed)
	provider.ask_consent()


# ── For the game ────────────────────────────────────────────────────────────────

func note_round(key: String) -> void:
	if limits != null:
		limits.note_round(key)


func can_reward(placement: String, run_id: String, shop_id := "") -> bool:
	return _ready_slot(placement) and limits.rewarded_blocker(placement, run_id, shop_id) == ""


## `done` gets true only when the ad SDK said the reward was earned.
func reward(placement: String, run_id: String, shop_id: String, done: Callable) -> void:
	if not can_reward(placement, run_id, shop_id):
		done.call(false)
		return
	_show(placement, func(earned: bool):
		if earned:
			limits.reward_given(placement, run_id, shop_id)
		done.call(earned))


func interstitial(placement: String, first_run: bool, then: Callable) -> void:
	if not _ready_slot(placement) or limits.interstitial_blocker(placement, first_run) != "":
		then.call()
		return
	_show(placement, func(_earned: bool): then.call())


func showing() -> bool:
	return not show_now.is_empty()


func privacy_needed() -> bool:
	return _privacy


func open_privacy() -> void:
	if provider != null and not showing():
		provider.show_privacy()


# ── Consent, then the SDK, then one request per ad unit ─────────────────────────

func _on_consent(allowed: bool, privacy: bool) -> void:
	_consent_failures = 0
	_consent_retry_at = -1
	_privacy = privacy
	_allowed = allowed
	if allowed and not _sdk_asked:
		_sdk_asked = true
		provider.start_sdk()
	if allowed and _sdk_ready:
		_first_loads()
	changed.emit()


## No connection, usually. Asking again follows the same waits as a failed ad.
func _on_consent_failed(allowed: bool, privacy: bool) -> void:
	var failures := _consent_failures
	_on_consent(allowed, privacy)
	_consent_failures = failures + 1
	if _consent_failures < Config.TRIES_WITHOUT_ANY_AD:
		_consent_retry_at = provider.now_ms() + int(Config.RETRY_WAIT_S[_consent_failures - 1]) * 1000


func _on_sdk_ready() -> void:
	if _sdk_ready:
		return
	_sdk_ready = true
	if _allowed:
		_first_loads()


func _first_loads() -> void:
	for s in slots.values():
		if s.state == Slot.OFF:
			_load(s)


func _load(s) -> void:
	if not _allowed:
		s.state = Slot.OFF         # asked for again if consent comes back
		return
	s.begin_load()
	provider.load_ad(s.placement, Config.unit_id(s.placement), s.rewarded(), s.token)


func _process(_delta: float) -> void:
	# Real time, so the game's speed and pausing change nothing.
	if Time.get_ticks_msec() >= _next_tick:
		_next_tick = Time.get_ticks_msec() + 500
		tick()


func tick() -> void:
	var now: int = provider.now_ms()
	if _consent_retry_at >= 0 and now >= _consent_retry_at:
		_consent_retry_at = -1
		provider.ask_consent()
	for s in slots.values():
		if s.due(now, any_loaded):
			_load(s)
			changed.emit()
	if showing() and show_now["deadline"] >= 0 and now >= show_now["deadline"]:
		if show_now["opened"]:
			_on_closed(show_now["slot"].placement, show_now["token"])
		else:
			_on_show_failed(show_now["slot"].placement, show_now["token"], "never opened")


# ── Answers from the ad SDK ─────────────────────────────────────────────────────

## The slot an answer is for, or null when it is about an ad already given up on.
func _slot(placement: String, token: int, state: int):
	var s = slots.get(placement)
	return s if s != null and s.token == token and s.state == state else null


func _on_loaded(placement: String, token: int) -> void:
	var s = _slot(placement, token, Slot.LOADING)
	if s != null:
		any_loaded = true
		s.on_loaded(provider.now_ms())
		changed.emit()


func _on_load_failed(placement: String, token: int, _why: String) -> void:
	var s = _slot(placement, token, Slot.LOADING)
	if s != null:
		s.on_load_failed(provider.now_ms())


func _on_shown(placement: String, token: int) -> void:
	var s = _slot(placement, token, Slot.SHOWING)
	if s == null or show_now["opened"]:
		return
	show_now["opened"] = true
	show_now["deadline"] = -1
	if s.rewarded():
		limits.rewarded_shown()
	else:
		limits.interstitial_shown()


func _on_earned(placement: String, token: int) -> void:
	if _slot(placement, token, Slot.SHOWING) != null:
		show_now["earned"] = true


func _on_closed(placement: String, token: int) -> void:
	var s = _slot(placement, token, Slot.SHOWING)
	if s == null:
		return
	_on_shown(placement, token)          # in case that message never came
	if s.rewarded():
		limits.rewarded_closed()
	else:
		limits.interstitial_closed()
	_finish(s)


func _on_show_failed(placement: String, token: int, _why: String) -> void:
	var s = _slot(placement, token, Slot.SHOWING)
	if s != null:
		_finish(s)


# ── Showing ─────────────────────────────────────────────────────────────────────

func _ready_slot(placement: String) -> bool:
	return _allowed and not showing() and slots.has(placement) and slots[placement].fresh(provider.now_ms())


func _show(placement: String, done: Callable) -> void:
	var s = slots[placement]
	s.state = Slot.SHOWING
	show_now = {"slot": s, "token": s.token, "done": done, "earned": false, "opened": false,
		"deadline": provider.now_ms() + int(Config.SHOW_TIMEOUT_S * 1000.0)}
	_tree_was_paused = get_tree().paused
	get_tree().paused = true
	Sound.hold(true)
	provider.show_ad(placement, s.token)


## The one way out of an ad: the game goes on, then the next ad is asked for.
func _finish(s) -> void:
	var was := show_now
	show_now = {}
	get_tree().paused = _tree_was_paused
	Sound.hold(false)
	_load(s)
	was["done"].call(was["earned"])
	changed.emit()


## Back in the game while an ad should still be open: its "closed" message may be lost.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and showing() and show_now["opened"]:
		show_now["deadline"] = provider.now_ms() + int(Config.RESUME_TIMEOUT_S * 1000.0)
