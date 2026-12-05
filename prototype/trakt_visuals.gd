extends Node3D

# Keep trees as editable scene nodes with their original colliders. Group their
# repeated meshes by grove so the renderer can cull each grove independently.
@export var tree_meshes: Array[Mesh] = []
const GROVE_SIZE := 32.0
var surface_visible := true
var hidden_surface: Array[Node3D] = []

func _ready():
	if DisplayServer.get_name() == "headless": return
	for mesh in tree_meshes:
		var groves := {}
		for child in get_children():
			if child is MeshInstance3D and child.mesh == mesh:
				var cell := Vector2i(floori(child.position.x/GROVE_SIZE),floori(child.position.z/GROVE_SIZE))
				if not groves.has(cell): groves[cell] = []
				groves[cell].append(child)
		for trees in groves.values():
			if trees.size() < 2: continue
			var instances := MultiMesh.new()
			instances.transform_format = MultiMesh.TRANSFORM_3D
			instances.mesh = mesh
			instances.instance_count = trees.size()
			for i in trees.size():
				var tree: MeshInstance3D = trees[i]
				instances.set_instance_transform(i,tree.transform)
				tree.mesh = null
			var grove := MultiMeshInstance3D.new()
			grove.multimesh = instances
			add_child(grove)

func set_surface_visible(enabled: bool):
	if surface_visible == enabled: return
	surface_visible = enabled
	if enabled:
		for node in hidden_surface: node.show()
		hidden_surface.clear()
		return
	# Surface scenery still casts shadows and consumes draw calls from inside
	# the mine. Hide its visuals while leaving all world physics active.
	for node in get_children():
		if not node is Node3D or not node.visible: continue
		if node.name in [&"Jaskinia",&"PunktyStartowe",&"Wedrowiec"] or node is Camera3D: continue
		hidden_surface.append(node)
		node.hide()
