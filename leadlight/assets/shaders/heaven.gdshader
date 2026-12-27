shader_type sky;
// Open sky down to the horizon, with thin high cloud. No TIME here: it would make the sky be worked out again each frame.
#include "heaven.gdshaderinc"
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;

void sky() {
	vec3 c = heaven(EYEDIR);
	float up = EYEDIR.y - DIP;
	vec2 at = EYEDIR.xz / (0.12 + max(up, 0.0));
	float veil_ = textureLod(noise, at * vec2(0.05, 0.16), 0.0).r * smoothstep(0.02, 0.2, up);
	COLOR = mix(c, mix(rose, cream, 0.6), 0.35 * smoothstep(0.5, 0.85, veil_) * (1.0 - 0.6 * dark));
}
