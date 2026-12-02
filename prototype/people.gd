extends RefCounted

const BUILDS := ["normal", "strong", "fat"]
const LABELS := ["Klasyczna", "Atletyczna", "Masywna"]
const COUNT := 18

static func index(entry: Dictionary) -> int:
	return clampi(int(entry.get("model", entry.get("cloak", 0))), 0, COUNT - 1)

static func caption(i: int) -> String:
	return "%s · %s · %s" % [LABELS[i / 6], "M" if i % 6 < 3 else "K", ["A","B","C"][i % 3]]

static func spawn(i: int) -> Node3D:
	var file := "%s-%s-%s" % [BUILDS[i / 6], "man" if i % 6 < 3 else "woman", ["a","b","c"][i % 3]]
	var model: Node3D = load("res://art/characters/people/gltf/%s.glb" % file).instantiate()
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
