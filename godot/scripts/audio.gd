extends Node
## Music with crossfades, sound effects with several takes and a place in the stereo picture,
## character voices and the crowd.

## Sound name -> number of takes (files name_0.wav, name_1.wav ...; 1 = name.wav).
const SFX := {
	"jump": 3, "land": 3, "hit": 3, "bump": 3, "crack": 3, "step": 4, "bounce": 2, "dive": 2, "splash": 2, "cheer": 2,
	"v_jump": 3, "v_hit": 3, "v_fall": 3, "v_yay": 3,
	"grab": 1, "climb": 1, "slide": 1, "door": 1, "thud": 1, "beep": 1, "go": 1, "qualify": 1, "ding": 1, "star": 1, "eliminated": 1,
	"victory": 1, "click": 1, "tick": 1, "pop": 1, "whoosh": 1, "swish": 1, "stamp": 1, "unlock": 1, "whistle": 1, "aww": 1, "ooh": 1,
	"quack": 3, "horn": 1, "toll": 1,
	"flap": 1, "bonk": 2, "growl": 1, "drum_low": 1, "drum_high": 1, "drum_hat": 1, "miss": 1, "clam": 1, "snap": 1, "throw": 1, "splat": 2, "chime": 1,
	"step_wood": 4, "step_snow": 4, "cloud": 2,
	"boom": 2, "pump": 3, "whale": 2, "freeze": 1, "doorbell": 1, "conch": 1, "wave": 1,
	"scratch": 1, "hop_on": 2, "paper": 3, "burst": 2, "sweet": 2, "dig": 2, "whistle_m": 2, "kettle": 1, "pour": 1, "steam": 1, "sizzle": 2, "clap": 2, "help": 1, "rankup": 1, "rankdown": 1, "league_star": 1}
const TRACKS := ["menu", "race", "bounce", "survival", "final", "results", "race_fair", "play_fair", "race_alps", "play_alps"]
const MENU_SOUNDS := ["click", "tick", "pop", "unlock", "swish"]
## Sounds that many racers make at once wait this long (ms) before they play again.
const REST := {"step": 70, "step_wood": 70, "step_snow": 70, "cloud": 60, "v_jump": 160, "v_hit": 140, "v_fall": 260, "v_yay": 120, "bump": 90, "crack": 60, "land": 60, "jump": 60, "cheer": 700, "aww": 900, "ooh": 900, "quack": 110, "flap": 120, "bonk": 60, "splat": 60, "throw": 60, "chime": 50, "boom": 60, "pump": 40, "doorbell": 80, "hop_on": 50, "paper": 60, "sweet": 45, "dig": 90, "whistle_m": 160, "sizzle": 70}
const HEAR := 38.0

var streams := {}
var music_streams := {}
var pool: Array[AudioStreamPlayer3D] = []
var flat_pool: Array[AudioStreamPlayer] = []
var music_a: AudioStreamPlayer
var music_b: AudioStreamPlayer
var crowd: AudioStreamPlayer
var crowd_level := 0.0
var crowd_now := 0.0
var current_track := ""
var listener := Vector3.ZERO
var last_play := {}
var last_take := {}
var music_vol := 0.6
var sfx_vol := 0.8
var menu_vol := 0.8
var muffle: AudioEffectLowPassFilter
var muffled := 0.0
var want_muffled := false
var tempo := 1.0
var want_tempo := 1.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	AudioServer.add_bus(1)
	AudioServer.set_bus_name(1, "Music")
	AudioServer.set_bus_send(1, "Master")
	muffle = AudioEffectLowPassFilter.new()
	muffle.cutoff_hz = 20000.0
	AudioServer.add_bus_effect(1, muffle)
	AudioServer.set_bus_effect_enabled(1, 0, false)
	# many sounds at the same moment stay below full scale
	var lim := AudioEffectHardLimiter.new()
	lim.ceiling_db = -0.5
	AudioServer.add_bus_effect(0, lim)
	for n in SFX:
		var takes := []
		for i in SFX[n]:
			var s = load("res://assets/audio/%s.wav" % (n if SFX[n] == 1 else "%s_%d" % [n, i]))
			if s:
				takes.append(s)
		if not takes.is_empty():
			streams[n] = takes
	for t in TRACKS + ["crowd"]:
		var m: AudioStreamOggVorbis = load("res://assets/audio/music_%s.ogg" % t)
		if m:
			m.loop = true
			music_streams[t] = m
	for i in 16:
		var p := AudioStreamPlayer3D.new()
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED     # loudness is worked out in play()
		p.panning_strength = 0.8
		p.max_polyphony = 1
		add_child(p)
		pool.append(p)
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		flat_pool.append(p)
	music_a = AudioStreamPlayer.new()
	music_b = AudioStreamPlayer.new()
	for m in [music_a, music_b]:
		m.bus = "Music"
		add_child(m)
	crowd = AudioStreamPlayer.new()
	crowd.stream = music_streams.get("crowd")
	crowd.volume_db = -80.0
	add_child(crowd)
	G.settings_changed.connect(_apply)
	_apply()

func _apply() -> void:
	music_vol = float(G.setting("music"))
	sfx_vol = float(G.setting("sfx"))
	menu_vol = float(G.setting("menu_sfx"))
	for m in [music_a, music_b]:
		if m.playing and m.has_meta("active"):
			m.volume_db = _db(music_vol * 0.8)

func _db(v: float) -> float:
	return linear_to_db(maxf(v, 0.0001))

func _process(dt: float) -> void:
	var real := dt / maxf(Engine.time_scale, 0.01)
	# paused or knocked out: the music sounds like it comes from the next room
	var goal := 1.0 if want_muffled or get_tree().paused else 0.0
	if muffled != goal:
		muffled = move_toward(muffled, goal, real * 5.0)
		AudioServer.set_bus_effect_enabled(1, 0, muffled > 0.01)
		muffle.cutoff_hz = lerpf(9000.0, 620.0, muffled)
	if tempo != want_tempo:
		tempo = move_toward(tempo, want_tempo, real * 0.25)
		for m in [music_a, music_b]:
			m.pitch_scale = tempo
	var c := crowd_level * sfx_vol
	if crowd_now != c:
		crowd_now = move_toward(crowd_now, c, real * 0.7)
		crowd.volume_db = _db(crowd_now)
		if crowd_now > 0.001 and not crowd.playing and crowd.stream:
			crowd.play(randf() * 6.0)
		elif crowd_now <= 0.001 and crowd.playing:
			crowd.stop()

## Every world has its own race and its own arena music; the final sounds the same everywhere.
func world_music(track: String) -> String:
	var own := ("race_" if track == "race" else "play_") + Mats.world
	return own if track in ["race", "bounce", "survival"] and music_streams.has(own) else track

func play_music(track: String) -> void:
	hurry(false)
	want_muffled = false
	halt(false)
	if track == current_track:
		return
	current_track = track
	var old := music_a if music_a.has_meta("active") else music_b
	var new := music_b if old == music_a else music_a
	old.remove_meta("active")
	new.set_meta("active", true)
	if old.playing:
		var tw := create_tween()
		tw.tween_property(old, "volume_db", -60.0, 0.6)
		tw.tween_callback(old.stop)
	if music_streams.has(track):
		new.stream = music_streams[track]
		new.volume_db = -40.0
		new.play()
		var tw2 := create_tween()
		tw2.tween_property(new, "volume_db", _db(music_vol * 0.8), 0.5)

func stop_music() -> void:
	current_track = ""
	halt(false)
	for m in [music_a, music_b]:
		m.stop()
		m.remove_meta("active")

## Stops the music dead and lets it go on from the same place, for rounds that play with it.
func halt(on: bool) -> void:
	for m in [music_a, music_b]:
		m.stream_paused = on

## The last seconds of a round: the music speeds up a little.
func hurry(on: bool) -> void:
	want_tempo = 1.09 if on else 1.0

func set_crowd(level: float) -> void:
	crowd_level = level

## Plays a sound; when pos is given it gets quieter with distance and comes from the right side.
func play(name: String, pos = null, vol := 1.0, pitch_var := 0.06, pitch := 1.0) -> void:
	if not streams.has(name):
		return
	var k := vol
	if pos != null:
		var d: float = (pos as Vector3).distance_to(listener)
		var near := clampf(1.0 - d / HEAR, 0.0, 1.0)
		k *= near * near if d > 6.0 else near
		if k < 0.04:
			return
	var now := Time.get_ticks_msec()
	if last_play.get(name, -5000) > now - int(REST.get(name, 45)):
		return
	last_play[name] = now
	var takes: Array = streams[name]
	var i := 0
	if takes.size() > 1:
		i = (int(last_take.get(name, 0)) + randi_range(1, takes.size() - 1)) % takes.size()     # never the same take twice
		last_take[name] = i
	var db := _db(k * (menu_vol if MENU_SOUNDS.has(name) else sfx_vol))
	var ps := pitch * (1.0 + randf_range(-pitch_var, pitch_var))
	if pos == null or (pos as Vector3).distance_to(listener) < 1.5:
		for p in flat_pool:
			if not p.playing:
				p.stream = takes[i]
				p.volume_db = db
				p.pitch_scale = ps
				p.play()
				return
	else:
		for p in pool:
			if not p.playing:
				p.stream = takes[i]
				p.global_position = pos
				p.volume_db = db
				p.pitch_scale = ps
				p.play()
				return

## A character's voice. Everybody has their own pitch.
func voice(kind: String, c: Node3D, vol := 0.6) -> void:
	play("v_" + kind, c.global_position, vol, 0.05, float(c.voice_pitch))
