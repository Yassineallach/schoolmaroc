shader_type spatial;
// The rock under an island in washed ledges of colour, with grass hanging over its edge.
render_mode specular_disabled;
#include "paint.gdshaderinc"
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 grass : source_color;
uniform vec3 light_rock : source_color = vec3(0.68, 0.57, 0.48);
uniform vec3 dark_rock : source_color = vec3(0.36, 0.33, 0.5);
uniform float top;
uniform float depth;
uniform float grown = 1.0; // how far the grass hangs down
uniform float moss = 0.0; // 1 has it grow on ledges too
uniform float many = 0.0; // 1 for several rocks in one mesh: UV has the way down from the top of each, and its depth
varying vec3 place;
varying vec2 own;
varying float level;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	own = mix(vec2(top - place.y, depth), UV, many);
	level = (MODEL_NORMAL_MATRIX * NORMAL).y;
}

void fragment() {
	vec2 across = vec2(place.x + place.z, place.x - place.z);
	vec3 n = texture(noise, vec2(across.x * 0.05 + across.y * 0.021, place.y * 0.11)).rgb;
	float below = own.x;
	float depth_ = own.y;
	float ledge = floor((below / depth_ + (n.g - 0.5) * 0.12) * 6.0) / 6.0;
	vec3 c = mix(light_rock, dark_rock, clamp(ledge * 1.25, 0.0, 1.0));
	float down = clamp(below / depth_ + (n.g - 0.5) * 0.18, 0.0, 1.0);
	c = mix(mix(light_rock * vec3(1.06, 1.0, 0.92), dark_rock, smoothstep(0.0, 0.85, down)), c, 0.4);
	c *= n.r > 0.66 ? 1.1 : (n.r < 0.3 ? 0.86 : 1.0);
	float hang = below - 0.25 - n.g * n.g * 1.9;
	hang = below - (below - hang) * grown;
	c = mix(c, c * 0.55, step(hang, 0.12));
	c = mix(c, grass * mix(1.12, 0.86, smoothstep(0.0, 1.6, below)), step(hang, 0.0));
	if (moss > 0.0) {
		// Cracks, chipped faces and lit edges, and grass on the ledges.
		vec3 f = texture(noise, vec2(across.x * 0.19 - across.y * 0.13, place.y * 0.24)).rgb;
		c *= mix(0.82, 1.14, smoothstep(0.38, 0.44, f.r) * 0.5 + smoothstep(0.58, 0.64, f.g) * 0.5);
		c *= mix(1.0, 0.62, smoothstep(0.035, 0.015, abs(f.b - 0.5)) * step(0.45, n.b));
		c = mix(c, light_rock * 1.04, 0.5 * step(0.3, level) * step(level, 0.75));
		c = mix(c, grass * mix(0.78, 1.08, n.b), step(0.75, level) * step(0.42, n.g));
	}
	ALBEDO = dim(c);
	ROUGHNESS = 1.0;
}

#include "light.gdshaderinc"
