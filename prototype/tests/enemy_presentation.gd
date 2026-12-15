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
	var rat: AnimatedSprite3D = game.enemy_nodes[0]
	var rat_plate = rat.get_meta("plate")
	game.camera.position.x = 160
	game.cave.present(game.camera,true)
	game.sync_drops(loot,true)
	check(game.drop_nodes.keys() == [2] and is_equal_approx(game.drop_nodes[2].position.y,0.26),"Starsza moneta ma od razu leżeć na ziemi.")
	check(not surface.visible and not surface.get_node("Body/Collider").disabled and game.cave.get_node("Wnetrze").visible,"Ukrycie powierzchni ma zachować kolizje i wnętrze.")
	game.sync_enemies(encounters)
	var boss: Node3D = game.enemy_nodes[1]
	var plate = boss.get_meta("plate")
	check(not rat.visible and not rat.is_playing() and not rat_plate.is_processing(),"Po wejściu do jaskini szczur i jego pasek mają zostać uśpione.")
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
	check(rat.visible and rat.is_playing() and rat_plate.is_processing(),"Powrót na powierzchnię powinien wznowić animację szczura.")
	check(game.enemy_nodes.keys() == [0] and not is_instance_valid(plate),"Po zakończeniu starcia trzeba usunąć zbędny pasek.")
	game.clear_world_view()
	await process_frame
	await process_frame
	check(game.enemy_nodes.is_empty() and not is_instance_valid(rat) and not is_instance_valid(rat_plate),
		"Po wyjściu ze świata model i pasek zdrowia powinny zniknąć.")
	game.queue_free()
	await process_frame
	for message in failures: push_error(message)
	if failures.is_empty(): print("Widoczność potworów i paski zdrowia: OK")
	quit(0 if failures.is_empty() else 1)
