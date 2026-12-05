extends Node3D

var surface_visible := true
var hidden_surface: Array[Node3D] = []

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
