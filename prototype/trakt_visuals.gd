extends Node3D

const WildSite := preload("res://wild_sites.gd")

var surface_visible := true
var hidden_surface: Array[Node3D] = []

func _ready():
	var sites := Node3D.new()
	sites.name = "NaUboczu"
	add_child(sites)
	for site in WildSite.Roads.CAMPS: sites.add_child(WildSite.new(site))
	var hamlets := preload("res://valley_buildings.gd").new()
	hamlets.name = "Zagrody"
	add_child(hamlets)
	if "--server" in OS.get_cmdline_user_args(): return
	# The older ridgeline serves as foothills between the crags and the sky.
	$ZabudowaniaTraktu/Wzgorza.scale.y = 0.63
	var scenery := preload("res://pilgrim_trail.gd").new()
	scenery.name = "TraktPielgrzymow"
	add_child(scenery)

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
		if node.name in [&"Piwnica",&"Jaskinia",&"PunktyStartowe",&"Wedrowiec"] or node is Camera3D: continue
		hidden_surface.append(node)
		node.hide()

# Draw the spawn and mine materials once during loading. Never move the player
# camera or toggle the real scenery while compiling the first lighting variants.
func warm_up_world() -> Camera3D:
	if DisplayServer.get_name() == "headless" or "--server" in OS.get_cmdline_user_args(): return null
	preview_camera($PunktyStartowe/Gracz,false)
	# Give the window a frame to respond between the two lighting setups.
	await RenderingServer.frame_post_draw
	await get_tree().process_frame
	var camera := preview_camera($Jaskinia/Powrot,true)
	camera.environment = $Jaskinia.environment
	# Keep the sun out of the mine. Share meshes and materials but no scripts,
	# signals or groups. Physics stays in the preview's private world.
	var room := $Jaskinia/Wnetrze.duplicate(0) as Node3D
	room.transform = $Jaskinia/Wnetrze.global_transform
	room.show()
	camera.get_viewport().add_child(room)
	return camera

func preview_camera(marker: Node3D, isolated: bool) -> Camera3D:
	var preview := SubViewport.new()
	preview.size = Vector2i(64,36)
	preview.own_world_3d = isolated
	preview.msaa_3d = get_viewport().msaa_3d
	preview.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(preview)
	var camera := Camera3D.new()
	camera.position = marker.global_position + Vector3.UP*1.65
	preview.add_child(camera)
	RenderingServer.frame_post_draw.connect(preview.queue_free,CONNECT_ONE_SHOT)
	return camera
