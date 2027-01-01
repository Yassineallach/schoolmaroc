extends Node
## Plays short sounds and the music of each chapter at the volumes chosen in settings.

const NAMES: Array[String] = ["cut", "join", "paint", "note", "tap", "deny", "solve", "bridge", "step",
	"bell", "wrong", "unroll", "roll_up", "set", "window1", "window2", "window3", "mist",
	"clink", "seal", "lay", "solder", "leap", "ferry", "go", "shut", "fit", "found", "gate", "swoop",
	"grass1", "grass2", "grass3", "stone1", "stone2", "stone3", "wood1", "wood2", "wood3", "snow1", "snow2", "snow3"]
const VOICES := 20  # a pane of many pieces rings a bell for each
const SCALE: Array[int] = [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24]  # semitones above D that fit every track
const BREATH := 0.3  # seconds the music holds back as a pane is solved
const TURN := 4.0  # seconds from one track to the next

var _streams := {}
var _voices: Array[AudioStreamPlayer] = []
var _music: AudioStreamPlayer  # null until the first chapter is known
var _old: AudioStreamPlayer  # the track that is fading out, or null
var _chapter := -1
var _places := {}  # chapter -> seconds into its track
var _rise := 1.0
var _dip := 0.0  # dB
var _turn: Tween
var _air: AudioStreamPlayer
var _outside := true
var _next := 0
var _last := {}
var _foot := 0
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
	var air: float = Save.settings.ambience if _outside else 0.0
	_air.volume_db = linear_to_db(maxf(air, 0.0001))
	_air.stream_paused = air < 0.01
	if _music:
		_level()
		_music.stream_paused = Save.settings.music < 0.01
		if _music.stream_paused:
			_drop_old()


func _level() -> void:
	_music.volume_db = linear_to_db(maxf(Save.settings.music * 0.7 * _rise, 0.0001)) - _dip


## Each chapter has a track, which goes on from where it was left.
func chapter(c: int) -> void:
	if c == _chapter:
		return
	_drop_old()
	if _music:
		_places[_chapter] = _music.get_playback_position()
		_old = _music
	_chapter = c
	_music = _loop("music%d" % (c + 1))
	_music.seek(_places.get(c, 0.0))
	_rise = 0.0 if _old else 1.0
	_apply()
	if _old == null:
		return
	var from := db_to_linear(_old.volume_db)
	_turn = create_tween()
	_turn.tween_method(func(k: float) -> void:
		_rise = sin(k * PI / 2)
		_level()
		_old.volume_db = linear_to_db(maxf(from * cos(k * PI / 2), 0.0001)), 0.0, 1.0, TURN)
	_turn.tween_callback(_drop_old)


func _drop_old() -> void:
	if _turn:
		_turn.kill()
		_turn = null
	if _old:
		_old.queue_free()
		_old = null
	_rise = 1.0


## The wind belongs to the islands and stops indoors.
func outside(on: bool) -> void:
	_outside = on
	_apply()


## Repeats of one sound within 40 ms are dropped, so a fast stroke stays quiet.
func play(sound: String, pitch := 1.0, db := 0.0) -> void:
	var now := Time.get_ticks_msec()
	if not _streams.has(sound) or Save.settings.sounds < 0.01 or now - _last.get(sound, -100) < 40:
		return
	_last[sound] = now
	_voice(sound, pitch * randf_range(0.97, 1.03), db)


## A bell so many semitones above D, in tune and never dropped.
func ring(semitones: int) -> void:
	if Save.settings.sounds >= 0.01:
		_voice("bell", pow(2.0, semitones / 12.0))


## A small glass that is struck, on one step after another of a scale.
func clink(step: int, db := 0.0) -> void:
	if Save.settings.sounds >= 0.01:
		_voice("clink", pow(2.0, SCALE[clampi(step, 0, SCALE.size() - 1)] / 12.0), db)


## A step on grass, stone, wood or snow. The same sound never comes twice in a row.
func step(ground: String, db := 0.0) -> void:
	_foot = (_foot + randi_range(1, 2)) % 3
	play("%s%d" % [ground, _foot + 1], randf_range(0.95, 1.06), db + randf_range(-2.0, 0.0))


## Light that gathers on a piece, a step of the scale higher the longer the run.
func shimmer(run: int) -> void:
	play("fit", pow(2.0, SCALE[clampi(run, 0, 6)] / 12.0), -7.0 + minf(run, 6.0))


## A chord in tune with the music, which steps back for as long as it sounds.
func chord(sound: String) -> void:
	if Save.settings.sounds >= 0.01:
		_voice(sound, 1.0)
		hush(3.0)


func _voice(sound: String, pitch: float, db := 0.0) -> void:
	var v := _voices[_next]
	_next = (_next + 1) % _voices.size()
	v.stream = _streams[sound]
	v.volume_db = linear_to_db(Save.settings.sounds) + db
	v.pitch_scale = pitch
	v.play()


## The music drops by half for a moment.
func hush(secs := BREATH) -> void:
	if _breath:
		_breath.kill()
	_sink(6.0)
	_breath = create_tween()
	_breath.tween_interval(secs)
	_breath.tween_method(_sink, 6.0, 0.0, 0.4)


func _sink(db: float) -> void:
	_dip = db
	if _music:
		_level()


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
		_drop_old()
		if _music:
			_music.stream_paused = true
		_air.stream_paused = true
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_apply()
