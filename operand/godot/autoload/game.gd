## Global game access: catalog, the current run and saving (docs/02-design.md §14, Save).
## Four files, each written in the background by core/save_store.gd (compressed, temp file
## then rename, newest wins):
##   run.json       the run in progress (removed when it ends)
##   profile.json   stats and Trial results
##   settings.json  options, kept apart so they survive anything that resets the profile
##   meta.json      what has been discovered; entries are only ever added
extends Node

const Run = preload("res://core/run.gd")
const SaveStore = preload("res://core/save_store.gd")
const Achievements = preload("res://core/achievements.gd")
const Unlocks = preload("res://core/unlocks.gd")

## An item was just unlocked (the screen shows a toast).
signal unlocked(id: String)

## An Achievement was just earned (the screen shows a toast).
signal achieved(id: String)
const RUN_PATH := "user://run.json"
const PROFILE_PATH := "user://profile.json"
const SETTINGS_PATH := "user://settings.json"
const META_PATH := "user://meta.json"
const PROFILE_VERSION := 2
## Collection kinds whose items can be discovered.
const DISCOVER_KINDS := ["modifiers", "celestials", "tools", "bosses", "bags", "patterns", "forms", "theorems", "packs", "lemmas", "anomalies"]

var catalog: Dictionary
var run = null
var profile := {"version": PROFILE_VERSION, "runs": 0, "wins": 0, "best_ante": 0, "best_line": 0}
var settings := {}
var meta := {"version": 1, "discovered": {}}
var store = SaveStore.new()
var _meta_dirty := false


## Smallest desktop window: below this the text gets too small to read and taps too fine.
const MIN_WINDOW := Vector2i(960, 540)


func _ready() -> void:
	# Desktop: the window opens maximized (project setting) and cannot shrink below MIN_WINDOW.
	# Phones and tablets always run full screen, so this only applies to PC builds.
	if OS.has_feature("pc") and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_min_size(MIN_WINDOW)
	catalog = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	var p = store.read(PROFILE_PATH)
	if p is Dictionary:
		profile.merge(p, true)
	var st = store.read(SETTINGS_PATH)
	if st is Dictionary:
		settings = st
	var m = store.read(META_PATH)
	if m is Dictionary:
		for kind in m.get("discovered", {}):
			meta["discovered"][kind] = m["discovered"][kind]
	_migrate_profile()


## Older profiles: version 1 kept the settings inside the profile. Move them to their own file.
func _migrate_profile() -> void:
	if int(profile.get("version", 1)) < 2:
		if profile.has("settings") and settings.is_empty():
			settings = profile["settings"]
		profile.erase("settings")
		profile["version"] = 2
		store.put(SETTINGS_PATH, settings)
		store.put(PROFILE_PATH, profile)


## A setting (Settings screens), or `default` when never set.
func setting(key: String, default):
	return settings.get(key, default)


func set_setting(key: String, value) -> void:
	settings[key] = value
	store.put(SETTINGS_PATH, settings)


## Marks an item discovered (seen in a run). Returns true the first time.
func discover(kind: String, id: String) -> bool:
	if id == "":
		return false
	var list: Array = meta["discovered"].get(kind, [])
	if list.has(id):
		return false
	list.append(id)
	meta["discovered"][kind] = list
	_meta_dirty = true
	if run != null:
		run.stats["new_collection"] = int(run.stats.get("new_collection", 0)) + 1   # end screen row
	return true


func is_discovered(kind: String, id: String) -> bool:
	return meta["discovered"].get(kind, []).has(id)


## Everything the current run has shown the player: its Rule Variant, this Ante's Boss, the
## Relics and Upgrades owned or on sale, and the Patterns and Forms it has played.
func _note_discoveries() -> void:
	if run == null:
		return
	discover("bags", run.bag_id)
	discover("bosses", run.boss_id)
	for m in run.modifiers:
		discover("modifiers", m.id)
	for c in run.consumables:
		discover({"tool": "tools", "anomaly": "anomalies"}.get(c["kind"], "celestials"), c["id"])
	for l in run.lemmas + run.blind_lemmas:
		discover("lemmas", l["id"])
	for it in run.shop.get("items", []):
		if it["kind"] == "cell":
			continue
		discover({"modifier": "modifiers", "tool": "tools", "anomaly": "anomalies"}.get(it["kind"], "celestials"), it["id"])
	for k in run.stats:
		if str(k).begins_with("played_"):
			discover("patterns", str(k).trim_prefix("played_"))
	for f in run.stats.get("forms_played", []):
		discover("forms", f)
	for t in run.theorems:
		discover("theorems", t)
	if not run.shop.get("theorem", {}).is_empty():
		discover("theorems", run.shop["theorem"]["id"])
	for pk in run.shop.get("packs", []):
		discover("packs", pk["id"])


func new_run(bag_id: String, seed := "", rigor := 1) -> void:
	_bank_replaced()
	var chosen := seed != ""
	if seed == "":
		seed = _random_seed()
	run = Run.new_run(catalog, seed, bag_id, clampi(rigor, 1, rigor_unlocked()))
	run.seeded = chosen        # the player typed the seed (Options then shows it, as the reference does)
	run.locked = locked_ids()
	profile["runs"] += 1
	save()


## A saved run replaced from the main menu: what was done in it still counts for the career, the
## Stats screen and unlocks.
func _bank_replaced() -> void:
	if run != null or not has_saved_run():
		return
	var d = store.read(RUN_PATH)
	if d is Dictionary and int(d.get("version", 0)) == 2:
		run = Run.from_dict(catalog, d)
		finish_run(true)
	run = null


## The highest Rigor the player may choose (wins unlock the next level).
func rigor_unlocked() -> int:
	return int(profile.get("rigor_unlocked", 1))


## A Trial: a normal run with the Trial's fixed rules applied from the start.
func new_trial(trial_id: String, seed := "") -> bool:
	if seed == "":
		seed = _random_seed()
	var r = Run.new_run(catalog, seed, "draft")
	r.locked = locked_ids()
	if not r.apply_trial(trial_id).get("ok", false):
		return false
	_bank_replaced()
	run = r
	profile["runs"] += 1
	save()
	return true


## Trials beaten (Ante 8 Boss reached and won), by id.
func trial_won(trial_id: String) -> bool:
	return profile.get("trials_won", []).has(trial_id)


func has_saved_run() -> bool:
	return store.exists(RUN_PATH)


func load_run() -> bool:
	var d = store.read(RUN_PATH)
	if not (d is Dictionary) or int(d.get("version", 0)) != 2:
		return false
	run = Run.from_dict(catalog, d)
	profile["continued"] = true      # unlocks Retrospect
	return true


## Queues the run, profile and (when something new was seen) discoveries for writing.
func save() -> void:
	_note_discoveries()
	_check_achievements()
	_check_unlocks()
	if run and run.phase not in ["lost", "won"]:
		store.put(RUN_PATH, run.to_dict())
	store.put(PROFILE_PATH, profile)
	if _meta_dirty:
		_meta_dirty = false
		store.put(META_PATH, meta)


## Items still locked for this player.
func locked_ids() -> Array:
	var have: Array = profile.get("unlocked", [])
	return Unlocks.LOCKED.keys().filter(func(id): return not have.has(id))


func unlock_ctx() -> Dictionary:
	return {"career": Unlocks.career(profile, run), "profile": profile, "discovered": meta.get("discovered", {}), "run": run}


## Opens every item whose condition is now met, and announces each. The run in progress keeps
## its own locked list (what it may offer) up to date too.
func _check_unlocks() -> void:
	if run and run.money >= 400:
		profile["had_400"] = true
	var have: Array = profile.get("unlocked", [])
	var new_ids: Array = Unlocks.check(have, unlock_ctx())
	if new_ids.is_empty():
		return
	for id in new_ids:
		have.append(id)
	profile["unlocked"] = have
	if run:
		run.locked = run.locked.filter(func(id): return not have.has(id))
	for id in new_ids:
		unlocked.emit(id)


## Adds newly earned Achievements to the profile and announces each.
func _check_achievements() -> void:
	var new_ids: Array = Achievements.check(profile, meta.get("discovered", {}), run, catalog)
	if new_ids.is_empty():
		return
	var have: Array = profile.get("achievements", [])
	for id in new_ids:
		have.append(id)
	profile["achievements"] = have
	for id in new_ids:
		achieved.emit(id)


## Called when a run ends: record stats and delete the run save.
func finish_run(replaced := false) -> void:
	if run:
		profile["best_ante"] = max(profile["best_ante"], run.ante)
		profile["best_line"] = max(profile["best_line"], run.stats["best_line"])
		# Stats screen rows, as the reference's high scores: furthest round, most money, win
		# streak, Pattern plays and item usage across runs.
		profile["furthest_round"] = maxi(int(profile.get("furthest_round", 0)), int(run.stats.get("rounds", 0)))
		profile["most_money"] = maxi(int(profile.get("most_money", 0)), maxi(int(run.stats.get("max_money", 0)), run.money))
		# A won run can go on in Endless mode and end a second time: its win counts once, and
		# only the plays and uses since the win are added.
		var won_now: bool = run.won and not run.stats.get("win_counted", false)
		if won_now:
			run.stats["win_counted"] = true
			profile["win_streak"] = int(profile.get("win_streak", 0)) + 1
		elif not run.won and not replaced:
			profile["win_streak"] = 0
		profile["best_streak"] = maxi(int(profile.get("best_streak", 0)), int(profile.get("win_streak", 0)))
		var plays: Dictionary = profile.get("pattern_plays", {})
		var banked: Dictionary = run.stats.get("banked", {})
		for e in catalog["patterns"]:
			var key: String = "played_" + e["id"]
			var n := int(run.stats.get(key, 0)) - int(banked.get(key, 0))
			banked[key] = int(run.stats.get(key, 0))
			if n > 0:
				plays[e["id"]] = int(plays.get(e["id"], 0)) + n
		profile["pattern_plays"] = plays
		var usage: Dictionary = profile.get("usage", {})
		var used: Dictionary = run.stats.get("used", {})
		for id in used:
			usage[id] = int(usage.get(id, 0)) + int(used[id]) - int(banked.get("used_" + id, 0))
			banked["used_" + id] = int(used[id])
		run.stats["banked"] = banked
		profile["usage"] = usage
		if won_now:
			profile["wins"] += 1
			# Winning at your highest Rigor unlocks the next one.
			if run.trial_id == "" and run.rigor >= rigor_unlocked():
				profile["rigor_unlocked"] = mini(run.rigor + 1, Run.MAX_RIGOR)
			if run.trial_id != "":
				var tw: Array = profile.get("trials_won", [])
				if not tw.has(run.trial_id):
					tw.append(run.trial_id)
				profile["trials_won"] = tw
	_note_discoveries()
	Achievements.record(profile, run)
	Unlocks.fold(profile, run)
	_check_achievements()
	_check_unlocks()
	store.remove(RUN_PATH)      # also drops a run save still in the queue
	store.put(PROFILE_PATH, profile)
	store.put(META_PATH, meta)


## What finish_run() is about to change, taken before a loss is recorded.
func loss_snapshot() -> Dictionary:
	return {"profile": profile.duplicate(true), "stats": run.stats.duplicate(true)}


## Takes back a recorded loss: the player continues the run. Anything the loss unlocked stays.
func undo_loss(before: Dictionary) -> void:
	var now := profile
	profile = before["profile"]
	for key in ["unlocked", "achievements"]:
		if now.has(key):
			profile[key] = now[key]
	run.stats = before["stats"]


## A typed or pasted seed: capital letters and digits only, at most 16 ("" means random).
static func normalize_seed(text: String) -> String:
	var out := ""
	for ch in text.to_upper():
		if (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9"):
			out += ch
	return out.left(16)


func _random_seed() -> String:
	const CHARS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
	var r := RandomNumberGenerator.new()
	r.randomize()
	var s := ""
	for i in 8:
		s += CHARS[r.randi_range(0, CHARS.length() - 1)]
	return s


## Android: save when the app goes to the background, and write it out at once (the system may
## stop the app without warning). On quit, finish the writes and stop the worker.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		save()
		store.flush()
	elif what == NOTIFICATION_PREDELETE or what == NOTIFICATION_EXIT_TREE:
		_note_discoveries()
		if _meta_dirty:
			_meta_dirty = false
			store.put(META_PATH, meta)
		store.close()


## Catalog entry by kind and id ({} if unknown); usable without a run (menu screens).
func run_entry(kind: String, id: String) -> Dictionary:
	for e in catalog.get(kind, []):
		if e["id"] == id:
			return e
	return {}
