shader_type spatial;
// Glass in the great windows and on the altars. It shines by itself, with the chips and waves of
// the glass on the bench and slanted glints.
render_mode unshaded, cull_disabled, shadows_disabled;
#include "see.gdshaderinc"
uniform float plain = 0.0;  // 1 for the lead behind the glass
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec2 sheet;
varying float slant;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	slant = at.x * 0.8 + (at.y - at.z) * 0.6;
	// Leaning on all three axes, so that no way a window can face draws the glass out into lines.
	sheet = vec2(at.x + at.z * 0.6, at.z * 0.8 - at.y) * 0.3;
}

void fragment() {
	if (!IN_SHADOW_PASS && gone(VERTEX, FRAGCOORD.xy, VIEW_MATRIX, INV_VIEW_MATRIX)) {
		discard;
	}
	vec2 near = texture(grain, sheet).gb - 0.5;
	float tone = near.x * 0.75 + near.y * 0.8;
	float k = fract(slant * 0.42);
	float glint = smoothstep(0.14, 0.19, k) * smoothstep(0.43, 0.37, k) + smoothstep(0.45, 0.49, k) * smoothstep(0.56, 0.52, k);
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	ALBEDO = c * (1.12 + glint * 0.25) * (1.0 + tone) + glint * 0.03 + max(tone, 0.0) * 0.12;
	ALBEDO = mix(ALBEDO, c, plain);
}
