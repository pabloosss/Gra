extends Node3D
## Client presentation. Origin at the feet; the rig faces local +Z.
signal death_finished

const HEIGHT := 2.52
const WARDEN_SCALE := 1.38
const DEATH_TIME := 0.8
# Top of the horned helmet in the imported rest pose, measured from the soles.
const MODEL_HEIGHT := 2.59046
const ART := "res://art/enemies/kaykit_skeleton/"

static var motions: AnimationLibrary
static var amber_armor: StandardMaterial3D
static var amber_eyes: StandardMaterial3D
static var heated_blade: StandardMaterial3D

var body: Node3D
var player: AnimationPlayer
var helmet: MeshInstance3D
var shield: MeshInstance3D
var blade: MeshInstance3D
var eyes: MeshInstance3D
var boss := false
var overseer := false
var motion: StringName = &"idle"

static func body_height(warden: bool) -> float:
	return HEIGHT * (WARDEN_SCALE if warden else 1.0)

func _ready():
	# Assets load only when a client first adds a visible enemy to its world.
	body = load(ART+"warrior.glb").instantiate()
	add_child(body)
	var rig := body.get_node("Rig_Medium/Skeleton3D") as Skeleton3D
	helmet = rig.get_node("head/Skeleton_Warrior_Helmet")
	eyes = rig.get_node("Skeleton_Warrior_Eyes")
	blade = attach_item(rig,&"handslot.r","Blade","res://art/mine/blade.glb")
	shield = attach_item(rig,&"handslot.l","Shield","res://art/mine/shield.glb")
	player = AnimationPlayer.new()
	player.name = "Motion"
	add_child(player)
	player.root_node = player.get_path_to(rig)
	if not motions:
		motions = load(ART+"motion.res")
	player.add_animation_library(&"",motions)
	player.animation_finished.connect(_motion_finished)
	update_appearance()
	play_motion()

func attach_item(rig: Skeleton3D, socket: StringName, item_name: String, path: String) -> MeshInstance3D:
	var hand := BoneAttachment3D.new()
	hand.name = item_name
	rig.add_child(hand)
	hand.bone_name = socket
	var item: Node3D = load(path).instantiate()
	hand.add_child(item)
	return item.find_children("*","MeshInstance3D",true,false).front()

func configure(is_boss: bool = false, is_overseer: bool = false):
	if boss == is_boss and overseer == is_overseer: return
	boss = is_boss
	overseer = is_overseer
	if body:
		update_appearance()
		if motion == &"windup": player.speed_scale = windup_speed()

func update_appearance():
	body.scale = Vector3.ONE * (body_height(boss) / MODEL_HEIGHT)
	if not amber_armor:
		amber_armor = helmet.get_active_material(0).duplicate()
		amber_armor.albedo_color = Color("#f39255")
		amber_armor.emission_enabled = true
		amber_armor.emission = Color("#ab5123")
		amber_armor.emission_texture = amber_armor.albedo_texture
		amber_armor.emission_energy_multiplier = 0.40
		amber_eyes = eyes.get_active_material(0).duplicate()
		amber_eyes.emission_enabled = true
		amber_eyes.emission = Color("#ff660c")
		amber_eyes.albedo_color = Color("#ffaf47")
		heated_blade = blade.get_active_material(0).duplicate()
		heated_blade.emission_enabled = true
		heated_blade.emission = Color("#ff873a")
		heated_blade.emission_energy_multiplier = 0.62
	helmet.material_override = amber_armor if boss or overseer else null
	shield.material_override = amber_armor if boss or overseer else null
	eyes.material_override = amber_eyes if boss or overseer else null

func windup_speed() -> float:
	if overseer: return 0.45 / 1.20
	return 0.45 if boss else 1.0

func set_motion(action: StringName):
	if motion == action: return
	motion = action
	if player: play_motion()

func play_motion():
	if not player.has_animation(motion): motion = &"idle"
	player.speed_scale = windup_speed() if motion == &"windup" else 1.0
	blade.material_override = heated_blade if motion == &"windup" else null
	player.play(motion,0.04)
	player.advance(0.0)

func _motion_finished(clip: StringName):
	if clip == &"death": death_finished.emit()
