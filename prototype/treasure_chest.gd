extends StaticBody3D

const Cave := preload("res://cave.gd")
const GLOW_RADIUS := 3.2
const Treasure := preload("res://treasure.gd")
const Model := preload("res://treasure_model.gd")
const Effects := preload("res://treasure_fx.gd")
const L := preload("res://language.gd")

signal revealed(title: String, item: String, gold: int, potions: int, converted: bool)

var model: Model
var fx: Effects
var site: Dictionary
var elapsed := -1.0
var reward := {}

func _init(key: String, server: bool):
	name = key
	site = Treasure.SITES[key]
	position = Vector3(site.p.x,0,site.p.y)
	rotation.y = deg_to_rad(site.yaw)
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.38,0.8,0.84)
	collision.position.y = box.size.y/2
	collision.shape = box
	add_child(collision)
	if server: return
	model = Model.new(site.style)
	fx = Effects.new(site.style)
	add_child(model)
	add_child(fx)

func _ready():
	set_process(false)

func in_reach(point: Vector2) -> bool:
	if point.distance_squared_to(site.p) > Treasure.REACH*Treasure.REACH: return false
	var ray := PhysicsRayQueryParameters3D.create(Vector3(point.x,1.3,point.y),position+Vector3.UP*0.65)
	ray.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func present(point: Vector2, underground: bool):
	visible = Cave.inside(site.p) == underground
	fx.set_near(visible and site.p.distance_squared_to(point) < GLOW_RADIUS*GLOW_RADIUS)

func restore(opened: bool):
	set_process(false)
	reward = {}
	pose(Effects.DURATION if opened else -1.0)

func play(receipt: Dictionary):
	reward = receipt
	pose(0.0)
	set_process(true)

func pose(seconds: float):
	elapsed = seconds
	model.pose_open(seconds)
	fx.pose_open(seconds)

func _process(delta: float):
	pose(minf(Effects.DURATION,elapsed+delta))
	if elapsed >= 0.66 and not reward.is_empty():
		revealed.emit(L.t(site.title),reward.item,reward.gold,reward.potions,reward.converted)
		reward = {}
	if elapsed >= Effects.DURATION: set_process(false)
