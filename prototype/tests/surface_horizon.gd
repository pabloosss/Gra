extends SceneTree

var failures := PackedStringArray()

func _initialize(): run.call_deferred()

func run():
	var world := load("res://popielny_trakt.tscn").instantiate() as Node3D
	root.add_child(world)
	world.get_node("Rynek").set_process(false)
	await physics_frame
	await physics_frame
	var server := "--server" in OS.get_cmdline_user_args()
	var space := world.get_world_3d().direct_space_state
	for i in 4:
		var bank := world.get_node("Skarpa%d" % i) as MeshInstance3D
		var point := bank.global_position
		if i == 3: point.x += 32.0 # Avoid the shorter wall enclosing the market.
		var axis := Vector3.RIGHT*signf(point.x) if i < 2 else Vector3.BACK*signf(point.z)
		var ray := PhysicsRayQueryParameters3D.create(point-axis*2.0,point+axis)
		var hit := space.intersect_ray(ray)
		if hit.is_empty() or hit.collider != bank.get_node("Body"):
			failures.append("Brak fizycznej krawędzi doliny przy " + bank.name)
		if server:
			if not bank.mesh is BoxMesh or bank.material_override:
				failures.append("Serwer buduje scenerię skarpy " + bank.name)
			continue
		if not bank.mesh is ArrayMesh or bank.mesh.get_surface_count() != 1:
			failures.append("Brak wspólnej siatki drzew i skał przy " + bank.name)
			continue
		var bounds := bank.mesh.get_aabb()
		if bounds.size.y < 8.0 or bounds.size.dot(axis.abs()) < 4.0:
			failures.append("Brak lasu za skarpą " + bank.name)
		if bank.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			failures.append("Zbędne cienie tła " + bank.name)
		for point_local: Vector3 in bank.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if point_local.dot(axis) < -0.75:
				failures.append("Skarpa wychodzi na teren gry " + bank.name)
				break
	world.set_surface_visible(false)
	if world.get_node("Skarpa0").visible:
		failures.append("Krajobraz widoczny w wyrobisku")
	world.set_surface_visible(true)
	if not world.get_node("Skarpa0").visible:
		failures.append("Brak krajobrazu po powrocie")
	for i in 8: await process_frame
	world.queue_free()
	await process_frame
	await process_frame
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Skarpy i las poza granicą Traktu")
	quit(0 if failures.is_empty() else 1)
