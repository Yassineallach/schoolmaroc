extends Node
## Paints assets/textures/coast.png: how far every place of the lagoon is from the nearest beach. The sea uses it for the
## shallows and the foam. Run it again after moving an island in scripts/worlds/lagoon.gd, then --import.
##   godot --headless --path . res://tools/coast.tscn
const W := 256
const H := 608

func _ready() -> void:
	var Lagoon = load("res://scripts/worlds/lagoon.gd")
	var isles: Array = Lagoon.ISLES + Lagoon.BACK
	for k in Lagoon.ISLES:
		isles.append([k[0], k[1] + Vector3(0, 0, Lagoon.NEXT), k[2], k[3]])
	var img := Image.create(W, H, false, Image.FORMAT_L8)
	for y in H:
		var z := -700.0 + 850.0 * (y + 0.5) / H
		var near := isles.filter(func(k): return absf(k[1].z - z) < 52.0)
		for x in W:
			var d: float = Lagoon.shore(Vector2(-180.0 + 360.0 * (x + 0.5) / W, z), near)
			img.set_pixel(x, y, Color.from_hsv(0, 0, clampf(d / 24.0, 0.0, 1.0)))
	img.save_png("res://assets/textures/coast.png")
	print("coast.png")
	get_tree().quit()
