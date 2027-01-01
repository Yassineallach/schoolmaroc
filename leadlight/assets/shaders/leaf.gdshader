shader_type spatial;
// Leaves, grass and flowers from shade below to light above. They move in the wind.
render_mode cull_disabled, specular_disabled;
#include "paint.gdshaderinc"
#include "wind.gdshaderinc"
#include "lamp.gdshaderinc"
#include "see.gdshaderinc"
uniform sampler2D skin : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 low : source_color = vec3(1.0);
uniform vec3 high : source_color = vec3(1.0);
uniform float plain = 0.0;  // 1 takes only the outline from the picture
varying float tone;

void vertex() {
	VERTEX = blow(VERTEX, MODEL_MATRIX);
	tone = VERTEX.y / tall * 0.55 + (MODEL_NORMAL_MATRIX * NORMAL).y * 0.4 + (INSTANCE_CUSTOM.r - 0.5) * 0.3;
}

void fragment() {
	vec4 t = texture(skin, UV, -0.7);
	if (t.a < 0.36 || (!IN_SHADOW_PASS && gone(VERTEX, FRAGCOORD.xy, VIEW_MATRIX, INV_VIEW_MATRIX))) {
		discard;
	}
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(0.0, 0.55, 0.0, 0.0)).xyz);
	vec3 c = plain > 0.5 ? vec3(0.9 + 0.2 * t.g) : paint(t.rgb, 5.0);
	c *= mix(low * vec3(0.9, 0.9, 0.98), high * vec3(1.02, 0.96, 0.92), smoothstep(0.0, 0.85, tone));
	ALBEDO = dim(c);
	EMISSION = veiled(c * lamplight((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));
	ROUGHNESS = 1.0;
}

#include "light.gdshaderinc"
