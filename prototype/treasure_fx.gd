extends Node3D
## Client only. The chest's single clock drives both hinge and treasure,
## including when the first snapshot of a saved chest skips to the end.
const Gleam := preload("res://treasure_glow.gdshader")
const HUES := [Color("#ff9d27"), Color("#ff323f"), Color("#24eedb"), Color("#ffda52")]
const DURATION := 1.8
const COINS := 10
const GEMS := 3

static var spark_mesh: ArrayMesh
static var coin_mesh: ArrayMesh
static var gem_mesh: ArrayMesh
var glow := ShaderMaterial.new()
var lamp := OmniLight3D.new()
var coins: MultiMeshInstance3D
var gems: MultiMeshInstance3D
var close := false

func _init(style: int = 0):
	var hue: Color = HUES[clampi(style,0,HUES.size()-1)]
	if not spark_mesh:
		spark_mesh = glints()
		coin_mesh = mint()
		gem_mesh = jewel()
	var shine := MeshInstance3D.new()
	shine.mesh = spark_mesh
	glow.shader = Gleam
	glow.set_shader_parameter("tint",hue)
	shine.material_override = glow
	shine.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shine.visibility_range_end = 18.0
	add_child(shine)
	coins = cluster(coin_mesh,COINS,Color.WHITE)
	gems = cluster(gem_mesh,GEMS,hue)
	lamp.position = Vector3(0,0.89,0.16)
	lamp.light_color = hue.lerp(Color("#ffcd84"),0.36)
	lamp.light_specular = 0.3
	lamp.omni_range = 2.45
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 6.0
	lamp.distance_fade_length = 3.0
	add_child(lamp)
	pose_open(-1.0)

func set_near(nearby: bool):
	if close == nearby: return
	close = nearby
	glow.set_shader_parameter("nearby",nearby)

func pose_open(seconds: float):
	visible = seconds < DURATION
	glow.set_shader_parameter("age",seconds)
	var rising := smoothstep(0.31,0.57,seconds)
	var power := rising*(1.0-smoothstep(0.59,1.52,seconds))
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	lamp.visible = power > 0.0 and camera != null and camera.far > 45.0
	lamp.light_energy = power*1.35
	var airborne := seconds > 0.45 and seconds < 1.60
	coins.visible = airborne
	gems.visible = airborne
	if not airborne: return
	var gold := 0
	var stones := 0
	for i in COINS+GEMS:
		var gem := i%4 == 2
		var t := seconds-0.45-0.023*i
		# Ballistic arcs begin and end below the rim. Only the launch
		# speed varies, so the gold and the gems fall together naturally.
		var speed := 3.45+0.84*cos(i*4.24+2.34)
		if t < 0.0 or t > 2.0*speed/9.81: continue
		# Separate the spray into four diverging lanes.
		var a := i*PI*0.5+0.38
		var point := Vector3((0.34+0.22*t)*sin(a),0.48+t*(speed-4.905*t),0.04+0.13*cos(i*4.21))
		var spin := Basis.from_euler(Vector3(i*2.4+t*9.0,i*5.04+t*7.0,i*2.4+t*4.8))
		if gem:
			gems.multimesh.set_instance_transform(stones,Transform3D(spin,point))
			stones += 1
		else:
			coins.multimesh.set_instance_transform(gold,Transform3D(spin,point))
			gold += 1
	coins.multimesh.visible_instance_count = gold
	gems.multimesh.visible_instance_count = stones

func cluster(shape: ArrayMesh, count: int, tone: Color) -> MultiMeshInstance3D:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = shape
	batch.use_colors = true
	batch.instance_count = count
	for i in count:
		batch.set_instance_color(i,tone)
	var node := MultiMeshInstance3D.new()
	node.multimesh = batch
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

# UV2 packs the effect group and ordinal for the vertex shader. All lights
# share one transparent surface, including the closed chest at rest.
static func glints() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var counts := [4,1,1,13,44] # Seams, lock, heart, rays, sparks
	for group in counts.size():
		for i in counts[group]:
			surface.set_uv2(Vector2(group,i))
			for uv: Vector2 in [Vector2(-1,-1),Vector2(-1,1),Vector2(1,1),Vector2(1,1),Vector2(1,-1),Vector2(-1,-1)]:
				surface.set_uv(uv)
				surface.add_vertex(Vector3(uv.x,uv.y,0))
	var mesh := surface.commit()
	mesh.custom_aabb = AABB(Vector3(-1.6,0,-1.6),Vector3(3.2,2.8,3.2))
	return mesh

static func triangle(surface: SurfaceTool, tone: Color, a: Vector3, b: Vector3, c: Vector3):
	surface.set_color(tone)
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)

static func metal(surface: SurfaceTool) -> ArrayMesh:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.29
	mat.metallic = 0.23
	mat.emission_enabled = true
	mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	mat.emission = Color.WHITE
	mat.emission_energy_multiplier = 0.65
	surface.generate_normals()
	surface.set_material(mat)
	return surface.commit()

static func mint() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	var half := Vector3.UP*0.0065
	for i in 12:
		var a := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/12)*0.041
		var b := Vector3.RIGHT.rotated(Vector3.UP,(i+1)*TAU/12)*0.041
		var edge := Color("#d87b11") if i%2 else Color("#ffcb50")
		triangle(surface,edge,a-half,b-half,b+half)
		triangle(surface,edge,b+half,a+half,a-half)
		for y: Vector3 in [half,-half]:
			var inner := y*1.16
			triangle(surface,Color("#fff688"),a+y,b+y,b*0.77+inner)
			triangle(surface,Color("#fff688"),b*0.77+inner,a*0.77+inner,a+y)
			triangle(surface,Color("#ffb215"),a*0.77+inner,b*0.77+inner,inner)
	for side: int in [-1,1]:
		var h := half*side*1.3
		var x := Vector3.RIGHT*0.012
		var z := Vector3.BACK*0.023
		triangle(surface,Color("#ffffb0"),h+x,h+z,h-z)
		triangle(surface,Color("#ffe659"),h-x,h-z,h+z)
	return metal(surface)

static func jewel() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for i in 6:
		var a := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/6)*0.049
		var b := Vector3.RIGHT.rotated(Vector3.UP,(i+1)*TAU/6)*0.049
		var shine := Color.WHITE if i%2 == 0 else Color("#999999")
		triangle(surface,shine,a,b,Vector3.UP*0.043)
		triangle(surface,shine.darkened(0.28),b,a,Vector3.DOWN*0.069)
	return metal(surface)
