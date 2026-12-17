shader_type sky;

uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;

// Light seeping through the low cloud bank over the road to the mill.
void sky() {
	vec3 d = normalize(EYEDIR);
	vec2 uv = d.xz * (0.18 / (max(d.y, 0.0) + 0.19)) + vec2(0.33, 0.57);
	float bank = texture(clouds, uv).r * 0.78 + texture(clouds, uv * 2.71).r * 0.22;
	float horizon = 1.0 - smoothstep(-0.035, 0.38, d.y);
	float light = distance(d, normalize(vec3(0.213, 0.367, -1.0)));
	float hole = 1.0 - smoothstep(0.025, 0.66, light);
	vec3 sky = mix(vec3(0.036, 0.056, 0.105), vec3(0.29, 0.39, 0.51), horizon);
	sky += vec3(0.52, 0.56, 0.47) * hole * hole;
	sky += vec3(0.58, 0.49, 0.33) * (1.0 - smoothstep(0.048, 0.051, light));
	vec3 shade = mix(vec3(0.025, 0.035, 0.067), vec3(0.145, 0.16, 0.215), bank);
	float cover = smoothstep(0.31, 0.66, bank - hole * 0.24);
	sky = mix(sky, shade, 0.98 * cover);
	float embers = 1.0 - smoothstep(0.0, 0.175, abs(d.y) + bank * 0.075);
	sky += vec3(0.56, 0.204, 0.047) * embers;
	COLOR = mix(vec3(0.108, 0.086, 0.095), sky, smoothstep(-0.13, 0.0, d.y));
}
