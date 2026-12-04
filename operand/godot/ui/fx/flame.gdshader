// Pixel flames rising from the bottom of the rect; `intensity` 0..1 sets their height and
// brightness (0 draws nothing). Original shader for OPERAND.
shader_type canvas_item;

uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform vec4 core : source_color = vec4(1.0, 0.92, 0.55, 1.0);
uniform vec4 outer : source_color = vec4(0.95, 0.35, 0.25, 1.0);
uniform vec2 size = vec2(300.0, 200.0);
uniform float pixel = 6.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p = p * 2.03 + vec2(1.7, -2.3);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	if (intensity < 0.01) {
		discard;
	}
	vec2 px = floor(UV * size / pixel) * pixel / size;
	float x = px.x;
	float h = 1.0 - px.y;                      // 0 at the bottom, 1 at the top
	float t = TIME;
	// Warp the noise upward over time so tongues of flame rise and flicker.
	vec2 q = vec2(x * 6.0, h * 3.0 - t * 1.6);
	q.x += 0.6 * fbm(vec2(x * 3.0, h * 2.0 - t * 0.9));
	float f = fbm(q);
	float reach = 0.25 + 0.7 * intensity;      // how high the flames climb
	float sides = smoothstep(0.0, 0.12, x) * smoothstep(1.0, 0.88, x);
	float heat = f * sides - h / reach + 0.35;
	if (heat < 0.0) {
		discard;
	}
	vec3 col = mix(outer.rgb, core.rgb, smoothstep(0.05, 0.45, heat));
	COLOR = vec4(col, clamp(heat * 4.0, 0.0, 1.0) * (0.55 + 0.45 * intensity));
}
