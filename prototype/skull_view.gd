extends Node3D
## The bound prisoner in the mill and the companion carried in first person.
const Hand := preload("res://hand_model.gd")
const CENTER := Vector3(0,1.66,0)
const HINGE := Vector3(0,-0.165,0.07)
const SOCKETS := Vector3(0,-0.02,0.355)
const DEPTH := 0.50
const SPIRIT := Color("#30ffcf")
const TOKEN_PIVOT := Vector3(0.448,1.941,0.154)
const REACTIONS := ["danger","royal","curious","amused","sad","annoyed","relief",
	"afraid","angry","warm","warning","nod","shake","tap","whisper","skeptical",
	"laugh","lookout","shiver","wink","thinking","bow","sigh"]
const DURATION := {"whisper":2.35,"skeptical":2.1,"laugh":2.0,"lookout":2.6,
	"shiver":2.1,"wink":1.48,"thinking":2.4,"bow":2.1,"sigh":2.2}

# Local offsets from a resting face. Keep the two buffers for the lifetime
# of the rig. When another line interrupts a gesture, start from that pose.
class Pose:
	var intensity := 0.0
	var tilt := Vector3.ZERO
	var shift := Vector3.ZERO
	var brow := Vector2.ZERO
	var lids := Vector2.ONE
	var look := Vector2.ZERO
	var focus := 0.0
	var tint := SPIRIT
	var glow := 1.0
	var pupil := 1.0
	var voice := 1.0
	var jaw := 0.0
	var slant := 0.0

	func mix(other: Pose, w: float):
		intensity = lerpf(intensity,other.intensity,w)
		tilt = tilt.lerp(other.tilt,w)
		shift = shift.lerp(other.shift,w)
		brow = brow.lerp(other.brow,w)
		lids = lids.lerp(other.lids,w)
		look = look.lerp(other.look,w)
		focus = lerpf(focus,other.focus,w)
		tint = tint.lerp(other.tint,w)
		glow = lerpf(glow,other.glow,w)
		pupil = lerpf(pupil,other.pupil,w)
		voice = lerpf(voice,other.voice,w)
		jaw = lerpf(jaw,other.jaw,w)
		slant = lerpf(slant,other.slant,w)

var _rest := Pose.new()
var _pose := Pose.new()
var _previous := Pose.new()
var _blending := false
var _stress := 0.0
var _accent := 0.0
var _idle := 0.0

var palm := Node3D.new()
var head := Node3D.new()
var jaw := Node3D.new()
var eyes := Node3D.new()
var mouth: MeshInstance3D
var token: MeshInstance3D
var swing := 0.0
var swing_speed := 0.0
var jewel: StandardMaterial3D
var motes: MultiMesh
var irises: Array[MeshInstance3D] = []
var pupils: Array[MeshInstance3D] = []
var brows: Array[MeshInstance3D] = []
var seals: Array[MeshInstance3D] = []
var seal_cap: MeshInstance3D
var hand := Hand.new()
var on_altar := false
var unbroken := 0
var listening := false
var lean := 0.0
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

# The altar owns its own instance, in metres, with its local +Z facing the stairs.
func bind_altar(remaining: int = 3):
	if not mouth: build_skull()
	var previous := unbroken
	on_altar = true
	unbroken = clampi(remaining,0,3)
	for i in seals.size(): seals[i].visible = i < unbroken
	seal_cap.visible = unbroken > 0
	if unbroken < previous:
		swing_speed = 2.7
		react("relief" if unbroken == 0 else "afraid")
	palm.hide()
	show()
	_process(0.0)

func draw():
	if not mouth: build_skull()
	if not hand.opened:
		hand.attach(palm,true)
		set_gloves(gloves_id)
	palm.show()
	on_altar = false
	for seal in seals: seal.hide()
	seal_cap.hide()
	lean = 0.0
	listening = false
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
	swing = 0.15
	swing_speed = 3.2
	_stress = 0.0
	_accent = 0.0
	_idle = 0.0
	react("neutral")
	show()
	_process(0.0)

func set_listening(active: bool):
	listening = active

# Project the moving skull, not a fixed hot spot. This also accounts for
# camera zoom, changing viewport proportions and the lean towards a speaker.
func hit_test(point: Vector2) -> bool:
	if on_altar or not is_visible_in_tree() or not mouth: return false
	var camera := get_parent() as Camera3D
	if not camera or camera.is_position_behind(head.global_position): return false
	var center := camera.unproject_position(head.global_position)
	var top := head.global_position + camera.global_basis.y * head.global_basis.y.length() * 0.52
	var radius := center.distance_to(camera.unproject_position(top))
	return ((point-center)*Vector2(1.05,1.0)).length() <= radius

func set_gloves(id: String):
	gloves_id = id if id in Hand.Gloves.ITEMS else ""
	if not hand.opened: return
	hand.dress(gloves_id)

func set_talking(active: bool):
	talking = active
	if not active: vowel = 0.0

func react(emotion: String):
	_blending = mood != "neutral" and emotion in REACTIONS
	if _blending:
		var old := _pose
		_pose = _previous
		_previous = old
	mood = emotion if emotion in REACTIONS else "neutral"
	reaction_time = 0.0
	if mood == "tap": swing_speed = minf(6.0,swing_speed+4.0)

# The typewriter can advance by several characters in one frame. Preserve
# the loudest vowel in that batch, but always stop on a sentence break.
func articulate(segment: String):
	if not talking or segment.is_empty(): return
	var target := 0.0
	for letter in segment.to_lower():
		if letter in ".!?…":
			if letter == "?": _stress = 1.0
			elif letter == "!": _stress = -1.0
			vowel = 0.0
			return
		elif letter in "aąo": target = 1.0
		elif letter in "eęuó": target = maxf(target,0.76)
		elif letter in "iy": target = maxf(target,0.59)
		elif letter not in "bmp ,–-": target = maxf(target,0.23)
	vowel = target
	if target > 0.7: beat = 1.0

func set_thinking(active: bool):
	if active and not thinking: react("thinking")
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
	# The crown imprint pivots at a broken link. Every seal has its own
	# socket, so extinguishing a rune leaves the metal scar in place.
	var relic: Node = load("res://art/skull/adviser.glb").instantiate()
	var bone := part(head,"Skull",relic.get_node("Skull").mesh,Vector3.ZERO)
	var teeth := part(jaw,"Mandible",relic.get_node("Jaw").mesh,HINGE)
	jaw.position = HINGE
	finish(bone,0,1.02)
	teeth.material_override = bone.get_active_material(0)
	var scar := part(head,"Fracture",relic.get_node("Fracture").mesh,Vector3.ZERO)
	token = part(head,"Watch",relic.get_node("Watch").mesh,CENTER-TOKEN_PIVOT)
	finish(scar,0,0.50)
	finish(token,0,1.93)

	mouth = part(head,"Mouth",relic.get_node("Cavity").mesh,Vector3.ZERO)
	finish(mouth,0,0.43)
	var ornament: Node = load("res://art/skull/circlet.glb").instantiate()
	var band := part(head,"Circlet",ornament.get_node("Circlet").mesh,CENTER)
	ornament.free()
	finish(band,0,1.94)
	finish(band,1,1.55)
	jewel = band.get_active_material(1)
	jewel.vertex_color_use_as_albedo = false
	var fire := StandardMaterial3D.new()
	fire.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fire.albedo_color = Color("#ff8c39")
	for angle in [0.0,-0.53,0.53]:
		var place := Vector3(0,0.281,0.485).rotated(Vector3.UP,angle)
		if angle == 0.0: place.z += 0.036
		var setting := part(head,"Setting",relic.get_node("Seal").mesh,-place)
		# The last seal covers the jewel. The two empty side mounts remain.
		if angle == 0.0: seal_cap = setting
		setting.rotation.y = angle
		finish(setting,0,1.0)
		var seal := part(setting,"Rune",relic.get_node("Rune").mesh,Vector3.ZERO)
		seal.material_override = fire
		seals.append(seal)
	spark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark.vertex_color_use_as_albedo = true
	for side in [-1,1]:
		var gaze := part(eyes,"Iris",relic.get_node("Iris").mesh,Vector3(-0.180*side,0,0))
		gaze.material_override = spark
		var pupil := part(gaze,"Pupil",relic.get_node("Pupil").mesh,Vector3.ZERO)
		finish(pupil,0,1.6)
		pupils.append(pupil)
		var label := "Brow" if side > 0 else "LeftBrow"
		var brow := part(head,label,relic.get_node(label).mesh,Vector3(-0.2*side,-0.096,-0.416))
		brow.rotation.y = side*0.26
		finish(brow,0,1.02)
		brows.append(brow)
		irises.append(gaze)
	relic.free()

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
	# Each eye closes independently, taking its own bloom with it.
	for iris in irises:
		part(iris,"Aura",glow,Vector3(0,0,-0.022))

	# One instanced draw for the small embers drifting up from the palm.
	var dust := MultiMeshInstance3D.new()
	dust.name = "Embers"
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	palm.add_child(dust)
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
		var p := Vector3(span*side + 0.014*sin(i+8.0*t),0.03+t*0.31,0.041*cos(i+6.0*t))
		var size := awake*(0.0035+0.0025*intensity)*sin(PI*t)
		motes.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(1,1.9,1)*size),p))

func _look(camera: Camera3D, delta: float):
	# A cursor near the face means direct eye contact. When the game captures
	# the mouse again the adviser scans the horizon in short glances.
	var focus := Vector2.ZERO
	if listening:
		var viewport := get_viewport()
		var center := camera.unproject_position(head.global_position)
		var offset := (viewport.get_mouse_position()-center)/viewport.get_visible_rect().size
		focus = (offset*Vector2(2.0,-2.0)).limit_length()
	else:
		var glance := fmod(age,5.6)
		if glance > 1.7 and glance < 2.26: focus = Vector2(-0.74,0.15)
		if glance > 4.1 and glance < 4.45: focus = Vector2(0.72,-0.24)
	if thinking:
		focus = Vector2(0.65*cos(1.7*age),0.73)
	elif _idle > 0.0:
		focus = focus.lerp(Vector2(0.48,-0.82),_idle)
	focus = focus.lerp(_pose.look,_pose.focus)
	gaze_offset = gaze_offset.lerp(focus,1.0-exp(-16.0*delta))
	# Let the eyes lead a turn.
	head_follow = head_follow.lerp(gaze_offset,1.0-exp(-5.0*delta))

func _process(delta: float):
	if not mouth: return
	age += delta
	lean = move_toward(lean,float(listening),delta*3.1)
	speech = move_toward(speech,float(talking),10.0*delta)
	pondering = move_toward(pondering,float(thinking),4.0*delta)
	var rise := 1.0 - smoothstep(0.0,0.43,age)
	var awake := smoothstep(0.23,0.58,age)
	var breath := sin(2.4*age)
	aperture = lerpf(aperture,vowel,1.0-exp(-25.0*delta))
	vowel = move_toward(vowel,0.0,9.0*delta)
	beat = move_toward(beat,0.0,5.5*delta)
	var syllable := speech*(0.16+0.74*aperture+0.08*sin(22.0*age))

	# A held question lifts one brow. A stressed exclamation jolts the head.
	_accent = lerpf(_accent,_stress,1.0-exp(-17.0*delta))
	_stress = move_toward(_stress,0.0,2.1*delta)
	reaction_time += delta
	var span: float = DURATION.get(mood,1.8)
	if reaction_time >= span: mood = "neutral"
	# Once in a while he looks down at the little coin under his temple.
	var glance := 1.0-smoothstep(0.31,0.92,absf(fmod(age,11.3)-7.35))
	var waiting := mood == "neutral" and not talking and not thinking and not on_altar
	_idle = lerpf(_idle,glance if waiting else 0.0,1.0-exp(-9.0*delta))
	_pose.mix(_rest,1.0)
	if mood != "neutral":
		var t := reaction_time
		_pose.intensity = 1.0
		_gesture(_pose,t)
		if _blending:
			var amount := smoothstep(0.0,0.18,t)
			_pose.mix(_previous,1.0-amount)
			if t >= 0.18: _blending = false
		else:
			var amount := smoothstep(0.0,0.18,t)*(1.0-smoothstep(span*0.68,span,t))
			_pose.mix(_rest,1.0-amount)
	var weight := _pose.intensity
	var tint := _pose.tint
	syllable = minf(1.0,syllable*_pose.voice + _pose.jaw)
	if on_altar:
		head.scale = Vector3.ONE*0.32
		var freedom := 1.0 if unbroken == 0 else 0.1
		head.position.y = freedom*(0.012*breath + _pose.shift.y)
		head.rotation = _pose.tilt + freedom*Vector3(0.034*breath,0.09*sin(1.9*age),0.05*sin(age))
		if unbroken > 0:
			tint = tint.lerp(Color("#ff7739"),0.15*unbroken*(1.0-weight))
			if not talking and mood == "neutral":
				syllable = 0.14*pow(maxf(0.0,sin(age*8.0)),6.0)
	else:
		_hold(delta,rise,breath,weight)
		_drift(awake,weight+syllable)
	_swing_token(delta)
	_face(awake,breath,syllable,weight,tint)

func _gesture(p: Pose, t: float):
	p.slant = -0.07
	match mood:
		"royal":
			# Brief possession. The seal burns, his jaw locks and he bows.
			p.tint = Color("#ff3237")
			p.tilt = Vector3(0.25,0.025*sin(41.0*t),0.05)
			p.lids = Vector2.ONE*(0.54 + 0.12*sin(19.0*t))
			p.shift.y = -0.024
			p.brow = Vector2.ONE*-0.041
			p.voice = 0.0
			p.jaw = 0.42 if t > 0.36 and fmod(t,0.28) < 0.15 else 0.0
		"danger","warning":
			p.tint = Color("#ffac38")
			p.tilt = Vector3(-0.15,-0.22+0.13*sin(7.0*t),0.06)
			p.lids = Vector2.ONE*1.18
			p.shift.y = 0.029
			p.pupil = 0.79
		"curious":
			p.tilt = Vector3(-0.07,0.08,-0.29)
			p.shift.y = 0.015
			p.brow = Vector2(-0.017,0.037)
		"amused":
			p.tilt = Vector3(-0.10+0.09*sin(16.0*t),0.0,0.11)
			p.lids.x = 0.05 + 0.95*smoothstep(0.07,0.2,absf(t-0.32))
			p.brow = Vector2(-0.017,0.037)
			p.shift.y = 0.015*absf(sin(8.0*t))
		"sad":
			p.tint = Color("#6aafff")
			p.tilt = Vector3(0.22,-0.07,0.13)
			p.shift.y = -0.016
			p.lids = Vector2.ONE*0.63
			p.brow = Vector2.ONE*0.029
			p.focus = 0.85
			p.look = Vector2(0.30,-0.80)
		"annoyed","angry":
			p.brow = Vector2.ONE*-0.041
			p.lids = Vector2.ONE*0.49
			p.slant = 0.27
			if mood == "angry":
				p.tint = Color("#ff7139")
				p.tilt = Vector3(0.13,0.06*sin(9.0*t),0.06)
			else:
				p.tilt = Vector3(-0.07,0.15*sin(8.0*t),-0.09)
		"relief":
			p.tilt = Vector3(-0.22*cos(t*3.1),0.0,0.05)
			p.lids = Vector2.ONE*0.74
			p.shift.y = 0.016*cos(t*3.1)
		"warm":
			p.tint = Color("#ffdd85")
			p.tilt = Vector3(0.08*sin(t*4.5),0.025,-0.13)
			p.lids = Vector2.ONE*0.81
			p.shift.y = 0.012
			p.brow = Vector2(-0.017,0.037)
		"afraid":
			p.tint = Color("#a3bbff")
			p.tilt = Vector3(-0.16,0.17*cos(8.0*t),0.045*sin(37.0*t))
			p.lids = Vector2.ONE*1.24
			p.shift.y = 0.018
			p.brow = Vector2.ONE*0.029
		"nod":
			p.tilt.x = 0.19*sin(t*10.0)
		"shake":
			p.tilt.y = 0.26*sin(t*11.0)
		"tap":
			var recoil := exp(-3.1*t)
			p.tilt = Vector3(-0.33,0.11,0.27)*sin(t*16.5-1.6)*recoil*3
			p.shift.y = 0.032*absf(sin(t*11.0))*recoil*2.0
			p.lids = Vector2.ONE*(0.98-0.8*recoil)
			p.brow = Vector2(-0.017,0.037)
		"whisper":
			# A secret. First check over the shoulder, then lean close and lower the voice.
			var near := smoothstep(0.22,0.75,t)
			p.look.x = -1.0 + near
			p.focus = 1.0
			p.shift = Vector3(-0.026,-0.012,0.069)*near
			p.tilt = Vector3(0.10*near,-0.28+0.40*near,0.22*near)
			p.glow = 1.0 - 0.37*near
			p.lids = Vector2(0.62,0.73)
			p.voice = 0.54
			p.pupil = 1.23
		"skeptical":
			# Look away first, return one eye to the speaker under a raised brow.
			var doubt := 1.0-smoothstep(0.65,1.16,t)
			p.focus = 1.0
			p.look = Vector2(-0.96,0.11)*doubt
			p.brow = Vector2(-0.034,0.060)
			p.tilt = Vector3(0.07,-0.26*doubt+0.15,0.25)
			p.lids = Vector2(0.47,1.13)
			p.shift.z = -0.023
		"laugh":
			# Three falling pulses, laugh first, then lift with a short delay.
			var chuckle := pow(maxf(0.0,sin(15.0*t-2.0)),2.0)*exp(-0.57*t)
			var bounce := maxf(0.0,sin(15.0*t-2.9))*exp(-0.59*t)
			p.tint = Color("#ffd079")
			p.brow = Vector2.ONE*0.032
			p.tilt = Vector3(-0.07-0.24*bounce,0.07*sin(5.5*t),-0.18 + 0.08*chuckle)
			p.shift.y = 0.006+0.046*bounce
			p.lids = Vector2.ONE*(0.53-0.51*chuckle)
			p.jaw = chuckle
			p.voice = 0.69
		"lookout":
			# Eyes move before the turn. Hold the far side long enough to read it.
			var turn := smoothstep(0.65,1.17,t)
			p.look = Vector2(-1.0+2.0*smoothstep(0.53,0.76,t),0.21)
			p.focus = 1.0
			p.tilt = Vector3(-0.12,-0.48+0.96*turn,0.09-0.20*turn)
			p.shift = Vector3(0.024*(turn-0.5),0.021,0.0)
			p.lids = Vector2.ONE*1.15
			p.brow = Vector2.ONE*0.027
			p.pupil = 0.74
		"shiver":
			var tremor := 0.48+0.52*sin(8.8*t)
			p.tint = Color("#9fc1ff")
			p.tilt = Vector3(-0.19+0.038*sin(33.0*t),-0.12,0.089*tremor*sin(38.0*t))
			p.shift = Vector3(0.012*tremor*cos(38.0*t),-0.021,-0.036)
			p.jaw = 0.31*tremor*absf(sin(23.0*t))
			p.lids = Vector2.ONE*1.16
			p.brow = Vector2.ONE*0.032
			p.pupil = 0.70
		"wink":
			var shut := 1.0-smoothstep(0.13,0.34,absf(t-0.43))
			p.focus = 0.9
			p.lids = Vector2(1.04,1.0-0.96*shut)
			p.tilt.z = -0.08-0.18*shut
			p.brow = Vector2(0.042,-0.045*shut)
			p.shift.z = 0.031*shut
		"thinking":
			p.focus = 1.0
			p.look = Vector2(0.78-1.38*smoothstep(0.85,1.07,t),0.77)
			p.brow = Vector2(-0.016,0.038)
			p.tilt = Vector3(-0.11,0.12*cos(t*2.1),-0.13)
			p.lids = Vector2(0.9,0.71)
		"bow":
			# Small lift, then a formal court bow and a pause at the bottom.
			var bend := smoothstep(0.25,0.85,t)*(1.0-smoothstep(1.19,1.85,t))
			p.tilt = Vector3(-0.12+0.72*bend,0.0,0.09*bend)
			p.shift = Vector3(0.0,0.015-0.065*bend,0.024*bend)
			p.lids = Vector2.ONE*(1.0-0.92*bend)
			p.focus = 1.0
			p.look.y = -bend
		"sigh":
			var exhale := smoothstep(0.37,1.31,t)
			p.tilt = Vector3(-0.21+0.47*exhale,0.0,-0.16*exhale)
			p.shift.y = 0.029 - 0.062*exhale
			p.jaw = 0.53*sin(PI*exhale)
			p.glow = 1.0-0.33*exhale
			p.lids = Vector2.ONE*(0.94-0.83*sin(PI*exhale))
			p.brow = Vector2.ONE*0.023

func _swing_token(delta: float):
	# A damped pendulum lags behind the head. Integrate analytically so
	# the chain settles at the same rate even on very slow frames.
	var rest := -head.rotation.z+0.22
	var displacement := swing-rest
	var oscillation := (swing_speed+3.0*displacement)/10.0
	var decay := exp(-3.0*delta)
	var arc := 10.0*delta
	swing = rest + decay*(displacement*cos(arc)+oscillation*sin(arc))
	swing_speed = -3.0*(swing-rest) + 10.0*decay*(oscillation*cos(arc)-displacement*sin(arc))
	token.rotation = Vector3(-head.rotation.x*0.7,-head.rotation.y*0.44+0.08*sin(2.1*age),swing)

func _hold(delta: float, rise: float, breath: float, weight: float):
	var camera := get_parent() as Camera3D
	# Match FirstPerson.fit so the hand stays inside the player's collision
	# radius and the face keeps its proportions across all FOV settings.
	var zoom := tan(deg_to_rad(camera.fov*0.5))/tan(deg_to_rad(37.5))
	scale = Vector3(zoom,zoom,1.0)*0.32
	palm.position = Vector3(0.235,-0.247+0.004*breath-0.005*weight,-DEPTH)
	palm.position += Vector3(0.09,-0.36,0)*rise
	palm.position += _pose.shift*0.23
	palm.rotation.z = 0.14 + 0.4*rise + 0.023*sin(1.8*age) + 0.16*_pose.tilt.z
	hand.fit_sleeve(palm,true)
	hand.pose(palm,0.67+0.035*breath-0.18*rise+0.07*weight)
	var close := smoothstep(0.0,1.0,lean)
	head.scale = Vector3.ONE*(0.225+0.023*close)
	head.position = palm.position + Vector3(0.006*sin(1.7*age),0.203+0.009*breath+0.012*speech,0) + _pose.shift*0.77
	head.position += Vector3(0.006,0.046,0.028)*close
	_look(camera,delta)
	head.rotation = Vector3(
		atan2(head.position.y,DEPTH) + 0.035*breath + 0.041*beat - 0.13*pondering - 0.11*head_follow.y,
		-atan2(head.position.x,DEPTH) + 0.06*sin(1.4*age) + 0.16*pondering - 0.6*rise + 0.15*head_follow.x,
		0.04*sin(2.1*age) + 0.04*speech*sin(9.0*age) - 0.18*pondering + 0.45*rise) + _pose.tilt
	head.rotation += Vector3(0.065*_idle - 0.05*_accent,0.0,-0.093*_idle+0.074*_accent)

func _face(awake: float, breath: float, syllable: float, weight: float, tint: Color):
	jaw.rotation.x = 0.018 + 0.44*syllable + 0.018*breath
	mouth.scale.y = 0.168 + 0.127*syllable
	mouth.position = Vector3(0,-0.313 - 0.061*syllable,0.214-0.049*syllable)
	mouth.rotation.x = 0.37*syllable
	var blink := 1.0 - smoothstep(0.0,0.095,absf(fmod(age,3.8)-2.4))
	if mood == "wink" or mood == "amused": blink = 0.0
	eyes.position = SOCKETS + Vector3(0.032*gaze_offset.x,0.025*gaze_offset.y,0.0)
	eyes.scale.y = maxf(0.025,awake*(1.0-0.95*blink))
	# Follow the cursor with both eyes, and wink with just one.
	for i in irises.size():
		var side := 2.0*i - 1.0
		var iris := irises[i]
		var brow := brows[i]
		var raise := _pose.brow[i] + maxf(0.0,_accent)*0.019 + 0.012*_idle*side
		brow.position.y = 0.087 + raise + 0.009*beat + 0.013*pondering
		brow.rotation.z = side*(-5.5*raise - 0.026*sin(2.0*age))
		iris.scale.y = maxf(0.04,_pose.lids[i])
		iris.rotation.z = side*_pose.slant
		pupils[i].scale = Vector3(_pose.pupil,_pose.pupil,1.0)
		pupils[i].position = Vector3(0.011*gaze_offset.x,0.009*gaze_offset.y,0)
	var light := awake*_pose.glow*(0.62+0.09*breath+0.30*syllable+0.16*pondering*sin(9.0*age)+0.23*weight)
	spark.albedo_color = Color("#0c3841").lerp(tint.lightened(0.25),minf(light+0.15,1.0))
	halo.albedo_color = Color(tint,light*(1.0-blink)*0.84)
	jewel.albedo_color = tint
	jewel.emission_energy_multiplier = 0.45 + light*1.6
