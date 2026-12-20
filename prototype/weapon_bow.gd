extends RefCounted

const Weapons := preload("res://weapon_data.gd")

# Coordinates are in the KayKit bow model. +X runs along the limbs and +Z points downrange.
const DRAW_TRAVEL := 0.26
const NOCK_HEIGHT := 0.08
const GUARD_CLEARANCE := 0.045

static func nock_position(bow_id: String, pull: float) -> Vector3:
	var longbow := Weapons.silhouette(bow_id) == "war_bow"
	var string_z := -0.195 if longbow else -0.280
	# Both strings have their maximum deflection in the middle. Nock just above the grip.
	var weight := 1.0 - NOCK_HEIGHT / 0.851 if longbow else (0.810 - NOCK_HEIGHT) / (0.810 - 0.062)
	return Vector3(NOCK_HEIGHT,0,string_z - DRAW_TRAVEL * weight * clampf(pull,0.0,1.0))

static func mount(bow_model: Node3D, bow_id: String):
	if bow_model.has_meta("bow_arrow"): return
	var id := Weapons.silhouette(bow_id)
	var longbow := id == "war_bow"
	var arrow_file := "arrow_B" if longbow else "arrow_A"
	var arrow: Node3D = load("res://art/weapons/%s.gltf" % arrow_file).instantiate()
	if Weapons.id_for(bow_id) == "thorn_bow": Weapons.LegendaryVisual.tint(arrow,"thorn_bow")
	arrow.name = "NockedArrow"
	var string_mesh: MeshInstance3D = bow_model.find_children("*","MeshInstance3D",true,false).front()
	bow_model.set_meta("bow_string",string_mesh)
	bow_model.set_meta("bow_arrow",arrow)
	bow_model.set_meta("bow_id",id)
	bow_model.add_child(arrow)
	draw(bow_model,0.0)

static func draw(bow_model: Node3D, pull: float, arrow_visible: bool = true):
	if not bow_model.has_meta("bow_arrow"): return
	var id: String = bow_model.get_meta("bow_id")
	var amount := clampf(pull,0.0,1.0)
	var string_mesh: MeshInstance3D = bow_model.get_meta("bow_string")
	string_mesh.set_blend_shape_value(0,amount)
	var arrow: Node3D = bow_model.get_meta("bow_arrow")
	arrow.visible = arrow_visible
	if not arrow_visible: return
	var nock := nock_position(id,amount)
	var shaft_to_tail := 0.61 if id == "war_bow" else 0.68
	# Cant the shaft slightly past the side of the grip; its tail stays on the cord.
	arrow.rotation.x = -atan2(GUARD_CLEARANCE,-nock.z)
	arrow.position = nock + arrow.basis.z * shaft_to_tail

static func remote_pose(bow_model: Node3D, shooting: bool):
	if not bow_model.has_meta("bow_arrow"): return
	if bow_model.has_meta("shooting") and bow_model.get_meta("shooting") == shooting: return
	bow_model.set_meta("shooting",shooting)
	if bow_model.has_meta("shot_tween"):
		var previous: Tween = bow_model.get_meta("shot_tween")
		previous.kill()
		bow_model.remove_meta("shot_tween")
	draw(bow_model,0.18)
	if not shooting: return
	var pull := func(amount: float): draw(bow_model,amount)
	var cycle := bow_model.create_tween()
	bow_model.set_meta("shot_tween",cycle)
	cycle.tween_method(pull,0.18,1.0,0.04)
	cycle.tween_method(pull,1.0,0.0,0.02)
	cycle.tween_callback(func(): draw(bow_model,0.0,false))
	cycle.tween_interval(0.24)
	cycle.tween_method(pull,0.0,0.18,0.15)
