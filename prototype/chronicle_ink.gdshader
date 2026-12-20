shader_type canvas_item;

uniform bool locked = false;
void fragment() {
	if (locked) {
		float value = dot(COLOR.rgb, vec3(0.299, 0.587, 0.114));
		COLOR.rgb = value * vec3(0.80, 0.81, 0.84) + vec3(0.035);
	}
}
