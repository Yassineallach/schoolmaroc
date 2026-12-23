shader_type spatial;
// The dark line around a crown of leaves: a larger copy that sits behind it.
render_mode unshaded, cull_disabled, shadows_disabled;
#include "wind.gdshaderinc"
uniform sampler2D skin : filter_linear_mipmap, repeat_disable;
global uniform float painted_look;
uniform vec3 ink : source_color = vec3(0.09, 0.08, 0.14);
uniform vec3 thin_ink : source_color = vec3(0.16, 0.2, 0.22);  // for the painted look
uniform float width = 0.0026;
uniform float behind = 0.45;

void vertex() {
	vec4 at = MODELVIEW_MATRIX * vec4(blow(VERTEX, MODEL_MATRIX), 1.0);
	vec3 n = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	at.xy += normalize(n.xy + vec2(0.0001)) * width * (painted_look > 0.5 ? 0.6 : 1.0) * min(-at.z, 26.0);
	at.xyz += normalize(at.xyz) * behind;
	// Lines cast no shadow.
	POSITION = IN_SHADOW_PASS ? vec4(2.0, 2.0, 2.0, 1.0) : PROJECTION_MATRIX * at;
}

void fragment() {
	if (texture(skin, UV, -0.7).a < 0.36) {
		discard;
	}
	ALBEDO = painted_look > 0.5 ? thin_ink : ink;
}
