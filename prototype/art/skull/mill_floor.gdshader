shader_type spatial;
render_mode diffuse_lambert;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec2 tile;
void vertex() {
	tile = VERTEX.xz;
}
void fragment() {
	vec3 grit = texture(grain,tile*0.19).rgb;
	vec2 p = tile * vec2(0.92,1.46) + 0.14*(grit.gb - 0.5);
	p.x += mod(floor(p.y),2.0) * 0.5;
	vec2 joint = 0.5 - abs(fract(p)-0.5);
	float stone = smoothstep(0.001,0.047,min(joint.x,joint.y));
	float shade = 0.44 + 0.77*grit.b + texture(grain,floor(p)*0.081).r*0.33;
	vec3 flags = mix(vec3(0.072,0.066,0.078),vec3(0.20,0.17,0.133),stone)*shade;
	// In the low gallery the middle path and the raised plinth stay dry.
	float bank = abs(tile.x) - 1.61 - 4.7*smoothstep(3.1,7.6,-tile.y) + (grit.r-0.5)*1.32;
	float shallows = smoothstep(-0.2,0.2,bank);
	float wave = texture(grain,tile*vec2(0.16,0.49)+vec2(0.0,0.04*TIME)).b;
	float ripples = texture(grain,tile*vec2(0.28,1.12)+vec2(0.023*TIME,wave*0.21)).r;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX*vec4(vec3(wave-0.5,0.0,ripples-0.5)*0.19*shallows,0.0)).xyz);
	ALBEDO = mix(flags,vec3(0.036,0.086,0.103)*(0.86+ripples),shallows);
	ROUGHNESS = mix(0.91,0.13,shallows);
	SPECULAR = mix(0.13,0.78,shallows);
}
