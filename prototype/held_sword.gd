extends Node3D
## First-person view model. The two hand pivots sit in camera space.
const Weapons := preload("res://weapon_data.gd")
const Bow := preload("res://weapon_bow.gd")
const HAND_SCALES := {
	"":0.50,"guard_sword":0.50,"duelist_rapier":0.44,"rune_sword":0.45,"greatsword":0.32,
	"wood_axe":0.54,"raider_axe":0.44,"bearded_axe":0.52,"forge_hammer":0.60,
	"iron_mace":0.54,"war_hammer":0.55,"scout_dagger":0.44,"hooked_dagger":0.43,
	"brass_knuckles":0.59,"claw_knuckles":0.56,"hunting_bow":0.46,"war_bow":0.48,
	"watch_spear":0.39,"watch_halberd":0.42,"ash_staff":0.49,"ember_staff":0.45,"spark_wand":0.53,
	"buckler":0.46,"guard_shield":0.42,"tower_shield":0.39,
	"march_sword":0.92,"march_axe":0.99,"march_mace":1.02,"round_shield":0.63,"kite_shield":0.60
}

var right := Node3D.new()
var left := Node3D.new()
# Dormant models belong to this player. Keep them out of the moving camera
# hierarchy, invisible and unprocessed, until the corresponding item is drawn.
var rack := Node3D.new()
var prepared := {}
var finishes := {}
var last_phase := -1.0
var starter: Node3D
var equipped_mesh: Node3D
var shield_mesh: Node3D
var weapon_id := ""
var offhand_id := ""
var grip := "swing"
var two_handed := false

func _init():
	rack.name = "StoredWeapons"
	rack.top_level = true
	rack.process_mode = PROCESS_MODE_DISABLED
	rack.hide()
	add_child(rack)
	right.name = "RightHand"
	left.name = "LeftHand"
	add_child(right)
	add_child(left)

func _ready():
	build_glove(right,1.0)
	build_glove(left,-1.0)
	starter = build_model("")
	right.add_child(starter)
	starter.name = "Starter"
	# A caller may set a saved loadout before adding this node to the tree.
	var requested := weapon_id
	var shield := offhand_id
	weapon_id = ""
	offhand_id = ""
	set_weapon(requested,shield)

func set_weapon(item: String, offhand: String = ""):
	var id := Weapons.id_for(item)
	var shield := Weapons.compatible_offhand(id,offhand)
	if not starter:
		weapon_id = id
		offhand_id = shield
		return
	var main_changed := weapon_id != id
	var shield_changed := offhand_id != shield
	if main_changed or shield_changed: last_phase = -1.0
	if main_changed: stow(equipped_mesh,weapon_id)
	if shield_changed: stow(shield_mesh,offhand_id)
	if main_changed:
		equipped_mesh = null
		weapon_id = id
		var data := Weapons.stats(id)
		grip = data.grip
		two_handed = data.two_handed
		starter.visible = id.is_empty()
		if not id.is_empty():
			equipped_mesh = take(id,left if grip == "shoot" else right,"HeldWeapon")
	if shield_changed:
		shield_mesh = null
		offhand_id = shield
		if not shield.is_empty():
			shield_mesh = take(shield,left,"Offhand")
	pose(1.0)

# Can be called one item per frame during loading. Runes never create extra models.
func prepare_weapon(item: String) -> void:
	var id := Weapons.id_for(item)
	if id.is_empty() or prepared.has(id): return
	take(id,rack,id)

func stow(model: Node3D, id: String):
	if model:
		model.name = id
		model.reparent(rack,false)

func take(id: String, parent: Node3D, label: String) -> Node3D:
	var model: Node3D = prepared.get(id)
	if not model:
		model = build_model(id)
		prepared[id] = model
		parent.add_child(model)
	else:
		model.reparent(parent,false)
	model.name = label
	return model

func build_model(id: String) -> Node3D:
	var model := Weapons.model(id)
	var kind: String = Weapons.stats(id).grip
	match kind:
		"shoot":
			# Source X spans the limbs and +Z points towards the target.
			model.basis = Basis(Vector3(-0.15,0.989,0).normalized(),Vector3(0.989,0.15,0).normalized(),Vector3.FORWARD)
			Bow.mount(model,id)
		"jab":
			# Source -X points out through the knuckles; Z spans the four fingers.
			model.basis = Basis(Vector3.BACK,Vector3.RIGHT,Vector3.UP)
			model.position = Vector3(0.004,-0.009,-0.037)
		"shield":
			model.rotation_degrees = Vector3(0,164,1)
			model.position.z = -0.035
	model.scale *= float(HAND_SCALES[id])
	for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for surface in mesh.mesh.get_surface_count():
			var source := mesh.get_active_material(surface)
			if not finishes.has(source):
				var material := source.duplicate() as StandardMaterial3D
				material.emission_enabled = true
				# Keep the atlas hue in dim rooms without adding white to every texel.
				material.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
				material.emission = material.albedo_color
				material.emission_texture = material.albedo_texture
				material.emission_energy_multiplier = 0.22
				finishes[source] = material
			mesh.set_surface_override_material(surface,finishes[source])
	return model

func pose(phase: float):
	if not starter: return
	var t := clampf(phase,0.0,1.0)
	if t == last_phase: return
	last_phase = t
	var recovery := smoothstep(0.49,1.0,t)
	var lift := smoothstep(0,0.23,t)-recovery
	var cut := smoothstep(0.23,0.48,t)-recovery
	left.visible = two_handed or shield_mesh != null
	if grip == "shoot":
		bow_pose(t)
		return
	match grip:
		"thrust":
			right.position = Vector3(0.27+0.03*lift-0.18*cut,-0.25-0.02*lift+0.07*cut,-0.51+0.06*lift-0.36*cut)
			right.rotation_degrees = Vector3(-54.0-21.0*cut,-14.0-8.0*lift,10.0+25.0*cut)
		"jab":
			right.position = Vector3(0.22+0.04*lift-0.19*cut,-0.17-0.02*lift+0.11*cut,-0.39+0.04*lift-0.37*cut)
			right.rotation_degrees = Vector3(10.0-16.0*cut,-16.0*lift,-8.0-28.0*cut)
		"cast":
			right.position = Vector3(0.24+0.02*lift-0.09*cut,-0.24+0.09*lift-0.02*cut,-0.52-0.14*cut)
			right.rotation_degrees = Vector3(-24.0+18.0*lift-54.0*cut,-13.0+18.0*cut,9.0-18.0*lift)
		_:
			right.position = Vector3(0.28+0.07*lift-0.44*cut,-0.24+0.04*lift-0.035*cut,-0.53-0.08*cut)
			right.rotation_degrees = Vector3(-38.0+19.0*lift-38.0*cut,-12.0-16.0*lift+26.0*cut,8.0-42.0*lift+109.0*cut)
	if shield_mesh:
		left.position = Vector3(-0.35+0.025*lift,-0.26+0.03*lift,-0.57)
		left.rotation_degrees = Vector3(10,12,4)
	elif two_handed:
		var spacing := -0.075 if weapon_id == "greatsword" else 0.15
		left.position = right.transform * Vector3(-0.028,spacing,0.012)
		left.rotation_degrees = Vector3(22,0,45)

func bow_pose(t: float):
	var pull := 0.18 + 0.82*smoothstep(0.0,0.31,t)
	if t >= 0.34:
		pull = 0.18*smoothstep(0.62,1.0,t)
	left.position = Vector3(-0.205+0.025*pull,-0.155+0.04*pull,-0.63-0.02*pull)
	left.rotation_degrees = Vector3(0,-14,0)
	Bow.draw(equipped_mesh,pull,t < 0.34 or t >= 0.72)
	var nock := Bow.nock_position(weapon_id,pull)
	right.position = left.transform * (equipped_mesh.transform * nock) + Vector3(0.030,-0.057,0.020)
	if t >= 0.34:
		var release := (1.0-smoothstep(0.50,0.95,t))*smoothstep(0.34,0.42,t)
		right.position += Vector3(0.18,-0.07,0.08)*release
	right.rotation_degrees = Vector3(22,7,0)

func build_glove(hand: Node3D, side: float):
	var glove := Color("#624c43")
	part(hand,Vector3(0.028*side,-0.012,0.003),Vector3(0.065,0.108,0.074),glove)
	for i in 4:
		part(hand,Vector3(-0.003*side,0.032-0.024*i,0.022),Vector3(0.066,0.020,0.043),glove.lightened(0.09))
	part(hand,Vector3(0.014*side,0.032,-0.029),Vector3(0.048,0.034,0.045),glove)
	var wrist := part(hand,Vector3(0.067*side,-0.081,0.057),Vector3(0.096,0.145,0.10),Color("#503127"))
	wrist.rotation_degrees = Vector3(-27,0,25*side)
	var sleeve := part(hand,Vector3(0.105*side,-0.148,0.107),Vector3(0.109,0.16,0.12),Color("#343940"))
	sleeve.rotation_degrees = wrist.rotation_degrees

func part(parent: Node3D, at: Vector3, dimensions: Vector3, tint: Color) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = dimensions
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.emission_enabled = true
	material.emission = tint
	material.emission_energy_multiplier = 0.46
	shape.material = material
	piece.mesh = shape
	piece.position = at
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(piece)
	return piece
