class_name Symbols
## Six picture cards that differ in shape as well as colour.

const NAMES := ["STAR", "HEART", "CIRCLE", "TRIANGLE", "SQUARE", "CROSS"]
const COLORS := [Color("f5a800"), Color("ff3d6e"), Color("2f80ff"), Color("19b36b"), Color("8b5cf6"), Color("ff7a1a")]
const N := 192

static var _tex := {}

static func inside(kind: int, x: float, y: float) -> bool:
	match kind:
		0:
			var r := Vector2(x, y).length()
			var a := fposmod(atan2(x, -y), TAU / 5.0) - TAU / 10.0
			var tip := 0.88
			var dent := 0.40
			# straight edge between a tip (at +-36 degrees) and a dent (at 0)
			var p := Vector2(cos(absf(a)), sin(absf(a))) * r
			var d := Vector2(dent, 0)
			var e := Vector2(cos(TAU / 10.0), sin(TAU / 10.0)) * tip
			return (e - d).cross(p - d) > 0.0
		1:
			var hx := x * 1.25
			var hy := -y * 1.2 + 0.25
			return pow(hx * hx + hy * hy - 0.62, 3.0) - hx * hx * hy * hy * hy * 1.4 < 0.0
		2:
			return Vector2(x, y).length() < 0.72
		3:
			return y < 0.62 and y > -0.78 + absf(x) * 1.75
		4:
			return absf(x) < 0.62 and absf(y) < 0.62
		_:
			return (absf(x) < 0.26 and absf(y) < 0.78) or (absf(y) < 0.26 and absf(x) < 0.78)

static func texture(kind: int) -> ImageTexture:
	if _tex.has(kind):
		return _tex[kind]
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	for py in N:
		for px in N:
			var hits := 0
			for s in 4:
				var x := (px + 0.25 + 0.5 * (s % 2)) / N * 2.0 - 1.0
				var y := (py + 0.25 + 0.5 * (s / 2)) / N * 2.0 - 1.0
				if inside(kind, x * 1.12, y * 1.12):
					hits += 1
			if hits:
				img.set_pixel(px, py, Color.WHITE.lerp(COLORS[kind], hits / 4.0))
	img.generate_mipmaps()
	_tex[kind] = ImageTexture.create_from_image(img)
	return _tex[kind]
