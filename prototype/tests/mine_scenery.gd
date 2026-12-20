extends SceneTree

var failures := PackedStringArray()

func _initialize(): run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func run():
	var mine := preload("res://hollow_cave.tscn").instantiate()
	root.add_child(mine)
	var room := mine.get_node("Wnetrze") as Node3D
	var camera := Camera3D.new()
	mine.add_child(camera)
	camera.position = room.position + Vector3(0,1.65,-2.5)
	var drawing := room.get_node_or_null("Obudowa")
	var headless_server := "--server" in OS.get_cmdline_user_args()
	var sectors := 0
	var stone: ShaderMaterial
	for node in room.get_children():
		if node is MeshInstance3D and node.mesh is ArrayMesh and node.material_override is ShaderMaterial:
			sectors += 1
			if not stone: stone = node.material_override
			check(node.material_override == stone,"Odrębne materiały powłoki wyrobiska")
	if headless_server:
		check(not drawing and sectors == 0,"Serwer ładuje dodatkową oprawę wyrobiska")
	else:
		check(sectors > 1 and sectors < mine.cells.size(),"Brak podziału skały na sektory oświetlenia")
		check(stone and stone.get_shader_parameter("gravel") != null,"Brak ziarna skały")
		check(drawing != null,"Brak obudowy wyrobiska")
		if drawing:
			check(drawing.find_children("*","CollisionObject3D",true,false).is_empty(),"Dekoracje blokują trasę")
			check(drawing.get_node("Lupki").multimesh.instance_count > 0,"Brak rumoszu przy ścianach")
			for light: OmniLight3D in drawing.find_children("*","OmniLight3D",true,false):
				check(light.distance_fade_enabled and not light.shadow_enabled,"Nieskończony zasięg światła detali")
	mine.present(camera,false)
	check(not room.visible and not camera.environment,"Powrót na powierzchnię")
	mine.present(camera,true)
	check(room.visible and camera.environment == mine.environment,"Powrót do kopalni")
	await physics_frame
	await physics_frame
	var space: PhysicsDirectSpaceState3D = mine.get_world_3d().direct_space_state
	var base := room.position + Vector3(0,1,-2)
	for delta in [Vector3.DOWN*2, Vector3.LEFT*3, Vector3.RIGHT*3]:
		var cast := PhysicsRayQueryParameters3D.create(base,base+delta)
		check(not space.intersect_ray(cast).is_empty(),"Brak podłoża lub ścian przy wejściu")
	check(mine.near_ore(mine.point(mine.ORE_SITE)),"Niedostępna próbka")
	mine.queue_free()
	await process_frame
	await process_frame
	for failure in failures: printerr(failure)
	if failures.is_empty(): print("OK · Światło, powłoka i kolizje wyrobiska")
	quit(0 if failures.is_empty() else 1)
