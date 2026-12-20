shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

varying vec3 local;

void vertex() {
	local = NORMAL;
	vec3 warp = sin(local.zxy * 4.0 - TIME * vec3(3.0, 5.2, 2.4));
	VERTEX *= 1.0 + 0.046 * dot(warp, local) + 0.017 * sin(TIME * 6.0);
	VERTEX.y += 0.003 * sin(TIME * 3.2);
}

void fragment() {
	// Advect incandescent veins up and around the curved surface, without UV seams.
	vec3 p = local * 3.7;
	float t = TIME * 1.8;
	p.y -= t;
	p += 1.1 * sin(p.zxy * 0.82 + vec3(t,-t,0.0));
	p += 0.45 * cos(p.yzx * 2.4 - t);
	p += 0.16 * sin(p.zxy * 5.1 + t);
	float flow = dot(sin(p),cos(p.yzx));
	float vein = 1.0 - smoothstep(0.05,0.5,abs(flow));
	float center = clamp(dot(NORMAL,VIEW),0.0,1.0);
	float heat = 0.26 + 0.66 * center + 0.22 * flow + 0.29 * vein - 0.14 * local.y;
	vec3 color = mix(vec3(0.86,0.035,0.002),vec3(1.0,0.49,0.015),smoothstep(0.05,0.69,heat));
	color = mix(color,vec3(1.0,0.98,0.62),smoothstep(0.61,1.13,heat));
	// Pick up the hot rim where the flame curls around the heart.
	ALBEDO = mix(color, vec3(1.0,0.44,0.035), 1.0 - smoothstep(0.0,0.28,center));
}
