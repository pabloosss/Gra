extends "res://camp_outpost.gd"

# Only the old orchard bears fruit. The two crowns are local to orchard.obj,
# so a moved or rotated tree carries its crop without another set of anchors.
const Patch := preload("res://woodland_patch.gd")
const FULL := preload("res://art/props/farmcrate_apple.glb")
const EMPTY := preload("res://art/props/farmcrate_empty.glb")
const APPLES := [Color("#fa4931"),Color("#c63221"),Color("#ffb32a")]
@export var has_crates := false
var picker := RandomNumberGenerator.new()
var fruit: Array[Transform3D] = []

func _ready():
	if "--server" in OS.get_cmdline_user_args(): return
	var trees := get_parent() as Patch
	picker.seed = trees.name.hash()
	for tree in trees.placements:
		var trunk := Transform3D(Basis(Vector3.UP,deg_to_rad(tree.z)).scaled(Vector3.ONE*tree.w),Vector3(tree.x,0,tree.y))
		var turn := picker.randf()*TAU
		var clusters := picker.randi_range(6,9)
		for i in clusters:
			var angle := turn+i*TAU/clusters+picker.randf_range(-0.18,0.18)
			var ray := Vector3.RIGHT.rotated(Vector3.UP,angle)
			add_fruit(trunk,Vector3.UP*2.67+ray*1.72)
			if picker.randf() < 0.62:
				add_fruit(trunk,Vector3.UP*2.84+ray.rotated(Vector3.UP,0.11)*1.99)
		# The low bough hangs over the edge of the lane.
		for i in 3:
			var ray := Vector3.RIGHT.rotated(Vector3.UP,turn+i*TAU/3)
			add_fruit(trunk,Vector3(-1.33,1.66,0.95)+ray*0.55)
		for i in picker.randi_range(2,5):
			var ray := Vector3.RIGHT.rotated(Vector3.UP,picker.randf()*TAU)
			add_fruit(trunk,Vector3.UP*0.09+ray*picker.randf_range(0.82,1.71))
	if has_crates:
		shadows.begin(Mesh.PRIMITIVE_TRIANGLES)
		shadows.set_smooth_group(-1)
		# Crates sit just off the path, leaving both silverleaf plants visible.
		supply(FULL,Vector3(1.64,0,16.98),0.38,1.08)
		supply(EMPTY,Vector3(2.62,0,16.75),-0.18,1.0)
		supply(FULL,Vector3(-10.28,0,-1.18),-0.67,1.0)
		supply(FULL,Vector3(9.26,0,3.54),0.31,1.0)
		finish(shadows,true)
	build_fruit()

func add_fruit(trunk: Transform3D, at: Vector3):
	var turn := Basis(Vector3.UP,picker.randf()*TAU)
	fruit.append(trunk * Transform3D(turn.scaled(Vector3.ONE*picker.randf_range(0.085,0.117)),at))

# One instanced draw per patch, no physics or light per apple.
func build_fruit():
	canvas.begin(Mesh.PRIMITIVE_TRIANGLES)
	canvas.set_smooth_group(-1)
	for i in 6:
		var a := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/6)
		var b := Vector3.RIGHT.rotated(Vector3.UP,(i+1)*TAU/6)
		var rim := Vector3.UP*0.21
		var base := Vector3.DOWN*0.81
		panel(Color.WHITE,base+a*0.56,rim+a,rim+b,base+b*0.56)
		facet(Color.WHITE,rim+a,Vector3.UP*0.88,rim+b)
		facet(Color("#b78165"),base+b*0.56,Vector3.DOWN*0.94,base+a*0.56)
	rod(Vector3.UP*0.78,Vector3(0.21,1.73,0),0.11,Color("#6f4825"))
	facet(Color("#35ff48"),Vector3(0.13,1.08,0),Vector3(0.48,1.56,0.33),Vector3(1.23,1.57,0.1))
	canvas.generate_normals()
	var skin := StandardMaterial3D.new()
	skin.vertex_color_use_as_albedo = true
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	skin.roughness = 0.58
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = canvas.commit()
	batch.instance_count = fruit.size()
	for i in fruit.size():
		batch.set_instance_transform(i,fruit[i])
		batch.set_instance_color(i,APPLES[picker.randi_range(0,APPLES.size()-1)])
	var harvest := MultiMeshInstance3D.new()
	harvest.name = "Jablka"
	harvest.material_override = skin
	harvest.multimesh = batch
	harvest.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	harvest.visibility_range_end = 48
	harvest.visibility_range_end_margin = 6
	add_child(harvest)
	fruit.clear()
	canvas.clear()
