@tool
extends EditorScenePostImport

# Keep the timber framing, roof tiles and flowers out of the sun's shadow passes.
func _post_import(scene: Node) -> Object:
	var model := get_source_file().get_file().get_basename()
	var house := model in ["Apteka", "Sukiennice"]
	for part: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if not house:
			part.visibility_range_end = 36.0
	if house:
		# Both buildings use the same footprint, with the ridge turned 90° at the market.
		var turn := PI / 2.0 if model == "Sukiennice" else 0.0
		var walls := BoxMesh.new()
		walls.size = Vector3(6.2, 5.25, 7.2)
		add_shadow(scene, walls, 2.625, turn)
		var roof := PrismMesh.new()
		roof.size = Vector3(7.0, 3.4, 7.9)
		add_shadow(scene, roof, 6.95, turn)
	return scene

func add_shadow(scene: Node, mesh: Mesh, height: float, turn: float):
	var shadow := MeshInstance3D.new()
	shadow.mesh = mesh
	shadow.name = "Shadow" + mesh.get_class()
	shadow.position.y = height
	shadow.rotation.y = turn
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	scene.add_child(shadow)
	shadow.owner = scene
