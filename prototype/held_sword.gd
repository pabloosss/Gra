extends Node3D
## First-person view model. The two hand pivots sit in camera space.
const Weapons := preload("res://weapon_data.gd")
const Hand := preload("res://hand_model.gd")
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

var gloves_id := ""
var hands := Hand.new()
var right := Node3D.new()
var left := Node3D.new()
# Dormant models belong to this player. Keep them out of the moving camera
# hierarchy, invisible and unprocessed, until the corresponding item is drawn.
var rack := Node3D.new()
var prepared := {}
var finishes := {}
var last_phase := -1.0
var last_input := Vector3.ZERO
var last_alternate := false
var last_heavy := false
var last_profession := ""
var casting_hand: Node3D
var flame: Sprite3D
var last_cast := Vector4(-1,0,0,0)
var last_cast_heavy := false
var last_caster := ""
var charged_start := 0.0
var orb_start := 0.0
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
	hands.attach(right,false)
	hands.attach(left,false,true)
	hands.dress(gloves_id)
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
	combat_pose(phase,0.0,0.0,false,false,0.0,"")

# Normalized time follows the weapon's own attack duration. The hit test
# happens at 0.34, halfway through the cutting arc or at full extension.
func combat_pose(phase: float, charge: float, guard: float, heavy: bool, alternate: bool, reaction: float, profession: String):
	if not starter: return
	var t := clampf(phase,0.0,1.0)
	var inputs := Vector3(charge,guard,reaction).clamp(Vector3.ZERO,Vector3.ONE)
	if t == last_phase and last_input == inputs and heavy == last_heavy and alternate == last_alternate and profession == last_profession: return
	# A partially drawn quick attack begins at the previous hand position.
	if t < last_phase or last_phase < 0: charged_start = last_input.x if last_phase == 1.0 else 0.0
	last_phase = t
	last_input = inputs
	last_heavy = heavy
	last_alternate = alternate
	last_profession = profession
	left.visible = two_handed or shield_mesh != null
	var power := 1.0 if heavy else charged_start
	var draw := smoothstep(0.0,1.0,inputs.x)
	var wind := smoothstep(0.0,0.18,t)
	var lift := lerpf(smoothstep(0,1,power),1.0,wind)
	var recoil := inputs.z
	var brace := inputs.y
	var evade := profession in ["rogue","ranger"]
	if grip == "shoot":
		bow_pose(t,draw,heavy,brace,recoil,evade)
	else:
		var drive := smoothstep(0.18,0.50,t)
		var recovery := smoothstep(0.48,1.0,t)
		var windup := lift*(1.0-drive) + draw*recovery
		var cut := drive*(1.0-recovery)
		var lunge := 4.0*drive*(1.0-drive)
		match grip:
			"thrust","jab":
				var extension := smoothstep(0.16,0.35,t)*(1.0-smoothstep(0.39,0.92,t))
				thrust_pose(lift*(1.0-smoothstep(0.16,0.35,t))+draw*recovery,extension,heavy,alternate and t < 1.0)
			"cast":
				focus_pose(windup,cut,lunge,heavy,profession)
			_:
				slash_pose(windup,cut,lunge,heavy or t == 1.0,alternate,wind)
		defend_pose(brace,recoil,evade,windup,cut)
		if profession == "knight" and shield_mesh and grip != "cast":
			var bash := smoothstep(0.18,0.34,t)*(1.0-smoothstep(0.38,0.81,t)) if heavy else 0.0
			var prepare := draw if t == 1.0 else smoothstep(0,1,power)*(1.0-smoothstep(0,0.2,t))
			shield_bash(prepare,bash)
	hands.fit_sleeve(right)
	if left.visible: hands.fit_sleeve(left,false,true)

func slash_pose(lift: float, cut: float, arc: float, heavy: bool, alternate: bool, wind: float):
	var axe := weapon_id.ends_with("_axe") or weapon_id.ends_with("_hammer") or weapon_id.ends_with("_mace")
	var position_base := Vector3(0.28,-0.24,-0.53)
	var angle_base := Vector3(-38,-12,8)
	# Axes make a short descending chop. The sword travels through the
	# target and returns under it. A committed blow starts above the grip.
	var overhead := heavy or (axe and not alternate)
	var raised := Vector3(0.29,-0.09,-0.445)
	var start := raised if overhead else Vector3(0.35,-0.15,-0.46)
	var angle_raised := Vector3(-8,-8,-10)
	var cock := angle_raised if overhead else Vector3(-18,-28,-36)
	var finish := Vector3(-0.035,-0.31,-0.655) if overhead else Vector3(-0.17,-0.23,-0.58)
	var follow := Vector3(-79,15,20) if overhead else Vector3(-52,17,68)
	if axe and not heavy:
		start = Vector3(0.35,-0.13,-0.48)
		cock = Vector3(-12,-19,-25)
		finish = Vector3(-0.12,-0.295,-0.59)
		follow = Vector3(-68,14,42)
	if alternate and not heavy:
		start = Vector3(-0.10,-0.19,-0.48)
		cock = Vector3(-28,17,44)
		finish = Vector3(0.32,-0.215,-0.57)
		follow = Vector3(-65,-22,-48)
	if not heavy and charged_start > 0.0:
		start = raised.lerp(start,wind)
		cock = angle_raised.lerp(cock,wind)
	if last_profession == "barbarian" and heavy:
		finish = Vector3(-0.20,-0.30,-0.59)
		follow = Vector3(-60,12,60)
	var reach := Vector3(-0.071,0.04,-0.083) if overhead else Vector3(-0.04 if alternate else -0.02,0.038,-0.09)
	if last_profession == "barbarian" and heavy: reach = Vector3(0,0.04,-0.115)
	right.position = position_base + (start-position_base)*lift + (finish-position_base)*cut + reach*arc
	right.rotation_degrees = angle_base + (cock-angle_base)*lift + (follow-angle_base)*cut + Vector3(-8,0,4)*arc

func thrust_pose(lift: float, reach: float, heavy: bool, alternate: bool):
	var raised := alternate and not heavy
	var dive := Vector3(-0.04,0.075,0.0)*lift*smoothstep(0,0.16,last_phase) if raised else Vector3.ZERO
	var extra := 0.047 if heavy else 0.0
	if grip == "jab":
		right.position = Vector3(0.22,-0.17,-0.39) + Vector3(0.035,-0.02,0.06)*lift + Vector3(-0.20,0.15,-0.20-extra)*reach + dive
		right.rotation_degrees = Vector3(10,-16*lift,-8-28*reach)
	else:
		right.position = Vector3(0.27,-0.25,-0.51) + Vector3(0.036,-0.015,0.095)*lift + Vector3(-0.225,0.185,-0.146-extra)*reach + dive
		right.rotation_degrees = Vector3(-54-17*reach,-14-6*lift+12*reach,10+15*lift+(-28 if raised else 20)*reach)

func focus_pose(lift: float, cast: float, pulse: float, heavy: bool, profession: String):
	var ritual := profession == "necromancer"
	var offset := -0.11 if ritual else 0.03
	var push := 0.127 if heavy else 0.07
	right.position = Vector3(0.24,-0.24,-0.52) + Vector3(offset,0.088,0.05)*lift + Vector3(-0.08,-0.04,-0.08)*cast + Vector3(-0.065,0.09,-push)*pulse
	right.rotation_degrees = Vector3(-24+18*lift-46*cast,-13+18*cast,9+(18 if ritual else -22)*lift+12*cast)

func defend_pose(guard: float, recoil: float, evade: bool, lift: float, cut: float):
	if evade:
		right.position += Vector3(0.065,-0.08,0.055)*guard + Vector3(-0.07,0.03,-0.04)*recoil
		right.rotation_degrees += Vector3(-15,8,22)*guard
	elif shield_mesh:
		right.position += Vector3(0.035,-0.02,0.06)*guard
	elif guard > 0.0 or recoil > 0.0:
		right.position = right.position.lerp(Vector3(0.135,-0.11,-0.47),guard) + Vector3(0.04,-0.02,0.055)*recoil
		right.rotation_degrees = right.rotation_degrees.lerp(Vector3(-20,-8,64),guard) + Vector3(9,-5,-12)*recoil
	if shield_mesh:
		# Keep the boss just below the reticle when the shield is raised.
		left.position = Vector3(-0.35,-0.26,-0.57) + Vector3(-0.03,-0.03,0.02)*(lift+cut) + Vector3(0.183,0.054,0.074)*guard + Vector3(-0.02,-0.015,0.06)*recoil
		left.rotation_degrees = Vector3(10,12,4)+Vector3(-12,-7,8)*guard+Vector3(10,6,-6)*recoil
	elif two_handed:
		var spacing := -0.085 if weapon_id == "greatsword" else 0.15
		left.transform = right.transform * Transform3D(Basis(Vector3.UP,-0.25),Vector3(-0.006,spacing,0.012))

func shield_bash(prepare: float, bash: float):
	# A shield bash brings the boss forward. Keep the blade on the right so
	# that neither the hilt nor the sword arm passes through the shield.
	right.position = right.position.lerp(Vector3(0.275,-0.18,-0.45),bash)
	right.rotation_degrees = right.rotation_degrees.lerp(Vector3(-29,-16,-7),bash)
	left.position += Vector3(0.073,0.102,0.058)*prepare
	left.position = left.position.lerp(Vector3(-0.055,-0.064,-0.72),bash)
	left.rotation_degrees += Vector3(0,-12,-12)*prepare + Vector3(-16,3,7)*bash

func bow_pose(t: float, draw: float, heavy: bool, guard: float, recoil: float, evade: bool):
	var tension := draw
	if t < 1.0:
		var start := 1.0 if heavy else smoothstep(0,1,charged_start)
		tension = lerpf(start,maxf(0.72,start),smoothstep(0,0.31,t))
	var pull := 0.18 + 0.82*tension
	var fingers := pull
	var release := 0.0
	var nocked := t < 0.34 or t >= 0.84
	if t >= 0.34 and t < 1:
		pull = 0.18*smoothstep(0.69,1.0,t)
		fingers = lerpf(fingers,pull,smoothstep(0.47,0.84,t))
		release = (1.0-smoothstep(0.49,0.84,t))*smoothstep(0.34,0.43,t)
	# The bow arm stays extended after the cord snaps. Keep the drawing
	# hand on the nock until release, then reach for the next shaft.
	var aim := tension if t == 1.0 else tension*(1.0-smoothstep(0.42,0.93,t))
	left.position = Vector3(-0.205,-0.155,-0.63) + Vector3(0.088,0.064,0.014)*aim
	left.rotation_degrees = Vector3(5,-16,0) + Vector3(2,-8,2)*aim
	left.position += Vector3(-0.035,-0.10 if evade else 0.085,0.045)*guard + Vector3(0,-0.025,0.05)*recoil
	left.rotation_degrees.z += (24 if evade else -28)*guard
	Bow.draw(equipped_mesh,pull,nocked)
	var nock := Bow.nock_position(weapon_id,fingers)
	right.position = left.transform * (equipped_mesh.transform * nock) + Vector3(0.030,-0.057,0.020)
	right.position += Vector3(0.145,-0.08,0.057)*release
	right.rotation_degrees = Vector3(22,7,-9*aim+15*release)

func add_casting_hand(parent: Node3D):
	casting_hand = parent
	for child in parent.get_children():
		if child is Sprite3D: flame = child
	hands.attach(parent,true)
	hands.dress(gloves_id)

func casting_pose(phase: float, charge: float, guard: float, heavy: bool, reaction: float, profession: String):
	if not casting_hand: return
	var t := clampf(phase,0,1)
	var state := Vector4(t,charge,guard,reaction)
	if last_cast == state and last_cast_heavy == heavy and last_caster == profession: return
	if t < last_cast.x or last_cast.x < 0: orb_start = last_cast.y if last_cast.x == 1.0 else 0.0
	last_cast = state
	last_cast_heavy = heavy
	last_caster = profession
	var drive := smoothstep(0.17,0.35,t)
	var power := 1.0 if heavy else smoothstep(0,1,orb_start)
	var arm := smoothstep(0,1,charge) if t == 1 else lerpf(power,1.0,smoothstep(0,0.16,t))*(1.0-drive)
	var cast := drive*(1.0-smoothstep(0.43,0.94,t))
	var curl := -0.1 if profession == "necromancer" else 0.03
	casting_hand.position = Vector3(0.23,-0.23,-0.51) + Vector3(curl,0.065,0.052)*arm + Vector3(-0.17,0.13,-0.136)*cast + Vector3(-0.06,0.08,0.03)*guard + Vector3(0,-0.025,0.05)*reaction
	casting_hand.rotation_degrees = Vector3(-19*cast,-8*arm,9*arm+12*guard)
	hands.fit_sleeve(casting_hand,true)
	if flame:
		flame.visible = t < 0.34 or t >= 0.6
		var size := 1.0+arm*(0.6 if t == 1 else lerpf(0.15,0.6,power))
		flame.scale = Vector3.ONE*size*(maxf(0.01,smoothstep(0.6,0.96,t)) if t >= 0.6 else 1.0)

func set_gloves(id: String):
	if gloves_id == id: return
	gloves_id = id
	hands.dress(id)
