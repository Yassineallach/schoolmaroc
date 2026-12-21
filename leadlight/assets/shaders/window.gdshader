shader_type canvas_item;
// Daylight moving slowly across a great window. Alpha 1 is glass that lets light through.
uniform float time = 0.0;
varying vec2 at;

float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { at = VERTEX; }
void fragment() {
	float lit = step(0.75, COLOR.a);
	vec2 p = at * 0.012;
	float streak = noise(vec2(p.x * 1.3 + noise(p) * 2.0, p.y * 3.6));
	float sun = noise(at * 0.0034 + vec2(time * 0.06, time * 0.025));
	vec3 col = COLOR.rgb * (0.72 + 0.34 * streak);
	col += lit * (smoothstep(0.35, 0.9, sun) * (COLOR.rgb * 0.75 + vec3(0.14, 0.11, 0.06)));
	col += (noise(at * 0.09) - 0.5) * 0.05;
	COLOR = vec4(mix(col * 0.72, col, lit), 1.0);
}
