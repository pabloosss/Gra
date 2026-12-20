extends SceneTree

const Chart := preload("res://trakt_chart.gd")
const Backroads := preload("res://backroads.gd")
const L := preload("res://language.gd")
const Guide := preload("res://quest_guide.gd")
const Quests := preload("res://quests.gd")
var failures := PackedStringArray()
var routes := 0

func _initialize():
	run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func check_routes(chart: Chart):
	check(not chart.paths.region.has_area(),"Mapa bez celu nie powinna budować siatki.")
	chart.build_paths()
	var side_metres := 0.0
	var main_metres := 0.0
	for id in Backroads.TRAILS:
		var track: Array = Backroads.TRAILS[id]
		for i in range(1,track.size()): side_metres += track[i-1].distance_to(track[i])
		var branch := false
		for point: Vector2 in Backroads.TRAILS[id]:
			var cell := Vector2i(point.round())
			check(chart.paths.is_in_boundsv(cell),"Ścieżka poza mapą · "+id)
			if not chart.paths.is_in_boundsv(cell): continue
			var weight := chart.paths.get_point_weight_scale(cell)
			check(weight < 1.65,"Brak przejścia na ścieżce · "+id)
			if weight > 1 and not chart.paths.is_point_solid(cell): branch = true
		check(branch,"Odnogi nie da się odróżnić od głównego traktu · "+id)
	for road in chart.roads:
		main_metres += road[0].distance_to(road[1])
		var cell := Vector2i(road[0].lerp(road[1],0.5).round())
		check(is_equal_approx(chart.paths.get_point_weight_scale(cell),1.0),"Odnogi podniosły koszt drogi.")

	check(chart.roads.size() >= 19 and main_metres > 930,"Brakuje odcinków drogi przez dolinę.")
	check(Backroads.TRAILS.size() >= 14 and side_metres > 960,"Brakuje bocznych dróg.")
	print("Trakt · %d odcinków, %d m. Boczne drogi · %d tras, %d m." % [
		chart.roads.size(),roundi(main_metres),Backroads.TRAILS.size(),roundi(side_metres)])

func check_yards(chart: Chart):
	var exhibits := 0
	var spawn := chart.nearby_cell(Vector2(0,23.5))
	for yard: Array in Chart.Yards.YARDS:
		check(chart.paths.is_point_solid(Vector2i(yard[0])),"Przejście przez budynek przy %s." % yard[0])
		if yard[3] == "": continue
		exhibits += 1
		var point := Chart.Yards.doorstep(yard)
		var door := chart.nearby_cell(point)
		check(not chart.paths.get_point_path(spawn,door).is_empty(),"Brak dojścia do latarni · "+yard[3])
		for locale in ["pl","en"]:
			L.apply(locale)
			var title := Chart.Yards.title(yard[3])
			chart.reset_view()
			var pin := chart.to_page(yard[0])
			check(chart._get_tooltip(pin) != title,"Latarnia zasłania plan doliny · "+title)
			chart.zoom = Chart.DETAIL_ZOOM
			chart.move_view(pin-chart.to_page(yard[0]))
			check(not title.is_empty() and chart._get_tooltip(pin) == title,"Brak nazwy budynku · "+title)
			check(chart._get_tooltip(chart.to_page(point)) == title,"Brak nazwy latarni · "+title)
	check(exhibits == Chart.Yards.TITLES.size() and exhibits > 0,"Brak miejsca na notatkę.")
	chart.reset_view()
	L.apply("pl")

func check_labels(chart: Chart):
	for locale in ["pl","en"]:
		L.apply(locale)
		check(chart._get_tooltip(chart.to_page(chart.ford)) == ("Most" if locale == "pl" else "Bridge"),
			"Brak oznaczenia przeprawy przez strumień.")
		for id in chart.waystones:
			var at := chart.to_page(chart.waystones[id])
			var title := L.t(chart.Town.WAYSTONES[id]) + " · " + L.t("Uśpiony")
			check(chart._get_tooltip(at) == title,"Brak nazwy kamienia · "+title)
		for id in Backroads.CAMPS:
			var site: Vector2 = Backroads.CAMPS[id][0]
			var title: String = Backroads.CAMPS[id][2 if locale == "en" else 1]
			chart.reset_view()
			var anchor := chart.to_page(site)
			chart.zoom = 2.0
			chart.move_view(anchor-chart.to_page(site))
			check(chart._get_tooltip(anchor) == title,"Brak nazwy po powiększeniu · "+title)
			chart.town_plan = true
			check(chart._get_tooltip(chart.to_page(site)).is_empty(),"Plan osady pokazuje flagi z Traktu.")
			chart.town_plan = false
			chart.locate(Chart.Cave.ORIGIN,0,0)
			check(chart._get_tooltip(chart.to_page(site)).is_empty(),"Plan wyrobiska pokazuje flagi z Traktu.")
			chart.locate(Vector2(0,23.5),0,0)

func check_areas(chart: Chart, markers: Node3D):
	var packs := {}
	for marker in markers.get_children():
		if not chart.training_ground and marker.name == &"DzwonnikPrzyKaplicy": continue
		if marker.pack.is_empty(): continue
		packs[marker.pack] = true
		var point := Vector2(marker.global_position.x,marker.global_position.z)
		check(chart.danger_zones.any(func(zone): return zone.has_point(point)),
			"Brak rejonu zagrożenia · "+marker.pack)
	check(not packs.is_empty() and packs.size() == chart.danger_zones.size(),"Rejon powinien obejmować całą grupę.")
	var zones := chart.danger_zones.duplicate()
	chart.mark_cave_enemies([{"p":Vector2(-20,-45),"hp":14}])
	chart.locate(Vector2(-20,-45),0,0)
	check(chart.danger_zones == zones and chart.cave_foes.is_empty(),"Rejony zależą od bieżących pozycji postaci.")

func check_tracker(chart: Chart, world: Node3D):
	var enemies := []
	for spawn in chart.surface_spawns:
		enemies.append({"kind":spawn.species,"p":Vector2(spawn.global_position.x,spawn.global_position.z),"hp":5})
	# Mine and training server append extra actors after the surface list.
	enemies.append({"kind":"rat","p":Chart.Cave.ORIGIN,"hp":5})
	enemies.append({"kind":"rat","p":Vector2(-20,12),"hp":5})
	chart.locate(Vector2(0,23.5),0,0)
	chart.route_changed.connect(func(_description): routes += 1)
	var zones := chart.danger_zones.duplicate()
	var hunts := {"Kupiec":0,"Zielarka":1,"Strazniczka":0,Quests.RAID:2}
	if chart.training_ground: hunts[Quests.STORY] = 2
	for job in hunts:
		chart.target = world.get_node(Guide.target_path(job,{job:hunts[job]},0,{},job == Quests.STORY))
		var i := chart.surface_spawns.find(chart.target)
		check(i >= 0,"Brak przeciwnika na mapie · "+job)
		if i < 0: continue
		var start: Vector2 = enemies[i].p
		enemies[i].p = start+Vector2(1.5,0)
		chart.mark_surface_enemies(enemies)
		check(chart.trail[-1] == enemies[i].p,"Mapa prowadzi do miejsca startu zamiast celu · "+job)
		var count := routes
		enemies[i].p += Vector2(0.1,0)
		chart.mark_surface_enemies(enemies)
		check(routes == count,"Przeliczenie po kroku krótszym niż metr · "+job)
		enemies[i].p += Vector2(1,0)
		chart.mark_surface_enemies(enemies)
		check(chart.trail[-1] == enemies[i].p and routes == count+1,"Brak aktualizacji po zmianie pozycji · "+job)
		enemies[i].hp = 0
		chart.mark_surface_enemies(enemies)
		if job in ["Kupiec","Zielarka","Strazniczka"]:
			check(chart.hunt_index >= 0 and chart.hunt_index != i and chart.hunt_index < chart.surface_spawns.size()
				and enemies[chart.hunt_index].kind == enemies[i].kind and chart.trail[-1] == enemies[chart.hunt_index].p,
				"Brak żywego zastępstwa z właściwego obszaru · "+job)
		else: check(chart.trail[-1] == start,"Unikatowy przeciwnik pozostawił znacznik po śmierci · "+job)
	check(chart.danger_zones == zones,"Zagrożenia śledzą ruch przeciwników.")
	chart.target = world.get_node(Guide.target_path(Quests.RAID,{Quests.RAID:3},0,{}))
	var letter := chart.trail[-1]
	chart.mark_surface_enemies(enemies)
	check(chart.trail[-1] == letter and chart.hunt_index == -1,"Przedmiot zadania nadal śledzi przeciwnika.")
	chart.target = chart.cave.get_node("Wejscie")
	chart.locate(Chart.Cave.ORIGIN,0,0)
	var point := Vector2(148,-16)
	chart.mark_cave_enemies([{"p":point,"hp":1}])
	var count := routes
	chart.mark_cave_enemies([{"p":point+Vector2(0.25,0),"hp":1}])
	check(routes == count,"Zbyt częste przeliczanie drogi w kopalni.")
	chart.mark_cave_enemies([{"p":point+Vector2(1.1,0),"hp":1}])
	check(routes == count+1,"Cel w kopalni zniknął po przemieszczeniu.")

func run():
	var world := load("res://popielny_trakt.tscn").instantiate() as Node3D
	root.add_child(world)
	world.get_node("Rynek").set_process(false)
	var chart := Chart.new()
	root.add_child(chart)
	chart.size = Vector2(832,363)
	chart.setup(world)
	check_routes(chart)
	check_yards(chart)
	check_labels(chart)
	var markers := world.get_node("PunktyStartowe/Potwory")
	var bell := markers.get_node("DzwonnikPrzyKaplicy")
	check(not chart.surface_spawns.has(bell),"Dzwonnik zaburza indeksy patroli na głównym serwerze.")
	check_areas(chart,markers)
	check_tracker(chart,world)
	var training := Chart.new()
	root.add_child(training)
	training.size = chart.size
	training.setup(world,true)
	check(training.surface_spawns.has(bell),"Brak Dzwonnika w trybie treningowym.")
	check_areas(training,markers)
	check_tracker(training,world)
	check(chart.paths == training.paths,"Ponowne tworzenie siatki dla tego samego terenu.")
	for failure in failures: printerr(failure)
	if failures.is_empty(): print("OK · Odnogi, nazwy PL/EN na mapie i stałe rejony zagrożenia")
	quit(0 if failures.is_empty() else 1)
