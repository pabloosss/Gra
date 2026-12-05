shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec4 hot : source_color = vec4(1.0,0.8,0.35,1.0);
uniform vec4 tip : source_color = vec4(0.95,0.23,0.06,1.0);
varying float height;
void vertex() {
	height = UV.y;
	float phase = TIME*4.2 + MODEL_MATRIX[3].x;
	VERTEX.x += (1.0-UV.y) * 0.085 * sin(phase+VERTEX.y*2.0);
	VERTEX.z += (1.0-UV.y) * 0.06 * cos(phase*1.3);
}
void fragment() {
	ALBEDO = mix(tip.rgb,hot.rgb,smoothstep(0.05,0.75,height));
}
