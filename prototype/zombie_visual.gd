extends Node3D
## Client presentation. The imported rig faces local +Z and starts at ground level.
signal death_finished

const HEIGHT := 1.8
const ART := "res://art/enemies/popielnik/zombie.glb"
const STRIKE_FRAME := 16.0 / 30.0
const STEP := 0.05

var player: AnimationPlayer
var motion: StringName

func _ready():
	var body: Node3D = load(ART).instantiate()
	add_child(body)
	player = body.get_node("AnimationPlayer")
	for clip in [&"idle",&"walk",&"run"]:
		player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	player.animation_finished.connect(_motion_finished)
	set_motion(&"idle")

func set_motion(action: StringName):
	if motion == action: return
	motion = action
	player.speed_scale = 1.0
	match motion:
		&"windup":
			var duration: float = preload("res://trakt_enemy.gd").WINDUP.zombie * STEP
			player.speed_scale = STRIKE_FRAME / duration
			player.play(&"attack")
			player.seek(0.0,true)
		&"attack":
			var recovery := player.get_animation(&"attack").length - STRIKE_FRAME
			player.speed_scale = recovery / (6.0 * STEP)
			player.play(&"attack")
			player.seek(STRIKE_FRAME,true)
		&"hurt":
			player.play(&"hit",0.04)
		_:
			player.play(motion,0.04)
	player.advance(0.0)

func _motion_finished(clip: StringName):
	if clip == &"death": death_finished.emit()
