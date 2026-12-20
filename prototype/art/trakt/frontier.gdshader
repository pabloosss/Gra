shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D routes : repeat_disable, filter_linear_mipmap;
uniform vec4 bounds;
uniform vec3 reach;
uniform vec4 courtyard;
uniform vec4 ford;
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = world;
	vec3 d = (1.0 - texture(routes, (p - bounds.xy) / bounds.zw).rgb) * reach;
	vec2 yard = abs(p - courtyard.xy) - courtyard.zw;
	d.r = min(d.r, max(yard.x, yard.y) + 2.4);
	vec3 patch = texture(grain, p * 0.0048).rgb - 0.5;
	vec3 loam = texture(grain, p * 0.033 + patch.xy * 0.011).rgb - 0.5;
	vec3 grit = texture(grain, p * 0.19).rgb - 0.5;
	vec3 fine = texture(grain, p * 0.79).rgb - 0.5;
	float wear = dot(grit.rg, vec2(0.6,0.4));
	float crumbling = loam.b * 0.92 + grit.b * 0.75 + fine.g * 0.32;
	float earth = patch.r + loam.r * 0.62 + wear * 0.5;
	// Dry ochre pasture gives way to boggy ground in the west and a scar of
	// cinders cutting through the ruined eastern village towards the chapel.
	float bog = smoothstep(31.0, 75.0, -p.x + patch.b * 18.0);
	float burn = smoothstep(267.0, 349.0, -p.y + patch.g * 26.0)
		* smoothstep(-16.0, 9.0, p.x + patch.r * 21.0);
	vec3 soil = mix(vec3(0.202,0.242,0.165), vec3(0.433,0.372,0.233), smoothstep(-0.15,0.31,earth));
	vec3 mire = mix(vec3(0.115,0.176,0.177), vec3(0.319,0.39,0.253), smoothstep(-0.15,0.24,earth));
	vec3 ash = mix(vec3(0.15,0.131,0.161), vec3(0.421,0.304,0.242), smoothstep(-0.13,0.28,earth));
	soil = mix(mix(soil, mire, bog), ash, burn);
	// The two branches climb out of the ash fields into cooler shale
	// scree, with moss left only in pockets of the high pass.
	float highland = smoothstep(402.0,501.0,-p.y+patch.b*34.0);
	vec3 shale = mix(vec3(0.152,0.175,0.228),vec3(0.43,0.443,0.458),smoothstep(-0.18,0.36,earth));
	soil = mix(soil,shale,highland * (0.82 + loam.b * 0.34));
	soil *= 0.96 + 0.45 * loam.g + 0.38 * grit.r + 0.39 * fine.r;

	// Wheel ruts dissolve into the trampled ground around camps and doorways.
	float clearing = 1.0 - smoothstep(1.7, 3.65, d.b + 1.87 * crumbling);
	float trail = 1.0 - smoothstep(0.75, 1.62, d.g + crumbling + 0.41 * patch.r);
	float rut = abs(d.g - 0.54 + 0.25 * loam.r + 0.13 * grit.g);
	float groove = (1.0 - smoothstep(0.01,0.177,rut)) * (1.0-clearing) * smoothstep(-0.49,-0.05,loam.b + patch.b);
	vec3 mud = mix(vec3(0.625,0.446,0.261), vec3(0.469,0.384,0.272), bog);
	mud = mix(mud, vec3(0.542,0.354,0.253), burn);
	mud *= 0.94 + 0.41 * loam.r + 0.33 * grit.g + 0.32 * fine.r - 0.33 * groove;
	mud *= 1.0 - 0.12 * (1.0 - smoothstep(0.0,0.38,d.g)) * (1.0-clearing);
	soil = mix(soil, mud, max(trail,clearing));
	// Darken the rim of the wet hollows and let them reflect the sky.
	float hollow = bog * (1.0-max(trail,clearing)) * smoothstep(0.04,0.48,-earth - 0.44 * loam.g);
	soil *= 1.0 - 0.42 * smoothstep(0.42,0.67,hollow);
	soil = mix(soil, vec3(0.161,0.235,0.307) + 0.13 * loam.g, smoothstep(0.68,0.82,hollow));
	float chips = smoothstep(0.245,0.311,grit.r + fine.b*0.52);
	soil += vec3(0.114,0.098,0.087) * chips;

	// Worn paving has priority over the trails, even at their intersection.
	float erosion = d.r + crumbling;
	vec2 cell = p * vec2(1.74,2.77) + grit.gb * 0.19;
	cell.x += 0.5 * mod(floor(cell.y), 2.0);
	vec2 edge = abs(fract(cell) - 0.5);
	float bevel = max(max(edge.x,edge.y), 0.61 * (edge.x + edge.y));
	float stone = 1.0 - smoothstep(0.41, 0.495, bevel);
	float age = textureLod(grain,(floor(cell)+0.5)/32.0,0.0).r;
	vec3 rock = mix(vec3(0.29,0.26,0.21), vec3(0.83,0.71,0.55), age);
	vec3 clay = vec3(0.37,0.282,0.193) * (0.95 + wear);
	float sand = smoothstep(1.29, 2.2, erosion + (age - 0.5) * 0.85);
	float tread = 1.0 - smoothstep(0.0,0.24,abs(d.r - 0.82 + 0.18 * wear));
	vec3 road = mix(clay, rock, stone * (1.0-sand) * (0.85+0.3*grit.b));
	road *= (0.995 + 0.50 * wear + 0.31 * fine.r) * (1.0 - 0.27 * tread);
	float verge = max(smoothstep(1.61,2.57,erosion), smoothstep(2.42,2.85,d.r));
	vec3 ground = mix(road, soil, verge);
	// The planks sit just above the walkable surface. The stream tapers
	// towards both banks, leaving the nearby side paths clear.
	vec2 delta = p - ford.xy;
	vec2 brook = vec2(dot(delta, vec2(ford.w, -ford.z)), dot(delta, ford.zw));
	float bank = abs(brook.y + patch.r * 1.9 + loam.b * 0.94 + 0.24 * grit.g)
		+ 0.016 * brook.x * brook.x;
	float wet = 1.0 - smoothstep(2.42, 3.04, bank);
	ground = mix(ground, vec3(0.081, 0.113, 0.088) + grit.r * 0.097, wet * 0.83);
	if (bank < 2.45) {
		float wave = textureLod(grain, brook * vec2(0.07, 0.61) + vec2(TIME * 0.038, wear * 0.1), 0.0).r;
		vec3 water = mix(vec3(0.073,0.161,0.186),vec3(0.28,0.44,0.48),wave);
		water += vec3(0.37,0.55,0.59) * smoothstep(0.69, 0.94, wave + wear * 0.6);
		ground = mix(ground, water, 1.0 - smoothstep(2.16, 2.44, bank));
	}
	ALBEDO = ground;
	ROUGHNESS = 0.94;
}
