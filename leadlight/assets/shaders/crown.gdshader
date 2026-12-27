shader_type spatial;
// The crowns of trees and bushes. Puffs are specks that open out towards the camera.
// Vertex colour: red is the shade within the crown, green 1 on leaves, blue the size and alpha the turn of a puff.
render_mode cull_disabled, specular_disabled, skip_vertex_transform;
#include "paint.gdshaderinc"
#include "wind.gdshaderinc"
#include "lamp.gdshaderinc"
#include "see.gdshaderinc"
uniform sampler2D skin : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 low : source_color;
uniform vec3 high : source_color;
uniform vec3 blossom : source_color = vec3(1.0);
uniform float blooming = 0.0;  // the share of puffs that are flowers
uniform float snow = 0.0;
uniform float puffs = 1.0;
uniform float round_ = 0.0;  // 1 for bushes, whose lobes show more than their leaves
uniform float bend = 0.42;  // the radius of a lobe, over which the light runs on from puff to puff
uniform float grain = 0.55;  // how much single leaves stand out
uniform float even = 0.7;  // the tone of a common leaf
global uniform vec3 sun_way;
uniform float warm = 0.0;  // how much the sunny side takes the colour of the sun
uniform float twigs = 0.0;  // 1 for firs, whose picture has the wood in its blue
varying vec4 own;
varying float missing;
varying float flower;
varying vec2 spin;  // the turn of a puff, or where the core of a crown takes its leaves from

void vertex() {
	own = COLOR;
	flower = step(fract(COLOR.a * 17.0) + 0.001, blooming) * COLOR.g;
	vec4 at = MODELVIEW_MATRIX * vec4(blow(VERTEX, MODEL_MATRIX), 1.0);
	vec3 out_ = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	vec3 heart = at.xyz + out_ * 0.3;
	spin = 0.5 + 0.27 * sin(vec2(VERTEX.x + VERTEX.z * 0.6, VERTEX.y - VERTEX.z * 0.7) * 2.6);
	if (puffs * COLOR.g > 0.5) {
		float turn = COLOR.a * TAU;
		vec2 c = (UV - 0.5) * 2.0 * COLOR.b * length(MODEL_MATRIX[1].xyz);
		spin = vec2(cos(turn), sin(turn));
		at.xy += vec2(c.x * spin.x - c.y * spin.y, c.x * spin.y + c.y * spin.x);
		own.r = mix(own.r, 0.93, 0.35 * round_);
	}
	POSITION = PROJECTION_MATRIX * at;
	// A shadow would cut flat leaves along straight lines, so a whole puff takes the shade of its middle.
	VERTEX = mix(at.xyz, heart, max(mix(0.66, 0.88, round_) * puffs, 0.7 * twigs));
	NORMAL = out_;
	own.a = INSTANCE_CUSTOM.r;
	// Two balls as large as the crown. The model's own data tell where its middle is and how wide it reaches.
	vec4 it = INSTANCE_CUSTOM;
	vec3 ball = vec3(mix(vec2(2.4, 4.3), vec2(0.4), round_), it.a * 0.95);
	float size = length(MODEL_MATRIX[1].xyz);
	missing = 0.0;
	if (!IN_SHADOW_PASS && see_at.w > 0.0) {
		missing = max(hides((MODELVIEW_MATRIX * vec4(it.g, ball.x, it.b, 1.0)).xyz, ball.z * size, VIEW_MATRIX),
				hides((MODELVIEW_MATRIX * vec4(it.g, ball.y, it.b, 1.0)).xyz, ball.z * size, VIEW_MATRIX));
		missing *= smoothstep(0.2, 0.7, (MODEL_MATRIX * vec4(0.0, ball.y + ball.z * 0.6, 0.0, 1.0)).y - see_at.y);
		// A tree beside the camera may have its middle behind it.
		missing = max(missing, see_at.w * smoothstep(0.42, 0.3, at.z / (VIEW_MATRIX * vec4(see_at.xyz, 1.0)).z));
	}
}

void fragment() {
	vec4 t = own.g > 0.5 ? texture(skin, UV, -0.8) : vec4(mix(texture(skin, spin).rgb, vec3(0.16), twigs), 1.0);
	if (t.a < 0.4 || missing > grit(FRAGCOORD.xy)) {
		discard;
	}
	// The normals belong to the crown and not to the leaf, so they must not turn with it.
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	if (puffs * own.g > 0.5) {
		// The light runs on across a puff as on the round lobe behind it.
		vec2 c = (UV - 0.5) * 2.0 * own.b / bend;
		NORMAL = normalize(NORMAL + vec3(c.x * spin.x - c.y * spin.y, c.x * spin.y + c.y * spin.x, 0.0));
	}
	float up_ = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y * 0.5 + 0.5;
	float tone = own.r * mix(0.55 + 0.45 * up_, 0.16 + 0.88 * up_, round_) + (sqrt(t.r) - even) * grain + (own.a - 0.5) * 0.16;
	vec3 c = mix(low * mix(mix(0.78, 0.9, round_), 0.62, twigs), low, smoothstep(0.0, 0.34, tone));
	c = mix(c, high, smoothstep(0.34, mix(1.25, 0.95, 1.0 - puffs), tone));
	// Leaves in full sun turn warm.
	float sunny = dot(NORMAL, (VIEW_MATRIX * vec4(sun_way, 0.0)).xyz) + (sqrt(t.r) - even) * 2.6 + (own.r - 0.8) * 0.8;
	c = mix(c, high * vec3(1.22, 1.26, 1.0), warm * smoothstep(0.6, 1.2, sunny));
	c = mix(c, vec3(0.2, 0.105, 0.05) * (0.6 + tone), twigs * own.g * t.b * 0.8);
	c = mix(c, blossom * (0.36 + 0.66 * smoothstep(0.1, 1.15, tone)), flower * smoothstep(0.03, 0.12, t.r));
	c = mix(c, vec3(0.64, 0.73, 0.84), snow * smoothstep(0.62, 0.8, up_ * own.r + (t.r - 0.4) * 0.5));
	ALBEDO = dim(c);
	EMISSION = veiled(c * lamplight((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));
	ROUGHNESS = 1.0;
}

#include "light.gdshaderinc"
