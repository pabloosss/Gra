extends RefCounted

# Both rigid models use the adventurer's head joint as their origin, facing +Z.
const MODELS := {
	"helm": preload("res://art/armor/IronHelm.glb"),
	"seer_mask": preload("res://art/armor/SeerMask.glb")
}
const HATS := ["Barbarian_BearHat","Knight_Helmet","Knight_HelmetVisor","Mage_Hat","Necromancer_Hood"]
static var tucked := {}

static func release():
	tucked.clear()

static func dress(actor: Node3D, item: String):
	var id := item if MODELS.has(item) else ""
	if actor.get_meta("head_id","") == id: return
	actor.set_meta("head_id",id)
	var rig: Skeleton3D = actor.get_meta("rig")
	var socket := rig.get_node_or_null("Headgear") as BoneAttachment3D
	if not socket:
		socket = BoneAttachment3D.new()
		socket.name = "Headgear"
		rig.add_child(socket)
		socket.bone_name = "head" if rig.find_bone("head") != -1 else "Head"
	for hat in HATS:
		var part := rig.get_node_or_null(hat) as MeshInstance3D
		if part: part.visible = id.is_empty()
	if socket.get_child_count():
		var old := socket.get_child(0)
		socket.remove_child(old)
		old.queue_free()
	var fit := Transform3D.IDENTITY
	var legacy := socket.bone_name == &"Head"
	if legacy:
		fit.basis = Basis.from_scale(Vector3(0.49,0.52,0.52))
		fit.origin = Vector3(0,0.051,0.034)
	elif actor.get_meta("model_id") == 22:
		fit.basis = Basis.from_scale(Vector3(1.04,1,1.04))
	fit_hair(rig,socket.bone_name,fit,id == "helm")
	if id.is_empty(): return
	var gear: Node3D = MODELS[id].instantiate()
	gear.transform = fit
	socket.add_child(gear)

# Some hair is part of the skinned head (on older characters, the whole body).
# Fit only the vertices beneath the iron dome, once per mesh. Never write into
# the imported resource: another player can wear the same skin without a helmet.
static func fit_hair(rig: Skeleton3D, bone: StringName, fit: Transform3D, covered: bool):
	for part: MeshInstance3D in rig.find_children("*","MeshInstance3D",false,false):
		if not part.skin or (bone == &"head" and not part.name.ends_with("_Head")): continue
		if not covered:
			if part.has_meta("uncovered"):
				part.mesh = part.get_meta("uncovered")
				part.remove_meta("uncovered")
			return
		var original := part.mesh
		if not tucked.has(original):
			for i in part.skin.get_bind_count():
				if part.skin.get_bind_name(i) == bone:
					tucked[original] = under_helm(original,i,fit.affine_inverse() * part.skin.get_bind_pose(i))
					break
		if tucked.has(original):
			part.set_meta("uncovered",original)
			part.mesh = tucked[original]
			return

static func under_helm(source: Mesh, slot: int, joint: Transform3D) -> ArrayMesh:
	var result := ArrayMesh.new()
	var inverse := joint.affine_inverse()
	for surface in source.get_surface_count():
		var arrays := source.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var stride := bones.size() / points.size()
		for i in points.size():
			if bones[i*stride] != slot: continue
			var p := joint * points[i]
			if p.y < 0.39: continue
			var center := Vector3(0,clampf(p.y,0.39,0.59),0)
			points[i] = inverse * (center + (p-center).limit_length(0.556))
		arrays[Mesh.ARRAY_VERTEX] = points
		result.add_surface_from_arrays(source.surface_get_primitive_type(surface),arrays)
		result.surface_set_material(surface,source.surface_get_material(surface))
	return result
