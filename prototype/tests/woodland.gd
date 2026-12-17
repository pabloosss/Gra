extends SceneTree

const Chart := preload("res://trakt_chart.gd")
const Patch := preload("res://woodland_patch.gd")

func _initialize(): call_deferred("run")

func run():
	var world = load("res://popielny_trakt.tscn").instantiate()
	root.add_child(world)
	world.get_node("Rynek").set_process(false) # This physics test runs without NPC visuals.
	var chart := Chart.new()
	root.add_child(chart)
	chart.setup(world)
	await physics_frame
	await physics_frame
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var query := PhysicsPointQueryParameters3D.new()
	var woodland := world.get_node("Zagajniki") as Node3D
	var failures := PackedStringArray()
	var tree_count := 0
	var dedicated := "--server" in OS.get_cmdline_user_args()
	for patch: Patch in woodland.get_children():
		if dedicated and patch.multimesh != null:
			failures.append("Serwer tworzy geometrię lasu do renderowania.")
		if not dedicated and (patch.multimesh == null or patch.multimesh.instance_count != patch.placements.size()):
			failures.append("Błędna liczba modeli w grupie " + str(patch.name))
			continue
		for point in patch.placements:
			var center := patch.to_global(Vector3(point.x,0,point.y))
			if patch.is_in_group("map_trees"):
				tree_count += 1
				if not chart.trees.has(Vector2(center.x,center.z)):
					failures.append("Drzewa brakuje na mapie przy " + str(center))
			if patch.obstacle:
				query.position = center + Vector3.UP*0.16*point.w
				var found := false
				for hit in space.intersect_point(query):
					if hit.collider == patch.body:
						found = true
						break
				if not found: failures.append("Brak kolizji modelu w " + str(center))
	if tree_count == 0 or tree_count != chart.trees.size():
		failures.append("Liczba drzew na mapie różni się od liczby pni na Trakcie.")
	var camp := world.get_node("ObozOrkow") as Node3D
	if dedicated and not camp.find_children("*","MeshInstance3D",true,false).is_empty():
		failures.append("Serwer tworzy geometrię obozu orków.")
	world.set_surface_visible(false)
	if camp.is_visible_in_tree(): failures.append("Obóz orków pozostaje widoczny pod ziemią.")
	if woodland.is_visible_in_tree(): failures.append("Las pozostaje widoczny pod ziemią.")
	world.set_surface_visible(true)
	if not camp.is_visible_in_tree(): failures.append("Obóz orków pozostaje ukryty po powrocie na Trakt.")
	if not woodland.is_visible_in_tree(): failures.append("Las pozostaje ukryty po powrocie na Trakt.")
	for failure in failures: printerr(failure)
	if failures.is_empty(): print("OK · Modele lasu, fizyczne pnie i skały, mapa i powrót z wyrobiska")
	quit(0 if failures.is_empty() else 1)
