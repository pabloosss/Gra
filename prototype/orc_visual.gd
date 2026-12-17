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
	player = model.get_node("AnimationPlayer")
	player.animation_finished.connect(_motion_finished)
	set_motion(&"idle")

func set_motion(action: StringName):
	if motion == action: return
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
