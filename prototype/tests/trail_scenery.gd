extends SceneTree

var failures := PackedStringArray()

func _initialize():
	run.call_deferred()

func check_signs(trail: Node3D):
	var language := preload("res://language.gd")
	language.apply("en")
	var directions := {}
	for label: Label3D in trail.find_children("*","Label3D",true,false):
		if label.tr(label.text) == label.text:
			failures.append("Brak tłumaczenia drogowskazu " + label.text)
		if label.basis.z.z > 0.8:
			directions[label.text] = label.position
	language.apply("pl")
	for title in ["Stary sad","Rozstaje","Spalony Młyn","Wyrobisko","Cmentarz","Wypalona wieś","Kaplica Popiołu"]:
		if not directions.has(title):
			failures.append("Brak drogowskazu widocznego od bramy do celu " + title)
	if directions.get("Cmentarz",Vector3.ZERO).x >= directions.get("Wypalona wieś",Vector3.ZERO).x:
		failures.append("Wskazówki na rozstajach nie odpowiadają odnogom traktu.")

	# A destination may appear both at the first turn and at a later fork.
	var roads := preload("res://backroads.gd")
	var junctions := {"Stary sad":roads.TRAILS.orchard.front(),"Wyrobisko":roads.TRAILS.pit.front(),
		"Spalony Młyn":roads.TRAILS.west.back(),"Kaplica Popiołu":Vector2(-4,-251)}
	for label: Label3D in trail.find_children("*","Label3D",true,false):
		if not junctions.has(label.text): continue
		var point := Vector2(label.position.x,label.position.z)
		if point.distance_to(junctions[label.text]) < 9.0: junctions.erase(label.text)
	for title in junctions: failures.append("Drogowskaz z dala od rozwidlenia · "+title)

func check_rests(world: Node3D, trail: Node3D):
	var road := preload("res://pilgrim_road.gd")
	var scenery := preload("res://pilgrim_trail.gd")
	var yards := preload("res://valley_yards.gd")
	var lights := trail.find_children("*","OmniLight3D",true,false)
	if scenery.RESTS.size() != 7: failures.append("Brakuje postoju na szlaku.")
	for stop: Array in scenery.RESTS:
		var at: Vector3 = stop[0]
		var point := Vector2(at.x,at.z)
		var distance := INF
		for path: MeshInstance3D in road.main_roads(world):
			var half := path.basis.z * (path.mesh as BoxMesh).size.z * 0.5
			var start := path.position-half
			var end := path.position+half
			var closest := Geometry2D.get_closest_point_to_segment(point,Vector2(start.x,start.z),Vector2(end.x,end.z))
			distance = minf(distance,point.distance_to(closest))
		for route: Array in road.Backroads.TRAILS.values():
			for i in range(1,route.size()):
				var closest := Geometry2D.get_closest_point_to_segment(point,route[i-1],route[i])
				distance = minf(distance,point.distance_to(closest))
		if distance < 3.2 or distance > 7.0:
			failures.append("Postój poza poboczem przy %s." % point)
		for yard: Array in yards.YARDS:
			if point.distance_to(yard[0]) < 8.0:
				failures.append("Postój zbyt blisko budynku przy %s." % point)
		var lit := false
		for light: OmniLight3D in lights:
			if light.position.distance_to(at+Vector3.UP*1.78) < 1.0: lit = true
		if not lit: failures.append("Brak lampy postoju przy %s." % point)

func check_surface(world: Node3D, trail: Node3D):
	if not trail.find_children("*","CollisionObject3D",true,false).is_empty():
		failures.append("Dekoracje dodają kolizje na drodze.")
	var batches := trail.find_children("*","MeshInstance3D",true,false)
	if batches.is_empty() or batches.size() > 20:
		failures.append("Zła liczba grup siatek przy trasie.")
	for light: OmniLight3D in trail.find_children("*","OmniLight3D",true,false):
		if light.shadow_enabled or not light.distance_fade_enabled:
			failures.append("Światła traktu powinny wygasać w oddali i nie tworzyć map cieni.")
	var road := world.get_node("Droga0").material_override as ShaderMaterial
	for path in world.get_children():
		if not path is MeshInstance3D or not path.name.begins_with("Droga"): continue
		if road == null or road != path.material_override:
			failures.append("Odcinek bruku nie korzysta ze wspólnego materiału.")
	world.set_surface_visible(false)
	if trail.is_visible_in_tree(): failures.append("Dekoracje widoczne w kopalni.")
	world.set_surface_visible(true)
	if not trail.is_visible_in_tree(): failures.append("Dekoracje znikają po wyjściu z kopalni.")
	if world.get_node("Nagrobek0").visible or world.get_node("Mlyn/Smiglo0").visible:
		failures.append("Wyjście z kopalni przywraca zastąpioną geometrię.")

func run():
	var world := load("res://popielny_trakt.tscn").instantiate() as Node3D
	root.add_child(world)
	world.get_node("Rynek").set_process(false)
	var trail := world.get_node_or_null("TraktPielgrzymow") as Node3D
	if "--server" in OS.get_cmdline_user_args():
		if trail or world.get_node("Droga0").material_override:
			failures.append("Serwer generuje dekoracje traktu.")
	elif not trail:
		failures.append("Brak dekoracji traktu.")
	else:
		check_signs(trail)
		check_rests(world,trail)
		check_surface(world,trail)
	# Let the renderer finish the procedural textures before tearing down the world.
	for frame in 8: await process_frame
	world.queue_free()
	await process_frame
	await process_frame
	for failure in failures: printerr(failure)
	if failures.is_empty(): print("OK · Trakt pielgrzymów, drogowskazy i powrót z kopalni")
	quit(0 if failures.is_empty() else 1)
