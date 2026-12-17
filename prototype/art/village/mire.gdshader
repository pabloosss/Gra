shader_type spatial;

uniform sampler2D trail : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;

void fragment() {
	vec4 earth = texture(trail, UV);
	float wet = smoothstep(0.25, 0.85, earth.a);
	vec2 p = UV * 11.0;
	float grit = texture(grain, p).r - 0.5;
	float ripple = texture(grain, p + vec2(0.0, 0.018 * TIME)).r - 0.5;
	ALBEDO = earth.rgb * (1.0 + 0.34 * grit);
	ROUGHNESS = mix(0.89, 0.215, wet);
	SPECULAR = mix(0.14, 0.63, wet);
	NORMAL_MAP = vec3(0.5 + 0.24 * grit, 0.5 + 0.16 * ripple, 1.0);
	NORMAL_MAP_DEPTH = mix(0.73, 0.16, wet);
	float fresnel = pow(1.0 - max(dot(VIEW, NORMAL), 0.0), 3.0);
	EMISSION = vec3(0.092, 0.128, 0.19) * (0.42 + fresnel) * wet;
}
