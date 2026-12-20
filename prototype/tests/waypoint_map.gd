extends SceneTree
## Exercise a host's complete interaction path, including real screen pixels.
const Game := preload("res://crypt.gd")
const Keys := preload("res://bindings.gd")
const L := preload("res://language.gd")
const HOME := "KamienOsady"
const MILL := "KamienMlyna"
const CHAPEL := "KamienKaplicy"

var game := Game.new()
var trips := []
var failures := PackedStringArray()

func _initialize(): run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func sync():
	game.send_view(1,game.public_players(),[])

func key(code: Key):
	var event := InputEventKey.new()
	event.keycode = code
	for down in [true,false]:
		event.pressed = down
		root.push_input(event,true)

func click(local: Vector2, drag_to := Vector2.INF):
	var chart := game.panel.chart
	var scale := Vector2(root.size)/root.get_visible_rect().size
	var origin := chart.get_global_transform_with_canvas()
	var pixel := ((origin*local)*scale).round()
	var hover := InputEventMouseMotion.new()
	hover.position = pixel
	root.push_input(hover,false)
	var event := InputEventMouseButton.new()
	event.position = pixel
	event.button_index = MOUSE_BUTTON_LEFT
	for down in [true,false]:
		event.pressed = down
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		root.push_input(event,false)
		if down and drag_to != Vector2.INF:
			var drag := InputEventMouseMotion.new()
			drag.button_mask = MOUSE_BUTTON_MASK_LEFT
			drag.position = ((origin*drag_to)*scale).round()
			drag.relative = drag.position-pixel
			root.push_input(drag,false)
			event.position = drag.position

func open_stone(source: String) -> bool:
	var panel := game.panel
	game.tick += 30
	sync()
	key(KEY_E)
	sync() # A new snapshot must not turn a travel map into the ordinary atlas.
	for i in 5: await process_frame
	var opened := panel.visible and panel.waypoint_source == source and is_instance_valid(panel.chart)
	check(opened,"E przy kamieniu nie otworzyło mapy · "+source)
	if opened:
		check(panel.heading.text == ("Waystones" if L.english() else "Kamienie podróży"),"Tytuł mapy podróży · "+L.selected)
		check(root.get_visible_rect().encloses(panel.card.get_global_rect()),"Mapa poza ekranem · "+str(root.size))
		check(panel.chart.waystones.size() == Game.Town.WAYSTONES.size(),"Brak kamieni na mapie")
		var boxes: Array[Rect2] = []
		for marker: Button in panel.chart.markers.values():
			var bounds := marker.get_rect()
			check(Rect2(Vector2.ZERO,panel.chart.size).encloses(bounds),"Znacznik poza mapą · "+str(marker.name))
			for other in boxes:
				check(not bounds.intersects(other),"Nachodzące cele podróży · "+str(marker.name))
			boxes.append(bounds)
	return opened

func check_trip(p: Dictionary, source: String, destination: String):
	var before := trips.size()
	var marker: Button = game.panel.chart.markers[destination]
	# Alternate between the label and the rune. They must activate the same offer.
	click(marker.get_rect().get_center() if before % 2 == 0 else game.panel.chart.waypoint_position(destination))
	check(trips.size() == before+1 and trips.back() == [source,destination],"Błędny wybór celu · "+destination)
	check(game.town.nearby(p.p) == destination,"Nieprawidłowe miejsce lądowania · "+destination)
	check(not game.panel.visible and game.panel.waypoint_source.is_empty(),"Okno pozostało po podróży")

func run():
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	game.set_process(false)
	game.save_path = OS.get_temp_dir().path_join("waypoints-%s.cfg" % Crypto.new().generate_random_bytes(8).hex_encode())
	Keys.active = Keys.DEFAULTS.duplicate()
	L.apply("pl")
	game.equip_starter("traveller","knight")
	game.add_player(1,{"name":"Iga","id":"traveller","class_id":"knight","model":19})
	game.chapter.enter(1)
	var panel := game.panel
	panel.in_session = true
	panel.home()
	panel.hide()
	panel.waypoint_requested.connect(func(source, destination): trips.append([source,destination]))
	var p: Dictionary = game.players[1]
	p.p = game.town.point(HOME)
	p.waystones = [HOME,MILL]
	root.size = Vector2i(1920,1080)
	root.content_scale_factor = 1.0
	if await open_stone(HOME):
		click(panel.chart.waypoint_position(HOME))
		if panel.visible: click(panel.chart.waypoint_position(CHAPEL))
		check(panel.visible and trips.is_empty() and game.town.nearby(p.p) == HOME,"Źródło lub uśpiony kamień zlecił podróż")
		key(KEY_ESCAPE)
		check(not panel.visible and panel.waypoint_source.is_empty() and trips.is_empty(),"Esc nie anulował podróży")
	if await open_stone(HOME):
		check_trip(p,HOME,MILL)

	# All six markers must remain selectable, even when the map is resized.
	L.apply("en")
	p.waystones = Game.Town.WAYSTONES.keys()
	var source := MILL
	for destination: String in [CHAPEL,"KamienWozu","KamienRozstajow","KamienWsi",HOME]:
		root.size = Vector2i(1024,768) if destination == CHAPEL else Vector2i(1280,720)
		root.content_scale_factor = 1.2 if destination == CHAPEL else 0.8
		if not await open_stone(source): break
		if destination == CHAPEL:
			var before := trips.size()
			click(panel.chart.waypoint_position(HOME),panel.chart.waypoint_position(CHAPEL))
			check(trips.size() == before and panel.visible,"Przeciągnięcie między celami zatwierdziło podróż")
			if not panel.visible: break
		check_trip(p,source,destination)
		source = destination

	# Leaving the source invalidates the offer. M must never allow free travel.
	if await open_stone(HOME):
		p.p = Vector2(0,23.5)
		sync()
		check(not panel.visible and panel.waypoint_source.is_empty(),"Oferta pozostała po odejściu od kamienia")
		key(KEY_M)
		sync()
		for i in 5: await process_frame
		var before := trips.size()
		var start: Vector2 = p.p
		click(panel.chart.to_page(panel.chart.waystones[MILL]))
		check(panel.map_open and trips.size() == before and start == p.p,"Zwykła mapa pozwala na podróż")
	game.clear_world_view()
	if FileAccess.file_exists(game.save_path): DirAccess.remove_absolute(game.save_path)
	game.queue_free()
	await process_frame
	for error in failures: printerr(error)
	if failures.is_empty(): print("OK · Kamienie podróży PL/EN, kliknięcia, anulowanie, wybór na mapie i powrót do atlasu")
	quit(0 if failures.is_empty() else 1)
