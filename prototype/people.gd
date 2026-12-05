extends RefCounted

const BUILDS := ["normal", "strong", "fat"]
const LABELS := ["Klasyczna", "Atletyczna", "Masywna"]
const FIRST_HERO := 18
const HERO_NAMES := ["Barbarzyńca", "Rycerz", "Mag", "Tropiciel", "Łotrzyk", "Zakapturzony łotrzyk"]
const HERO_FILES := ["Barbarian","Knight","Mage","Ranger","Rogue","Rogue_Hooded"]
const COUNT := FIRST_HERO + 6

static func index(entry: Dictionary) -> int:
	return clampi(int(entry.get("appearance", entry.get("model", entry.get("cloak", 0)))), 0, COUNT - 1)

static func caption(i: int) -> String:
	if i >= FIRST_HERO: return HERO_NAMES[i - FIRST_HERO]
	return "%s · %s · %s" % [LABELS[i / 6], "M" if i % 6 < 3 else "K", ["A","B","C"][i % 3]]

static var scenes := {}
static var pending := {}
static var motions: AnimationLibrary
static var blade_scene: PackedScene

static func path_for(i: int) -> String:
	if i >= FIRST_HERO: return "res://art/characters/adventurers/%s.glb" % HERO_FILES[i - FIRST_HERO]
	var file := "%s-%s-%s" % [BUILDS[i / 6], "man" if i % 6 < 3 else "woman", ["a","b","c"][i % 3]]
	return "res://art/characters/people/gltf/%s.glb" % file

static func release():
	for i in pending:
		ResourceLoader.load_threaded_get(path_for(i))
	pending.clear()
	scenes.clear()
	motions = null
	blade_scene = null

static func ready_to_show(i: int) -> bool:
	if scenes.has(i): return true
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
	actor.add_child(model)
	var factor := 1.65 / maxf(bounds.size.y, 0.01)
	model.scale *= factor
	model.position = -Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z) * factor
	for rig: Skeleton3D in model.find_children("*","Skeleton3D",true,false):
		if i >= FIRST_HERO:
			attach_motion(actor,rig)
		else:
			rig.ready.connect(pose_idle.bind(rig),Object.CONNECT_ONE_SHOT)
	return actor

static func attach_motion(actor: Node3D, rig: Skeleton3D):
	if motions == null: motions = load("res://art/characters/adventurers/motion.res")
	var player := AnimationPlayer.new()
	player.name = "Motion"
	actor.add_child(player)
	player.root_node = player.get_path_to(rig)
	player.add_animation_library(&"",motions)
	player.play(&"idle")
	player.advance(0.0)

static func pose_idle(rig: Skeleton3D):
	for limb in ["UpperArm.L","UpperArm.R"]:
		var bone := rig.find_bone(limb)
		if bone < 0: continue
		var parent := rig.get_bone_parent(bone)
		var axis := rig.get_bone_global_rest(parent).basis.inverse() * Vector3.BACK
		var tilt := deg_to_rad(-67.0 if limb.ends_with(".L") else 67.0)
		var idle := Quaternion(axis.normalized(),tilt) * rig.get_bone_pose_rotation(bone)
		rig.set_bone_pose_rotation(bone,idle)

static func animate(actor: Node3D, action: StringName):
	var player := actor.get_node_or_null("Motion") as AnimationPlayer
	if not player or player.assigned_animation == action or not player.has_animation(action): return
	var rig := player.get_node(player.root_node) as Skeleton3D
	var hand := rig.get_node_or_null("SwordHand") as BoneAttachment3D
	if action == &"melee" and not hand:
		if blade_scene == null: blade_scene = load("res://art/characters/adventurers/Sword.glb")
		hand = BoneAttachment3D.new()
		hand.name = "SwordHand"
		rig.add_child(hand)
		hand.bone_name = "handslot.r"
		hand.add_child(blade_scene.instantiate())
	if hand: hand.visible = action == &"melee"
	player.play(action,0.06 if action in [&"cast",&"melee"] else 0.12)
