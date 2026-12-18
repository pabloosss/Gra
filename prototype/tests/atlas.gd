extends SceneTree

const Menu := preload("res://crypt_menu.gd")
const Cave := preload("res://cave.gd")
const Expedition := preload("res://expedition.gd")
const Quests := preload("res://quests.gd")

var menu := Menu.new()
var failures := PackedStringArray()

func _initialize():
	run.call_deferred()

func check(ok: bool, reason: String):
	if not ok: failures.append(reason)

func points_to(endpoint: Vector2) -> bool:
	var trail := menu.chart.trail
	return not trail.is_empty() and trail[-1].is_equal_approx(endpoint)

func click(point: Vector2, button: MouseButton, pressed := true):
	var event := InputEventMouseButton.new()
	event.position = point
	event.button_index = button
	event.pressed = pressed
	root.push_input(event,true)

func check_controls():
	var chart := menu.chart
	for scale in [0.8,1.0,1.2]:
		root.content_scale_factor = scale
		for i in 6: await process_frame
		check(root.get_visible_rect().encloses(menu.card.get_global_rect()),
			"Mapa wychodzi poza okno przy skali %.0f%%." % (100*scale))
		var marker := chart.to_page(chart.places["Mlyn"])
		var pointer := chart.get_global_transform_with_canvas()*marker
		click(pointer,MOUSE_BUTTON_WHEEL_UP)
		check(chart.zoom > 1.0 and chart.to_page(chart.places["Mlyn"]).is_equal_approx(marker),
			"Powiększenie musi zachować obiekt pod kursorem.")
		click(pointer,MOUSE_BUTTON_LEFT)
		var drag := InputEventMouseMotion.new()
		drag.button_mask = MOUSE_BUTTON_MASK_LEFT
		drag.relative = Vector2(18,9)
		drag.position = pointer+drag.relative
		root.push_input(drag,true)
		click(drag.position,MOUSE_BUTTON_LEFT,false)
		check(chart.to_page(chart.places["Mlyn"]).is_equal_approx(marker+drag.relative),
			"Przeciągnięcie nie zmienia położenia mapy.")
		click(pointer,MOUSE_BUTTON_RIGHT)
		click(pointer,MOUSE_BUTTON_RIGHT,false)
		check(chart.zoom == 1.0 and chart.pan == Vector2.ZERO,"PPM nie przywraca pełnego widoku.")
		check(not chart.mouse_force_pass_scroll_events,"Rolka przewija również okno menu.")

func run():
	var world := load("res://popielny_trakt.tscn").instantiate() as Node3D
	root.add_child(world)
	world.get_node("Rynek").set_process(false)
	root.add_child(menu)
	menu.setup(LineEdit.new(),LineEdit.new(),Label.new(),func(): pass)
	menu.in_session = true
	menu.map_world = world
	menu.home()
	menu.sync_quests({},0,"nowy")
	menu.open_map()
	var chart := menu.chart
	var start := Vector2(0,23.5)
	menu.update_map({"p":start,"chapel":0,"waystones":["KamienOsady"]},0)
	check(chart.trail.is_empty(),"Na starcie mapa wyznaczyła trasę bez zlecenia.")
	check(chart.known_waystones == ["KamienOsady"] and chart.waystones.size() == 4,"Niepoprawne kamienie podróży.")
	menu.sync_quests({},0,"dzwon",{},0,true)
	var boss := Vector2(0,-95)
	check(menu.tracked_npc == Quests.STORY and chart.trail.size() >= 3 and chart.trail[0] == start
		and points_to(boss) and chart.distance > start.distance_to(boss),"Droga z osady do Dzwonnika nie prowadzi przez rozstaje.")
	root.size = Vector2i(1920,1080)
	await check_controls()
	chart.town_plan = true
	check(points_to(Vector2(0,2)),"Pierwszym etapem wyjścia z osady jest brama.")
	menu.sync_quests({},2,"powrot",{},0,true)
	check(points_to(chart.services["Strazniczka"]),"Plan osady pomija Wartę przy odbiorze nagrody.")
	chart.town_plan = false
	var orders := ["Slady/Torba","PunktyStartowe/Potwory/OrczyMag","Slady/Rozkaz","Rynek/Strazniczka"]
	for i in orders.size():
		menu.sync_quests({"Strazniczka":3,Quests.RAID:i},0,"rozkaz%d" % i)
		var site: Node3D = world.get_node(orders[i])
		check(points_to(Vector2(site.global_position.x,site.global_position.z)),"Niewłaściwy cel rozkazu · " + orders[i])
	var contract := Expedition.restore({"state":"active","run":"a"})
	menu.sync_quests({},0,"kopalnia",contract,2)
	check(points_to(chart.cave.point("Wejscie")),"Brak drogi do wejścia do wyrobiska.")
	menu.update_map({"p":Cave.ORIGIN,"chapel":0},0)
	var near := Vector2(148,-16)
	var far := Vector2(180,-40)
	chart.mark_cave_enemies([{"p":far,"hp":8},{"p":near,"hp":4},{"p":start,"hp":2}])
	check(chart.cave_foes.size() == 2 and points_to(near),"Zła odnoga lub wróg z powierzchni.")
	chart.mark_cave_enemies([{"p":near,"hp":0},{"p":far,"hp":8}])
	check(points_to(far),"Trasa nadal prowadzi do pokonanego wroga.")
	for point in chart.trail: check(chart.cave.walkable(point),"Trasa opuszcza korytarze kopalni.")
	contract.state = "ready"
	menu.sync_quests({},0,"zapłata",contract,2)
	check(points_to(chart.cave.point("Powrot")),"Brak drogi powrotnej do wyjścia.")
	menu.update_map({"p":Vector2(5,-48),"chapel":0},0)
	check(chart.cave_foes.is_empty() and points_to(chart.services["Strazniczka"]),"Złe wskazanie po wyjściu z kopalni.")
	menu.sync_quests({},0,"koniec")
	check(chart.trail.is_empty() and chart.distance == 0,"Trasa pozostała po wyłączeniu śledzenia.")
	for failure in failures: printerr(failure)
	if failures.is_empty(): print("OK · Trasy Traktu, plan osady, kopalnia i sterowanie mapą w skali 80–120%")
	quit(0 if failures.is_empty() else 1)
