shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 glow : source_color;
uniform vec4 ember : source_color;
uniform float twist = 1.0;
varying vec4 tint;

void vertex() {
	// All strips share this topology. UV.x follows the strip, UV.y crosses it.
	float u = UV.x;
	float side = UV.y;
	float i = UV2.x;
	float phase = i * 2.4;
	float clock = TIME * 5.2;
	float angle = phase + clock;
	float radius = 0.0;
	float width = 0.0;
	float depth = 0.0;
	float strength = 1.0;
	float heat = 0.0;
	if (UV2.y < 0.5) {
		// Twisting tongues follow the velocity vector. Local +Z points backwards.
		float wave = sin(phase + u * 10.0 - clock * 3.2);
		angle += (wave * 0.35 + u * 3.3) * twist;
		radius = (0.127 + wave * 0.032) * smoothstep(0.0,0.22,u) * (1.0-u*0.68);
		depth = -0.125 + u * (1.19 + 0.25 * sin(phase + clock*1.6));
		width = (1.0-u) * (0.076 + 0.017 * wave) * smoothstep(-0.02,0.09,u);
		strength = (1.0-u) * 0.65;
		heat = (1.0-u) * (0.47 + 0.22 * wave);
	} else if (UV2.y < 1.5) {
		// Broken bands silhouette the ball even when seen from directly behind.
		angle = phase + u * 1.72 - clock * 1.35;
		radius = 0.155 + 0.031 * sin(3.0 * angle + clock) + side * (1.0-u) * 0.037;
		width = 0.0;
		depth = 0.085 * sin(2.0 * angle + phase) + u * 0.17;
		strength = 0.93 * (1.0-u);
		heat = 0.76 - u*0.55;
	} else {
		// Each spark has a different release time, radius and flight speed.
		float age = fract(clock * (0.37 + 0.11 * sin(i)) + phase);
		float t = age + u * 0.069;
		angle = phase + t * twist;
		radius = 0.072 + t * (0.16 + 0.17 * sin(phase));
		width = (1.0-u) * 0.014;
		depth = t * (0.83 + 0.59 * cos(i));
		strength = sin(age * PI);
		heat = 1.0-age;
	}
	vec2 axis = vec2(cos(angle),sin(angle));
	VERTEX = vec3(axis * radius + vec2(-axis.y,axis.x) * side * width,depth);
	// Prevent the tail from filling the view as the spell leaves the caster.
	float distance_from_eye = -(MODELVIEW_MATRIX * vec4(VERTEX,1.0)).z;
	strength *= smoothstep(0.55,2.1,distance_from_eye);
	tint = vec4(mix(ember.rgb,glow.rgb,heat),strength);
}

void fragment() {
	ALBEDO = tint.rgb;
	ALPHA = tint.a * (1.0-0.8*abs(UV.y));
}
