shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D stone : repeat_enable, filter_linear_mipmap;
varying vec3 pos;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}

void fragment() {
	// Scale the striations in metres, so the four faces read as one bank.
	vec2 uv = vec2(pos.x + pos.z, pos.y * 1.8);
	uv.y += uv.x * 0.39;
	float tone = texture(stone,uv*0.075).r;
	float lichen = texture(stone,uv*0.25).r;
	float moss = (1.0 - smoothstep(0.0,2.4,pos.y)) * smoothstep(0.28,0.64,tone);
	vec3 rock = mix(COLOR.rgb,vec3(0.115,0.168,0.153),moss * 0.8);
	float fissure = 1.0 - smoothstep(0.0,0.044,abs(tone - 0.445));
	float shade = 0.64 + tone*0.44 + lichen*0.27 - fissure*0.18;
	ALBEDO = rock * mix(1.0,shade,1.0 - smoothstep(4.0,8.0,pos.y));
}
