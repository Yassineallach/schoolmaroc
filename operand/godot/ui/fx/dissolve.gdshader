// Burns a node away from its edges inward (progress 0 = whole, 1 = gone), with a bright rim
// and a darker scorch behind it. Run backwards it materializes. Original shader for OPERAND.
shader_type canvas_item;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec2 size = vec2(100.0, 100.0);
uniform vec4 rim : source_color = vec4(1.0, 0.85, 0.45, 1.0);
uniform vec4 scorch : source_color = vec4(0.95, 0.35, 0.3, 1.0);
uniform float seed = 0.0;
uniform float pixel = 3.0;

uniform vec2 origin = vec2(0.0);   // added to the drawn coordinates: size / 2 for tokens,
                                   // which draw centred on their origin; 0 for boxes and cells
varying vec2 local;

void vertex() {
	local = VERTEX + origin;
}

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21) + seed);
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec4 base = COLOR;
	vec2 uv = floor(local / pixel) * pixel / max(size, vec2(1.0));
	// Lumpy noise plus a pull toward the edges, so holes open at the rim and run inward.
	float n = 0.55 * noise(uv * 5.0) + 0.3 * noise(uv * 11.0 + 3.1) + 0.15 * noise(uv * 23.0 + 7.7);
	float edge = min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y));
	float field = n * 0.6 + smoothstep(0.0, 0.35, edge) * 0.45;   // about 0.1 at the rim … 1 inside
	float cut = progress * 1.1 - 0.05;      // a little past both ends so nothing lingers
	if (field < cut) {
		discard;
	}
	float d = field - cut;
	vec3 col = base.rgb;
	col = mix(col, scorch.rgb, smoothstep(0.12, 0.0, d) * step(0.001, progress) * 0.8);
	col = mix(col, rim.rgb, smoothstep(0.045, 0.0, d) * step(0.001, progress));
	COLOR = vec4(col, base.a);
}
