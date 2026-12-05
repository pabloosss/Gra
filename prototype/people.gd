extends RefCounted

const BUILDS := ["normal", "strong", "fat"]
const LABELS := ["Klasyczna", "Atletyczna", "Masywna"]
const COUNT := 18

static func index(entry: Dictionary) -> int:
	return clampi(int(entry.get("model", entry.get("cloak", 0))), 0, COUNT - 1)

static func caption(i: int) -> String:
	return "%s · %s · %s" % [LABELS[i / 6], "M" if i % 6 < 3 else "K", ["A","B","C"][i % 3]]

static var scenes := {}
static var pending := {}

static func path_for(i: int) -> String:
	var file := "%s-%s-%s" % [BUILDS[i / 6], "man" if i % 6 < 3 else "woman", ["a","b","c"][i % 3]]
	return "res://art/characters/people/gltf/%s.glb" % file

static func release():
	for i in pending:
		ResourceLoader.load_threaded_get(path_for(i))
	pending.clear()
	scenes.clear()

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
	for rig: Skeleton3D in model.find_children("*","Skeleton3D",true,false):
		rig.ready.connect(pose_idle.bind(rig),Object.CONNECT_ONE_SHOT)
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
	return actor

static func pose_idle(rig: Skeleton3D):
	for limb in ["UpperArm.L","UpperArm.R"]:
		var bone := rig.find_bone(limb)
		if bone < 0: continue
		var parent := rig.get_bone_parent(bone)
		var axis := rig.get_bone_global_rest(parent).basis.inverse() * Vector3.BACK
		var tilt := deg_to_rad(-67.0 if limb.ends_with(".L") else 67.0)
		var idle := Quaternion(axis.normalized(),tilt) * rig.get_bone_pose_rotation(bone)
		rig.set_bone_pose_rotation(bone,idle)
