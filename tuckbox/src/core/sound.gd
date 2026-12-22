extends Node
## Plays the effects and crossfades the music between moods.

const FADE := 2.5
const MUSIC_DB := -9.0

var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _effects := {}
var _music: Array[AudioStreamPlayer] = []
var _mood := ""


func _ready() -> void:
	for file in ["step", "push", "bump", "enter", "exit", "eat", "cover", "solve", "undo", "endless", "tap"]:
		_effects[file] = load("res://assets/audio/%s.wav" % file)
	for i in 6:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.push_back(voice)
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.volume_db = -60.0
		add_child(player)
		_music.push_back(player)


func play(effect: String, db := 0.0) -> void:
	if not Progress.sounds:
		return
	var voice := _voices[_next]
	_next = (_next + 1) % _voices.size()
	voice.stream = _effects[effect]
	voice.volume_db = db
	# A little pitch drift keeps repeated steps from sounding mechanical.
	voice.pitch_scale = randf_range(0.96, 1.04) if effect in ["step", "push", "bump"] else 1.0
	voice.play()


func set_mood(mood: String) -> void:
	if mood == _mood:
		return
	_mood = mood
	refresh_music()


func refresh_music() -> void:
	var old := _music[0]
	var fresh := _music[1]
	_music.reverse()
	if old.playing:
		var out := create_tween()
		out.tween_property(old, "volume_db", -60.0, FADE)
		out.tween_callback(old.stop)
	if not Progress.music or _mood.is_empty():
		return
	var loop: AudioStreamOggVorbis = load("res://assets/audio/music_%s.ogg" % _mood)
	loop.loop = true
	fresh.stream = loop
	fresh.volume_db = -40.0
	fresh.play()
	create_tween().tween_property(fresh, "volume_db", MUSIC_DB, FADE)
