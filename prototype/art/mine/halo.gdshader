shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

// All lantern halos and mica specks share one mesh. Offset only in camera
// space and leave depth testing enabled so a tunnel wall hides the glow.
varying float energy;
void vertex() {
	float phase = dot(VERTEX, vec3(1.7, 0.6, 3.9));
	bool dust = COLOR.a < 0.05;
	vec4 p = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	if (dust) {
		p.y += 0.17 * sin(TIME * 0.95 + phase);
		p.x += 0.07 * cos(TIME * 1.17 + phase);
	}
	float pulse = 0.94 + 0.06 * sin(TIME * 4.1 + phase) + 0.035 * sin(TIME * 7.3);
	float near = smoothstep(0.1, 0.89, -p.z);
	float fade = 1.0 - smoothstep(12.0, 27.0, -p.z);
	energy = near * fade * pulse;
	p.xy += UV * COLOR.a * 2.5;
	p.z += dust ? 0.0 : 0.18;
	POSITION = PROJECTION_MATRIX * p;
}

void fragment() {
	float d = length(UV);
	float falloff = max(0.0, 1.0 - d);
	ALBEDO = COLOR.rgb;
	ALPHA = energy * falloff * falloff * (0.33 + 0.78 * pow(falloff, 10.0));
}
