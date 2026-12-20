extends SceneTree

var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func _initialize(): run.call_deferred()

func run():
	var boot := preload("res://startup.tscn").instantiate()
	root.add_child(boot)
	current_scene = boot
	while current_scene == boot:
		await process_frame
		if is_instance_valid(boot) and boot.stage and boot.stage.text.begins_with("Błąd"):
			printerr(boot.stage.text)
			quit(1)
			return
	while not current_scene: await process_frame
	var game = current_scene
	await process_frame
	await process_frame
	var world = game.get_node("PopielnyTrakt")
	check(world.find_children("*","SubViewport",true,false).is_empty(),"Nie zwolniono podglądu świata.")
	if "--server" in OS.get_cmdline_user_args():
		check(game.server_only and not game.has_meta("startup_resources") and not game.sword and not game.battle_audio and not game.soundscape and not game.summon_view,
			"Serwer utworzył zasoby klienta.")
	else:
		check(game.panel.visible and root.disable_3d and world.surface_visible and not game.cave.get_node("Wnetrze").visible,
			"Podgląd zmienił widoczność świata lub menu.")
		check(game.enemy_nodes.is_empty() and game.shot_nodes.is_empty(),"Przeciwnicy lub pociski z podglądu trafili do gry.")
		check(game.summon_view.guards.is_empty() and not game.summon_view.get_child_count(),"Straż z podglądu nie może wejść do gry.")
		var paths := preload("res://startup.gd").combat_paths()
		for path in paths:
			check(ResourceLoader.has_cached(path),"Zwolniono zasób przed rozpoczęciem gry · " + path)
		check(game.battle_audio.streams.size() == game.battle_audio.clip_paths().size(),"Nieprzygotowane odgłosy walki.")
		for player in game.battle_audio.voices:
			check(not player.playing,"Przygotowanie efektów odtwarza dźwięk.")
		var rack = game.sword.prepared
		for id in game.WeaponData.MODELS:
			if id.is_empty(): continue
			check(rack.has(id) and not rack[id].is_visible_in_tree() and not rack[id].can_process(),
				"Nieprzygotowana lub aktywna broń · " + id)
		game.show_numbers = true
		for i in 20: game.show_damage(Vector3.ZERO,i)
		await create_timer(1.0).timeout
		check(game.idle_numbers.size() == 16,"Pula liczb obrażeń powinna mieć ograniczony rozmiar.")
		if not game.idle_numbers.is_empty():
			var reused: Label3D = game.idle_numbers.back()
			game.show_damage(Vector3.ONE,72)
			check(reused.visible and reused.modulate.a == 1.0 and reused.text == "72" and reused.position == Vector3.ONE,
				"Ponownie użyta liczba obrażeń ma nieprawidłowe położenie, tekst lub przezroczystość.")
		print("Przygotowano ",paths.size()," zasobów walki.")
	game.queue_free()
	await process_frame
	await process_frame
	for message in failures: printerr(message)
	quit(0 if failures.is_empty() else 1)
