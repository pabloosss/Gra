extends Node3D
## Carried companion, attached directly to the first-person camera.
const Hand := preload("res://hand_model.gd")
const CENTER := Vector3(0,1.66,0)
const HINGE := Vector3(0,1.46,-0.025)
const SOCKETS := Vector3(0,1.641,0.26)
const DEPTH := 0.50
const SPIRIT := Color("#30ffcf")
const TOKEN_PIVOT := Vector3(0.448,1.941,0.154)
const REACTIONS := ["danger","royal","curious","amused","sad","annoyed","relief"]

var palm := Node3D.new()
var head := Node3D.new()
var jaw := Node3D.new()
var eyes := Node3D.new()
var mouth: MeshInstance3D
var token: MeshInstance3D
var jewel: StandardMaterial3D
var motes: MultiMesh
var hand := Hand.new()
var gloves_id := ""
var spark := StandardMaterial3D.new()
var halo := StandardMaterial3D.new()
var talking := false
var thinking := false
var age := 0.0
var speech := 0.0
var pondering := 0.0
var mood := "neutral"
var reaction_time := 0.0
var gaze_offset := Vector2.ZERO
var head_follow := Vector2.ZERO
var aperture := 0.0
var vowel := 0.0
var beat := 0.0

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
	aperture = 0.0
	vowel = 0.0
	beat = 0.0
	gaze_offset = Vector2.ZERO
	head_follow = Vector2.ZERO
	react("neutral")
	show()
	_process(0.0)

func set_gloves(id: String):
	gloves_id = id if id in Hand.Gloves.ITEMS else ""
	if not hand.opened: return
	hand.dress(gloves_id)

func set_talking(active: bool):
	talking = active
	if not active: vowel = 0.0

func react(emotion: String):
	mood = emotion if emotion in REACTIONS else "neutral"
	reaction_time = 0.0

# The typewriter can advance by several characters in one frame. Preserve
# the loudest vowel in that batch, but always stop on a sentence break.
func articulate(segment: String):
	if not talking or segment.is_empty(): return
	var target := 0.0
	for letter in segment.to_lower():
		if letter in ".!?…":
			vowel = 0.0
			return
		elif letter in "aąo": target = 1.0
		elif letter in "eęuó": target = maxf(target,0.76)
		elif letter in "iy": target = maxf(target,0.59)
		elif letter not in "bmp ,–-": target = maxf(target,0.23)
	vowel = target
	if target > 0.7: beat = 1.0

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
	# Use the vertex palettes of the original circlet and new insignia.
	if node.mesh.surface_get_format(surface) & Mesh.ARRAY_FORMAT_COLOR:
		material.vertex_color_use_as_albedo = true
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
	finish(band,0,0.92)
	finish(band,1,1.55)
	jewel = band.get_active_material(1)
	jewel.vertex_color_use_as_albedo = false
	var watch: Node = load("res://art/skull/watch.glb").instantiate()
	var scar := part(head,"Fracture",watch.get_node("Fracture").mesh,CENTER)
	token = part(head,"Watch",watch.get_node("Watch").mesh,CENTER-TOKEN_PIVOT)
	watch.free()
	finish(scar,0,0.32)
	finish(token,0,0.71)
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

	# One instanced draw for the small embers drifting up from the palm.
	var dust := MultiMeshInstance3D.new()
	dust.name = "Embers"
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dust)
	var crystal := SphereMesh.new()
	crystal.radial_segments = 4
	crystal.rings = 1
	crystal.material = spark
	motes = MultiMesh.new()
	motes.transform_format = MultiMesh.TRANSFORM_3D
	motes.mesh = crystal
	motes.instance_count = 6
	dust.multimesh = motes

func _drift(awake: float, intensity: float):
	for i in motes.instance_count:
		var t := fmod(age*(0.44+0.03*i)+i*0.618,1.0)
		var side := 1.0 if i%2 else -1.0
		var span := 0.024+0.116*smoothstep(0.0,0.63,t)
		var p := palm.position + Vector3(span*side + 0.014*sin(i+8.0*t),0.03+t*0.31,0.041*cos(i+6.0*t))
		var size := awake*(0.0035+0.0025*intensity)*sin(PI*t)
		motes.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(1,1.9,1)*size),p))

func _look(camera: Camera3D, delta: float):
	# A cursor near the face means direct eye contact. When the game captures
	# the mouse again the adviser scans the horizon in short glances.
	var focus := Vector2.ZERO
	if Input.mouse_mode in [Input.MOUSE_MODE_VISIBLE,Input.MOUSE_MODE_CONFINED]:
		var viewport := get_viewport()
		var center := camera.unproject_position(head.global_position)
		var offset := (viewport.get_mouse_position()-center)/viewport.get_visible_rect().size
		focus = (offset*Vector2(2.0,-2.0)).limit_length()
	else:
		var glance := fmod(age,5.6)
		if glance > 1.7 and glance < 2.26: focus = Vector2(-0.74,0.15)
		if glance > 4.1 and glance < 4.45: focus = Vector2(0.72,-0.24)
	if thinking: focus = Vector2(0.65,0.73)
	gaze_offset = gaze_offset.lerp(focus,1.0-exp(-16.0*delta))
	# Let the eyes lead a turn.
	head_follow = head_follow.lerp(gaze_offset,1.0-exp(-5.0*delta))

func _process(delta: float):
	age += delta
	speech = move_toward(speech,float(talking),10.0*delta)
	pondering = move_toward(pondering,float(thinking),4.0*delta)
	var rise := 1.0 - smoothstep(0.0,0.43,age)
	var awake := smoothstep(0.23,0.58,age)
	var breath := sin(2.4*age)
	aperture = lerpf(aperture,vowel,1.0-exp(-25.0*delta))
	vowel = move_toward(vowel,0.0,9.0*delta)
	beat = move_toward(beat,0.0,5.5*delta)
	var syllable := speech*(0.12+0.82*aperture+0.06*sin(22.0*age))

	var tint := SPIRIT
	var tilt := Vector3.ZERO
	var lift := 0.0
	var openness := 1.0
	reaction_time += delta
	if reaction_time >= 1.8: mood = "neutral"
	var t := reaction_time
	var weight := smoothstep(0.0,0.18,t)*(1.0-smoothstep(1.02,1.8,t)) if mood != "neutral" else 0.0
	match mood:
		"royal":
			# Brief possession. The seal burns, his jaw locks and he bows.
			tint = Color("#ff3237")
			tilt = Vector3(0.25,0.025*sin(41.0*t),0.05)
			openness = 0.54 + 0.12*sin(19.0*t)
			lift = -0.024
			syllable *= 1.0 - 0.76*weight
		"danger":
			tint = Color("#ffac38")
			tilt = Vector3(-0.15,-0.22+0.13*sin(7.0*t),0.06)
			openness = 1.18
			lift = 0.029
		"curious":
			tilt = Vector3(-0.07,0.08,-0.29)
			lift = 0.015
		"amused":
			tilt = Vector3(-0.10+0.09*sin(16.0*t),0.0,0.11)
			openness = 0.7
			lift = 0.015*absf(sin(8.0*t))
		"sad":
			tint = Color("#6aafff")
			tilt = Vector3(0.22,-0.07,0.13)
			lift = -0.016
			openness = 0.63
		"annoyed":
			tilt = Vector3(-0.07,0.15*sin(8.0*t),-0.09)
			openness = 0.49
		"relief":
			tilt = Vector3(-0.22*cos(t*3.1),0.0,0.05)
			openness = 0.74
			lift = 0.016*cos(t*3.1)
	tint = SPIRIT.lerp(tint,weight)
	var camera := get_parent() as Camera3D
	# Match FirstPerson.fit so the hand stays inside the player's collision
	# radius and the face keeps its proportions across all FOV settings.
	var zoom := tan(deg_to_rad(camera.fov*0.5))/tan(deg_to_rad(37.5))
	scale = Vector3(zoom,zoom,1.0)*0.32
	palm.position = Vector3(0.235,-0.247+0.004*breath-0.005*weight,-DEPTH)
	palm.position += Vector3(0.09,-0.36,0)*rise
	palm.rotation.z = 0.14 + 0.4*rise + 0.023*sin(1.8*age)
	hand.fit_sleeve(palm,true)
	hand.pose(palm,0.67+0.035*breath-0.18*rise+0.07*weight)
	head.scale = Vector3.ONE*0.225
	head.position = palm.position + Vector3(0.006*sin(1.7*age),0.203+0.009*breath+0.012*speech+lift*weight,0)
	_look(camera,delta)
	head.rotation = Vector3(
		atan2(head.position.y,DEPTH) + 0.035*breath + 0.041*beat - 0.13*pondering - 0.11*head_follow.y,
		-atan2(head.position.x,DEPTH) + 0.06*sin(1.4*age) + 0.16*pondering - 0.6*rise + 0.15*head_follow.x,
		0.04*sin(2.1*age) + 0.04*speech*sin(9.0*age) - 0.18*pondering + 0.45*rise) + tilt*weight
	token.rotation = Vector3(-head.rotation.x*0.7,0.22+0.12*sin(2.1*age),
		-head.rotation.z+0.11+0.07*sin(3.9*age)+0.4*exp(-2.2*age)*sin(11.0*age))
	_face(awake,breath,syllable,weight,openness,tint)
	_drift(awake,weight+syllable)

func _face(awake: float,breath: float,syllable: float,weight: float,openness: float,tint: Color):
	jaw.rotation.x = 0.025 + 0.48*syllable + 0.025*breath
	mouth.scale = Vector3(0.35,0.026 + 0.145*syllable,0.064)
	mouth.position.y = -0.29 - 0.078*syllable
	var blink := 1.0 - smoothstep(0.0,0.095,absf(fmod(age,3.8)-2.4))
	eyes.position = SOCKETS - CENTER + Vector3(0.034*gaze_offset.x,0.024*gaze_offset.y,0.04)
	eyes.scale.y = maxf(0.025,awake*(1.0-0.95*blink)*lerpf(1.0,openness,weight))
	var light := awake*(0.62+0.09*breath+0.30*syllable+0.16*pondering*sin(9.0*age)+0.23*weight)
	spark.albedo_color = Color("#03151b").lerp(tint.lightened(0.29),minf(light,1.0))
	halo.albedo_color = Color(tint,light*(1.0-blink))
	jewel.albedo_color = tint
	jewel.emission_energy_multiplier = 0.45 + light*1.6
