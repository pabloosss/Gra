extends Node3D
## Szczur młynarza. The rig faces +Z, with the origin between the four paws.
signal death_finished

const Enemy := preload("res://trakt_enemy.gd")
const ART := "res://art/enemies/rat/Szczur.glb"
const HEIGHT := 1.08
# Distance in metres per second while a paw is planted in the authored clip.
const WALK_SPEED := 1.65
const RUN_SPEED := 3.33

var player: AnimationPlayer
var motion: StringName

func _ready():
	var body: Node3D = load(ART).instantiate()
	add_child(body)
	# Some Godot 4.7 imports keep COLOR_0 but leave vertex tint disabled.
	var fur: MeshInstance3D = body.find_child("Szczur",true,false)
	if fur:
		var material := fur.get_active_material(0) as BaseMaterial3D
		if material: material.vertex_color_use_as_albedo = material.albedo_texture == null
	player = body.get_node("AnimationPlayer")
	for clip in [&"idle",&"walk",&"run"]:
		player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	player.animation_finished.connect(_motion_finished)
	set_motion(&"idle")

func set_motion(action: StringName):
	if motion == action: return
	motion = action
	player.speed_scale = 1.0
	if action == &"windup":
		player.speed_scale = player.get_animation(action).length / (0.05 * Enemy.WINDUP.rat)
	player.play(action,0.04)
	player.advance(0.0)

func _motion_finished(clip: StringName):
	if clip == &"death": death_finished.emit()
