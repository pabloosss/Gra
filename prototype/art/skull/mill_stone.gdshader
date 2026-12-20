shader_type spatial;
render_mode diffuse_lambert, cull_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 site;
varying vec3 face;
void vertex() {
	site = VERTEX;
	face = abs(NORMAL);
}
void fragment() {
	vec2 p = face.y > 0.6 ? site.xz : (face.z > face.x ? site.xy : site.zy);
	vec3 moss = texture(grain,p*0.145).rgb - 0.5;
	vec3 grit = texture(grain,p*0.87).rgb - 0.5;
	float damp = smoothstep(0.12,0.44,moss.g + grit.b*0.54) * (1.0-smoothstep(0.2,1.43,site.y));
	float contact = mix(0.48,1.0,smoothstep(0.03,0.55,site.y)) * mix(1.0,0.54,smoothstep(3.43,4.66,site.y));
	float shade = 0.91 + 0.42*moss.b + 0.47*grit.b + 0.23*grit.g;
	ALBEDO = COLOR.rgb * shade * contact * mix(vec3(1.0),vec3(0.38,0.57,0.66),damp);
	ROUGHNESS = mix(0.91,0.42,damp);
	SPECULAR = 0.14;
}
