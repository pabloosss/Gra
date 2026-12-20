shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

varying float strength;
varying float heat;
varying float ripple;

void vertex() {
	float group = UV2.x;
	float i = UV2.y;
	float u = UV.y;
	float phase = i * 2.39996;
	float clock = TIME * 2.7;
	float lift = 0.003 * sin(TIME * 3.2);
	vec3 point = vec3(0.0,lift,0.0);
	vec2 offset = vec2(0.0);
	heat = 0.0;
	strength = 1.0;
	ripple = 0.0;
	if (group < 0.5) {
		offset = vec2(UV.x,u*2.0-1.0) * (0.112 + 0.003 * sin(clock*2.1));
	} else if (group < 1.5) {
		// The root cups the underside. Each strip curls inward as the tip breaks away.
		float wave = sin(phase + 11.0 * u - clock * 2.8);
		float angle = phase + 0.81 * u + 0.19 * wave + clock * 0.32;
		vec2 radial = vec2(cos(angle),sin(angle));
		float length_scale = 0.133 + 0.015 * sin(phase * 2.7 + clock * 1.6) + 0.014*cos(phase*0.71);
		float radius = (0.008 + 0.048*smoothstep(0.0,0.32,u)) * (1.0-u*u*0.68);
		radius += 0.004 * wave + u * 0.004 * cos(phase + clock*2.1);
		float width = (0.026 + 0.006*wave) * (1.0-u*u) * smoothstep(0.0,0.21,u);
		point.xz = radial * radius + vec2(-radial.y,radial.x) * width * UV.x;
		point.y += -0.040 + length_scale * u;
		point.x += u*u * (0.013*sin(9.0*u-clock*2.3) + 0.006*wave);
		heat = 0.76 - 0.72*u + 0.13*wave;
		strength = 0.85 * smoothstep(0.12,0.32,u) * (1.0-smoothstep(0.68,1.0,u));
		// Soften the intersections with the opaque core.
		vec3 view_offset = (MODELVIEW_MATRIX * vec4(point,0.0)).xyz;
		float silhouette = length(cross(normalize(MODELVIEW_MATRIX[3].xyz),view_offset));
		strength *= mix(0.09,1.0,smoothstep(0.029,0.048,silhouette / length(MODEL_MATRIX[0].xyz)));
		ripple = u*19.0 - clock*4.6 + phase;
	} else {
		float age = fract(clock * (0.49+0.13*sin(i)) + phase);
		float t = age + u*0.06;
		float angle = phase + t*1.35;
		point.xz = vec2(cos(angle),sin(angle)) * (0.048+t*(0.013+0.021*sin(i*3.1)));
		point.y += -0.023 + t*(0.138+0.024*cos(i));
		offset.x = UV.x * (0.0019+0.0006*cos(phase)) * (1.0-age*0.48);
		strength = smoothstep(0.0,0.23,age) * (1.0-smoothstep(0.60,1.0,age));
		heat = 1.0-0.8*age;
	}
	vec4 p = MODELVIEW_MATRIX * vec4(point,1.0);
	float model_scale = length(MODEL_MATRIX[0].xyz);
	// Put the glow just in front of the sphere, with matching projected size.
	if (group < 0.5) {
		float nearer = max(0.25,1.0-0.049*model_scale/length(p.xyz));
		p.xyz *= nearer;
		offset *= nearer;
	}
	p.xy += offset * model_scale;
	POSITION = PROJECTION_MATRIX * p;
}

void fragment() {
	vec2 dist = vec2(UV.x,UV.y*2.0-1.0);
	float alpha = strength;
	float temperature = heat;
	if (UV2.x < 0.5) {
		float halo = max(0.0,1.0-length(dist));
		alpha *= 1.14 * halo * halo * smoothstep(0.16,0.42,length(dist));
		temperature = 0.40*halo;
	} else if (UV2.x < 1.5) {
		float edge = abs(dist.x);
		float veins = sin(ripple + 3.4 * dist.x);
		alpha *= (1.0 - smoothstep(0.03,1.0,edge)) * (0.87 + 0.13 * veins);
		temperature += 0.15*veins - 0.25*edge;
	} else {
		alpha *= 1.0-smoothstep(0.2,1.0,length(dist));
	}
	vec3 color = mix(vec3(1.0,0.046,0.004),vec3(1.0,0.62,0.05),smoothstep(0.0,0.72,temperature));
	ALBEDO = mix(color,vec3(1.0,0.95,0.54),smoothstep(0.65,1.0,temperature));
	ALPHA = alpha;
}
