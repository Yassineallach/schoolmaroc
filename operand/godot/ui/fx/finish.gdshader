// Cell and Relic finishes, drawn over whatever the node draws (its colour is recoloured where
// it is opaque). Original shader for OPERAND.
//   mode 0 Etched (+Chips): steel-blue metal; a bright band sweeps across; engraved rings.
//   mode 1 Prismatic (+Mult): rainbow interference bands drifting over a fine lattice.
//   mode 2 Fractal (×Mult): the whole surface cycles through colour along an evolving pattern.
//   mode 3 Inverse (+1 slot): colours inverted into a violet negative, with a slow pale shimmer.
shader_type canvas_item;

uniform int mode = 0;
uniform vec2 size = vec2(100.0, 100.0);   // node size in pixels, for local coordinates
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform float seed = 0.0;                 // phase offset so neighbours differ
uniform float pixel = 2.0;                // effect is stepped in blocks this many pixels wide

uniform vec2 origin = vec2(0.0);   // added to the drawn coordinates: size / 2 for tokens,
                                   // which draw centred on their origin; 0 for boxes and cells
varying vec2 local;

void vertex() {
	local = VERTEX + origin;
}

vec3 hsv2rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}

vec3 rgb2hsv(vec3 c) {
	float hi = max(c.r, max(c.g, c.b));
	float lo = min(c.r, min(c.g, c.b));
	float d = hi - lo;
	float h = 0.0;
	if (d > 1e-5) {
		if (hi == c.r) { h = mod((c.g - c.b) / d, 6.0); }
		else if (hi == c.g) { h = (c.b - c.r) / d + 2.0; }
		else { h = (c.r - c.g) / d + 4.0; }
		h /= 6.0;
	}
	return vec3(h, hi > 0.0 ? d / hi : 0.0, hi);
}

// A smooth, slowly evolving pattern in 0..1 from rotated sine waves.
float swirl(vec2 p, float t) {
	float v = 0.0;
	for (int i = 0; i < 4; i++) {
		float a = float(i) * 1.7 + seed;
		vec2 d = vec2(cos(a), sin(a));
		v += sin(dot(p, d) * (3.0 + float(i)) + t * (0.6 + 0.25 * float(i)) + sin(p.y * 2.0 + t * 0.3));
	}
	return 0.5 + 0.125 * v;
}

void fragment() {
	vec4 base = COLOR;
	if (base.a < 0.01) {
		discard;
	}
	vec2 px = floor(local / pixel) * pixel;
	vec2 uv = px / max(size, vec2(1.0));          // 0..1 across the node
	vec2 p = (uv - 0.5) * vec2(size.x / max(size.y, 1.0), 1.0);
	float t = TIME + seed * 13.0;
	vec3 col = base.rgb;
	if (mode == 0) {
		// Etched: cool metal tint, engraved rings around a corner, a sweeping sheen band.
		float lum = dot(col, vec3(0.3, 0.55, 0.15));
		vec3 metal = mix(vec3(0.42, 0.55, 0.78), vec3(0.88, 0.94, 1.0), lum);
		float rings = smoothstep(0.55, 1.0, sin(length(p + vec2(0.6, 0.7)) * 70.0)) * 0.12;
		float sweep = fract(t * 0.18 + seed * 0.37) * 3.0 - 1.0;
		float band = exp(-pow((p.x + p.y * 0.6 - sweep) * 7.0, 2.0));
		col = mix(col, metal, 0.45) + rings + band * 0.45 * vec3(0.85, 0.92, 1.0);
	} else if (mode == 1) {
		// Prismatic: hue bands from two crossing travelling waves, lattice lines in rainbow.
		vec3 hsv = rgb2hsv(col);
		float w = sin(p.x * 9.0 + t * 0.9) + sin((p.x * 0.6 - p.y) * 11.0 - t * 0.7);
		float lattice = max(max(0.0, abs(sin((p.x + p.y) * 26.0)) * 6.0 - 5.2), max(0.0, abs(sin((p.x - p.y) * 26.0)) * 6.0 - 5.2));
		vec3 rainbow = hsv2rgb(vec3(fract(hsv.x + 0.25 * w + 0.15 * t * 0.2), 0.65, max(hsv.z, 0.75)));
		col = mix(col, rainbow, 0.3 + 0.25 * lattice);
	} else if (mode == 3) {
		// Inverse: a photographic negative pushed towards violet; a soft shimmer drifts across.
		vec3 neg = vec3(1.0) - col;
		neg = mix(neg, neg * vec3(0.75, 0.55, 1.05), 0.6);
		float sh = exp(-pow((p.y - p.x * 0.4 - (fract(t * 0.12 + seed * 0.21) * 3.0 - 1.5)) * 5.0, 2.0));
		col = neg + sh * vec3(0.18, 0.12, 0.25);
	} else {
		// Fractal: recolour by an evolving pattern, keeping light and dark.
		vec3 hsv = rgb2hsv(col);
		float f = swirl(p * 2.2, t * 0.5);
		vec3 rainbow = hsv2rgb(vec3(fract(f * 1.6 + t * 0.03), clamp(hsv.y + 0.45, 0.0, 0.75), max(hsv.z, 0.55)));
		col = mix(col, rainbow, 0.5);
	}
	// Leave dark ink (digits, outlines) alone so the cell stays readable.
	float lum = dot(base.rgb, vec3(0.3, 0.55, 0.15));
	float keep_ink = smoothstep(0.3, 0.65, lum);
	if (mode == 3) {
		keep_ink = 1.0;   // a negative inverts the ink too, so it stays readable (light on dark)
	}
	COLOR = vec4(mix(base.rgb, col, strength * keep_ink), base.a);
}
