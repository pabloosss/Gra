extends SceneTree

const L := preload("res://language.gd")
const Talents := preload("res://talents.gd")
const Classes := preload("res://hero_classes.gd")

# Never overwrite the player's user://settings.cfg.
class TestMenu extends "res://crypt_menu.gd":
	var path := OS.get_temp_dir().path_join("trakt-%s.cfg" % Crypto.new().generate_random_bytes(8).hex_encode())
	func commit_preferences():
		prefs.save(path)
		mark_profile()
		preferences_changed.emit()

var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func _initialize(): run.call_deferred()

func talent_texts() -> PackedStringArray:
	var result := PackedStringArray()
	for id in Classes.IDS:
		var player := {"class_id":id}
		for tree in Talents.trees(player):
			for key in tree.slots:
				for rank in range(1,Talents.MAX_RANK+1):
					result.append(Talents.describe(player,key,rank))
	return result

func check_menu():
	var menu := TestMenu.new()
	root.add_child(menu)
	menu.setup(LineEdit.new(),LineEdit.new(),Label.new(),func(): pass)
	menu.prefs.clear()
	check(menu.prefs.language() == "pl","Domyślny język")
	menu.prefs.set_value("game","language","xx")
	check(menu.prefs.language() == "pl","Nieznany język")
	L.apply("pl")
	menu.languages.sync()
	var polish := talent_texts()
	menu.languages.get_node("EN").pressed.emit()
	check(L.english() and menu.entry_button.tr(menu.entry_button.text) == "Sign in","Język ekranu startowego")
	var english := talent_texts()
	check(english.size() == 540 and polish.size() == english.size(),"Brakujące rangi talentów")
	for i in mini(english.size(),polish.size()):
		check(not english[i].is_empty() and english[i] != polish[i],polish[i])
	var saved := menu.GameSettings.new()
	check(saved.load(menu.path) == OK and saved.language() == "en","Zapis języka")
	saved.reset_options()
	check(saved.language() == "en","Przywrócenie ustawień zmieniło język")
	for locale in ["en","pl"]:
		for tab in 5:
			menu.settings(tab)
			for frame in 5: await process_frame
			var rect := menu.card.get_global_rect().grow(1)
			for button: BaseButton in menu.page.find_children("*","BaseButton",true,false):
				if button.is_visible_in_tree():
					check(rect.encloses(button.get_global_rect()),"%s %d · %s" % [locale,tab,button.text])
		menu.settings(3)
		if locale == "en":
			menu.header.get_node("Language/PL").pressed.emit()
			check(menu.current_tab == 3 and menu.heading.text == "Ustawienia","Zmiana języka zamknęła zakładkę")
			check(saved.load(menu.path) == OK and saved.language() == "pl","Zapis po powrocie do polskiego")
	# Replace the current page before its deferred focus request runs.
	menu.show_guide()
	menu.settings(4)
	await process_frame
	await process_frame
	var focus := root.gui_get_focus_owner()
	check(focus != null and menu.page.is_ancestor_of(focus),"Fokus po szybkiej zmianie ekranu")
	menu.apply_profile("Niskie")
	check(menu.profiles.get_child(0).button_pressed,"Wybór profilu")
	menu.home()
	check(menu.entry_button.tr(menu.entry_button.text) == "Zaloguj się" and talent_texts() == polish,"Powrót do polskiego")
	DirAccess.remove_absolute(menu.path)
	menu.queue_free()
	await process_frame

func check_client():
	var game = preload("res://crypt.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	var prefs: ConfigFile = game.panel.prefs
	prefs.clear()
	var options := {"toggle_sprint":true,"invert_y":true,"hit_stop":false,"quest_tracker":false,
		"reticle":1,"reticle_size":150,"hit_marker":false,"world_volume":25,
		"limit":120,"background_fps":30,"mute_background":true}
	for key in options: prefs.set_value("game",key,options[key])
	game.apply_settings(false)
	game.update_mute(true)
	check(game.toggle_sprint and game.y_sign < 0 and not game.hit_stop,"Ustawienia walki")
	check(game.aim.shape == 1 and game.aim.radius == 9.0 and not game.aim.highlight,"Celownik")
	check(not game.hud.show_tracker and Engine.max_fps == 120,"Interfejs i limit FPS")
	check(not AudioServer.is_bus_mute(0) and is_equal_approx(game.battle_audio.world_db,-4.0+linear_to_db(0.25)),"Głośność świata")
	game.panel.in_session = true
	game.panel.hide()
	game.alive = true
	var event := InputEventKey.new()
	event.keycode = L.Bindings.active.sprint
	event.pressed = true
	game._input(event)
	check(game.sprint_latched,"Sprint po naciśnięciu")
	game.update_mute(false)
	check(not game.sprint_latched and AudioServer.is_bus_mute(0) and Engine.max_fps == 30,"Przejście do tła")
	game.update_mute(true)
	check(not AudioServer.is_bus_mute(0) and Engine.max_fps == 120,"Powrót do gry")
	game.queue_free()
	await process_frame

func run():
	root.size = Vector2i(1920,1080)
	await check_menu()
	await check_client()
	for error in failures: printerr(error)
	if failures.is_empty(): print("PL / EN · 540 rang, menu, zapis, celownik, ruch i dźwięk OK")
	quit(0 if failures.is_empty() else 1)
