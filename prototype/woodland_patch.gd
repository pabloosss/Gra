@tool
extends MultiMeshInstance3D

@export var model: Mesh
## An imported single-mesh scene can supply a textured model instead of an OBJ.
@export var model_scene: PackedScene
@export var obstacle: Shape3D
@export var obstacle_height := 0.0
## Local X, local Z, heading in degrees and uniform scale for each plant or stone.
@export var placements := PackedVector4Array():
	set(value):
		placements = value
		if is_node_ready():
			rebuild()

var body: StaticBody3D

func _ready() -> void:
	rebuild()

func source_mesh() -> Mesh:
	if model_scene == null: return model
	var root := model_scene.instantiate()
	var parts := root.find_children("*","MeshInstance3D",true,false)
	var source: MeshInstance3D = root as MeshInstance3D
	if source == null and parts.size() == 1: source = parts[0]
	var result := source.mesh if source else null
	root.free()
	return result

func rebuild() -> void:
	if body:
		remove_child(body)
		body.queue_free()
		body = null
	if placements.is_empty():
		multimesh = null
		return
	var batch: MultiMesh
	if Engine.is_editor_hint() or "--server" not in OS.get_cmdline_user_args():
		var geometry := source_mesh()
		if not geometry:
			push_error("Missing mesh for " + str(name))
			return
		batch = MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = geometry
		batch.instance_count = placements.size()
	if obstacle and not Engine.is_editor_hint():
		body = StaticBody3D.new()
		add_child(body)
	if not batch and not body:
		multimesh = null
		return
	for i in placements.size():
		var p := placements[i]
		var basis := Basis(Vector3.UP,deg_to_rad(p.z)).scaled(Vector3.ONE*p.w)
		var pose := Transform3D(basis,Vector3(p.x,0,p.y))
		if batch: batch.set_instance_transform(i,pose)
		if body:
			var owner_id := body.create_shape_owner(self)
			body.shape_owner_add_shape(owner_id,obstacle)
			body.shape_owner_set_transform(owner_id,pose.translated_local(Vector3.UP*obstacle_height))
	multimesh = batch
