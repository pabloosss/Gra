shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec4 low_tone : source_color;
uniform vec4 high_tone : source_color;
uniform int pattern : hint_enum("Earth","Pavers","Timber frame","Shingles","Rock");
varying vec3 place;
varying vec3 surface_normal;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	surface_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 n = abs(normalize(surface_normal));
	vec2 uv = n.y > 0.6 ? place.xz : (n.z > n.x ? place.xy : place.zy);
	vec3 grain_value = texture(grain, uv * 0.19).rgb;
	float wear = grain_value.r * 0.6 + grain_value.g * 0.4;
	float brightness = 1.0;
	if (pattern == 1 || pattern == 3 || pattern == 4) {
		vec2 stones = uv * (pattern == 3 ? vec2(2.4, 3.2) : vec2(1.38, 2.45));
		stones += (grain_value.gb - 0.5) * 0.18;
		stones.x += mod(floor(stones.y),2.0) * 0.5;
		vec2 edge = 0.5 - abs(fract(stones) - 0.5);
		float joint = smoothstep(0.012,0.085,min(edge.x,edge.y));
		brightness = mix(0.50,1.0,joint);
		wear = mix(wear,texture(grain,(floor(stones)+0.5)/32.0).r,0.45);
	} else if (pattern == 2) {
		vec2 panel = fract(uv / vec2(2.0,2.7));
		vec2 edge = min(panel,1.0-panel);
		float diagonal = abs(panel.x-panel.y);
		float plaster = smoothstep(0.022,0.047,min(min(edge.x,edge.y),diagonal));
		brightness = mix(0.33,1.0,plaster);
	}
	ALBEDO = mix(low_tone.rgb,high_tone.rgb,wear) * brightness;
	ROUGHNESS = 0.95;
}
