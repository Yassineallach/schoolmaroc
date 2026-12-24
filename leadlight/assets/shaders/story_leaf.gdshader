shader_type spatial;
// Leaves of the storybook islands. Puffs are specks that open out towards the camera.
// Vertex colour: red is the shade within the crown, green 1 on leaves, blue the size and alpha the turn of a puff.
render_mode cull_disabled, specular_disabled, skip_vertex_transform;
#include "paint.gdshaderinc"
#include "wind.gdshaderinc"
uniform sampler2D skin : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 low : source_color;
uniform vec3 high : source_color;
uniform float puffs = 1.0;
varying vec4 own;
varying float up_;

void vertex() {
	own = COLOR;
	up_ = (MODEL_NORMAL_MATRIX * NORMAL).y * 0.5 + 0.5;
	vec4 at = MODELVIEW_MATRIX * vec4(blow(VERTEX, MODEL_MATRIX), 1.0);
	if (puffs * COLOR.g > 0.5) {
		float turn = COLOR.a * TAU;
		vec2 c = (UV - 0.5) * 2.0 * COLOR.b * length(MODEL_MATRIX[1].xyz);
		at.xy += vec2(c.x * cos(turn) - c.y * sin(turn), c.x * sin(turn) + c.y * cos(turn));
	}
	VERTEX = at.xyz;
	NORMAL = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	own.a = INSTANCE_CUSTOM.r;
}

void fragment() {
	vec4 t = own.g > 0.5 ? texture(skin, UV, -0.8) : vec4(0.35, 0.35, 0.35, 1.0);
	if (t.a < 0.4) {
		discard;
	}
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	// The normals belong to the crown and not to the leaf, so they must not turn with it.
	float tone = own.r * (0.55 + 0.45 * up_) + (sqrt(t.r) - 0.7) * 0.55 + (own.a - 0.5) * 0.16;
	vec3 c = mix(low * 0.5, low, smoothstep(0.0, 0.34, tone));
	c = mix(c, high, smoothstep(0.34, 0.95, tone));
	ALBEDO = dim(c);
	ROUGHNESS = 1.0;
}

#include "story_light.gdshaderinc"
