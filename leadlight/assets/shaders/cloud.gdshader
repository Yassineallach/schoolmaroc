shader_type spatial;
// Painted clouds that always face the camera. One picture holds four of them.
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D skin : filter_linear_mipmap, repeat_disable;
uniform vec3 lit : source_color = vec3(1.0, 0.99, 0.96);
uniform vec3 shade : source_color = vec3(0.6, 0.76, 0.92);
uniform vec3 glow : source_color = vec3(1.0);  // a second light, on every other cloud
uniform float much = 0.0;
uniform float show = 1.0;
varying float pick;

void vertex() {
	pick = INSTANCE_CUSTOM.r;
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size.x, INV_VIEW_MATRIX[1] * size.y, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec4 t = texture(skin, vec2((UV.x + floor(pick * 3.99)) / 4.0, UV.y));
	ALBEDO = mix(shade, mix(lit, glow, much * smoothstep(0.3, 0.8, fract(pick * 7.0))), smoothstep(0.25, 0.85, t.r));
	ALPHA = smoothstep(0.4, 0.5, t.a) * show;
}
