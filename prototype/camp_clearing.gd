extends Node3D

const Fire := preload("res://campfire.gd")
const Patch := preload("res://woodland_patch.gd")
const Outpost := preload("res://camp_outpost.gd")
var fire := Fire.new()
var is_outpost := false
var outpost: Node3D
var forest := StandardMaterial3D.new()

func _ready():
	add_child(fire)
	var earth := ShaderMaterial.new()
	earth.shader = preload("res://art/trakt/weathered.gdshader")
	earth.set_shader_parameter("grain",preload("res://art/trakt/grain.png"))
	earth.set_shader_parameter("low_tone",Color("#271f22"))
	earth.set_shader_parameter("high_tone",Color("#766458"))
	var clearing := MeshInstance3D.new()
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(32,22)
	floor_mesh.material = earth
	clearing.mesh = floor_mesh
	clearing.position.z = -5
	add_child(clearing)

	var night := Environment.new()
	night.background_mode = Environment.BG_COLOR
	night.background_color = Color("#52607b")
	night.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	night.ambient_light_color = Color("#a3add4")
	night.ambient_light_energy = 0.41
	night.fog_enabled = true
	night.fog_mode = Environment.FOG_MODE_DEPTH
	night.fog_depth_begin = 7.0
	night.fog_depth_end = 24.0
	night.fog_depth_curve = 0.86
	night.fog_density = 1.0
	night.fog_light_color = night.background_color
	var world := WorldEnvironment.new()
	world.environment = night
	add_child(world)
	# Blue light on the shoulders separates the group from the dark tree line.
	directional(Vector3(-33,-154,0),Color("#bbd7ff"),1.07)
	directional(Vector3(-22,12,0),Color("#ffe6d3"),0.54)
	forest.albedo_texture = preload("res://art/forest/woodland_palette.png")
	forest.albedo_color = Color("#747591")
	forest.roughness = 1.0
	forest.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	plant(preload("res://art/forest/spruce.obj"),[
		Vector4(-5.3,-1.7,-20,0.83),Vector4(5.6,-2.1,50,1.1),
		Vector4(-3.2,-4.8,14,0.86),Vector4(2.3,-5.7,30,0.8),Vector4(6,-6.5,110,1),
		Vector4(-6,-7.3,40,1.3),Vector4(-1.6,-8.4,-12,0.81),Vector4(4.7,-9,45,1.16),
		Vector4(-9,-12,120,0.85),Vector4(-5,-12,40,1.2),Vector4(0.7,-13,15,0.85),
		Vector4(8,-12,18,0.95),Vector4(-11,-15,10,1.2),Vector4(4,-16,82,1.1)])
	if is_outpost:
		outpost = Outpost.new()
		add_child(outpost)
		return
	plant(preload("res://art/forest/snag.obj"),[Vector4(-2.2,-3.3,12,0.95),Vector4(3.2,-3,-35,1.1)])
	plant(preload("res://art/forest/outcrop.obj"),[Vector4(3.7,-2.5,2,0.68),Vector4(-4.1,-3.8,49,0.78)])
	plant(preload("res://art/forest/log.obj"),[Vector4(-1.9,-1.4,98,1.45),Vector4(3.8,-1.3,34,1.08)])
	plant(preload("res://art/forest/shrub.obj"),[Vector4(-3,-1.6,80,0.72),Vector4(2.1,-2,25,0.82),Vector4(0.6,-3.4,170,0.6)])
	plant(preload("res://art/forest/stones.obj"),[Vector4(-3.85,0.5,-70,0.26),Vector4(4,-0.2,0,0.45),Vector4(-0.4,-1.8,30,0.24)])
	var rng := RandomNumberGenerator.new()
	rng.seed = 1874
	var grass: Array[Vector4] = []
	for i in 76:
		var point := Vector2(4.1,0).rotated(rng.randf_range(-PI,0.0)) * rng.randf_range(1.0,1.55)
		grass.append(Vector4(point.x,point.y*0.52,rng.randf_range(0,360),rng.randf_range(0.32,0.78)))
	plant(preload("res://art/forest/grass.obj"),grass)

func directional(angles: Vector3, tint: Color, strength: float):
	var light := DirectionalLight3D.new()
	light.rotation_degrees = angles
	light.light_color = tint
	light.light_energy = strength
	add_child(light)

func plant(mesh: Mesh, placements: Array[Vector4]):
	var batch := Patch.new()
	batch.placements = PackedVector4Array(placements)
	batch.material_override = forest
	batch.model = mesh
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)
