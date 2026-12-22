extends Node
## Music with crossfades and pooled sound effects with distance falloff.

const SFX_NAMES := ["jump", "land", "bounce", "dive", "hit", "grab", "splash", "beep", "go", "qualify", "ding", "eliminated", "victory", "click", "whoosh", "pop", "unlock", "crack", "whistle"]

var streams := {}
var music_streams := {}
var pool: Array[AudioStreamPlayer] = []
var music_a: AudioStreamPlayer
var music_b: AudioStreamPlayer
var current_track := ""
var listener := Vector3.ZERO
var last_play := {}
var music_vol := 0.6
var sfx_vol := 0.8
var menu_vol := 0.8

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in SFX_NAMES:
		var s = load("res://assets/audio/%s.wav" % n)
		if s:
			streams[n] = s
	for t in ["menu", "race", "survival", "final", "results"]:
		var m: AudioStreamWAV = load("res://assets/audio/music_%s.wav" % t)
		if m:
			m = m.duplicate()
			m.loop_mode = AudioStreamWAV.LOOP_FORWARD
			m.loop_begin = 0
			m.loop_end = int(m.get_length() * m.mix_rate)
			music_streams[t] = m
	for i in 14:
		var p := AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)
	music_a = AudioStreamPlayer.new()
	music_b = AudioStreamPlayer.new()
	add_child(music_a)
	add_child(music_b)
	G.settings_changed.connect(_apply)
	_apply()

func _apply() -> void:
	music_vol = float(G.setting("music"))
	sfx_vol = float(G.setting("sfx"))
	menu_vol = float(G.setting("menu_sfx"))
	for m in [music_a, music_b]:
		if m.playing and m.has_meta("active"):
			m.volume_db = _db(music_vol * 0.55)

func _db(v: float) -> float:
	return linear_to_db(maxf(v, 0.0001))

func play_music(track: String) -> void:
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
		tw2.tween_property(new, "volume_db", _db(music_vol * 0.55), 0.6)

func stop_music() -> void:
	current_track = ""
	for m in [music_a, music_b]:
		m.stop()
		m.remove_meta("active")

## Plays a sound; when pos is given, volume falls off with distance from the listener.
func play(name: String, pos = null, vol := 1.0, pitch_var := 0.08) -> void:
	if not streams.has(name):
		return
	var k := vol
	if pos != null:
		var d: float = (pos as Vector3).distance_to(listener)
		k *= clampf(1.0 - d / 38.0, 0.0, 1.0)
		if k < 0.05:
			return
	var loud := menu_vol if name in ["click", "pop", "unlock"] else sfx_vol
	var now := Time.get_ticks_msec()
	if last_play.get(name, -1000) > now - 45:
		return
	last_play[name] = now
	for p in pool:
		if not p.playing:
			p.stream = streams[name]
			p.volume_db = _db(k * loud)
			p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
			p.play()
			return
