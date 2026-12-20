extends SceneTree

const Game := preload("res://crypt.gd")
const Snapshot := preload("res://world_snapshot.gd")
const Enemy := preload("res://trakt_enemy.gd")
var failures := PackedStringArray()

class Client extends "res://crypt.gd":
	var saved := []
	func save_gear(id: int) -> Error:
		saved.append(id)
		return OK

func _initialize(): run.call_deferred()

func check(ok: bool, message: String):
	if not ok and message not in failures: failures.append(message)

func check_camera(game: Client):
	for fps in [30,60,120,144,165]:
		var start := Vector3(1,1.65,-48)
		game.camera.position = start
		game.track_motion(game.camera,start,true)
		var frames := 0
		for i in 40:
			var target := start + Vector3.FORWARD*(0.2*(i+1))
			game.track_motion(game.camera,target,false)
			while frames*20 < (i+1)*fps:
				var previous := game.camera.position
				game.motion_steps[game.camera].advance(game.camera,1.0/fps)
				var speed: float = previous.distance_to(game.camera.position)*fps
				check(speed <= 4.01 and game.camera.position.z >= target.z-0.0001,
					"Kamera nie wyprzedza pozycji gracza · %d Hz" % fps)
				if fps % 20 == 0:
					check(absf(speed-4.0) < 0.01,"Stałe tempo przy równych pakietach · %d Hz" % fps)
				frames += 1
		game.motion_steps[game.camera].advance(game.camera,0.2)
		check(game.camera.position == game.motion_steps[game.camera].target and game.motion_steps[game.camera].remaining == 0.0,"Zatrzymanie po ostatnim pakiecie.")
	game.track_motion(game.camera,Vector3.FORWARD,false)
	game.motion_steps[game.camera].advance(game.camera,0.02)
	game.track_motion(game.camera,Vector3.FORWARD,false)
	check(is_equal_approx(game.motion_steps[game.camera].remaining,0.03),"Powtórzony pakiet nie opóźnia kamery.")
	for i in 5: game.track_motion(game.camera,Vector3(i,2,-3),false)
	check(game.motion_steps[game.camera].remaining <= Game.STEP*1.5,"Ograniczenie kolejki po długiej klatce.")

func check_loot(game: Client, p: Dictionary):
	var remote := Vector2(0,-195)
	p.p = Vector2(0,-12)
	var before: int = p.gold
	game.drops = {1:{"p":p.p,"value":1,"ready":0},2:{"p":p.p,"value":5,"ready":0},
		3:{"p":p.p,"item":"thorn_bow","ready":0},4:{"p":remote,"value":10,"ready":0}}
	game.drop_serial = 4
	check(game.nearby_drops(p.p).size() == 3 and game.nearby_drops(remote).keys() == [4],
		"Każdy gracz dostaje tylko łup z okolicy.")
	game.collect_drops()
	check(p.gold == before+6 and "thorn_bow" in p.owned and game.saved == [1],
		"Złoto i przedmiot zapisane wspólnie.")
	check(game.drops.keys() == [4],"Odległy łup pozostaje w świecie.")
	game.camera.position = Vector3(0,20,-12)
	game.sync_drops(game.drops,false)
	check(game.drop_nodes.is_empty(),"Starszy serwer nie wymusza animacji odległych monet.")
	game.newest_drop_seen = 5
	game.sync_drops({5:{"p":Vector2(0,-16),"item":"pyre_axe"}},false)
	var icon: Sprite3D = game.drop_nodes[5]
	var label := icon.get_node("ItemName") as Label3D
	icon.position.y = 20.0
	game.camera.rotation = Vector3.ZERO
	var inspector := game.loot_inspector
	check(inspector.aimed_item(game.camera,game.drop_nodes) == "pyre_axe","Wskazanie ikony legendy.")
	game.camera.position.y = label.global_position.y
	check(inspector.aimed_item(game.camera,game.drop_nodes) == "pyre_axe","Złoty promień nie przesłania nazwy legendy.")
	game.sync_drops({},false)

func check_stream(game: Client, p: Dictionary):
	var foes := []
	for i in 66:
		var enemy := Enemy.new("orc_archer",Vector2(i,-350-i))
		enemy.facing = i*0.017
		foes.append(enemy.snapshot(15))
	foes[0].role = "Królewski wartownik"
	foes[1].windup_ticks = 5
	foes[2].poisoned = true
	var shots := {7:{"p":Vector3(0,1,-17),"v":Vector3.FORWARD,"kind":"arrow","weapon":"thorn_bow"}}
	var state := {1:p}
	var parts := [state,foes,shots,game.drops]
	var raw := var_to_bytes(parts)
	var packet := Snapshot.pack(state,foes,shots,game.drops)
	check(packet.size() > 0 and packet.size() < raw.size()/2,"Mniejsza aktualizacja z pełnym stanem.")
	check(Snapshot.unpack(packet) == bytes_to_var(raw),"Pozycje, wyposażenie, łupy i stany walki po kompresji.")
	check(Snapshot.unpack(PackedByteArray([1,2,3])).is_empty(),"Brak nagłówka.")
	var huge := packet.duplicate()
	huge.encode_u32(huge.size()-Snapshot.HEADER,Snapshot.LIMIT+1)
	check(Snapshot.unpack(huge).is_empty(),"Limit odczytu.")
	check(Snapshot.pack({},[],{},{}).is_empty(),"Mały komunikat pozostaje bez kompresji.")
	print("Pełna aktualizacja · %d B → %d B" % [raw.size(),packet.size()])
	game.panel.in_session = true
	game.panel.hide()
	game.send_view(1,game.public_players(),foes)
	var local := game.panel.wearer.duplicate(true)
	local.p = Vector2(0,-195)
	game.draw_state(Snapshot.pack({1:local},foes,{},game.drops))
	check(game.camera.position.z == -195 and game.motion_steps[game.camera].remaining == 0,"Teleport zeruje poprzedni ruch.")
	check(game.drop_nodes.has(4) and is_equal_approx(game.drop_nodes[4].position.y,0.26),
		"Po teleportacji stara moneta leży na ziemi.")
	check(game.enemy_view.encounter_slots == foes.size(),"Indeksy celów na mapie są zachowane.")
	game.draw_state({1:local},foes,shots,game.drops)
	var arrow: Node3D = game.shot_nodes[7]
	var origin := arrow.position
	shots[7].p += Vector3.FORWARD
	game.draw_state({1:local},foes,shots,game.drops)
	game._process(0.025)
	check(arrow.position.is_equal_approx(origin+Vector3.FORWARD*0.5),"Płynny lot strzały między aktualizacjami.")
	game.draw_state({1:local},foes,{},game.drops)
	check(not game.motion_steps.has(arrow),"Strzała po trafieniu opuszcza kolejkę ruchu.")
	game.clear_world_view()
	check(game.motion_steps.is_empty() and game.drop_nodes.is_empty(),"Wylogowanie kończy ruch i animacje łupu.")

func run():
	var game := Client.new()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	await physics_frame
	game.equip_starter("stream","knight")
	game.add_player(1,{"name":"Klara","id":"stream","class_id":"knight","model":19})
	game.chapter.enter(1)
	check_camera(game)
	check_loot(game,game.players[1])
	check_stream(game,game.players[1])
	game.leave_world(1)
	game.free()
	await process_frame
	for error in failures: printerr(error)
	if failures.is_empty(): print("OK · Ruch kamery, łupy, zapisy i transmisja świata")
	quit(int(not failures.is_empty()))
