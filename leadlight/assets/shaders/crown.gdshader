shader_type spatial;
// The crowns of trees and bushes. Puffs are specks that open out towards the camera.
// Vertex colour: red is the shade within the crown, green 1 on leaves, blue the size and alpha the turn of a puff.
render_mode cull_disabled, specular_disabled, skip_vertex_transform;
#include "paint.gdshaderinc"
#include "wind.gdshaderinc"
#include "lamp.gdshaderinc"
uniform sampler2D skin : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 low : source_color;
uniform vec3 high : source_color;
uniform vec3 blossom : source_color = vec3(1.0);
uniform float blooming = 0.0;  // the share of puffs that are flowers
uniform float snow = 0.0;
uniform float puffs = 1.0;
varying vec4 own;
varying float flower;
varying float up_;

void vertex() {
	own = COLOR;
	flower = step(fract(COLOR.a * 17.0) + 0.001, blooming) * COLOR.g;
	up_ = (MODEL_NORMAL_MATRIX * NORMAL).y * 0.5 + 0.5;
	vec4 at = MODELVIEW_MATRIX * vec4(blow(VERTEX, MODEL_MATRIX), 1.0);
	vec3 out_ = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	vec3 heart = at.xyz + out_ * 0.3;
	if (puffs * COLOR.g > 0.5) {
		float turn = COLOR.a * TAU;
		vec2 c = (UV - 0.5) * 2.0 * COLOR.b * length(MODEL_MATRIX[1].xyz);
		at.xy += vec2(c.x * cos(turn) - c.y * sin(turn), c.x * sin(turn) + c.y * cos(turn));
	}
	POSITION = PROJECTION_MATRIX * at;
	// A shadow would cut flat leaves along straight lines, so a whole puff takes the shade of its middle.
	VERTEX = mix(at.xyz, heart, 0.88 * puffs);
	NORMAL = out_;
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
	c = mix(c, blossom * (0.42 + 0.6 * smoothstep(0.1, 0.9, tone)), flower * smoothstep(0.3, 0.5, t.r));
	c = mix(c, vec3(0.64, 0.73, 0.84), snow * smoothstep(0.62, 0.8, up_ * own.r + (t.r - 0.4) * 0.5));
	ALBEDO = dim(c);
	EMISSION = veiled(c * lamplight((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));
	ROUGHNESS = 1.0;
}

#include "light.gdshaderinc"
