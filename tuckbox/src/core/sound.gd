extends Node
## Plays the effects, and the tune of the place the player is in.

const FADE := 1.8
const QUICK_FADE := 0.7

## The home note of each tune, as in tools/audio/score.py. The ringing effects are tuned to it.
const KEYS := {
	"map": 67, "push": 60, "enter": 65, "carry": 62, "trays": 65, "swap": 68, "doors": 58, "itself": 64, "eat": 64,
	"endless_in": 61, "endless_out": 64, "next_door": 69, "mirror": 62, "company": 70, "eyes": 66,
	"deep_sky": 59, "together": 67, "house_rules": 62, "appendix": 60, "twins": 63,
	"round": 67, "lost": 57, "open": 65, "long": 60, "small": 69, "walls": 55, "nuts": 64, "pause": 67, "void": 62,
	"gallery": 66, "ending": 67, "workshop": 62,
}
const RINGING := ["enter", "exit", "cover", "solve", "shelf", "shine", "world", "open"]
const RINGS_IN := 67
## Heard all the time, so there is more than one take of each, and a long row of them gets quieter.
const TAKES := {"step": 4, "push": 3, "bump": 2}
const OFTEN := ["step", "push", "undo", "tick"]
const ROW := 350  # as long as the next follows within so many milliseconds
const VOICES := 12  # enough for three effects in layers

var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _effects := {}
var _last_take := {}
var _in_a_row := {}  # effect -> Vector2i(when it was last heard, how many in a row)
var _music: Array[AudioStreamPlayer] = []
var _playing: Array[String] = ["", "", ""]  # which tune each music player holds
var _fades: Array[Tween] = [null, null, null]
var _left_at := {}  # tune -> seconds, so that coming back does not start it over
var _tune := ""  # of the world or the map
var _aside := ""  # played in its place for a while: the pause tune


func _ready() -> void:
	for file in ["step", "push", "bump", "enter", "exit", "eat", "cover", "solve", "undo", "endless", "tap", "shelf", "press", "tick", "boom", "puff", "shine", "world", "nope",
			"locked", "open", "rewind", "sheet", "sheet_away"]:
		_effects[file] = [load("res://assets/audio/%s.wav" % file)]
		for take in range(2, TAKES.get(file, 1) + 1):
			_effects[file].push_back(load("res://assets/audio/%s_%d.wav" % [file, take]))
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.push_back(voice)
	for i in 3:
		var player := AudioStreamPlayer.new()
		player.volume_linear = 0.0
		add_child(player)
		_music.push_back(player)


## `up` raises the pitch, in semitones.
func play(effect: String, db := 0.0, up := 0.0) -> void:
	if Progress.sounds <= 0.0:
		return
	var voice := _voices[_next]
	_next = (_next + 1) % _voices.size()
	var takes: Array = _effects[effect]
	var take := 0
	if takes.size() > 1:  # any but the last one
		take = (_last_take.get(effect, 0) + randi_range(1, takes.size() - 1)) % takes.size()
		_last_take[effect] = take
	voice.stream = takes[take]
	voice.volume_db = db + linear_to_db(_loud(Progress.sounds)) - _tired(effect)
	voice.pitch_scale = 1.0
	if effect in ["step", "push", "bump", "press"]:  # a little drift keeps repeated steps from sounding mechanical
		voice.pitch_scale = randf_range(0.96, 1.04)
	elif effect in RINGING and Progress.music > 0.0 and _tune != "":
		voice.pitch_scale = pow(2.0, wrapi(KEYS[_tune] - RINGS_IN, -6, 6) / 12.0)
	voice.pitch_scale *= pow(2.0, up / 12.0)
	voice.play()


## The same, a moment from now.
func play_later(sec: float, effect: String, db := 0.0, up := 0.0) -> void:
	get_tree().create_timer(sec).timeout.connect(play.bind(effect, db, up))


## How much quieter it should be for having just been heard, in decibels.
func _tired(effect: String) -> float:
	if not effect in OFTEN:
		return 0.0
	var now := Time.get_ticks_msec()
	var was: Vector2i = _in_a_row.get(effect, Vector2i(-ROW, 0))
	var n := was.y + 1 if now - was.x < ROW else 0
	_in_a_row[effect] = Vector2i(now, n)
	return minf(n * 0.7, 5.0)


func set_tune(tune: String) -> void:
	if tune != _tune:
		_tune = tune
		refresh_music()


## The pause tune takes over while the settings are open.
func set_aside(tune: String) -> void:
	if tune != _aside:
		_aside = tune
		refresh_music(QUICK_FADE)


## Ears hear in proportions, so squaring makes the steps of the volume bar feel even.
static func _loud(volume: float) -> float:
	return volume * volume


func now_playing() -> String:
	for i in _music.size():
		if _music[i].playing and _playing[i] == _wanted():
			return _playing[i]
	return ""


func _wanted() -> String:
	return "" if Progress.music <= 0.0 else _aside if _aside != "" else _tune


func refresh_music(sec := FADE) -> void:
	var want := _wanted()
	var free := 0
	for i in _music.size():
		if _music[i].volume_linear < _music[free].volume_linear:
			free = i
	for i in _music.size():
		if want != "" and _playing[i] == want:
			free = i  # it may still be on its way out
	for i in _music.size():
		if i != free and _music[i].playing:
			_fade(i, 0.0, sec)
	if want == "":
		_fade(free, 0.0, sec)
		return
	if _playing[free] != want or not _music[free].playing:
		_stop(free)
		var loop: AudioStreamOggVorbis = load("res://assets/audio/music_%s.ogg" % want)
		loop.loop = true
		_music[free].stream = loop
		_music[free].volume_linear = 0.0
		_playing[free] = want
		_music[free].play(_left_at.get(want, 0.0))
	_fade(free, _loud(Progress.music), sec)


func _fade(i: int, to: float, sec: float) -> void:
	if _fades[i]:
		_fades[i].kill()
	_fades[i] = create_tween()
	_fades[i].tween_property(_music[i], "volume_linear", to, sec)
	if to == 0.0:
		_fades[i].tween_callback(_stop.bind(i))


func _stop(i: int) -> void:
	if _music[i].playing:
		_left_at[_playing[i]] = _music[i].get_playback_position()
		_music[i].stop()
	_playing[i] = ""
