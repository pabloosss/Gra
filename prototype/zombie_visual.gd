extends Node3D
## Popielnik uses the same KayKit character proportions and rig as the guard.
signal death_finished

const HEIGHT := 1.8
const ART := "res://art/characters/adventurers/Barbarian.glb"
const STEP := 0.05

static var palette: StandardMaterial3D
static var motions: AnimationLibrary

var player: AnimationPlayer
var motion: StringName

func _ready():
	var body: Node3D = load(ART).instantiate()
	add_child(body)
	var rig := body.get_node("Rig_Medium/Skeleton3D") as Skeleton3D
	rig.get_node("Barbarian_BearHat").hide()
	var bounds := AABB()
	for part: MeshInstance3D in rig.find_children("*","MeshInstance3D",true,false):
		if not part.visible: continue
		var part_bounds: AABB = (rig.get_parent().transform * rig.transform * part.transform) * part.get_aabb()
		bounds = bounds.merge(part_bounds) if bounds.has_volume() else part_bounds
		if not palette:
			palette = part.get_active_material(0).duplicate()
			palette.albedo_texture = load("res://art/enemies/popielnik/popielnik_palette.png")
		part.material_override = palette
	var factor := HEIGHT / bounds.size.y
	body.scale *= factor
	body.position.y -= bounds.position.y * factor

	player = AnimationPlayer.new()
	player.name = "Motion"
	add_child(player)
	player.root_node = player.get_path_to(rig)
	if not motions: motions = load("res://art/enemies/kaykit_skeleton/motion.res")
	player.add_animation_library(&"",motions)
	player.animation_finished.connect(_motion_finished)
	set_motion(&"idle")

func set_motion(action: StringName):
	if motion == action: return
	motion = action
	player.speed_scale = 1.0
	if motion == &"windup":
		var duration: float = preload("res://trakt_enemy.gd").WINDUP.zombie * STEP
		player.speed_scale = player.get_animation(motion).length / duration
	player.play(motion,0.04)
	player.advance(0.0)

func _motion_finished(clip: StringName):
	if clip == &"death": death_finished.emit()
