## Seeded randomness with one independent stream per purpose (docs/02-design.md §14).
## Each stream is seeded from hash(run seed + ":" + name), so adding draws to one system
## (say the shop) never shifts another (say grid generation). State round-trips through save().
extends RefCounted

var seed_text: String
var _streams := {}


func _init(seed: String) -> void:
	seed_text = seed


func stream(name: String) -> RandomNumberGenerator:
	if not _streams.has(name):
		var r := RandomNumberGenerator.new()
		r.seed = (seed_text + ":" + name).hash()
		_streams[name] = r
	return _streams[name]


func randf_in(name: String) -> float:
	return stream(name).randf()


## Uniform integer in [lo, hi], inclusive.
func randi_in(name: String, lo: int, hi: int) -> int:
	return stream(name).randi_range(lo, hi)


func pick(name: String, items: Array):
	return null if items.is_empty() else items[stream(name).randi_range(0, items.size() - 1)]


## Fisher–Yates shuffle in place.
func shuffle(name: String, items: Array) -> void:
	var r := stream(name)
	for i in range(items.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var t = items[i]
		items[i] = items[j]
		items[j] = t


## "1 in n" chance, scaled by the run's probability multiplier (Loaded Die doubles it).
func chance(name: String, one_in: float, probability_mult := 1.0) -> bool:
	return stream(name).randf() < probability_mult / one_in


## Stream states as strings: JSON stores ints as floats, which would lose 64-bit precision.
func save() -> Dictionary:
	var states := {}
	for k in _streams:
		states[k] = str(_streams[k].state)
	return {"seed": seed_text, "states": states}


static func load_from(d: Dictionary):
	var rng = load("res://core/rng.gd").new(d["seed"])
	for k in d["states"]:
		rng.stream(k).state = int(d["states"][k])
	return rng
