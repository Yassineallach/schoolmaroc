## Sound manager (docs/02-design.md §13, Sound). Every sound lives in res://sounds/ and is loaded
## once at start, so the first play never stalls.
##
## - Effects: play(code, pitch, volume). Each code keeps a small pool of players. A free
##   player is reused; when all are busy a new one is added (up to MAX_VOICES), and spare
##   idle players are released again after a few seconds.
## - Music: every music_* track plays at once, in sync (same tempo and length). Only the
##   desired track is audible; the others fade toward silence at FADE_RATE, so a change of
##   screen crossfades on the beat. music_pitch bends all tracks together.
## - Ambient: ambient_* loops whose volume and pitch the game sets each frame (0 stops it).
## - Variants: numbered files (sfx_button1, sfx_button2, ...) form a group; play("button")
##   picks one at random, so a sound repeated quickly never sounds stamped.
## - Score fire: set_score_fire(intensity) layers three fire loops and an upper organ choir
##   as one line's score climbs past the requirement.
## - Music that stops on its own (the system took the audio away, a driver hiccup) is noticed
##   on the next update and all tracks restart together, still in sync.
## - Volumes: master, music and effects from the settings (0–100), read on every update.
extends Node

const DIR := "res://sounds/"
const MAX_VOICES := 6
const FADE_RATE := 3.0          # music crossfade, per second (one-pole filter toward the target)
const PITCH_RATE := 1.0         # music pitch bends more slowly (a lost run drags the music down)
const AMBIENT_RATE := 1.0       # ambient loops swell and settle slowly
const MUSIC_BASE_VOLUME := 0.6
const RELEASE_AFTER := 4.0      # seconds between releases of spare players

var streams := {}               # code → AudioStream
var variants := {}              # group code (e.g. "sfx_button") → its numbered codes
var pools := {}                 # code → Array[AudioStreamPlayer]
var music := {}                 # code → {"player", "level"}
var ambient := {}               # code → {"player", "vol", "per"}
var desired_track := ""
var music_pitch := 1.0
var _pitch_now := 1.0
var _release_timer := 0.0
var _volumes := {"master": 100.0, "music": 100.0, "sfx": 100.0}
var _started := false
var restarts := 0               # times the music had stopped and was restarted


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for file: String in _sound_files():
		var code := file.get_basename()
		var s = load(DIR + file)
		if s == null:
			continue
		streams[code] = s
		if code.begins_with("music_") or code.begins_with("ambient_"):
			if "loop" in s:
				s.loop = true
	_group_variants()
	read_settings()
	_warm_up()


## Plays every effect once at silence and stops it, so the first real play has nothing left to
## prepare (no stall on a tap).
func _warm_up() -> void:
	for code in streams:
		if not code.begins_with("sfx_"):
			continue
		var p := _free_player(code)
		p.volume_db = -80.0
		p.play()
		p.stop()


## Numbered codes with no unnumbered file of their own form a variant group.
func _group_variants() -> void:
	variants = {}
	var re := RegEx.create_from_string("^(.*\\D)(\\d+)$")
	for code in streams:
		var m := re.search(code)
		if m and not streams.has(m.get_string(1)):
			var stem := m.get_string(1)
			if not variants.has(stem):
				variants[stem] = []
			variants[stem].append(code)
	for stem in variants:
		variants[stem].sort()


## Files under res://sounds/ (works in exports, where only remapped .import files exist).
func _sound_files() -> Array:
	var out := []
	for f in ResourceLoader.list_directory(DIR):
		if f.get_extension() in ["wav", "ogg"]:
			out.append(f)
	out.sort()
	return out


## Volume settings (0–100) from the profile.
func read_settings() -> void:
	var game := get_node_or_null("/root/Game") if is_inside_tree() else null
	var st: Dictionary = game.settings if game else {}
	for k in _volumes:
		_volumes[k] = float(st.get("vol_" + k, 100 if k != "music" else 70))


## Sets a volume (0–100) for this session only; the settings screen saves it on release.
func set_volume(kind: String, v: float) -> void:
	if _volumes.has(kind):
		_volumes[kind] = clampf(v, 0.0, 100.0)
	if sfx_gain() <= 0.0:
		_stop_effects()   # muted: a long effect already playing stops too


func _stop_effects() -> void:
	for code in pools:
		for p in pools[code]:
			p.stop()


func volume(kind: String) -> float:
	return _volumes.get(kind, 100.0)


## Linear gain for an effect at the current settings (0 when muted).
func sfx_gain(vol := 1.0) -> float:
	return vol * _volumes["master"] / 100.0 * _volumes["sfx"] / 100.0


func music_gain(level: float) -> float:
	return level * MUSIC_BASE_VOLUME * _volumes["master"] / 100.0 * _volumes["music"] / 100.0


# ── Effects ───────────────────────────────────────────────────────────────────

## Plays an effect. Returns the player used, or null when muted or the code is unknown.
func play(code: String, pitch := 1.0, vol := 1.0) -> AudioStreamPlayer:
	if not code.begins_with("sfx_"):
		code = "sfx_" + code
	if not streams.has(code) and variants.has(code):
		var group: Array = variants[code]
		code = group[randi() % group.size()]
	var gain := sfx_gain(vol)
	if gain <= 0.0 or not streams.has(code):
		return null
	var p := _free_player(code)
	if p == null:
		return null
	p.pitch_scale = clampf(pitch, 0.1, 4.0)
	p.volume_db = linear_to_db(gain)
	p.play()
	return p


func _free_player(code: String) -> AudioStreamPlayer:
	if not pools.has(code):
		pools[code] = []
	var pool: Array = pools[code]
	for p in pool:
		if not p.playing:
			return p
	if pool.size() >= MAX_VOICES:
		# Steal the oldest voice rather than pile up more than the ear can follow.
		var oldest: AudioStreamPlayer = pool.pop_front()
		pool.append(oldest)
		return oldest
	var p := _new_player(streams[code])
	pool.append(p)
	return p


func _new_player(stream: AudioStream) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	add_child(p)
	return p


## Stops every effect, track and ambient loop.
func stop_all() -> void:
	for code in pools:
		for p in pools[code]:
			p.stop()
	for code in music:
		music[code]["player"].stop()
	for code in ambient:
		ambient[code]["player"].stop()
	_started = false


# ── Music ─────────────────────────────────────────────────────────────────────

## Chooses the audible track (e.g. "music_shop"); "" fades all music out.
func set_music(track: String, pitch := 1.0) -> void:
	desired_track = track
	music_pitch = pitch
	if not _started:
		_start_music()


## Starts every track together from the top, at silence except the desired one.
func _start_music() -> void:
	_started = true
	for code in streams:
		if not code.begins_with("music_"):
			continue
		if not music.has(code):
			music[code] = {"player": _new_player(streams[code]), "level": 0.0}
		var m: Dictionary = music[code]
		m["level"] = 1.0 if code == desired_track else 0.0
		m["player"].volume_db = linear_to_db(maxf(music_gain(m["level"]), 0.00001))
		m["player"].play()


## Sets an ambient loop's volume (0–1) and pitch; 0 lets it fade out and stop.
func set_ambient(code: String, vol: float, pitch := 1.0) -> void:
	if not streams.has(code):
		return
	if not ambient.has(code):
		ambient[code] = {"player": _new_player(streams[code]), "vol": 0.0, "level": 0.0, "per": 1.0}
	ambient[code]["vol"] = vol
	ambient[code]["per"] = pitch


## Volumes (0–1) of fire 1 (smoulder), fire 2 (crackle), fire 3 (blaze) and the upper organ
## choir for a score_intensity (0–0.4): each layer fades in over its own stretch.
static func fire_levels(intensity: float) -> Array:
	var i := intensity
	return [
		clampf(i / 0.05, 0.0, 1.0) * 0.7,
		clampf((i - 0.12) / 0.08, 0.0, 1.0) * 0.6,
		clampf((i - 0.25) / 0.1, 0.0, 1.0) * 0.8,
		clampf((i - 0.2) / 0.15, 0.0, 1.0) * 0.6,
	]


## Layers the fire loops and the choir for a line's score (0 fades them all out).
func set_score_fire(intensity: float) -> void:
	var lv := fire_levels(intensity)
	set_ambient("ambient_fire1", lv[0], 1.0)
	set_ambient("ambient_fire2", lv[1], 1.0)
	set_ambient("ambient_fire3", lv[2], 1.0)
	set_ambient("ambient_organ2", lv[3], 1.0)


func _process(dt: float) -> void:
	step(dt)


## One update: crossfade music and ambient toward their targets, release spare players.
func step(dt: float) -> void:
	var lead = music[desired_track]["player"] if music.has(desired_track) else null
	if _started and lead != null and not lead.playing and not lead.stream_paused:
		restarts += 1
		_start_music()   # all tracks again, from the top, together
	var k := clampf(dt * FADE_RATE, 0.0, 1.0)
	_pitch_now = lerpf(_pitch_now, music_pitch, clampf(dt * PITCH_RATE, 0.0, 1.0))
	var ka := clampf(dt * AMBIENT_RATE, 0.0, 1.0)
	for code in music:
		var m: Dictionary = music[code]
		var target := 1.0 if code == desired_track else 0.0
		m["level"] = lerpf(m["level"], target, k)
		var p: AudioStreamPlayer = m["player"]
		p.volume_db = linear_to_db(maxf(music_gain(m["level"]), 0.00001))
		p.pitch_scale = maxf(_pitch_now, 0.1)
	for code in ambient:
		var a: Dictionary = ambient[code]
		a["level"] = lerpf(a["level"], a["vol"], ka)
		var p: AudioStreamPlayer = a["player"]
		var gain := sfx_gain(a["level"])
		if gain < 0.001:
			if p.playing and a["vol"] <= 0.0:
				p.stop()
			continue
		p.volume_db = linear_to_db(gain)
		p.pitch_scale = maxf(a["per"], 0.1)
		if not p.playing:
			p.play()
	_release_timer += dt
	if _release_timer >= RELEASE_AFTER:
		_release_timer = 0.0
		release_idle()


## Frees idle effect players beyond the first of each pool.
func release_idle() -> void:
	for code in pools:
		var pool: Array = pools[code]
		var i := 1
		while i < pool.size():
			if not pool[i].playing:
				pool[i].queue_free()
				pool.remove_at(i)
			else:
				i += 1


## Pause all audio while the app is in the background (Android).
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_app_paused = true
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_app_paused = false
	else:
		return
	_pause_streams()


var _app_paused := false
var _held := false


## Silence while an ad is open; everything goes on from where it was afterwards.
func hold(on: bool) -> void:
	_held = on
	_pause_streams()


func _pause_streams() -> void:
	for p in get_children():
		p.stream_paused = _app_paused or _held


## How loud the score swell is for a line worth `earned` against a requirement: silent until
## the line alone beats the requirement, then rising with the logarithm (base 5), capped at 0.4.
static func score_intensity(earned: float, required: float) -> float:
	if required <= 0.0 or earned <= 0.0:
		return 0.0
	return clampf(0.1 * log(earned / (required + 1.0)) / log(5.0), 0.0, 0.4)
