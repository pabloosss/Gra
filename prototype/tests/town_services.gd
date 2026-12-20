extends SceneTree

const Bag := preload("res://backpack.gd")
const Enemy := preload("res://trakt_enemy.gd")
var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func _initialize():
	call_deferred("run")

func check_waypoint_menu(game, p: Dictionary, foe: Enemy):
	var menu = game.panel
	menu.in_session = true
	menu.home()
	menu.hide()
	var trips := []
	menu.waypoint_requested.connect(func(source, destination): trips.append([source,destination]))
	p.p = game.town.point("KamienOsady")
	game.send_view(1,game.public_players(),[])
	game.activate_station(1)
	check(menu.visible and menu.map_open and menu.waypoint_source == "KamienOsady","Przy pierwszym kamieniu widać sieć bez dostępnych celów.")
	menu.choose_waypoint("KamienOsady","KamienOsady")
	menu.choose_waypoint("KamienOsady","KamienMlyna")
	check(trips.is_empty() and not p.mill_known and p.p == game.town.point("KamienOsady"),"Źródło i uśpiony kamień nie uruchamiają podróży.")
	menu.resume_requested.emit()
	check(not menu.visible and menu.chart == null and menu.waypoint_source.is_empty(),"Anulowanie zamyka mapę bez podróży.")
	game.activate_station(1)
	p.p = game.town.point("KamienMlyna")
	game.send_view(1,game.public_players(),[])
	check(not menu.visible and menu.waypoint_source.is_empty(),"Oddalenie od kamienia kończy wybór.")
	game.offer_waypoints("KamienOsady",["KamienMlyna"])
	check(not menu.visible,"Spóźniona odpowiedź z poprzedniego kamienia nie otwiera mapy.")
	game.activate_station(1)
	check(not menu.visible and p.mill_known and p.p == game.town.point("KamienMlyna"),"Pierwszy kontakt tylko odkrywa kamień.")
	game.tick += 30
	game.send_view(1,game.public_players(),[])
	game.offer_waypoints("KamienMlyna",["KamienOsady","KamienOsady","KamienMlyna"])
	check(menu.chart != null and menu.chart.known_waystones.size() == 2,"Jeden znacznik na każdy odkryty kamień.")
	p.hp = 0
	game.send_view(1,game.public_players(),[])
	check(not menu.visible and menu.waypoint_source.is_empty(),"Śmierć zamyka mapę podróży.")
	p.hp = p.max_hp
	game.send_view(1,game.public_players(),[])
	foe.target = 1
	game.activate_station(1)
	check(not menu.visible and p.p == game.town.point("KamienMlyna"),"Pościg blokuje podróż.")
	foe.target = 0
	game.activate_station(1)
	check(menu.map_open and menu.waypoint_source == "KamienMlyna" and p.p == game.town.point("KamienMlyna"),"Jeden możliwy cel nadal wymaga wyboru na mapie.")
	menu.choose_waypoint("KamienMlyna","KamienOsady")
	menu.choose_waypoint("KamienMlyna","KamienOsady")
	check(trips == [["KamienMlyna","KamienOsady"]] and game.town.nearby(p.p) == "KamienOsady","Wybór przenosi do osady dokładnie raz.")
	check(not menu.visible and not menu.map_open and menu.chart == null,"Po podróży mapa zostaje zamknięta.")
	game.travel_stone(1,"KamienOsady","KamienMlyna")
	check(game.town.nearby(p.p) == "KamienOsady","Ochrona przed podwójną podróżą.")
	game.tick += 30
	game.send_view(1,game.public_players(),[])
	game.activate_station(1)
	menu.choose_waypoint("KamienOsady","KamienMlyna")
	check(game.town.nearby(p.p) == "KamienMlyna","Powrót na odkrytą trasę.")

func run():
	var game = load("res://crypt.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	game.save_path = OS.get_temp_dir().path_join("town-test-%s.cfg" % Crypto.new().generate_random_bytes(8).hex_encode())
	game.set_physics_process(false)
	var entry := {"id":"test","name":"Próba","model":0}
	game.add_player(1,entry)
	var p: Dictionary = game.players[1]
	var stone := game.town.get_node("KamienRozstajow") as Marker3D
	var runes := stone.find_children("*","MeshInstance3D",true,false).front() as MeshInstance3D
	check(not stone.get_node("Blask").visible and runes.get_surface_override_material(1) != null,"Nieodkryty kamień jest uśpiony.")
	game.town.show_waystones(["KamienOsady","KamienRozstajow"])
	check(stone.get_node("Blask").visible and runes.get_surface_override_material(1) == null
		and not game.town.get_node("KamienMlyna/Blask").visible,"Oświetlenie dotyczy tylko odkrytego kamienia.")
	game.town.show_waystones(p.waystones)
	check(not stone.get_node("Blask").visible and "uśpiony" in stone.get_node("Nazwa").text,"Zmiana postaci przywraca stan kamieni.")
	var item := "helm~cinder"
	p.owned.append(item)
	p.bag.bag3 = item
	game.apply_item(1,"vault/bag3/"+item)
	check(p.vault.is_empty(),"Przechowywanie wymaga podejścia do kufra.")
	p.p = game.town.point("Schowek")
	game.apply_item(1,"vault/bag3/"+item)
	game.apply_item(1,"vault/bag3/"+item)
	check(p.vault == [item] and p.bag.is_empty(),"Powtórne żądanie nie powiela sprzętu.")
	game.leave_world(1)
	game.lives.clear()
	check(game.lives.load(game.save_path) == OK,"Odczyt zapisu postaci.")
	game.add_player(1,entry)
	p = game.players[1]
	check(p.vault == [item] and p.bag.is_empty(),"Wczytanie nie przenosi zawartości kufra do plecaka.")
	check(not game.public_players()[1].has("vault"),"Inny gracz nie widzi zawartości kufra.")
	p.p = game.town.point("Schowek")
	for i in Bag.SIZE: p.bag[Bag.bag_key(i)] = "zajęte"
	game.apply_item(1,"vault/take/"+item)
	check(p.vault == [item],"Pełny plecak zachowuje przedmiot w kufrze.")
	p.bag.clear()
	game.apply_item(1,"vault/take/"+item)
	check(p.bag.get("bag0") == item and p.vault.is_empty(),"Odbiór z kufra.")
	p.p = game.town.point("Zielarka")
	p.hp = 1
	p.mana = 0
	game.activate_station(1)
	check(p.hp == p.max_hp and p.mana == p.max_mana,"Leczenie.")
	game.attack(1,0.0)
	game.launch(1,Vector3.FORWARD)
	check(p.stamina == 20.0 and game.shots.is_empty() and p.mana == p.max_mana,"Zakaz walki w osadzie.")
	var foe := Enemy.new("skeleton",Vector2(0,0))
	game.enemies.append(foe)
	p.p = Vector2(0,2.1)
	foe.pos = Vector2(0,1.8)
	foe.target = 1
	foe.swing_target = 1
	game.resolve_enemy_strike(foe)
	game.advance_enemy(foe)
	check(p.hp == p.max_hp and foe.target == 0,"Brama przerywa pościg i chroni przed rozpoczętym atakiem.")
	check_waypoint_menu(game,p,foe)
	game.leave_world(1)
	game.lives.clear()
	game.lives.load(game.save_path)
	game.add_player(1,entry)
	check(game.players[1].mill_known,"Odkrycie zostaje po ponownym wejściu.")
	p = game.players[1]
	p.p = game.town.point("KamienRozstajow")
	game.activate_station(1)
	var open: Array = p.waystones.duplicate()
	check(open.has("KamienRozstajow") and open.has("KamienMlyna") and not open.has("KamienKaplicy"),"Pierwszy kontakt odblokowuje tylko odwiedzony punkt.")
	game.tick += 30
	game.travel_stone(1,"KamienRozstajow","KamienKaplicy")
	game.travel_stone(1,"KamienMlyna","KamienOsady")
	check(game.town.nearby(p.p) == "KamienRozstajow","Serwer odrzuca obcy punkt startu i nieodkrytą kaplicę.")
	foe.target = 1
	game.travel_stone(1,"KamienRozstajow","KamienOsady")
	check(game.town.nearby(p.p) == "KamienRozstajow","Rozpoczęty pościg blokuje zatwierdzenie wybranej trasy.")
	foe.target = 0
	p.hp = 0
	game.travel_stone(1,"KamienRozstajow","KamienOsady")
	check(game.town.nearby(p.p) == "KamienRozstajow","Polegli nie mogą korzystać z kamieni.")
	p.hp = p.max_hp
	game.travel_stone(1,"KamienRozstajow","KamienOsady")
	check(game.town.nearby(p.p) == "KamienOsady","Prawidłowy wybór celu przenosi do innej odblokowanej steli.")
	p.p = game.town.point("KamienKaplicy")
	game.tick += 30
	game.activate_station(1)
	check(p.waystones.size() == 4 and p.chapel == 0,"Dotknięcie ostatniej steli nie kończy zadania dzwonu.")
	game.leave_world(1)
	game.lives.clear()
	game.lives.load(game.save_path)
	game.add_player(1,entry)
	check(game.players[1].waystones.size() == 4,"Sieć w całości zachowana po ponownym logowaniu.")
	game.lives.set_value("sprzed-aktualizacji","mill_known",true)
	game.add_player(2,{"id":"sprzed-aktualizacji","name":"Starsza","model":0})
	game.add_player(3,{"id":"nowa","name":"Nowa","model":0})
	check(game.players[2].waystones == ["KamienOsady","KamienMlyna"] and game.players[3].waystones == ["KamienOsady"],"Starszy zapis zachowuje odkrycie młyna. Nowy bohater odkrywa punkty niezależnie.")
	check(not game.public_players()[1].has("waystones"),"Odkrycia są prywatne dla postaci.")
	DirAccess.remove_absolute(game.save_path)
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Osada, schowek, przejście przez bramę i kamienie podróży")
	quit(0 if failures.is_empty() else 1)
