extends Node3D
## Carried companion, attached directly to the first-person camera.
const Hand := preload("res://hand_model.gd")
const CENTER := Vector3(0,1.66,0)
const HINGE := Vector3(0,1.46,-0.025)
const SOCKETS := Vector3(0,1.641,0.26)
const DEPTH := 0.50

var palm := Node3D.new()
var head := Node3D.new()
var jaw := Node3D.new()
var eyes := Node3D.new()
var mouth: MeshInstance3D
var hand := Hand.new()
var gloves_id := ""
var spark := StandardMaterial3D.new()
var halo := StandardMaterial3D.new()
var talking := false
var thinking := false
var age := 0.0
var speech := 0.0
var pondering := 0.0

func _init():
	hide()
	add_child(palm)
	add_child(head)
	head.add_child(jaw)
	head.add_child(eyes)

func _ready():
	visibility_changed.connect(func(): set_process(is_visible_in_tree()))
	set_process(is_visible_in_tree())

func draw():
	if not hand.opened:
		build_skull()
		hand.attach(palm,true)
		set_gloves(gloves_id)
	age = 0.0
	speech = 0.0
	pondering = 0.0
	talking = false
	thinking = false
	show()
	_process(0.0)

func set_gloves(id: String):
	gloves_id = id if id in Hand.Gloves.ITEMS else ""
	if not hand.opened: return
	hand.dress(gloves_id)

func set_talking(active: bool):
	talking = active

func set_thinking(active: bool):
	thinking = active

func part(parent: Node3D, label: String, mesh: Mesh, origin: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.position = -origin
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

func finish(node: MeshInstance3D, surface: int, energy: float):
	var material := node.get_active_material(surface).duplicate() as StandardMaterial3D
	material.emission_enabled = true
	material.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	material.emission = Color.WHITE
	material.emission_energy_multiplier = energy
	node.set_surface_override_material(surface,material)

func build_skull():
	# All three rest meshes share the warrior's coordinates. Only keep the
	# meshes, with independent pivots for the jaw and the pair of lights.
	var source: Node = load("res://art/enemies/kaykit_skeleton/warrior.glb").instantiate()
	var rig := source.get_node("Rig_Medium/Skeleton3D")
	var bone := part(head,"Skull",rig.get_node("Skeleton_Warrior_Head").mesh,CENTER)
	var teeth := part(jaw,"Mandible",rig.get_node("Skeleton_Warrior_Jaw").mesh,HINGE)
	var gaze := part(eyes,"Eyes",rig.get_node("Skeleton_Warrior_Eyes").mesh,SOCKETS)
	source.free()
	finish(bone,0,0.32)
	teeth.material_override = bone.get_active_material(0)
	jaw.position = HINGE - CENTER
	# The original mesh has no dark cavity behind the teeth in its open pose.
	var shadow := SphereMesh.new()
	shadow.radial_segments = 12
	shadow.rings = 5
	var shade := StandardMaterial3D.new()
	shade.albedo_color = Color("#25151c")
	shadow.material = shade
	mouth = part(head,"Mouth",shadow,CENTER-Vector3(0,1.37,0.267))
	var ornament: Node = load("res://art/skull/circlet.glb").instantiate()
	var band := part(head,"Circlet",ornament.get_node("Circlet").mesh,CENTER)
	ornament.free()
	finish(band,0,0.42)
	finish(band,1,1.55)
	spark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gaze.material_override = spark

	# A soft additive falloff also works on Compatibility without bloom.
	var gradient := GradientTexture2D.new()
	gradient.fill = GradientTexture2D.FILL_RADIAL
	gradient.fill_from = Vector2(0.5,0.5)
	gradient.fill_to = Vector2(1.0,0.5)
	gradient.gradient = Gradient.new()
	gradient.gradient.offsets = PackedFloat32Array([0.0,0.42,1.0])
	gradient.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0.32),Color(1,1,1,0)])
	halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo.albedo_texture = gradient
	var glow := QuadMesh.new()
	glow.size = Vector2(0.31,0.30)
	glow.material = halo
	for side in [-1,1]:
		part(eyes,"Aura",glow,Vector3(-0.18*side,0,-0.155))

func _process(delta: float):
	age += delta
	speech = move_toward(speech,float(talking),10.0*delta)
	pondering = move_toward(pondering,float(thinking),4.0*delta)
	var rise := 1.0 - smoothstep(0.0,0.43,age)
	var breath := sin(2.4*age)
	var syllable := speech * (0.50 + 0.35*sin(26.0*age) + 0.15*sin(40.0*age))
	var camera := get_parent() as Camera3D
	# Match FirstPerson.fit so the hand stays inside the player's collision
	# radius and the face keeps its proportions across all FOV settings.
	var zoom := tan(deg_to_rad(camera.fov*0.5))/tan(deg_to_rad(37.5))
	scale = Vector3(zoom,zoom,1.0)*0.32
	palm.position = Vector3(0.235,-0.24+0.004*breath,-DEPTH)
	palm.position += Vector3(0.09,-0.36,0)*rise
	palm.rotation.z = 0.14 + 0.4*rise
	hand.fit_sleeve(palm,true)
	hand.pose(palm,0.67+0.035*breath-0.18*rise)
	head.scale = Vector3.ONE*0.225
	head.position = palm.position + Vector3(0.006*sin(1.7*age),0.182+0.009*breath+0.012*speech,0)
	head.rotation = Vector3(
		atan2(head.position.y,DEPTH) + 0.035*breath + 0.08*syllable - 0.13*pondering,
		-atan2(head.position.x,DEPTH) + 0.08*sin(1.4*age) + 0.22*pondering - 0.6*rise,
		0.04*sin(2.1*age) + 0.04*speech*sin(9.0*age) - 0.18*pondering + 0.45*rise)
	jaw.rotation.x = 0.025 + 0.48*syllable + 0.025*breath
	mouth.scale = Vector3(0.35,0.026 + 0.145*syllable,0.064)
	mouth.position.y = -0.29 - 0.078*syllable
	var blink := 1.0 - smoothstep(0.0,0.095,absf(fmod(age,3.8)-2.4))
	var awake := smoothstep(0.23,0.58,age)
	eyes.position = SOCKETS - CENTER + Vector3(0.013*sin(2.0*age)-0.02*pondering,0.017*pondering,0.04)
	eyes.scale.y = maxf(0.025,awake*(1.0-0.95*blink))
	var light := awake*(0.62+0.09*breath+0.38*syllable+0.19*pondering*sin(9.0*age))
	spark.albedo_color = Color("#03151b").lerp(Color("#91fff3"),light)
	halo.albedo_color = Color(0.03,1.0,0.73,light*(1.0-blink))
