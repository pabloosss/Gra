extends SceneTree

var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func _initialize(): call_deferred("run")

func run():
	var game = load("res://crypt.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var world = game.get_node("PopielnyTrakt")
	var surface = world.get_node("Ziemia")
	var encounters := [
		{"kind":"rat","hp":3,"p":Vector2(-3,-29),"motion":"idle"},
		{"kind":"warden","hp":8,"max_hp":24,"p":Vector2(160,-20),"motion":"windup","tier":2},
	]
	var loot := {1:{"p":Vector2(-3,-29),"value":1},2:{"p":Vector2(160,-20),"value":5}}
	game.sync_enemies(encounters)
	game.sync_drops(loot,false)
	check(game.drop_nodes.keys() == [1],"Tylko monety bieżącego obszaru powinny tworzyć animacje.")
	check(game.enemy_nodes.keys() == [0],"Na powierzchni powinna powstać tylko postać szczura.")
	var rat: Node3D = game.enemy_nodes[0]
	var rat_plate = rat.get_meta("plate")
	game.camera.position.x = 160
	game.cave.present(game.camera,true)
	game.sync_drops(loot,true)
	check(game.drop_nodes.keys() == [2] and is_equal_approx(game.drop_nodes[2].position.y,0.26),"Starsza moneta ma od razu leżeć na ziemi.")
	check(not surface.visible and not surface.get_node("Body/Collider").disabled and game.cave.get_node("Wnetrze").visible,"Ukrycie powierzchni ma zachować kolizje i wnętrze.")
	game.sync_enemies(encounters)
	var boss: Node3D = game.enemy_nodes[1]
	var plate = boss.get_meta("plate")
	check(not rat.visible and not rat.player.can_process() and not rat_plate.is_processing(),"Po wejściu do jaskini szczur i jego pasek mają zostać uśpione.")
	check(plate.caption.text.ends_with("8 / 24 HP") and "głębia 2" in plate.caption.text,"Pasek ma pokazywać bieżącą głębię i zdrowie.")
	check(boss.get_node("Uderzenie").visible,"W jaskini musi pozostać widoczna zapowiedź uderzenia.")
	var raise_weapon := boss.get_node("Motion") as AnimationPlayer
	check(raise_weapon.current_animation == &"windup" and absf(raise_weapon.current_animation_length / raise_weapon.speed_scale - 1.0) < 0.02,"Zamach Dzwonnika trwa sekundę zgodnie z czasem ciosu serwera.")
	encounters[1].tier = 3
	game.sync_enemies(encounters)
	check("głębia 3" in plate.caption.text,"Zmiana głębi ma odświeżyć napis także przy tym samym zdrowiu.")
	game.camera.position.x = 0
	game.cave.present(game.camera,false)
	loot.erase(2)
	game.sync_drops(loot,false)
	check(game.drop_nodes.keys() == [1] and is_equal_approx(game.drop_nodes[1].position.y,0.26),"Moneta zachowuje położenie po ponownym wejściu.")
	check(surface.visible and not game.cave.get_node("Wnetrze").visible,"Powrót musi przywrócić powierzchnię.")
	encounters.pop_back()
	game.sync_enemies(encounters)
	await process_frame
	await process_frame
	check(rat.visible and rat.player.can_process() and rat.player.is_playing() and rat_plate.is_processing(),"Powrót na powierzchnię powinien wznowić animację szczura.")
	check(game.enemy_nodes.keys() == [0] and not is_instance_valid(plate),"Po zakończeniu starcia trzeba usunąć zbędny pasek.")
	game.clear_world_view()
	await process_frame
	await process_frame
	check(game.enemy_nodes.is_empty() and not is_instance_valid(rat) and not is_instance_valid(rat_plate),
		"Po wyjściu ze świata model i pasek zdrowia powinny zniknąć.")
	await check_streaming(game)
	game.queue_free()
	await process_frame
	for message in failures: push_error(message)
	if failures.is_empty(): print("Widoczność potworów i paski zdrowia: OK")
	quit(0 if failures.is_empty() else 1)

func check_streaming(game):
	var view = game.enemy_view
	game.camera.position = Vector3(0,1.65,0)
	game.camera.far = 120.0
	var packet := [
		{"kind":"skeleton","hp":7,"p":Vector2(0,-65),"motion":"idle"},
		{"kind":"zombie","hp":10,"p":Vector2(0,-35),"motion":"idle"},
		{"kind":"orc","hp":14,"p":Vector2(0,-5),"motion":"windup","facing":0.0}
	]
	view.sync_enemies(packet,game.camera,false,true)
	check(view.enemy_nodes.keys() == [2] and view.enemy_nodes[2].motion == &"windup",
		"Bliski ork od razu sygnalizuje cios, a dalekie modele czekają.")
	await process_frame
	check(view.enemy_nodes.keys() == [2,1],"W kolejnej klatce pojawia się tylko najbliższy z odległych modeli.")
	var zombie: Node3D = view.enemy_nodes[1]
	check(not zombie.get_meta("plate").is_processing(),"Odległy pasek zdrowia nie przelicza położenia.")
	packet[0].hp = 0
	packet[2].facing = 1.5
	packet[1].p = Vector2(0,-8)
	view.sync_enemies(packet,game.camera,true,true)
	view.update_facing(0.5)
	check(is_equal_approx(view.enemy_nodes[2].rotation.y,0.75),"Bliski ork obraca się płynnie do celu.")
	check(view.enemy_nodes[1] == zombie and zombie.get_meta("plate").is_processing() and zombie.get_node("Poscig").visible,
		"Powrót w zasięg uruchamia pasek i odświeża kręgi bez wymiany modelu.")
	await process_frame
	check(not view.enemy_nodes.has(0),"Martwy przeciwnik znika z kolejki.")
	packet[0].hp = 7
	view.sync_enemies(packet,game.camera,false,true)
	game.camera.position.x = 160
	view.sync_enemies(packet,game.camera,false,true)
	await process_frame
	check(not view.enemy_nodes.has(0) and not zombie.visible,"Zmiana strefy anuluje oczekujące modele.")
	game.camera.position.x = 0
	view.sync_enemies(packet,game.camera,false,true)
	view.clear()
	await process_frame
	check(view.enemy_nodes.is_empty() and not view.is_processing(),"Po opuszczeniu świata nie powstają kolejne modele.")
