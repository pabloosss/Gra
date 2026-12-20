extends SceneTree

const Sites := preload("res://corruption_sites.gd")
const Chart := preload("res://trakt_chart.gd")
const L := preload("res://language.gd")
var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func _initialize():
	run.call_deferred()

func check_bootprints(sites: Sites, query: PhysicsShapeQueryParameters3D):
	sites.present(2)
	check(not sites.has_node("SladyButow"),"Bootprints before examining the cart")
	sites.present(3)
	var trail := sites.get_node("SladyButow") as Node3D
	var prints := PackedVector2Array()
	for batch: MeshInstance3D in trail.find_children("*","MeshInstance3D",false,false):
		for vertex in batch.mesh.get_faces():
			var point := batch.to_global(vertex)
			if point.y > 0.01: prints.append(Vector2(point.x,point.z))
	var path := Sites.carter_path()
	check(Sites.SITES[2].distance_to(path[0]) <= 1.0 and Sites.SITES[3].distance_to(path[-1]) <= 1.0,"Prints should connect the cart to the bank")
	var space := sites.get_world_3d().direct_space_state
	for i in range(1,path.size()):
		var samples := ceili(path[i-1].distance_to(path[i])*2)
		for j in samples+1:
			var at := path[i-1].lerp(path[i],j/float(samples))
			query.transform.origin = Vector3(at.x,0.96,at.y)
			check(space.intersect_shape(query).is_empty(),"Obstacle on the carter’s trail near %s" % at)
			var nearest := INF
			for mark in prints: nearest = minf(nearest,mark.distance_to(at))
			check(nearest < 0.76,"Missing bootprint near %s" % at)
	sites.present(4)
	check(not sites.has_node("SladyButow") and not sites.has_node("Woznica"),"The search is complete")

func run():
	var world := preload("res://popielny_trakt.tscn").instantiate()
	world.get_node("Wedrowiec").free()
	root.add_child(world)
	var sites := Sites.new()
	world.add_child(sites)
	var chart := Chart.new()
	root.add_child(chart)
	chart.setup(world)
	await physics_frame
	chart.build_paths()
	var from := chart.nearby_cell(chart.services["Strazniczka"])
	var body := CapsuleShape3D.new()
	body.radius = 0.35
	body.height = 1.8
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	var sign := sites.get_node("Cel") as Label3D
	for step in Sites.SITES:
		var goal: Vector2 = Sites.SITES[step]
		var cell := chart.nearby_cell(goal)
		check(Vector2(cell).distance_to(goal) <= 2.4, "Outside reach at %d" % step)
		check(not chart.paths.get_id_path(from,cell).is_empty(), "No path to %d" % step)
		query.transform = Transform3D(Basis.IDENTITY, Vector3(cell.x,0.96,cell.y))
		check(world.get_world_3d().direct_space_state.intersect_shape(query).is_empty(), "Obstructed at %d" % step)
		L.apply("pl")
		sites.present(step)
		var pl := sign.text
		check(sign.visible and not pl.is_empty() and Vector2(sign.position.x,sign.position.z).distance_to(goal) < 0.5, "Missing objective at %d" % step)
		var before := sites.get_children()
		L.apply("en")
		sites.present(step)
		check(sign.text != pl and not sign.text.is_empty(), "Untranslated sign at %d" % step)
		sites.present(step)
		check(sites.get_children() == before, "Rebuilt models for identical step %d" % step)
		check(sites.find_children("*","CollisionObject3D",true,false).is_empty(), "Observer-specific collisions at %d" % step)
	check_bootprints(sites,query)
	sites.present(41)
	check(sites.has_node("Srebrnik") and sites.has_node("SrebrnikSad") and sites.has_node("Sad"),"Both silverleaf beds are visible")
	for mask in [1,2]:
		var last := Sites.target(41,Sites.HERBS[mask-1],mask)
		var cell := chart.nearby_cell(last)
		check(not chart.paths.get_id_path(from,cell).is_empty() and Vector2(cell).distance_to(last) <= 2.4,"Unreachable silverleaf")
		check(Sites.herb_at(Vector2(cell),mask,2.4) == 3-mask,"The remaining sprig must be collectible")
		sites.present(41,mask)
		check(sign.visible and Vector2(sign.position.x,sign.position.z) == last and not sites.has_node("Sad"),"Only the remaining patch is marked")
		check(sites.has_node("Srebrnik") == (mask == 2) and sites.has_node("SrebrnikSad") == (mask == 1),"Harvested flowers should disappear")
	sites.present(42)
	check(not sign.visible and sites.has_node("Suszarnia"),"The herbs have been brought back")
	sites.present(52)
	check(sites.has_node("Lazaret") and not sites.has_node("Notatki") and sites.get_node("Lazaret/BlaskPieczeci").visible,"The clue leads to the infirmary")
	sites.present(53)
	check(not sites.get_node("Lazaret/BlaskPieczeci").visible,"The stamp stops glowing after the vision")
	sites.present(44)
	sites.present(45)
	var gate := sites.get_node("Krata") as Node3D
	sites._motion.custom_step(0.52)
	check(gate.position.y == 0.0, "The trial should lower the gate")
	sites._motion.custom_step(1.3)
	check(gate.position.y > 2.0, "The trial should lift the gate again")
	sites.present(62)
	check(gate.position.y == 0.0, "Restore a lowered gate without replaying the trial")
	sites.present(61)
	sites.present(62)
	sites._motion.custom_step(1.75)
	check(gate.position.y == 0.0, "Gate should stay down during the siege")
	sites.present(63)
	check(sites.has_node("Choragiew"), "The herald should leave the standard behind")
	sites.present(64)
	sites._motion.custom_step(1.35)
	check(gate.position.y > 2.0 and not sites.has_node("Choragiew"), "Siege did not end")
	sites.present(70)
	check(sites.has_node("Zamek"), "Closed crypt must require the fragment")
	check(sites.has_node("Kruzganki") and sites.has_node("Peta"), "Missing royal vault or seal")
	var vault := sites.get_node("Kruzganki")
	sites.present(71)
	check(not sites.has_node("Zamek") and not sites.has_node("Korona"), "Open crypt should not yet contain a crown")
	sites.present(72)
	sites.present(73)
	check(sites.get_node("Korona").position.y > 1.0, "The crown should fall after the king’s death")
	sites.present(74)
	check(sites.has_node("Odpryski"), "The crown should shatter")
	check(not sites.has_node("Peta") and sites.get_node("Kruzganki") == vault, "Only the seal should disappear")
	check(sites.has_node("Naprawa") and sites.has_node("Spichlerz") and sites.has_node("Bochny"), "Missing fresh grain or restored mill")
	check(not sites.has_node("Piec") and not sites.has_node("Proporce"), "The old oven must go before the feast")
	check(sites.find_children("*","CollisionObject3D",true,false).is_empty(), "Post-battle props cannot change routes")
	check(not sites.has_node("Korona") and sites.has_node("Rusztowanie") and not sites.has_node("Sklad"), "Rebuilding should replace the poisoned grain")
	sites.present(0)
	sites.present(73)
	check(sites.get_node("Korona").position.y == 0 and not sites.has_node("Odpryski"), "Restore the crown without replaying the fall")
	sites.present(75)
	check(sites.has_node("Uczta") and sites.has_node("Proporce") and not sites.has_node("Gornik"), "Feast must precede the miner")
	sites.present(80)
	check(sites.has_node("Gornik") and sign.visible and sign.text == "Wounded miner", "Miner should arrive after resting")
	L.apply("pl")
	sites.present(80)
	check(sign.text == "Ranny górnik", "Missing Polish miner label")
	sites.present(0)
	check(not sign.visible and sites.get_child_count() == 1, "Previous hero's clues remain visible")
	world.queue_free()
	chart.queue_free()
	await process_frame
	preload("res://people.gd").release()
	for error in failures: printerr(error)
	if failures.is_empty(): print("OK · Zepsucie, trasy i obiekty powierzchni PL/EN")
	quit(0 if failures.is_empty() else 1)
