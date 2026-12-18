extends RefCounted

# Distance to the nearest stretch of road, including at the crossings. Use the
# same world-space pattern on both pieces of mesh where their corners overlap.
const PAVERS := """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec4 soil_low : source_color;
uniform vec4 soil_high : source_color;
uniform vec2 origins[7];
uniform vec2 segments[7];
uniform vec4 courtyard;
varying vec2 world;

void vertex() {
	VERTEX.y *= 0.40;
	NORMAL = vec3(0.0,1.0,0.0);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = world;
	vec2 yard = abs(p - courtyard.xy) - courtyard.zw;
	float d = max(yard.x, yard.y) + 2.4;
	for (int i = 0; i < 7; i++) {
		vec2 delta = p - origins[i];
		vec2 edge = segments[i];
		float t = clamp(dot(delta, edge) / max(dot(edge, edge), 0.001), 0.0, 1.0);
		d = min(d, length(delta - edge * t));
	}

	vec3 grit = texture(grain, p * 0.19).rgb;
	vec3 fine = texture(grain, p * 1.07).rgb;
	float wear = dot(grit.rg, vec2(0.6,0.4));
	vec3 soil = mix(soil_low.rgb, soil_high.rgb, wear);
	float erosion = d + (grit.b - 0.5) * 1.3 + (fine.g - 0.5) * 0.46;
	vec2 cell = p * vec2(1.74,2.77) + (grit.gb - 0.5) * 0.19;
	cell.x += 0.5 * mod(floor(cell.y), 2.0);
	vec2 edge = abs(fract(cell) - 0.5);
	float bevel = max(max(edge.x,edge.y), 0.61 * (edge.x + edge.y));
	float stone = 1.0 - smoothstep(0.41, 0.495, bevel);
	float age = texture(grain,(floor(cell)+0.5)/32.0).r;
	vec3 rock = mix(vec3(0.29,0.26,0.21), vec3(0.83,0.71,0.55), age);
	vec3 clay = vec3(0.37,0.282,0.193) * (0.45 + wear);
	float sand = smoothstep(1.29, 2.2, erosion + (age - 0.5) * 0.85);
	float tread = 1.0 - smoothstep(0.0,0.24,abs(d - 0.82 + 0.18 * (wear - 0.5)));
	vec3 road = mix(clay, rock, stone * (1.0-sand) * (0.7+0.3*grit.b));
	road *= (0.59 + 0.50 * wear + 0.31 * fine.r) * (1.0 - 0.27 * tread);
	float verge = max(smoothstep(1.71,2.4,erosion), smoothstep(2.15,2.4,d));
	ALBEDO = mix(road, soil, verge);
	ROUGHNESS = 0.94;
}
"""

static func lay(world: Node3D):
	var ground := world.get_node("Ziemia") as MeshInstance3D
	var earth := ground.get_active_material(0) as ShaderMaterial
	var road := ShaderMaterial.new()
	road.shader = Shader.new()
	road.shader.code = PAVERS
	road.set_shader_parameter("grain",earth.get_shader_parameter("grain"))
	road.set_shader_parameter("soil_low",earth.get_shader_parameter("low_tone"))
	road.set_shader_parameter("soil_high",earth.get_shader_parameter("high_tone"))
	var origins := PackedVector2Array()
	var segments := PackedVector2Array()
	for i in 7:
		var path := world.get_node("Droga%d" % i) as MeshInstance3D
		var length := (path.mesh as BoxMesh).size.z-1.0
		var segment := path.basis.z*length
		var start := path.position - segment*0.5
		origins.append(Vector2(start.x,start.z))
		segments.append(Vector2(segment.x,segment.z))
		path.material_override = road
	road.set_shader_parameter("origins",origins)
	road.set_shader_parameter("segments",segments)
	var plaza := world.get_node("Dziedziniec") as MeshInstance3D
	var size := (plaza.mesh as BoxMesh).size
	road.set_shader_parameter("courtyard",Vector4(plaza.position.x,plaza.position.z,size.x*0.5,size.z*0.5))
	plaza.material_override = road
