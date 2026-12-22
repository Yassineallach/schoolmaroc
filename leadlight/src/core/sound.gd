extends Node
## Plays short sounds and the music loop at the volumes chosen in settings.

const NAMES: Array[String] = ["cut", "join", "paint", "note", "tap", "deny", "solve", "bridge", "step",
	"bell", "wrong", "unroll", "roll_up", "set", "window1", "window2", "window3", "mist"]
const VOICES := 14  # a pane of many pieces rings a bell for each
const BREATH := 0.3  # seconds the music holds back as a pane is solved

var _streams := {}
var _voices: Array[AudioStreamPlayer] = []
var _music: AudioStreamPlayer
var _air: AudioStreamPlayer
var _outside := true
var _next := 0
var _last := {}
var _breath: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in NAMES:
		for ending in ["wav", "ogg"]:
			var file := "res://assets/audio/%s.%s" % [n, ending]
			if ResourceLoader.exists(file):
				_streams[n] = load(file)
	for i in VOICES:
		var v := AudioStreamPlayer.new()
		add_child(v)
		_voices.append(v)
	_music = _loop("music")
	_air = _loop("air")
	Save.settings_changed.connect(_apply)
	_apply()


func _loop(file: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	add_child(p)
	p.stream = load("res://assets/audio/%s.ogg" % file)
	p.stream.loop = true
	p.play()
	return p


func _apply() -> void:
	for pair: Array in [[_music, Save.settings.music * 0.7], [_air, Save.settings.ambience if _outside else 0.0]]:
		pair[0].volume_db = linear_to_db(maxf(pair[1], 0.0001))
		pair[0].stream_paused = pair[1] < 0.01


## The wind belongs to the islands and stops indoors.
func outside(on: bool) -> void:
	_outside = on
	_apply()


## Repeats of one sound within 40 ms are dropped, so a fast stroke stays quiet.
func play(sound: String, pitch := 1.0) -> void:
	var now := Time.get_ticks_msec()
	if not _streams.has(sound) or Save.settings.sounds < 0.01 or now - _last.get(sound, -100) < 40:
		return
	_last[sound] = now
	_voice(sound, pitch * randf_range(0.97, 1.03))


## A bell so many semitones above D, in tune and never dropped.
func ring(semitones: int) -> void:
	if Save.settings.sounds >= 0.01:
		_voice("bell", pow(2.0, semitones / 12.0))


## A chord in tune with the music, which steps back for as long as it sounds.
func chord(sound: String) -> void:
	if Save.settings.sounds >= 0.01:
		_voice(sound, 1.0)
		hush(3.0)


func _voice(sound: String, pitch: float) -> void:
	var v := _voices[_next]
	_next = (_next + 1) % _voices.size()
	v.stream = _streams[sound]
	v.volume_db = linear_to_db(Save.settings.sounds)
	v.pitch_scale = pitch
	v.play()


## The music drops by half for a moment.
func hush(secs := BREATH) -> void:
	if _breath:
		_breath.kill()
	_music.volume_db = _music_db() - 6
	_breath = create_tween()
	_breath.tween_interval(secs)
	_breath.tween_method(func(k: float) -> void: _music.volume_db = _music_db() - 6 * (1 - k), 0.0, 1.0, 0.4)


func _music_db() -> float:
	return linear_to_db(maxf(Save.settings.music * 0.7, 0.0001))


## A light tick comes at most once every 40 ms, so a fast stroke does not rattle.
func buzz(ms := 12) -> void:
	var now := Time.get_ticks_msec()
	if ms < 20 and now - _last.get("buzz", -100) < 40:
		return
	_last["buzz"] = now
	if Save.settings.vibration:
		Input.vibrate_handheld(ms)


func _notification(what: int) -> void:
	if _air == null:
		return
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_music.stream_paused = true
		_air.stream_paused = true
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_apply()
