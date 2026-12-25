shader_type spatial;
// Hand-laid pieces. The corners carry the colour and, in UV.x, how open the air is there.
render_mode specular_disabled;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying vec3 place;

void vertex() {
	place = VERTEX;
}

void fragment() {
	vec3 w = abs((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec2 at = w.y > 0.6 ? place.xz : (w.x > w.z ? place.zy : place.xy);
	float grain = texture(noise, at * 0.55).r * 0.6 + texture(noise, at * 1.9 + 0.3).g * 0.4 - 0.5;
	vec3 c = pow(mix(vec3(dot(COLOR.rgb, vec3(0.3, 0.59, 0.11))), COLOR.rgb, 0.8), vec3(1.9)) * (1.0 + 0.34 * grain);
	float open = smoothstep(0.02, 0.92, UV.x);
	// Light goes round in the corners before it dies, so they turn warm and not black.
	c *= mix(vec3(0.5, 0.4, 0.38), vec3(1.0), open);
	ALBEDO = c;
	ROUGHNESS = 1.0;
}

#include "glade.gdshaderinc"
