shader_type spatial;
// Solid things on the islands: stone, wood, bark, rock.
render_mode specular_disabled;
#include "paint.gdshaderinc"
#include "sway.gdshaderinc"
#include "lamp.gdshaderinc"
#ifdef SEE
#include "see.gdshaderinc"
#endif
#include "relief.gdshaderinc"
uniform sampler2D skin : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(1.0);
uniform float size = 1.0;  // repeats of the picture per unit
uniform float painted = 0.0;  // 1 when the vertex colour is a tint
uniform float steps = 5.0;
uniform float soft = 1.2;  // drops the finest detail of the picture
uniform float glow = 0.0;
uniform float shine = 0.0;  // how much more of it there is with bloom
uniform float own_normals = 0.0;  // 1 for moving figures, which have no smooth normals
uniform float deep = 0.0;  // metres from the face of a wall to its joints, where the picture shows any
uniform float snow = 2.0;  // snow lies where a surface points up more than this

varying vec3 smooth_;

void vertex() {
	smooth_ = MODELVIEW_NORMAL_MATRIX * mix(unfold(UV2), NORMAL, own_normals);
	VERTEX = sway(VERTEX, NORMAL, UV, COLOR, TIME);
}

void fragment() {
#ifdef SEE
	if (!IN_SHADOW_PASS && gone(VERTEX, FRAGCOORD.xy, VIEW_MATRIX, INV_VIEW_MATRIX)) {
		discard;
	}
#endif
	vec2 uv = UV * size;
	float hollow = 1.0;
	vec3 side = vec3(0.0);
	if (deep > 0.0 && relief > 0.5) {
		// The axes of the picture on this face, in view space.
		vec2 dx = dFdx(uv);
		vec2 dy = dFdy(uv);
		vec3 px = dFdx(VERTEX);
		vec3 py = dFdy(VERTEX);
		float det = dx.x * dy.y - dx.y * dy.x;
		if (abs(det) > 1e-9) {
			vec3 u = (px * dy.y - py * dx.y) / det;
			vec3 v = (py * dx.x - px * dy.x) / det;
			vec3 su = u / max(dot(u, u), 1e-6);
			vec3 sv = v / max(dot(v, v), 1e-6);
			const vec3 LO = vec3(0.17, 0.2, 0.2);
			const vec3 HI = vec3(0.34, 1.0, 1.0);
			const vec3 MUCH = vec3(1.0, 0.0, 0.0);
			vec2 way = -vec2(dot(VIEW, su), dot(VIEW, sv)) / max(dot(VIEW, NORMAL), 0.35) * deep;
			vec3 hit = sink(skin, uv, way, dx, dy, LO, HI, MUCH);
			vec2 tilt = steep(skin, hit.xy, hit.z, 0.006, dx, dy, LO, HI, MUCH) / 0.006 * deep;
			uv = hit.xy;
			side = su * tilt.x + sv * tilt.y;
			hollow = 0.6 + 0.4 * hit.z;
		}
	}
	vec3 c = paint(texture(skin, uv, soft).rgb * tint, steps) * hollow;
	c *= mix(vec3(1.0), pow(COLOR.rgb, vec3(2.2)), painted);
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y + (grey(texture(skin, uv, 2.0).rgb) - 0.4) * 0.35;
	vec3 white = mix(vec3(0.44, 0.56, 0.72), vec3(0.6, 0.7, 0.8), smoothstep(0.3, 0.33, grey(texture(skin, UV * size * 0.35, 1.0).rgb)));
	c = mix(c, white, smoothstep(snow, snow + 0.03, up));
	// Corners are rounded by the light, and their edges are worn bright.
	vec3 round_ = normalize(smooth_);
	c *= 1.0 + 0.2 * smoothstep(0.08, 0.36, 1.0 - dot(round_, NORMAL));
	c *= mix(vec3(0.8, 0.78, 0.88), vec3(1.06, 1.03, 0.97), smoothstep(-0.6, 0.8, up));
	NORMAL = normalize(mix(NORMAL, round_, 0.22) - clamp(side, -0.9, 0.9));
	ALBEDO = dim(c);
	EMISSION = veiled(c * glow + flare(c) * glow * shine * bloom + c * lamplight((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));
	ROUGHNESS = 1.0;
}

#include "light.gdshaderinc"
