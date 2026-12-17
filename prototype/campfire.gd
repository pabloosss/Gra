extends Node3D

# The fire keeps its colour with the compatibility renderer, without a glow pass.
const FIRE := """
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
void vertex() {
	float h = UV.y;
	float t = TIME * 6.0 + UV.x;
	float wave = sin(t - 4.1 * h) + 0.3 * cos(1.73 * t - 6.0 * h);
	VERTEX.x += h * (0.066 * wave + 0.045 * sin(TIME * 2.2));
	VERTEX.z += h * 0.04 * cos(t - 4.0 * h);
	VERTEX.y += h * (0.075 * sin(t) + 0.023 * cos(1.73 * t));
}
void fragment() {
	ALBEDO = COLOR.rgb;
}
"""

const HALO := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, fog_disabled;
void fragment() {
	float radius = length(UV * 2.0 - 1.0);
	float glow = max(0.0, 1.0 - radius);
	ALBEDO = vec3(1.0, 0.38, 0.09);
	ALPHA = glow * glow * (0.56 + 0.05 * sin(TIME * 8.0));
}
"""

var light: OmniLight3D
var clock := 0.0
var rng := RandomNumberGenerator.new()

func _ready():
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	light = OmniLight3D.new()
	rng.seed = 941
	var pit := SurfaceTool.new()
	pit.begin(Mesh.PRIMITIVE_TRIANGLES)
	pit.set_smooth_group(-1)
	var fire := SurfaceTool.new()
	fire.begin(Mesh.PRIMITIVE_TRIANGLES)
	fire.set_uv(Vector2.ZERO)
	for i in 13:
		var angle := TAU * i / 13.0
		var origin := Vector3(0.0,-0.027,0.462).rotated(Vector3.UP,angle)
		rock(pit,origin,angle,Vector3(0.123,rng.randf_range(0.14,0.20),0.099),Color("#575050").darkened(rng.randf_range(0.0,0.35)))
	for i in 4:
		log_piece(pit,i)
	for i in 43:
		var angle := rng.randf_range(0,TAU)
		var center := Vector3(0.0,0.019,rng.randf_range(0.07,0.33)).rotated(Vector3.UP,angle)
		var peak := center + Vector3.UP * rng.randf_range(0.047,0.085)
		fire.set_color(Color("#54191b").lerp(Color("#ff6014"),rng.randf()))
		for side in 5:
			fire.add_vertex(peak)
			fire.add_vertex(center + Vector3.BACK.rotated(Vector3.UP,angle+side*TAU/5.0)*0.064)
			fire.add_vertex(center + Vector3.BACK.rotated(Vector3.UP,angle+(side+1)*TAU/5.0)*0.064)
	pit.generate_normals()
	var stone := StandardMaterial3D.new()
	stone.vertex_color_use_as_albedo = true
	stone.roughness = 1.0
	place(pit.commit(),stone,Vector3.ZERO)
	var soot := StandardMaterial3D.new()
	soot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	soot.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	soot.albedo_color = Color("#110d11df")
	soot.albedo_texture = falloff(0.61,0.78)
	var patch := PlaneMesh.new()
	patch.size = Vector2(1.51,1.51)
	place(patch,soot,Vector3(0,0.005,0))

	# Stagger red, gold and ivory tongues in depth, with the brightest in front.
	tongue(fire,Vector3(0.03,0.105,-0.085),0.65,0.20,Color("#fa4014"))
	for i in 8:
		var angle := TAU * i / 8.0
		var origin := Vector3(0.18 * cos(angle),0.10,0.16 * sin(angle))
		tongue(fire,origin,rng.randf_range(0.31,0.53),0.107,Color("#ff6a10"))
	tongue(fire,Vector3(-0.035,0.115,0.055),0.55,0.174,Color("#ff9616"))
	tongue(fire,Vector3(0.014,0.138,0.158),0.33,0.116,Color("#ffdb52"))
	place(fire.commit(),effect(FIRE),Vector3.ZERO)
	var haze := QuadMesh.new()
	haze.size = Vector2(1.65,1.52)
	place(haze,effect(HALO),Vector3(0,0.41,0.31))
	sparks()
	light.position.y = 0.67
	light.light_color = Color("#ff9945")
	light.omni_range = 5.3
	light.omni_attenuation = 0.85
	add_child(light)
	_process(0.0)

func _process(delta: float):
	clock += delta
	light.light_energy = 1.72 + 0.12 * sin(clock * 8.0) + 0.065 * sin(clock * 15.3) + 0.04 * cos(clock * 22.7)

func effect(code: String) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = code
	return material

func place(mesh: Mesh, material: Material, center: Vector3):
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = center
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)

func band(mesh: SurfaceTool, lower: PackedVector3Array, upper: PackedVector3Array):
	for i in lower.size():
		var j := (i+1) % lower.size()
		for p in [lower[i],lower[j],upper[i],upper[i],lower[j],upper[j]]:
			mesh.add_vertex(p)

func rock(mesh: SurfaceTool, center: Vector3, angle: float, size: Vector3, tint: Color):
	var foot := PackedVector3Array()
	var edge := PackedVector3Array()
	var crown := PackedVector3Array()
	for i in 7:
		var a := TAU * i / 7.0
		var offset := Vector3(cos(a)*size.x,0,sin(a)*size.z).rotated(Vector3.UP,angle) * rng.randf_range(0.93,1.13)
		foot.append(center + offset * 0.85)
		edge.append(center + offset + Vector3.UP * size.y * rng.randf_range(0.50,0.73))
		crown.append(center + offset * 0.57 + Vector3.UP * size.y * rng.randf_range(0.89,1.04))
	mesh.set_color(tint.darkened(0.42))
	band(mesh,foot,edge)
	mesh.set_color(tint)
	band(mesh,edge,crown)
	mesh.set_color(tint.lightened(0.09))
	for i in crown.size():
		mesh.add_vertex(center + Vector3.UP * size.y)
		mesh.add_vertex(crown[i-1])
		mesh.add_vertex(crown[i])

func log_piece(mesh: SurfaceTool, index: int):
	var angle := 0.62 if index < 2 else -0.83
	var axis := Vector3.BACK.rotated(Vector3.UP,angle)
	var side := Vector3.RIGHT.rotated(Vector3.UP,angle)
	var middle := side * (-0.12 if index % 2 == 0 else 0.12) + Vector3.UP * (0.106 if index < 2 else 0.225)
	var a := middle - axis * 0.35
	var b := middle + axis * rng.randf_range(0.32,0.39)
	# The flat split face runs between the two upper corners.
	var cut: Array[Vector2] = [Vector2(0.83,0.66),Vector2(-0.84,0.66),Vector2(-1,0),Vector2(-0.53,-0.87),Vector2(0.35,-1),Vector2(0.93,-0.46)]
	for i in cut.size():
		var p := (side*cut[i].x + Vector3.UP*cut[i].y) * 0.069
		var q := (side*cut[i-1].x + Vector3.UP*cut[i-1].y) * 0.069
		mesh.set_color(Color("#75432d") if i == 1 else Color("#38231e").darkened(rng.randf_range(0,0.42)))
		for point in [a+p,a+q,b+p,b+p,a+q,b+q]: mesh.add_vertex(point)
		mesh.set_color(Color("#9d6034").darkened(rng.randf_range(0,0.27)))
		for point in [a,a+q,a+p,b,b+p,b+q]: mesh.add_vertex(point)

func tongue(mesh: SurfaceTool, base: Vector3, height: float, radius: float, tint: Color):
	var phase := rng.randf_range(0,TAU)
	var profile := [0.81,1.0,0.73,0.48,0.25,0.01]
	var points := PackedVector3Array()
	for i in profile.size():
		var h := float(i) / (profile.size()-1)
		var center := base + Vector3.UP * height * h
		for j in 6:
			var angle := phase + TAU * j / 6.0
			points.append(center + Vector3(cos(angle),0,sin(angle)) * radius * profile[i])
	for k in range(points.size()-6):
		var next := k+1 if k%6 < 5 else k-5
		for idx in [k,next,k+6,k+6,next,next+6]:
			var h := floorf(idx / 6.0) / (profile.size()-1)
			mesh.set_uv(Vector2(phase,h))
			mesh.set_color(Color("#ffef91").lerp(tint,smoothstep(0.17,0.92,h)))
			mesh.add_vertex(points[idx])

func falloff(center: float, edge: float) -> GradientTexture2D:
	var glow := GradientTexture2D.new()
	glow.width = 64
	glow.height = 64
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5,0.5)
	glow.fill_to = Vector2(1.0,0.5)
	glow.gradient = Gradient.new()
	glow.gradient.offsets = PackedFloat32Array([0.0,center,edge,1.0])
	glow.gradient.colors = PackedColorArray([Color.WHITE,Color.WHITE,Color("#ffffff54"),Color("#ffffff00")])
	return glow

func sparks():
	var ember := CPUParticles3D.new()
	var flake := QuadMesh.new()
	flake.size = Vector2(0.029,0.051)
	var hot := StandardMaterial3D.new()
	hot.albedo_texture = falloff(0.22,0.57)
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.vertex_color_use_as_albedo = true
	hot.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	hot.billboard_keep_scale = true
	hot.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	hot.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flake.material = hot
	ember.mesh = flake
	ember.amount = 27
	ember.lifetime = 1.72
	ember.preprocess = 1.72
	ember.position.y = 0.25
	ember.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	ember.emission_sphere_radius = 0.18
	ember.direction = Vector3.UP
	ember.spread = 27.0
	ember.initial_velocity_min = 0.43
	ember.initial_velocity_max = 1.21
	ember.angle_min = -19.0
	ember.angle_max = 19.0
	ember.angular_velocity_min = -22.0
	ember.angular_velocity_max = 22.0
	ember.gravity = Vector3(0.21,-0.32,0.01)
	ember.scale_amount_min = 0.4
	ember.color_ramp = Gradient.new()
	ember.color_ramp.offsets = PackedFloat32Array([0.0,0.27,0.7,1.0])
	ember.color_ramp.colors = PackedColorArray([Color("#fff5ac"),Color("#ffba46"),Color("#f46121"),Color("#fa4c0a00")])
	ember.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ember)
