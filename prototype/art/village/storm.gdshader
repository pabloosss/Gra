shader_type sky;

// The moon and distant peaks are at infinity, even on the short view-distance
// preset. No TIME dependency, so the sky radiance can stay cached.
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;

float scatter(vec2 id) {
	vec3 v = fract(id.xyx * vec3(0.1031,0.11369,0.13787));
	v += dot(v,v.yzx + 33.33);
	return fract((v.x + v.y)*v.z);
}

// The ash texture has distinct edges. Let each octave fade to the texture
// average where it wraps, so neither the moon nor the clouds have seams.
float vapour(vec2 uv) {
	vec2 edge = abs(fract(uv)-0.5);
	float weight = 1.0-smoothstep(0.423,0.499,max(edge.x,edge.y));
	return mix(0.524,texture(clouds,uv).r,weight);
}

float stars(vec3 d) {
	vec2 uv = d.xz * (218.0 / (1.0 + max(d.y,0.0)));
	vec2 id = floor(uv);
	vec3 seed = vec3(scatter(id),scatter(id+3.1),scatter(id+19.2));
	vec2 offset = fract(uv) - seed.gb * 0.62 - 0.19;
	float radius = dot(offset,offset);
	return smoothstep(0.96,1.0,seed.r) * (1.0 - smoothstep(0.001,0.027,radius));
}

// Continuous across north. The second component is the slope of each facet.
vec2 crest(float heading, float count, float strip) {
	float x = heading * count;
	float id = floor(x);
	float a = scatter(vec2(mod(id,count),strip));
	float b = scatter(vec2(mod(id+1.0,count),strip));
	return vec2(mix(a,b,fract(x))-0.5,b-a);
}

vec3 peaks(vec3 d, vec3 air, float glow) {
	float angle = atan(d.x,-d.z) / TAU;
	vec2 ridge = crest(angle,21.0,3.0)*vec2(0.191,0.8)
		+ crest(angle,56.0,15.0)*vec2(0.122,0.52)
		+ crest(angle,117.0,31.0)*vec2(0.060,0.35);
	float line = 0.140 + ridge.x;
	float edge = smoothstep(-0.002,0.002,line - d.y);
	float slope = crest(angle + d.y*0.16,46.0,6.0).y;
	float facet = smoothstep(-0.36,0.36,ridge.y*0.09+slope);
	float relief = vapour(d.xz*1.52+vec2(-0.5,1.26)*d.y);
	facet = mix(facet,relief,0.55);
	vec3 stone = mix(vec3(0.155,0.175,0.261),vec3(0.247,0.307,0.392),facet);
	float haze = 1.0 - smoothstep(0.02,0.23,d.y);
	stone += vec3(0.144,0.068,0.035) * glow * (0.25 + 0.75 * facet);
	stone = mix(stone,vec3(0.242,0.272,0.358),haze*0.68);
	return mix(air,stone,edge);
}

void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 pole = normalize(vec3(0.216,0.411,-1.0));
	float disc = distance(d,pole);
	float up = max(0.0,d.y);
	float glow = smoothstep(-0.56,0.97,-d.z + 0.36*d.x);
	float setting = 1.0 - smoothstep(0.113,0.496,up);
	vec2 uv = d.xz * (0.192/(up+0.147)) + vec2(0.33,0.57);
	float high = vapour(uv * 0.78);
	float bank = vapour(uv * 1.36 - vec2(0.08,0.22));
	float detail = vapour(uv * 3.82);
	float cloud = 0.32*high + 0.53*bank + 0.15*detail;
	float halo = 1.0 - smoothstep(0.0,0.57,disc);
	float veil = smoothstep(0.36,0.625,cloud - 0.17 * halo);

	vec3 dusk = mix(vec3(0.37,0.407,0.54),vec3(0.955,0.531,0.243),glow);
	vec3 colour = mix(vec3(0.024,0.044,0.113),vec3(0.141,0.236,0.373),1.0 - smoothstep(0.24,0.96,up));
	colour = mix(colour,dusk,setting*setting);
	colour += vec3(0.316,0.433,0.531) * halo*halo;
	if (up > 0.19) {
		colour += vec3(0.62,0.78,1.0) * stars(d) * smoothstep(0.19,0.67,up);
	}
	vec3 ash = mix(vec3(0.043,0.060,0.122),vec3(0.172,0.229,0.326),high);
	ash *= 0.48 + 0.65*(1.0 - smoothstep(0.37,0.82,cloud));
	ash += vec3(0.32,0.40,0.43)*halo*halo;
	ash = mix(ash,dusk,setting * (0.87 - 0.78*veil));
	colour = mix(colour,ash,veil);
	colour += vec3(0.56,0.64,0.72) * pow(halo,12.0) * 0.64;
	float moon = 1.0 - smoothstep(0.060,0.063,disc);
	float maria = texture(clouds,(d.xy-pole.xy)*1.58+0.41).r;
	vec3 face = mix(vec3(0.754,0.79,0.818),vec3(1.0,0.978,0.874),smoothstep(0.22,0.61,maria));
	face = mix(face,vec3(1.0,0.98,0.935),smoothstep(0.046,0.06,disc));
	colour = mix(colour,face,moon*(1.0-0.47*veil));
	if (up < 0.34) {
		colour = peaks(d,colour,glow);
	}
	COLOR = mix(vec3(0.087,0.08,0.106),colour,smoothstep(-0.13,0.0,d.y));
}
