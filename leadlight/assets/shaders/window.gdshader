shader_type canvas_item;
// Glass drawn as plain shapes: great windows, journal tiles and colour samples.
// Colours of the palette are lit glass, any other is a dark shard.
#include "res://assets/shaders/glass.gdshaderinc"
uniform float unit = 46.0;  // pixels to a cell of texture
uniform float time = 0.0;
uniform float drift = 0.0;
uniform vec4 tints[8];
varying vec2 at;

int number(vec3 c) {
	for (int k = 0; k < 8; k++) {
		if (distance(c, tints[k].rgb) < 0.01) return k;
	}
	return -1;
}

void vertex() { at = VERTEX; }
void fragment() {
	vec2 p = at / unit;
	int n = number(COLOR.rgb);
	float lit = n < 0 ? 0.0 : 1.0;
	float seed = fract(dot(COLOR.rgb, vec3(3.1, 5.7, 7.9)));
	vec3 col = through(COLOR.rgb, p, seed, 0.6 * lit, 1.0);
	if (patterns && lit > 0.5) col = mix(col, dot(COLOR.rgb, vec3(0.3, 0.55, 0.15)) > 0.42 ? col * 0.62 : col * 0.72 + 0.26, pattern(p, n, unit) * 0.75);
	if (drift > 0.0) {
		float sun = textureLod(grain, at * 0.0007 + vec2(time * 0.012, time * 0.005), 0.0).r;
		col += lit * 0.32 * smoothstep(0.6, 0.78, sun) * (COLOR.rgb * 0.7 + vec3(0.12, 0.10, 0.05));
	}
	COLOR = vec4(mix(col * 0.7, col, lit), COLOR.a);
}
