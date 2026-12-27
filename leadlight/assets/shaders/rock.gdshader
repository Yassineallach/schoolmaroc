shader_type spatial;
// Rock with pale veins and worn edges, and moss where it faces up.
// Vertex colour: red is the shade between the parts, green how much of an edge a corner is, blue where turf hangs over.
render_mode specular_disabled;
#include "paint.gdshaderinc"
#include "lamp.gdshaderinc"
#ifdef SEE
#include "see.gdshaderinc"
#endif
#include "relief.gdshaderinc"
#include "turf.gdshaderinc"
uniform sampler2D high : filter_linear_mipmap, repeat_enable;
uniform float deep = 0.09;  // metres from the faces of the rock to its cracks
uniform sampler2D skin : filter_linear_mipmap, repeat_enable;
uniform sampler2D turf : filter_linear_mipmap, repeat_enable;
uniform vec3 light_rock : source_color;
uniform vec3 dark_rock : source_color;
uniform vec3 low : source_color;  // the two greens of the ground
uniform vec3 high_ : source_color;
uniform float size = 0.3;
uniform float moss = 0.0;
uniform float snow = 0.0;  // 1 puts snow in the place of moss
uniform float plain = 0.0;  // 1 for rock without vertex colours
varying vec3 place;
varying vec3 up_;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up_ = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
#ifdef SEE
	if (!IN_SHADOW_PASS && gone(VERTEX, FRAGCOORD.xy, VIEW_MATRIX, INV_VIEW_MATRIX)) {
		discard;
	}
#endif
	// The core of a cliff gets darker on its way down.
	vec2 own = mix(COLOR.rg, vec2(mix(0.6, 0.22, smoothstep(0.0, 0.7, UV.x / max(UV.y, 0.01))), 0.0), plain);
	vec3 a = abs(up_);
	vec2 at = a.y > max(a.x, a.z) ? place.xz : (a.x > a.z ? place.zy : place.xy);
	vec3 seen = CAMERA_POSITION_WORLD - place;
	float close = smoothstep(58.0, 40.0, length(seen));
	float hollow = 1.0;
	if (relief > 0.5 && close > 0.0) {
		vec3 flat_ = a.y > max(a.x, a.z) ? vec3(seen.xz, seen.y) : (a.x > a.z ? vec3(seen.zy, seen.x) : vec3(seen.xy, seen.z));
		vec3 sun = a.y > max(a.x, a.z) ? vec3(sun_way.xz, sun_way.y) : (a.x > a.z ? vec3(sun_way.zy, sun_way.x) : vec3(sun_way.xy, sun_way.z));
		float facing = a.y > max(a.x, a.z) ? up_.y : (a.x > a.z ? up_.x : up_.z);
		vec2 dx = dFdx(at) * size;
		vec2 dy = dFdy(at) * size;
		const vec3 LO = vec3(0.0);
		const vec3 HI = vec3(1.0);
		const vec3 MUCH = vec3(1.0, 0.0, 0.0);
		vec3 hit = sink(high, at * size, -flat_.xy / max(abs(flat_.z), 0.35 * length(seen)) * deep * close * size, dx, dy, LO, HI, MUCH);
		vec2 tilt = steep(high, hit.xy, hit.z, 0.006, dx, dy, LO, HI, MUCH) / 0.006 * size * deep * close;
		float sunny = sun.z * facing > 0.05 ? open_to(high, hit.xy, hit.z, sun.xy / max(abs(sun.z), 0.35) * deep * size, dx, dy, LO, HI, MUCH) : 1.0;
		hollow = mix(1.0, (0.86 + 0.14 * smoothstep(0.0, 0.5, hit.z)) * mix(0.84, 1.0, sunny), close);
		at = hit.xy / size;
		vec3 bent = a.y > max(a.x, a.z) ? vec3(tilt.x, 0.0, tilt.y) : (a.x > a.z ? vec3(0.0, tilt.y, tilt.x) : vec3(tilt, 0.0));
		NORMAL = normalize((VIEW_MATRIX * vec4(normalize(up_ - bent), 0.0)).xyz);
	}
	vec3 t = texture(skin, at * size).rgb;
	vec3 far = texture(skin, at.yx * size * 0.23 + 0.4).rgb;
	// One calm grey with broad blotches and brushwork, and long pale cracks.
	float tone = 0.5 + 0.34 * (far.g - 0.5) + 0.75 * (t.r - 0.55);
	vec3 c = mix(mix(dark_rock, light_rock, 0.3), light_rock, smoothstep(0.05, 1.0, tone));
	c *= mix(vec3(0.94, 0.98, 1.06), vec3(1.06, 1.01, 0.94), t.b);
	c = mix(c, light_rock * vec3(1.16, 1.06, 0.9), 0.45 * smoothstep(0.3, 1.0, up_.y));
	c *= mix(vec3(0.31, 0.35, 0.39), vec3(1.0), own.r);
	c = mix(c, light_rock * 1.18, 0.65 * own.g * smoothstep(0.2, 0.6, t.g + 0.3 * up_.y) * (0.3 + 0.7 * own.r));
	float grown = up_.y * 0.8 + (far.g - 0.5) * 0.9 + (t.g - 0.5) * 0.5;
	// On a steep face the turf runs down in strands.
	vec2 along = place.xz + vec2(place.y * 0.35);
	vec3 fur = texture(turf, along * 0.33).rgb;
	vec3 wide = texture(turf, along * 0.071 + 0.3).rgb;
	fur = mix(fur, vec3(0.42 + 0.3 * fur.g, fur.g, 0.0), snow);
	// The core of a cliff has no colours, but knows how deep each spot lies.
	float below = mix(COLOR.b, clamp(1.05 - UV.x / 0.6, 0.0, 1.0) * step(0.01, UV.y), plain);
	float hangs = below + (fur.r - 0.45) * 0.5 + (wide.g - 0.5) * 0.7 + 0.25 * max(up_.y, 0.0);
	float cover = max(moss * smoothstep(0.6, 0.72, grown + 0.16 * snow), smoothstep(0.62, 0.7, hangs));
	// It throws a little shade on the stone below, and its rim catches the light.
	c *= 1.0 - 0.35 * smoothstep(0.46, 0.62, hangs) * (1.0 - cover);
	vec3 green = turf_of(fur, wide, low, high_);
	green = mix(green, high_ * 1.08, 0.5 * (1.0 - smoothstep(0.66, 0.86, hangs)) * step(0.1, below));
	c = mix(c, green, cover);
	c *= mix(hollow, 1.0, 0.7 * cover);
	ALBEDO = dim(c);
	EMISSION = veiled(c * lamplight(place));
	ROUGHNESS = 1.0;
}

#include "light.gdshaderinc"
