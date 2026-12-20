extends RefCounted

const L := preload("res://language.gd")
const Gear := preload("res://gear.gd")
const TravellerBody := preload("res://traveller_body.gd")
const Headgear := preload("res://headgear.gd")
const Legwear := preload("res://legwear.gd")
const BodyArmor := preload("res://body_armor.gd")
const Gloves := preload("res://gloves.gd")
const Pendants := preload("res://pendants.gd")
const Weapons := preload("res://weapon_data.gd")
const Bow := preload("res://weapon_bow.gd")
const BUILDS := ["normal", "strong", "fat"]
const LABELS := ["Klasyczna", "Atletyczna", "Masywna"]
const Classes := preload("res://hero_classes.gd")
const FIRST_HERO := Classes.FIRST
const HERO_NAMES := Classes.NAMES
const HERO_FILES := ["Barbarian","Knight","Mage","Ranger","Rogue","Necromancer"]
const COUNT := FIRST_HERO + 6
# Town-only models share the adventurer rig but stay outside the playable range.
const DOBROMIR := COUNT
const RUTA := COUNT + 1
const WARTA := COUNT + 2
const ADVENTURERS := "res://art/characters/adventurers/"
const VILLAGERS := {
	DOBROMIR: {"name":"Dobromir", "height":1.65, "rest":&"idle"},
	RUTA: {"name":"Ruta", "height":1.56, "rest":&"idle"},
	WARTA: {"name":"Warta", "height":1.76, "rest":&"watch"},
}

static func index(entry: Dictionary) -> int:
	return clampi(int(entry.get("appearance", entry.get("model", entry.get("cloak", 0)))), 0, COUNT - 1)

static func caption(i: int) -> String:
	if VILLAGERS.has(i): return VILLAGERS[i].name
	if i >= FIRST_HERO: return L.t(HERO_NAMES[i - FIRST_HERO])
	var gender := "M" if i % 6 < 3 else ("F" if L.english() else "K")
	return "%s · %s · %s" % [L.t(LABELS[i / 6]), gender, ["A","B","C"][i % 3]]

static var scenes := {}
static var pending := {}
static var motions: AnimationLibrary

static func path_for(i: int) -> String:
	if VILLAGERS.has(i): return ADVENTURERS + caption(i) + ".glb"
	if i >= FIRST_HERO: return ADVENTURERS + HERO_FILES[i - FIRST_HERO] + ".glb"
	var file := "%s-%s-%s" % [BUILDS[i / 6], "man" if i % 6 < 3 else "woman", ["a","b","c"][i % 3]]
	return "res://art/characters/people/gltf/%s.glb" % file

static func release():
	TravellerBody.release()
	Headgear.release()
	Legwear.release()
	BodyArmor.release()
	Gloves.release()
	Pendants.release()
	for i in pending:
		ResourceLoader.load_threaded_get(path_for(i))
	pending.clear()
	scenes.clear()
	motions = null

static func ready_to_show(i: int) -> bool:
	# Without a display, spawn() loads on demand before the dummy renderer shuts down.
	if scenes.has(i) or DisplayServer.get_name() == "headless": return true
	if not pending.has(i):
		if ResourceLoader.load_threaded_request(path_for(i)) != OK: return false
		pending[i] = true
	return ResourceLoader.load_threaded_get_status(path_for(i)) != ResourceLoader.THREAD_LOAD_IN_PROGRESS

static func spawn(i: int) -> Node3D:
	if not scenes.has(i):
		scenes[i] = ResourceLoader.load_threaded_get(path_for(i)) if pending.erase(i) else load(path_for(i))
	var model: Node3D = scenes[i].instantiate()
	var bounds := AABB()
	for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		var transform := mesh.transform
		var parent := mesh.get_parent()
		while parent != model:
			if parent is Node3D: transform = parent.transform * transform
			parent = parent.get_parent()
		var box: AABB = transform * mesh.get_aabb()
		bounds = box if not bounds.has_volume() else bounds.merge(box)
	var actor := Node3D.new()
	actor.set_meta("model_id",i)
	actor.add_child(model)
	var height: float = VILLAGERS[i].height if VILLAGERS.has(i) else 1.65
	var factor := height / maxf(bounds.size.y, 0.01)
	model.scale *= factor
	model.position = -Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z) * factor
	for rig: Skeleton3D in model.find_children("*","Skeleton3D",true,false):
		actor.set_meta("rig",rig)
		attach_motion(actor,rig,library_for(i),rest_for(i))
	return actor

static func rest_for(i: int) -> StringName:
	return VILLAGERS[i].rest if VILLAGERS.has(i) else &"idle"

static func library_for(i: int) -> AnimationLibrary:
	if i < FIRST_HERO:
		return load("res://art/animations/ual/%s.res" % BUILDS[i / 6])
	if VILLAGERS.has(i):
		var greeting := AnimationLibrary.new()
		var prefix := ADVENTURERS + caption(i).to_lower() + "_"
		var rest := rest_for(i)
		if i == DOBROMIR:
			var adventurer: AnimationLibrary = load(ADVENTURERS + "motion.res")
			greeting.add_animation(rest,adventurer.get_animation(rest))
		else:
			greeting.add_animation(rest,load(prefix + str(rest) + ".tres"))
		greeting.add_animation(&"talk",load(prefix + "talk.tres"))
		return greeting
	if motions == null:
		var base: AnimationLibrary = load(ADVENTURERS + "motion.res")
		motions = base.duplicate(false)
		for library: AnimationLibrary in [load("res://art/weapons/gestures.res"),load("res://art/animations/ual/adventurer.res")]:
			for clip in library.get_animation_list():
				motions.add_animation(clip,library.get_animation(clip))
	return motions

static func attach_motion(actor: Node3D, rig: Skeleton3D, library: AnimationLibrary, rest: StringName):
	var player := AnimationPlayer.new()
	player.name = "Motion"
	actor.add_child(player)
	player.root_node = player.get_path_to(rig)
	player.add_animation_library(&"",library)
	actor.set_meta("action",rest)
	player.play(rest)
	player.advance(0.0)

# Copy just the keys that can change a portrait. A later update can mutate
# the player's dictionary in place while the model is still loading.
static func portrait(entry: Dictionary) -> Array:
	return [index(entry),{"melee_weapon":entry.get("melee_weapon",""),"offhand":entry.get("offhand",""),
		"head":entry.get("head",""),"legs":entry.get("legs",""),"charm":entry.get("charm",""),
		"armor":entry.get("armor",""),"gloves":entry.get("gloves","")}]

static func set_outfit(actor: Node3D, entry: Dictionary):
	var model: int = actor.get_meta("model_id")
	if model >= COUNT or actor.get_meta("class_showcase",false): return
	var legs := Gear.base(entry.get("legs",""))
	# Legacy characters have a single mesh. Start with the untucked hair
	# before dyeing the trousers, then fit the hair to the new outfit.
	if actor.get_meta("legs_id","") != legs and model < FIRST_HERO and actor.get_meta("head_id","") == "helm":
		Headgear.dress(actor,"")
	if model >= FIRST_HERO: TravellerBody.fit(actor,Legwear.TINT.get(legs,Color.TRANSPARENT))
	Legwear.dress(actor,legs)
	Headgear.dress(actor,Gear.base(entry.get("head","")))
	BodyArmor.dress(actor,Gear.base(entry.get("armor","")))
	Gloves.dress(actor,Gear.base(entry.get("gloves","")))
	Pendants.dress(actor,Gear.base(entry.get("charm","")))

# The reserve sword is for combat only. In previews even a shield on its
# own should leave the right hand empty.
static func preview_outfit(actor: Node3D, entry: Dictionary):
	set_outfit(actor,entry)
	var weapon: String = entry.get("melee_weapon","")
	var shield: String = entry.get("offhand","")
	set_weapon(actor,weapon,not weapon.is_empty() or not shield.is_empty(),shield,false)

static func set_weapon(actor: Node3D, item: String, drawn: bool = true, offhand: String = "", reserve := true):
	var id := Weapons.id_for(item)
	var shield := Weapons.compatible_offhand(id,offhand)
	if (actor.get_meta("weapon_id","") == id and actor.get_meta("offhand_id","") == shield
			and actor.has_meta("weapon_drawn") and actor.get_meta("weapon_drawn") == drawn
			and actor.get_meta("reserve_sword",true) == reserve): return
	actor.set_meta("reserve_sword",reserve)
	actor.set_meta("weapon_id",id)
	actor.set_meta("offhand_id",shield)
	actor.set_meta("weapon_drawn",drawn)
	var bow: bool = Weapons.stats(id).kind == "bow"
	update_hand(actor,id,drawn and not bow and (reserve or not id.is_empty()),false)
	update_hand(actor,id if bow else shield,drawn and (bow or not shield.is_empty()),true)
	animate(actor,actor.get_meta("action",&"idle"))

static func update_hand(actor: Node3D, id: String, drawn: bool, left: bool):
	if not actor.has_meta("rig"): return
	var rig: Skeleton3D = actor.get_meta("rig")
	var socket := "LeftHand" if left else "SwordHand"
	var hand := rig.get_node_or_null(socket) as BoneAttachment3D
	if not drawn:
		if hand: hand.hide()
		return
	if not hand:
		hand = BoneAttachment3D.new()
		hand.name = socket
		rig.add_child(hand)
		var slot := "handslot.l" if left else "handslot.r"
		hand.bone_name = slot if rig.find_bone(slot) >= 0 else ("Hand.L" if left else "Hand.R")
	if not hand.has_meta("weapon_id") or hand.get_meta("weapon_id") != id:
		if hand.get_child_count():
			var old := hand.get_child(0)
			hand.remove_child(old)
			old.queue_free()
		var model := Weapons.model(id)
		var grip: String = Weapons.stats(id).grip
		match grip:
			"shoot":
				model.rotation_degrees.x = -90.0
				Bow.mount(model,id)
			"shield":
				model.basis = Basis(Vector3.BACK,Vector3.RIGHT,Vector3.UP)
			"jab":
				model.rotation_degrees.z = -90.0
		# The medieval kit uses human-scale geometry; the KayKit rig has a larger bind pose.
		if Weapons.MODELS[id].ends_with(".scn"): model.scale *= 1.65
		if hand.bone_name in [&"Hand.R",&"Hand.L"]:
			# The older Low Poly People rig has a wrist joint instead of a grip socket.
			var wrist_basis := Basis(Vector3.BACK,deg_to_rad(65.0))
			if left:
				var up := Vector3(0,-0.924,0.383).normalized()
				wrist_basis = Basis(up,Vector3.RIGHT,up.cross(Vector3.RIGHT))
			model.basis = wrist_basis * model.basis
			model.position.y = 0.09
			model.scale *= 0.72
		if grip == "shield": model.set_meta("shield_grip",model.transform)
		hand.add_child(model)
		hand.set_meta("weapon_id",id)
	hand.show()

static func animate(actor: Node3D, action: StringName, restart: bool = false):
	actor.set_meta("action",action)
	var player := actor.get_node_or_null("Motion") as AnimationPlayer
	var clip := action
	if not actor.has_meta("weapon_drawn"):
		update_hand(actor,"",action == &"melee",false)
	elif actor.get_meta("weapon_drawn"):
		var id: String = actor.get_meta("weapon_id","")
		var data := Weapons.stats(id)
		if data.grip == "shoot":
			var rig: Skeleton3D = actor.get_meta("rig")
			var bow := rig.get_node("LeftHand").get_child(0) as Node3D
			if restart and action == &"shoot": Bow.remote_pose(bow,false)
			Bow.remote_pose(bow,action == &"shoot")
			if action == &"idle": clip = &"bow_idle"
		elif action == &"idle" and not str(actor.get_meta("offhand_id","")).is_empty():
			clip = &"shield_idle"
		elif action == &"cast" and data.kind == "magic" and player.has_animation(&"staff_cast"):
			clip = &"staff_cast"
		elif action == &"idle" and data.two_handed:
			clip = &"spear_idle" if id == "watch_spear" else &"twohand_idle"
		elif action == &"melee" and data.grip in ["jab","thrust"]:
			clip = StringName(data.grip)
		elif action == &"melee" and data.two_handed:
			clip = &"twohand_swing"
		if not str(actor.get_meta("offhand_id","")).is_empty():
			var rig: Skeleton3D = actor.get_meta("rig")
			var shield := rig.get_node("LeftHand").get_child(0) as Node3D
			var grip: Transform3D = shield.get_meta("shield_grip")
			# This clip holds the forearm across the chest; the decorated face points outward.
			shield.transform = grip
			if clip == &"shield_idle":
				shield.basis = grip.basis * Basis(Vector3.UP,Vector3.BACK,Vector3.RIGHT)
				shield.position += shield.basis.z * 0.18
	if not player or not player.has_animation(clip): return
	if player.assigned_animation == clip:
		if restart:
			player.play(clip,0.0)
			player.seek(0.0,true)
		return
	player.play(clip,0.06 if action in [&"cast",&"melee",&"shoot"] else 0.12)
