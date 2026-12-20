shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 tint : source_color;
uniform bool nearby = false;
uniform float age = -1.0;
varying vec4 light_color;
varying float sweep;

void vertex() {
	float group = UV2.x;
	float i = UV2.y;
	float u = 0.5+0.5*UV.y;
	float phase = i*2.4;
	float clock = TIME*2.3 + MODEL_MATRIX[3].x*0.9;
	float release = smoothstep(0.0,0.16,age)*(1.0-smoothstep(0.16,0.35,age));
	float flash = smoothstep(0.33,0.59,age)*(1.0-smoothstep(0.61,1.44,age));
	float idle = (0.76+0.17*sin(clock)) * (nearby ? 1.0 : 0.59);
	float strength = 0.0;
	sweep = UV.x*2.2-clock*1.67+phase;
	vec3 color = tint.rgb;
	vec3 point = vec3(0.0,0.59,0.04);
	vec2 offset = vec2(0.0);

	if (group < 0.5) {
		// The horizontal sliver of light stays in the joint until the lid moves.
		strength = (idle+release*0.9)*(1.0-smoothstep(0.29,0.44,age));
		float side = mod(i,2.0)*2.0-1.0;
		float h = 0.608+UV.y*(0.033+release*0.043);
		if (i < 2.0) {
			point = vec3(side*(0.417+UV.x*0.246),h,0.429);
		} else {
			point = vec3(side*0.689,h,UV.x*0.39);
		}
	} else if (group < 1.5) {
		point = vec3(0.0,0.514,0.552);
		strength = (idle+release*1.5)*(1.0-smoothstep(0.18,0.33,age));
		offset = UV*vec2(1.25,1.0)*(0.145+0.105*release);
	} else if (group < 2.5) {
		point = vec3(0.0,0.704,0.182);
		strength = flash*0.78;
		offset = UV*vec2(0.94,0.65)*flash;
	} else if (group < 3.5) {
		// Fans of light rise out of the box and taper with distance.
		float x = (i-6.0)/6.0;
		float height = (1.11 + 0.46*sin(phase*1.3+1.6))*smoothstep(0.37,0.71,age);
		point.x = x*(0.34 + u*0.50) + u*0.08*sin(age*3.4+phase);
		point.z = 0.07+0.14*cos(phase)+u*0.28*sin(phase);
		point.y += u*height;
		offset.x = UV.x*(0.021+u*(0.13+0.09*cos(i*1.7)));
		strength = flash*(0.38+0.10*sin(phase+age*7.0));
		color = mix(color,vec3(1.0,0.88,0.46),0.38*(1.0-u));
	} else {
		// A staggered fountain of glints. The long-lived motes fade last.
		float t = clamp((age-0.42-0.26*fract(i*0.357))/(0.93+0.19*sin(i*1.76)),0.0,1.0);
		float radius = 0.12+t*(0.76+0.39*sin(phase*1.83));
		point.xz += vec2(sin(phase),cos(phase)*0.60)*radius;
		point.y += t*(3.52+1.14*sin(i*3.1+1.5)-3.30*t);
		float twinkle = 0.5+0.5*sin(phase+t*18.0);
		strength = smoothstep(0.0,0.07,t)*(1.0-smoothstep(0.51,1.0,t));
		offset = UV*(0.021+0.046*twinkle*twinkle)*strength;
		color = mix(color,vec3(1.0,0.90,0.55),0.78*twinkle);
	}
	vec4 p = MODELVIEW_MATRIX * vec4(point,1.0);
	strength *= smoothstep(0.18,0.67,-p.z)*(1.0-smoothstep(11.0,18.0,-p.z));
	p.xy += offset;
	light_color = vec4(color,strength);
	POSITION = PROJECTION_MATRIX*p;
}

void fragment() {
	vec3 color = light_color.rgb;
	vec2 dist = abs(UV);
	float falloff;
	if (UV2.x < 0.5) {
		color += vec3(1.0,0.88,0.56)*0.67*pow(max(0.0,sin(sweep)),12.0);
		falloff = pow(max(0.0,1.0-dist.y),2.2)*(1.0-smoothstep(0.86,1.0,dist.x));
	} else if (UV2.x > 2.5 && UV2.x < 3.5) {
		falloff = (1.0-dist.x)*(1.0-dist.x)*(0.5-0.5*UV.y);
	} else {
		float kernel = max(0.0,1.0-length(UV));
		float star = max(0.0,1.0-max(dist.x,dist.y)-min(dist.x,dist.y)*3.2);
		falloff = kernel*kernel*(UV2.x > 3.5 ? 0.40 : 0.65);
		if (UV2.x < 1.5 || UV2.x > 3.5) falloff += star*1.95;
	}
	ALBEDO = color;
	ALPHA = light_color.a*falloff;
}
