extends SceneTree

const Chart := preload("res://trakt_chart.gd")
const Patch := preload("res://woodland_patch.gd")
const Valley := preload("res://valley_layout.gd")
const Roads := preload("res://backroads.gd")
const Yards := preload("res://valley_yards.gd")
const REGIONS := Vector2i(5,14)

func clear_of_roads(point: Vector2, chart: Chart) -> bool:
	for road in chart.roads:
		if Geometry2D.get_closest_point_to_segment(point,road[0],road[1]).distance_to(point) < 3.2:
			return false
	for trail: Array in Roads.TRAILS.values():
		for i in range(1,trail.size()):
			if Geometry2D.get_closest_point_to_segment(point,trail[i-1],trail[i]).distance_to(point) < 2.4:
				return false
	return true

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
	var covered := {}
	var orchard := world.get_node("Sad") as Marker3D
	var dedicated := "--server" in OS.get_cmdline_user_args()
	for patch: Patch in woodland.get_children():
		if dedicated and patch.multimesh != null:
			failures.append("Serwer tworzy geometrię lasu do renderowania.")
		if not dedicated and (patch.multimesh == null or patch.multimesh.instance_count != patch.placements.size()):
			failures.append("Błędna liczba modeli w grupie " + str(patch.name))
			continue
		var fruit_trees := patch.has_node("Zbiory")
		for point in patch.placements:
			var center := patch.to_global(Vector3(point.x,0,point.y))
			var xz := Vector2(center.x,center.z)
			if not Valley.contains(xz):
				failures.append("Roślina lub głaz poza skarpą przy " + str(xz))
			if fruit_trees and center.distance_to(orchard.global_position) > 29.0:
				failures.append("Owocujące drzewo poza obszarem sadu przy " + str(xz))
			if patch.is_in_group("map_trees"):
				tree_count += 1
				var unit := (xz-Vector2(Valley.BOUNDS.position))/Vector2(Valley.BOUNDS.size)
				covered[Vector2i(unit*Vector2(REGIONS))] = true
				if not chart.trees.has(xz):
					failures.append("Drzewa brakuje na mapie przy " + str(center))
			if patch.obstacle:
				for yard: Array in Yards.YARDS:
					if xz.distance_to(yard[0]) <= 8.0 or xz.distance_to(Yards.doorstep(yard)) <= 3.0:
						failures.append("Pień lub głaz na dziedzińcu przy " + str(xz))
				if not clear_of_roads(xz,chart):
					failures.append("Pień lub głaz na szlaku przy " + str(xz))
				query.position = center + Vector3.UP*0.16*point.w
				var found := false
				for hit in space.intersect_point(query):
					if hit.collider == patch.body:
						found = true
						break
				if not found: failures.append("Brak kolizji modelu w " + str(center))
	# Check the expanded perimeter as well as the old centre of the valley.
	if covered.size() != REGIONS.x*REGIONS.y:
		failures.append("Las nie obejmuje wszystkich pasów poszerzonej doliny.")
	if tree_count == 0 or tree_count != chart.trees.size():
		failures.append("Liczba drzew na mapie różni się od liczby pni na Trakcie.")
	var crop := woodland.find_children("Jablka","MultiMeshInstance3D",true,false)
	if dedicated and not crop.is_empty(): failures.append("Serwer tworzy geometrię owoców.")
	if not dedicated:
		if crop.is_empty(): failures.append("Brak jabłek w sadzie.")
		for row: MultiMeshInstance3D in crop:
			if not row.multimesh or row.multimesh.instance_count == 0:
				failures.append("Pusty rząd jabłoni.")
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
