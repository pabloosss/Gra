shader_type spatial;
render_mode diffuse_lambert, cull_disabled;

uniform sampler2D gravel : repeat_enable, filter_linear_mipmap;
varying vec3 stone;
varying vec3 face;

void vertex() {
	stone = VERTEX;
	face = NORMAL;
}

void fragment() {
	// Align long strata across adjoining faces, including around the corner.
	vec2 p = stone.xz;
	bool floor_side = face.y > 0.9;
	bool wall = abs(face.y) < 0.9;
	if (wall) {
		p = vec2(stone.x + stone.z, stone.y * 1.65 + 0.11*stone.z - 0.13*stone.x);
	}
	vec3 patch = texture(gravel, p * 0.032).rgb - 0.5;
	vec3 grain = texture(gravel, p * 0.158 + 0.023*patch.bg).rgb - 0.5;
	vec3 grit = texture(gravel, p * 0.525).rgb - 0.5;
	float cut = patch.b + 0.5*grain.r + 0.15*grit.b;
	float chips = smoothstep(0.255, 0.340, grit.b + grain.g*0.49);
	vec3 rock = COLOR.rgb;
	float damp = 0.0;
	if (floor_side) {
		// Rusty scree broken up by fine, glossier, slate-blue wet hollows.
		float wet = cut - 0.52*patch.r;
		damp = smoothstep(0.24, 0.31, wet);
		rock = mix(vec3(0.273,0.25,0.236),vec3(0.438,0.364,0.309),smoothstep(-0.15,0.26,patch.r + grain.r));
		rock *= 1.0 - 0.26*smoothstep(0.06,0.2,wet);
		rock += chips*vec3(0.139,0.122,0.109);
		rock = mix(rock,vec3(0.125,0.184,0.211) + 0.103*grain.b,damp);
		rock *= 1.0 + (0.42*grain.b + 0.36*grit.r)*(1.0 - 0.78*damp);
	} else {
		// A hairline of oxidised iron, and occasional polished mineral seams.
		float vein = abs(cut);
		float seam = (1.0-smoothstep(0.005,0.026,vein))*smoothstep(-0.05,0.23,patch.g);
		rock = mix(rock,vec3(0.202,0.262,0.305),smoothstep(-0.12,0.28,cut));
		rock += vec3(0.122,0.053,0.008)*smoothstep(0.025,0.38,patch.r+0.55*grain.g);
		rock *= 1.0 + 0.5*grain.b + 0.32*grit.g + 0.11*chips;
		rock += vec3(0.197,0.127,0.088)*seam;
		rock *= mix(0.37,1.0,smoothstep(0.0,0.93,stone.y)) * mix(1.0,0.48,smoothstep(2.92,4.52,stone.y));
		damp = 0.3 + seam*0.36;
	}
	ALBEDO = rock;
	ROUGHNESS = mix(0.94,0.29,damp);
	SPECULAR = mix(0.11,0.54,damp);
}
