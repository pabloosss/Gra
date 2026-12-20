shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

uniform float strength_scale = 1.0;
varying float strength;

void vertex() {
	vec4 p = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float kind = UV2.y;
	strength = 1.0;
	if (kind > 1.5) {
		float age = fract(kind * 0.61 + TIME * (0.55 + 0.12 * sin(kind)));
		float flicker = 0.80 + 0.20 * sin(TIME * 6.0 + kind);
		strength = sin(age * PI) * flicker;
		p.xyz += mat3(VIEW_MATRIX) * vec3(0.09 * cos(kind + age * 3.2), age * (0.26 + 0.16 * sin(kind * 2.8)), 0.0);
		p.xy += UV * (0.047 + 0.016 * cos(kind * 4.1)) * (0.65 + 0.35 * strength);
	}
	POSITION = PROJECTION_MATRIX * p;
}

void fragment() {
	float depth = length(VERTEX);
	float fade = smoothstep(0.9, 2.05, depth) * (1.0 - smoothstep(13.0, 25.0, depth));
	float core;
	float glow;
	if (UV2.y < 0.5) {
		// Inward-tapered arrowheads and two fine trails of molten gold.
		float flow = UV.x - TIME * 1.42;
		float x = mod(flow + 1.1, 2.2) - 1.1;
		float y = abs(UV.y);
		float edge = abs(x + y * 0.76 - 0.30);
		float width = max(0.007, min(fwidth(edge), 0.14));
		float span = 1.0 - smoothstep(0.52, 0.70, y);
		float stroke = 0.135 - y * 0.15;
		core = (1.0 - smoothstep(stroke - width, stroke + width, edge)) * span;
		glow = exp(-edge * 5.3) * span * 0.9;
		float wire = abs(y - 0.13 - 0.08 * sin(flow * 2.856));
		float pulse = 0.68 + 0.32 * cos(flow * 2.856);
		core += exp(-wire * 56.0) * pulse * 0.4;
		glow += exp(-wire * 9.0) * pulse * 0.5 + exp(-y * 4.0) * 0.27;
		fade *= smoothstep(0.6, 1.5, UV2.x);
	} else if (UV2.y < 1.5) {
		float r = length(UV);
		float a = atan(UV.y, UV.x);
		float sigil = abs(r - 0.69);
		float rim = abs(r - 0.79);
		float gaps = smoothstep(0.12, 0.36, abs(sin(a * 4.0 - TIME * 0.5)));
		core = exp(-sigil * 60.0) + exp(-rim * 82.0) * gaps;
		glow = exp(-sigil * 12.0) * (0.61 + 0.2 * sin(TIME * 3.0));
	} else {
		vec2 d = abs(UV);
		core = max(0.0, 1.0 - max(d.x,d.y) - min(d.x,d.y)*3.0) * 2.3;
		glow = pow(max(0.0, 1.0 - length(d)), 2.3);
	}
	ALBEDO = vec3(1.0, 0.79, 0.31) * core + vec3(1.0, 0.42, 0.06) * glow;
	ALPHA = fade * strength * strength_scale;
}
