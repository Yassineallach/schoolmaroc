shader_type spatial;
// The rock under an island in flat ledges of colour, with grass hanging over its edge.
render_mode specular_disabled;
#include "cel.gdshaderinc"
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 grass : source_color;
uniform vec3 light_rock : source_color = vec3(0.68, 0.57, 0.48);
uniform vec3 dark_rock : source_color = vec3(0.36, 0.33, 0.5);
uniform float top;
uniform float depth;
uniform float grown = 1.0; // how far the grass hangs down
varying vec3 place;
varying float turn;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 across = vec2(place.x + place.z, place.x - place.z);
	vec3 n = texture(noise, vec2(across.x * 0.05 + across.y * 0.021, place.y * 0.11)).rgb;
	float below = top - place.y;
	float ledge = floor((below / depth + (n.g - 0.5) * 0.12) * 6.0) / 6.0;
	vec3 c = mix(light_rock, dark_rock, clamp(ledge * 1.25, 0.0, 1.0));
	if (painted_look > 0.5) {
		float down = clamp(below / depth + (n.g - 0.5) * 0.18, 0.0, 1.0);
		c = mix(mix(light_rock * vec3(1.06, 1.0, 0.92), dark_rock, smoothstep(0.0, 0.85, down)), c, 0.4);
	}
	c *= n.r > 0.66 ? 1.1 : (n.r < 0.3 ? 0.86 : 1.0);
	float hang = below - 0.25 - n.g * n.g * 1.9;
	hang = below - (below - hang) * grown;
	c = mix(c, c * 0.55, step(hang, 0.12));
	c = mix(c, grass * (painted_look > 0.5 ? mix(1.12, 0.86, smoothstep(0.0, 1.6, below)) : 1.0), step(hang, 0.0));
	ALBEDO = dim(c);
	ROUGHNESS = 1.0;
}

#include "cel_light.gdshaderinc"
