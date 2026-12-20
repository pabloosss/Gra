shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

varying float strength;

void vertex() {
	float id = UV2.x;
	vec3 origin = MODEL_MATRIX[3].xyz;
	vec3 view = CAMERA_POSITION_WORLD - origin;
	vec3 side = normalize(vec3(view.z,0.0,-view.x) + vec3(0.00001,0.0,0.0));
	strength = smoothstep(0.25,0.85,length(view.xz));
	vec3 point = origin + vec3(0.0,1.13,0.0);
	if (id < 0.5) {
		point = origin + vec3(UV.x * 1.36,0.106,UV.y * 1.36);
	} else if (id < 1.5) {
		point += side * UV.x * 1.20 + vec3(0.0,UV.y * 1.56,0.0);
	} else {
		float age = fract(id * 0.618 + TIME * (0.36 + 0.14*cos(id)));
		float a = id * 2.40 - age * 0.77;
		float radius = id < 14.0 ? 1.24 + 0.17 * age : 0.98 + age * (0.30 + 0.19*sin(id));
		vec2 orbit = vec2(cos(a),sin(a)) * radius;
		point += side * orbit.x * 0.80 + vec3(0.0,orbit.y*1.10 + age*0.23,0.0);
		float size = id < 14.0 ? 0.093 : 0.032 + 0.021 * cos(id);
		point += (side * UV.x + vec3(0.0,UV.y,0.0)) * size;
		strength *= sin(PI * age) * (1.0-smoothstep(1.0,1.26,orbit.y));
	}
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(point,1.0);
}

// Continuous spiral coordinates keep the water and its filaments seamless.
vec2 spin(vec2 p, float angle) {
	float c = cos(angle);
	float s = sin(angle);
	return vec2(c*p.x-s*p.y,s*p.x+c*p.y);
}

float gleam(vec2 p) {
	p = abs(p);
	float star = max(p.x,p.y) + 4.5*min(p.x,p.y);
	return max(0.0,1.0-star) + 0.25*pow(max(0.0,1.0-length(p)),3.0);
}

vec4 vortex(vec2 p) {
	float r = length(p);
	float t = TIME * 0.82;
	vec2 q = spin(p,t - 3.8*r);
	q += 0.077*sin(q.yx*6.0 + vec2(1.0,-0.5)*t);
	q += 0.028*sin(q.yx*15.0 - t);
	vec2 wave = sin(q*10.0 + vec2(t,-t));
	vec2 detail = sin(q.yx*29.0 - 1.7*wave + t);
	float drift = dot(wave,vec2(0.6,0.4)) + dot(detail,vec2(0.22,0.16));
	float fleck = sin(dot(q,vec2(71.0,39.0)) + 2.4*drift - 3.0*t);
	float foam = 0.028*drift + 0.007*fleck;
	float skin = r - 1.0 + foam;
	float rim = abs(skin);
	float swirl = abs(sin(19.0*r - 2.7*drift + 1.5*t + 0.18*fleck));
	float stream = mix(exp(-4.3*swirl),0.16,smoothstep(0.23,0.84,fwidth(swirl)));
	float light = exp(-3.6*rim);
	float lacing = exp(-42.0*abs(skin - 0.08*drift - 0.018*fleck));
	float arc = exp(-52.0*rim) + 0.52*lacing;
	float fire = light * (0.23 + 0.31*drift + 0.53*stream + 0.12*fleck);
	vec3 rgb = vec3(0.023,0.020,0.102) + vec3(0.06,0.09,0.28)*r;
	rgb += vec3(0.09,0.18,0.31) * (drift * 0.41 + 0.29 + 0.7*stream);
	rgb += mix(vec3(0.13,0.24,0.85),vec3(0.025,0.52,0.81),0.50+wave.x*0.49)*light + vec3(0.12,0.57,0.96)*fire;
	rgb += vec3(0.83,1.0,1.0)*arc;
	float alpha = 0.95 * (1.0 - smoothstep(-0.02,0.205,skin));
	alpha = max(alpha,min(1.0,fire+arc+light*0.52));
	alpha *= 1.0 - smoothstep(1.18,1.38,r);
	// The four-pointed seal echoes the jewel on the scroll.
	vec2 jewel = p * vec2(1.15,1.0) * (1.0 + 0.055*sin(t*3.0));
	float edge = abs(dot(abs(jewel),vec2(1.0))-0.219);
	float seal = exp(-77.0*edge);
	rgb += vec3(1.15,0.79,0.18)*seal + vec3(0.85,1.0,1.0)*gleam(jewel*5.0);
	rgb += vec3(0.06,0.36,0.84) * exp(-length(jewel)*9.2);
	// Taper into the pool of light on the ground.
	alpha *= smoothstep(-1.04,-0.87,p.y);
	return vec4(rgb,alpha);
}

vec4 sigil(vec2 p) {
	float r = length(p);
	float a = atan(p.y,p.x) - TIME * 0.18;
	float d = abs(r - 0.78);
	float inset = abs(r - 0.66);
	float edge = 1.0 + min(1.0,35.0*fwidth(r));
	float cuts = smoothstep(0.3,0.65,abs(sin(a * 6.0)));
	float line = exp(-140.0*d/edge) + exp(-99.0*inset/edge)*cuts;
	float peak = abs(abs(r-0.72) + abs(sin(6.0*a))*0.16 - 0.11);
	line += exp(-130.0*peak/edge);
	float pool = 1.0-smoothstep(0.0,0.50,r);
	float halo = exp(-14.0*d) + 1.36*pool;
	vec3 rgb = vec3(0.015,0.45,0.97) + vec3(0.7,0.55,0.22)*line + vec3(0.21,0.45,0.0)*pool;
	return vec4(rgb,clamp(line + 0.55*halo + 0.24*(1.0-smoothstep(0.0,0.74,r)),0.0,1.0));
}

void fragment() {
	vec4 color;
	if (UV2.x < 0.5) {
		color = sigil(UV);
	} else if (UV2.x < 1.5) {
		color = vortex(UV * vec2(1.50,1.42));
	} else {
		float rune = 0.0;
		if (UV2.x < 14.0) {
			vec2 p = abs(UV);
			float diamond = abs(p.x * 1.35 + p.y - 0.64);
			float crossbar = mod(UV2.x,2.0) < 1.0 ? p.x : p.y;
			rune = (1.0-smoothstep(0.055,0.16,min(diamond,crossbar))) * (1.0-smoothstep(0.75,1.0,length(p)));
		}
		float spark = gleam(UV);
		vec3 tint = UV2.x < 14.0 ? vec3(1.0,0.85,0.46) : vec3(0.51,0.93,1.0);
		color = vec4(tint+spark*0.72,clamp(rune+spark*1.6,0.0,1.0));
	}
	ALBEDO = color.rgb;
	ALPHA = color.a * strength;
}
