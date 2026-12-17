shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = vec2(UV.x - 0.5, 1.0 - UV.y);
	float t = TIME * 0.071;
	float plume = texture(clouds, vec2(p.x * 0.5, UV.y * 0.7 + t)).r;
	p.x += (plume - 0.55) * 0.48 - p.y * 0.14;
	float edge = 1.0 - smoothstep(0.005, 0.11 + 0.39 * p.y, abs(p.x));
	float haze = texture(clouds, vec2(p.x, UV.y + 1.54 * t)).r;
	ALBEDO = mix(vec3(0.48, 0.23, 0.11), vec3(0.16, 0.17, 0.20), smoothstep(0.0, 0.38, p.y));
	ALPHA = edge * smoothstep(0.0, 0.23, p.y) * pow(1.0 - p.y, 1.4) * max(0.0, plume + haze - 0.61);
}
