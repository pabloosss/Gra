extends Node3D

signal death_finished

const Enemy := preload("res://trakt_enemy.gd")
const Projectile := preload("res://projectile_visual.gd")
const MODELS := {
	"orc":"res://art/enemies/orc/Ork.glb",
	"orc_archer":"res://art/enemies/orc/OrkLucznik.glb",
	"orc_mage":"res://art/enemies/orc/OrkMag.glb"
}
const STEP := 0.05

var kind: String
var player: AnimationPlayer
var motion: StringName
var charge: Sprite3D
var charging: Tween

# Only the small facial mesh deforms. Keep the body on its original clips.
var eyes: MeshInstance3D
var lid := 0.0
var gaze := Vector2.ZERO
var focus := 0.0
var heading := 0.0
var _shapes := PackedInt32Array()
var _random := RandomNumberGenerator.new()
var _next_blink := 0.0
var _blink_time := -1.0
var _follow_up := false
var _look_time := 0.0
var _look := Vector2.ZERO
var _motion_time := 0.0

func _init(species: String):
	kind = species

static func body_height(species: String) -> float:
	return 1.91 if species == "orc" else 1.84

func _ready():
	var model: Node3D = load(MODELS[kind]).instantiate()
	add_child(model)
	# A raised weapon must not change the orc's height or shift its feet.
	var body := model.find_child("Ork",true,false) as MeshInstance3D
	var box := body.get_aabb()
	var factor := body_height(kind) / box.size.y
	model.scale *= factor
	model.position.y -= box.position.y * factor
	if kind != "orc":
		var mage := kind == "orc_mage"
		var socket := model.find_child("Krysztal" if mage else "Grot",true,false)
		charge = Projectile.glow(Enemy.PROJECTILES[kind].kind)
		charge.hide()
		socket.add_child(charge)
	eyes = model.find_child("Oczy",true,false)
	for shape in [&"Blink",&"LookX",&"LookY",&"Focus"]:
		_shapes.append(eyes.find_blend_shape_by_name(shape))
	heading = rotation.y
	_next_blink = _random.randf_range(0.65,3.8)
	_look_time = _random.randf_range(0.4,1.8)
	player = model.get_node("AnimationPlayer")
	player.animation_finished.connect(_motion_finished)
	set_motion(&"idle")

func update_gaze(facing: float, animate: bool):
	heading = facing
	if is_processing() == animate: return
	set_process(animate)
	if not animate:
		_blink_time = -1.0
		face_pose(0.0,Vector2.ZERO)

func set_motion(action: StringName):
	if motion == action: return
	_motion_time = 0.0
	if motion == &"death":
		face_pose(0.0,Vector2.ZERO)
		_next_blink = _random.randf_range(1.0,3.8)
	if action in [&"windup",&"attack",&"hurt",&"death"]:
		_blink_time = -1.0
		_follow_up = false
		_next_blink = maxf(0.55,_next_blink)
	if action == &"death" and not is_processing():
		face_pose(1.0,Vector2.ZERO)
	motion = action
	player.speed_scale = 1.0
	if charge:
		if charging: charging.kill()
		charge.visible = motion == &"windup"
	if motion == &"windup":
		var duration: float = Enemy.WINDUP[kind] * STEP
		player.speed_scale = player.get_animation(motion).length / duration
		if charge:
			charge.scale = Vector3.ONE * 0.3
			charging = create_tween()
			charging.tween_property(charge,"scale",Vector3.ONE * 1.8,duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	player.play(motion,0.04)
	player.advance(0.0)

func _motion_finished(clip: StringName):
	if clip == &"death": death_finished.emit()

# Instance weights allow two orcs sharing the same GLB to blink independently.
func face_pose(closed: float, look: Vector2, tense := 0.0):
	closed = clampf(closed,0.0,1.0)
	look = look.limit_length()
	tense = clampf(tense,0.0,1.0)
	if lid != closed: eyes.set_blend_shape_value(_shapes[0],closed)
	if gaze.x != look.x: eyes.set_blend_shape_value(_shapes[1],look.x)
	if gaze.y != look.y: eyes.set_blend_shape_value(_shapes[2],look.y)
	if focus != tense: eyes.set_blend_shape_value(_shapes[3],tense)
	lid = closed
	gaze = look
	focus = tense

func blink():
	_blink_time = 0.0
	_next_blink = _random.randf_range(2.4,5.3)

func _process(delta: float):
	advance_face(delta)

func advance_face(delta: float):
	_motion_time += delta
	if motion == &"death":
		face_pose(smoothstep(0.04,0.27,_motion_time),Vector2.ZERO)
		return
	var fighting := motion == &"windup" or motion == &"attack"
	var closed := 0.0
	if motion == &"hurt":
		closed = 0.92*(1.0-smoothstep(0.08,0.28,_motion_time))
	elif not fighting:
		_next_blink -= delta
		if _next_blink <= 0.0:
			blink()
			if not _follow_up and _random.randf() < 0.13:
				_follow_up = true
				_next_blink = 0.34
			else: _follow_up = false
		if _blink_time >= 0.0:
			# The upper lid sweeps down quickly, pauses, then opens more slowly.
			_blink_time += delta
			closed = smoothstep(0.0,0.070,_blink_time)*(1.0-smoothstep(0.112,0.245,_blink_time))
			if _blink_time >= 0.245: _blink_time = -1.0
	var target := Vector2.ZERO
	if motion == &"idle" or motion == &"walk":
		_look_time -= delta
		if _look_time <= 0.0:
			_look_time = _random.randf_range(0.7,2.1)
			_look = Vector2(_random.randf_range(-0.74,0.74),_random.randf_range(-0.29,0.42))
		target = _look
	# Lead a turn with the eyes without changing the heading used for attacks.
	target.x += clampf(angle_difference(rotation.y,heading)*1.6,-0.86,0.86)
	var look := gaze.move_toward(target.limit_length(),delta*7.0)
	var tense := move_toward(focus,1.0 if fighting else 0.0,delta*6.0)
	face_pose(closed,look,tense*(1.0-closed))
