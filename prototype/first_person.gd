extends Node3D
## Cosmetic motion in camera space. Never rotate the camera or change the
## attack clock here. A hit can interrupt any cosmetic action immediately.
const Held := preload("res://held_sword.gd")
const DURATIONS := {&"potion":0.86, &"reach":0.56, &"pull":0.74, &"skill":0.54, &"pickup":0.42}
var rig := Node3D.new()
var use_hand := Node3D.new()
var ward := Node3D.new()
var flask := Node3D.new()
var weapon: Held
var time := 0.0
var stride := 0.0
var pace := 0.0
var running := 0.0
var last_look := Vector2.INF
var lag := Vector2.ZERO
var drawing := 0.0
var action: StringName
var progress := 0.0

func _init():
	name = "FirstPerson"
	add_child(rig)
	ward.name = "SpellGuard"
	ward.hide()
	rig.add_child(ward)
	add_child(use_hand)
	use_hand.name = "Interact"
	use_hand.hide()
	use_hand.add_child(flask)
	# Fitted around the neck. Layers of glass, garnet and brass.
	_band(-0.109,0.008,0.028,0.02,0x55231aff)
	_band(-0.084,0.045,0.043,0.028,0x971f26ff)
	_band(-0.081,0.009,0.044,0.042,0xd18d35ff)
	_band(-0.055,0.014,0.018,0.043,0xd83433ff)
	_band(0.003,0.106,0.017,0.017,0x6a4635ff)
	_band(0.057,0.013,0.023,0.022,0xd9a950ff)
	_band(0.064,0.002,0.016,0.016,0x260d14ff)

func _band(y: float, height: float, top: float, bottom: float, tint: int):
	var part := MeshInstance3D.new()
	var shape := CylinderMesh.new()
	shape.radial_segments = 12
	shape.rings = 0
	shape.top_radius = top
	shape.bottom_radius = bottom
	shape.height = height
	var surface := StandardMaterial3D.new()
	surface.albedo_color = Color.hex(tint)
	surface.roughness = 0.32
	surface.emission_enabled = true
	surface.emission = surface.albedo_color
	surface.emission_energy_multiplier = 0.28
	shape.material = surface
	part.mesh = shape
	part.position.y = y
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flask.add_child(part)

func setup(item: Held):
	weapon = item
	weapon.hands.attach(use_hand,false)
	weapon.hands.attach(ward,false,true)
	weapon.hands.dress(weapon.gloves_id)

func fit(fov: float):
	# A shorter projection keeps equipment inside the player's collision
	# radius at a wall. Compensate for changes to the world field of view.
	var zoom := tan(deg_to_rad(fov*0.5))/tan(deg_to_rad(37.5))
	scale = Vector3(zoom,zoom,1.0)*0.20

func reset():
	cancel()
	last_look = Vector2.INF
	lag = Vector2.ZERO
	running = 0
	pace = 0
	stride = 0
	ward.hide()
	rig.transform = Transform3D.IDENTITY

func cancel():
	drawing = 0.0
	action = &""
	use_hand.hide()
	rig.show()

func draw_weapon():
	cancel()
	drawing = 1.0

func gesture(kind: StringName):
	if not DURATIONS.has(kind) or (kind == &"pickup" and not action.is_empty()): return
	action = kind
	progress = 0.0
	flask.visible = kind == &"potion"

func advance(dt: float, movement: StringName, look: Vector2, enabled: bool):
	time += dt
	var follow := 1.0-exp(-12.0*dt)
	if last_look != Vector2.INF and enabled:
		var turn := Vector2(angle_difference(last_look.x,look.x),look.y-last_look.y)
		lag = (lag + turn * 0.25).limit_length(0.072)*exp(-9.0*dt)
	else: lag = Vector2.ZERO
	last_look = look
	var effort := 0.0 if not enabled else (1.0 if movement in [&"walk",&"run"] else 0.0)
	pace = lerpf(pace,effort,follow)
	running = lerpf(running,effort if movement == &"run" else 0.0,follow)
	stride += dt*(7.8+3.6*running)*pace
	var bob := sin(stride)
	var rise := sin(stride*2.0-1.0)
	var breath := sin(time*2.25)*(1.0-pace) if enabled else 0.0
	var focus := maxf(weapon.last_input.x,weapon.last_input.y) if weapon.visible else maxf(weapon.casting_power,weapon.last_cast.z)
	var aim := 1.0-0.8*focus
	rig.position = Vector3(0.017*bob*pace,0.004*breath+0.009*rise*pace-0.028*running,0.013*cos(stride)*pace)*aim
	rig.rotation = Vector3(-lag.y+0.012*rise*pace-0.055*running,-lag.x+0.013*bob*pace,0.019*bob*pace-0.031*running)*aim
	drawing = maxf(0.0,drawing-dt/0.285)
	rig.rotation.x -= smoothstep(0.0,1.0,drawing)*1.12
	rig.rotation.z += sin(PI*drawing)*0.16
	ward.visible = weapon.casting_hand != null and weapon.casting_hand.visible and focus > 0.01
	if ward.visible:
		# The free hand gathers the charge and turns outward to ward off blows.
		var block := weapon.last_cast.z
		var amount := smoothstep(0.0,1.0,focus)
		ward.position = Vector3(-0.2,-0.36,-0.398) + Vector3(0.105,0.227,-0.058)*amount + Vector3(-0.006,0.059,-0.074)*block
		ward.rotation_degrees = Vector3(11,-19,14)+Vector3(24,-11,-13)*amount+Vector3(45,34,11)*block
		weapon.hands.pose(ward,0.45+0.28*amount+0.27*block)
		weapon.hands.fit_sleeve(ward,false,true)
	if action.is_empty(): return
	progress += dt / float(DURATIONS[action])
	if progress >= 1.0:
		cancel()
		return
	var lower := smoothstep(0.0,0.215,progress)*(1.0-smoothstep(0.785,1.0,progress))
	rig.rotation.x -= lower*1.6
	rig.visible = lower < 0.87
	use_hand.visible = progress > 0.15 and progress < 0.85
	if use_hand.visible: _perform(clampf((progress-0.15)/0.70,0,1))

func _perform(t: float):
	var reach := smoothstep(0,0.42,t)*(1.0-smoothstep(0.61,1,t))
	var grasp := smoothstep(0.32,0.54,t)
	var base := Vector3(0.196,-0.422,-0.322)
	var openness := 0.42+0.54*reach-0.41*grasp
	match action:
		&"potion":
			var tip := smoothstep(0.37,0.54,t)*(1.0-smoothstep(0.69,0.89,t))
			use_hand.position = base.lerp(Vector3(0.139,-0.102,-0.329),reach).lerp(Vector3(0.072,-0.065,-0.164),tip)
			use_hand.rotation_degrees = Vector3(-16+127*tip,0,18+23*tip)
			openness = 0.0
		&"skill":
			use_hand.position = base.lerp(Vector3(0.068,-0.06,-0.53),reach)
			use_hand.rotation_degrees = Vector3(18+47*reach,21,-45)
			openness = 0.34+reach*0.66
		&"pull":
			use_hand.position = base.lerp(Vector3(0.084,0.127,-0.54),reach)+Vector3(0.01,-0.17,0.084)*grasp
			use_hand.rotation_degrees = Vector3(15,-9,12-27*grasp)
		_:
			var height := -0.212 if action == &"pickup" else -0.079
			use_hand.position = base.lerp(Vector3(0.038,height,-0.615),reach)
			use_hand.rotation_degrees = Vector3(-20+21*reach,9,38+25*reach)
	weapon.hands.pose(use_hand,openness)
	weapon.hands.fit_sleeve(use_hand)
