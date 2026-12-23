shader_type spatial;
// A stream seen from above, and the falls at both of its ends.
// UV is (across from 0 to 1, metres downstream), UV2.x the width, and COLOR (falling, gone, still, kind).
// The kind is 1 for water, 0 for ice and 0.75 for molten glass.
render_mode specular_disabled, cull_disabled;
#include "cel.gdshaderinc"
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 deep : source_color = vec3(0.13, 0.5, 0.62);
uniform vec3 shallow : source_color = vec3(0.3, 0.72, 0.78);
uniform vec3 foam : source_color = vec3(0.93, 0.98, 0.98);
uniform float drift = 1.0;
varying vec2 spot;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float falling = COLOR.r;
	bool hot = abs(COLOR.a - 0.75) < 0.1;
	vec3 low = hot ? vec3(0.78, 0.13, 0.02) : deep;
	vec3 high = hot ? vec3(1.0, 0.36, 0.05) : shallow;
	vec3 crest = hot ? vec3(1.0, 0.8, 0.3) : foam;
	float down = UV.y - TIME * mix(0.55, 2.2, falling) * drift * (hot ? 0.4 : 1.0);
	float across = UV.x * UV2.x;
	float bank = min(UV.x, 1.0 - UV.x) * UV2.x;
	float ripple = texture(noise, vec2(across * 0.16, down * 0.07)).r;
	float streak = texture(noise, vec2(across * mix(0.3, 0.55, falling) + 0.4, down * mix(0.06, 0.035, falling))).b;
	vec3 c = mix(low, high, smoothstep(0.5, 0.52, ripple + 0.12 * falling) * 0.7);
	if (painted_look > 0.5) {
		// Deeper towards the middle, with a pale sheen under the banks.
		c = mix(high * vec3(1.06, 1.08, 1.02), low, smoothstep(0.0, 1.1, bank));
		c = mix(c, high, 0.6 * smoothstep(0.35, 0.75, ripple + 0.12 * falling));
	}
	c = mix(c, crest, smoothstep(0.0, 0.02, streak - mix(0.76, 0.52, falling)));
	c = mix(c, crest, 1.0 - smoothstep(0.075, 0.09, bank + (ripple - 0.5) * 0.16));
	if (COLOR.b > 0.5) {
		float slow = TIME * 0.012 * drift;
		float patches = texture(noise, spot * vec2(0.05, 0.09) + slow).r;
		float glint = texture(noise, spot * vec2(0.07, 0.42) + vec2(-slow, slow * 1.5)).b;
		c = mix(low, high, smoothstep(0.5, 0.52, patches) * 0.7);
		if (painted_look > 0.5) {
			c = mix(low, high, smoothstep(0.25, 0.8, patches));
		}
		c = mix(c, crest, smoothstep(0.0, 0.02, glint - 0.86));
	}
	if (COLOR.a < 0.5) {
		float cloudy = texture(noise, spot * 0.06).r;
		float crack = min(abs(texture(noise, spot * 0.045 + 0.3).r - 0.5), abs(texture(noise, spot.yx * 0.07).b - 0.47));
		float shine = texture(noise, vec2(spot.x + spot.y, (spot.x - spot.y) * 0.12) * 0.16).g;
		c = mix(vec3(0.42, 0.72, 0.86), vec3(0.6, 0.85, 0.94), smoothstep(0.48, 0.5, cloudy));
		c = mix(c, vec3(0.8, 0.94, 0.98), smoothstep(0.66, 0.68, shine));
		c = mix(c, vec3(0.94, 0.98, 1.0), 1.0 - smoothstep(0.006, 0.01, crack));
	}
	if (COLOR.g > 0.01 && streak + ripple * 0.5 < COLOR.g * 1.3) {
		discard;
	}
	ALBEDO = dim(c);
	EMISSION = dim(c) * (hot ? 0.75 : 0.12);
	ROUGHNESS = 1.0;
}

#include "cel_light.gdshaderinc"
