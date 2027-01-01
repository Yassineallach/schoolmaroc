shader_type spatial;
render_mode specular_disabled;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying vec3 place;

void vertex() {
	place = VERTEX;
}

void fragment() {
	float a = texture(noise, place.xz * 0.16 + TIME * 0.012).r;
	float b = texture(noise, place.xz * 0.23 - TIME * 0.015).g;
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	c *= 0.9 + 0.5 * (a - 0.5);
	c = mix(c, vec3(0.86, 0.97, 0.95), smoothstep(0.045, 0.0, abs(a - b)) * 0.35);
	ALBEDO = c;
	ROUGHNESS = 1.0;
}

#include "glade.gdshaderinc"
