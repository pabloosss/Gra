extends SceneTree

const Menu := preload("res://crypt_menu.gd")
const Path := preload("res://quest_path.gd")
const Expedition := preload("res://expedition.gd")
const Cave := preload("res://cave.gd")
const Quests := preload("res://quests.gd")

var menu := Menu.new()
var route := Path.new()
var player := {"p":Vector2(0,23.5),"hp":5}
var failures := PackedStringArray()

func _initialize():
	run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func points_to(endpoint: Vector2) -> bool:
	var trail := route.chart.trail
	return route.visible and not trail.is_empty() and trail[-1].is_equal_approx(endpoint)

func check_town():
	menu.sync_quests({},0,"")
	check(not route.toggle(menu) and not route.chart,"Oferta nie powinna aktywować śladu.")
	menu.sync_quests({"Kupiec":0},0,"")
	check(route.toggle(menu),"Nie można włączyć śladu przy aktywnym zadaniu.")
	route.sync(menu,player,[])
	var chart := route.chart
	route._process(5.5)
	check(route.enabled and route.material_override.get_shader_parameter("strength_scale") < 1.0,"Brak wygaszania szlaku.")
	route._process(0.5)
	check(not route.enabled and not route.visible and not route.mesh.get_surface_count(),"Ślad po sześciu sekundach.")
	route.toggle(menu)
	route.sync(menu,player,[])
	check(route.visible and not chart.visible and route.mesh.get_surface_count() == 1,
		"Ślad na ziemi musi działać niezależnie od widoczności mapy.")
	check(chart.paths.is_point_solid(Vector2i(-3,13)) and chart.paths.is_point_solid(Vector2i(5,10)),
		"Ognisko i wóz kupca nie powinny być dostępne dla pieszych.")
	var obstacles := 0
	for patch in menu.map_world.get_node("Zagajniki").get_children():
		if not patch.obstacle is ConvexPolygonShape3D: continue
		for point: Vector4 in patch.placements:
			var at: Vector3 = patch.to_global(Vector3(point.x,0,point.y))
			var cell := Vector2i(Vector2(at.x,at.z).round())
			if not chart.FIELD.has_point(cell): continue
			check(chart.paths.is_point_solid(cell),"Ślad przechodzi przez głaz lub pień w %s." % cell)
			obstacles += 1
	check(obstacles > 0,"Brak leżących pni i głazów w dolinie.")
	for p: Vector3 in route.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		check(p.y > 0 and p.y < 0.25 and Vector2(p.x,p.z).distance_to(player.p) < Path.REACH+1,
			"Zbyt daleki albo zawieszony znak na ziemi.")
	check(not route.toggle(menu) and not route.visible and route.mesh.get_surface_count() == 0,
		"Ponowne użycie skrótu powinno natychmiast ukryć ślad.")
	route.toggle(menu)
	player.p = Vector2(-4,19)
	route.sync(menu,player,[])
	check(chart == route.chart and chart.trail.size() > 2,"Przeliczenie drogi do młyna.")
	for i in range(1,chart.trail.size()):
		var campfire: Vector2 = chart.places["Rynek/Ognisko"]
		var closest := Geometry2D.get_closest_point_to_segment(campfire,chart.trail[i-1],chart.trail[i])
		check(closest.distance_to(campfire) > 1.33,"Droga do młyna przez ognisko.")
	player.hp = 0
	route.sync(menu,player,[])
	check(not route.visible,"Ślad widoczny po śmierci.")
	player.hp = 5
	route.sync(menu,player,[])
	check(route.visible,"Brak śladu po odrodzeniu.")

func check_hunt():
	var mill: Vector2 = route.chart.places.Mlyn
	var foes := [{"p":mill+Vector2(10,7),"hp":7,"kind":"rat"},{"p":mill+Vector2(4,-3),"hp":7,"kind":"rat"}]
	route.sync(menu,player,foes)
	check(points_to(foes[0].p),"Ślad pomija ruch celu.")
	foes[0].hp = 0
	route.sync(menu,player,foes)
	check(points_to(foes[1].p),"Ślad prowadzi do pokonanego wroga.")
	menu.sync_quests({"Kupiec":2},0,"")
	route.sync(menu,player,foes)
	check(route.chart.target.name == "Worek","Brak zmiany na przedmiot w kolejnym etapie.")
	menu.sync_quests({"Kupiec":4,"Zielarka":0},0,"")
	menu.select_track("Kupiec")
	route.sync(menu,player,foes)
	check(points_to(route.chart.services.Kupiec),"Brak drogi po nagrodę.")
	menu.select_track("Zielarka")
	route.sync(menu,player,foes)
	check(route.chart.target.name == "Bandaz","Ślad ignoruje wybór zadania.")
	menu.select_track("")
	route.sync(menu,player,foes)
	check(not route.enabled and not route.visible,"Ślad mimo wyłączenia śledzenia.")
	menu.select_track("Kupiec")
	route.toggle(menu)
	menu.sync_quests({"Kupiec":Quests.goal("Kupiec")+1},0,"")
	route.sync(menu,player,foes)
	check(not route.enabled,"Ślad mimo odebranej nagrody.")

func check_valley():
	var chart := route.chart
	var gate: Vector2 = chart.Sites.SITES[70]
	var target := Marker3D.new()
	target.name = "Trop"
	target.position = Vector3(gate.x,0,gate.y)
	target.set_meta(&"trakt_step",70)
	menu.map_world.add_child(target)
	menu.sync_quests({"trakt_step":70,"count":0,"seals":7},0,"")
	menu.select_track("Zepsucie")
	player.p = Vector2(0,23.5)
	route.toggle(menu)
	route.sync(menu,player,[])
	check(points_to(gate) and chart.distance > 570,"Ślad nie prowadzi przez całą dolinę.")
	if not points_to(gate): return
	var cells := chart.surface_cells
	var full := chart.distance
	var clearance := INF
	for i in range(1,chart.trail.size()):
		var foot := Geometry2D.get_closest_point_to_segment(chart.ford,chart.trail[i-1],chart.trail[i])
		clearance = minf(clearance,foot.distance_to(chart.ford))
	check(clearance < 1.0,"Ślad omija pokład mostu.")
	for yard: Array in chart.Yards.YARDS:
		var center: Vector2 = yard[0]
		for point in cells:
			if point.distance_squared_to(center) < 9.0:
				check(false,"Szlak K wchodzi do budynku przy %s." % center)
				break
	player.p = cells[cells.size()/2]
	route.sync(menu,player,[])
	check(chart.surface_cells == cells and chart.trail[0] == player.p and points_to(gate)
		and chart.distance < full*0.6,"Brak skrócenia wytyczonej trasy po przejściu połowy drogi.")
	for p: Vector3 in route.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		check(Vector2(p.x,p.z).distance_to(player.p) < Path.REACH+1,"Ślad rysuje całą drogę do krypty.")
	player.p = chart.Sites.SITES[2]
	route.sync(menu,player,[])
	check(chart.surface_cells != cells and points_to(gate) and chart.trail[0] == player.p,
		"Ślad nie reaguje na odejście od drogi.")
	route.clear()
	target.free()

func check_mine():
	var contract := Expedition.restore({"state":"active","run":"a"})
	menu.sync_quests({},2,"",contract,2)
	var foes := [{"p":Vector2(148,-16),"hp":7},{"p":Vector2(180,-40),"hp":7}]
	route.toggle(menu)
	route.sync(menu,player,foes)
	var cave := route.chart.cave
	check(points_to(cave.point("Wejscie")),"Brak wskazania wejścia do kopalni.")
	player.p = Cave.ORIGIN
	route.sync(menu,player,foes)
	check(points_to(foes[0].p),"Nie znaleziono najbliższego wroga w kopalni.")
	foes[0].hp = 0
	route.sync(menu,player,foes)
	check(points_to(foes[1].p),"Brak zmiany odnogi wyrobiska.")
	for p: Vector3 in route.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		check(cave.walkable(Vector2(p.x,p.z)),"Ślad przecina ścianę korytarza.")
	player.p = foes[1].p
	contract.state = "ready"
	menu.sync_quests({},2,"",contract,2)
	route.sync(menu,player,[])
	check(points_to(cave.point("Powrot")),"Brak drogi do wyjścia.")
	player.p = cave.point("Wejscie")
	route.sync(menu,player,[])
	check(points_to(route.chart.services.Strazniczka),"Brak drogi powrotnej do Warty.")
	menu.journal_owner = "other"
	route.sync(menu,player,[])
	check(not route.enabled and not route.visible,"Ślad aktywny po zmianie postaci.")

func run():
	var world := load("res://popielny_trakt.tscn").instantiate() as Node3D
	root.add_child(world)
	world.get_node("Rynek").set_process(false)
	root.add_child(menu)
	root.add_child(route)
	menu.setup(LineEdit.new(),LineEdit.new(),Label.new(),func(): pass)
	menu.in_session = true
	menu.map_world = world
	menu.home()
	check_town()
	check_hunt()
	check_valley()
	check_mine()
	for failure in failures: printerr(failure)
	if failures.is_empty(): print("OK · Złoty ślad, przeszkody, zmiany celu, kopalnia i powrót")
	quit(0 if failures.is_empty() else 1)
