extends SceneTree

# Exercise real controls without overwriting the player's configuration.
class TestMenu extends "res://crypt_menu.gd":
	var saves := 0
	func commit_preferences():
		saves += 1
		preferences_changed.emit()

var updates := 0

func _initialize():
	run.call_deferred()

func run():
	root.size = Vector2i(1920,1080)
	var menu := TestMenu.new()
	root.add_child(menu)
	menu.setup(LineEdit.new(),LineEdit.new(),Label.new(),func(): pass)
	menu.prefs.clear()
	var desktop := Vector2i(2560,1400)
	var laptop := Vector2i(1366,728)
	if (menu.prefs.option("resolution") != 1920
			or not menu.prefs.fullscreen_for(Vector2i(1920,1040))
			or menu.prefs.fullscreen_for(desktop)
			or menu.GameSettings.fitted_size(1920,desktop) != Vector2i(1920,1080)):
		printerr("Nieprawidłowy domyślny tryb Full HD.")
		quit(1)
		return
	menu.prefs.set_value("game","resolution",1280)
	var fitted := menu.GameSettings.fitted_size(1280,laptop)
	if (menu.prefs.fullscreen_for(laptop) or fitted.x > laptop.x or fitted.y > laptop.y
			or absf(float(fitted.x) / fitted.y - 16.0 / 9.0) > 0.01):
		printerr("Zapisane ustawienia okna powinny mieścić się na małym ekranie.")
		quit(1)
		return
	menu.prefs.reset_options()
	menu.preferences_changed.connect(func(): updates += 1)
	var keys := ["distance","volume","music","effects","world_volume","skull_volume","sensitivity","fov","reticle_size"]
	var index := 0
	for tab in 5:
		menu.settings(tab)
		for bar: HSlider in menu.page.find_children("*","HSlider",true,false):
			if index >= keys.size() or bar.name != keys[index]:
				printerr("Nieoczekiwany suwak ",bar.name)
				quit(1)
				return
			var before := menu.saves
			var previous := updates
			bar.drag_started.emit()
			bar.value = bar.min_value + 1
			bar.value = bar.min_value + 2
			var ok := updates == previous + 2 and menu.saves == before
			bar.drag_ended.emit(true)
			ok = ok and menu.saves == before + 1
			bar.value = bar.min_value + 3
			if not ok or menu.saves != before + 2 or menu.prefs.get_value("game",keys[index]) != bar.value:
				printerr("Błąd ustawienia ",keys[index])
				quit(1)
				return
			index += 1
	menu.prefs.set_value("game", "address", "ws://localhost:9001")
	menu.prefs.set_value("game", "last_character", "hero")
	menu.prefs.set_value("journal", "hero", "quest")
	var volume: float = menu.prefs.option("volume")
	menu.apply_profile("Niskie")
	if menu.prefs.option("distance") != 45 or menu.prefs.option("shadows") != 0 or menu.prefs.option("volume") != volume:
		printerr("Profil grafiki powinien zmieniać tylko opcje obrazu.")
		quit(1)
		return
	menu.prefs.reset_options()
	if (menu.prefs.option("distance") != 180 or menu.prefs.option("volume") != 100
			or menu.prefs.option("music") != 55 or menu.prefs.option("skull_volume") != 55 or menu.prefs.option("fov") != 75):
		printerr("Reset nie przywrócił domyślnych wartości.")
		quit(1)
		return
	if (menu.prefs.get_value("game", "address") != "ws://localhost:9001"
			or menu.prefs.get_value("game", "last_character") != "hero"
			or menu.prefs.get_value("journal", "hero") != "quest"):
		printerr("Reset naruszył dane gracza.")
		quit(1)
		return
	menu.settings(1)
	var preview := menu.page.find_child("WhisperPreview",true,false) as Button
	var voice := menu.page.find_child("skull_volume",true,false) as HSlider
	preview.pressed.emit()
	if not menu.sample.playing or not is_equal_approx(menu.sample.volume_db,linear_to_db(0.55)):
		printerr("Odsłuch nie uwzględnia głośności szeptu.")
		quit(1)
		return
	voice.value = 0
	preview.pressed.emit()
	if menu.sample.playing or menu.prefs.option("effects") != 100 or menu.prefs.option("world_volume") != 100:
		printerr("Wyciszenie szeptu ma dotyczyć tylko Kostka.")
		quit(1)
		return
	for session in [false,true]:
		menu.in_session = session
		menu.home()
		# Exercise same-height tabs consecutively without a window resize
		# masking a missing layout invalidation.
		for scale in [0.8,1.0,1.2]:
			root.content_scale_factor = scale
			for tab in 5:
				menu.settings(tab)
				for frame in 6: await process_frame
				var bounds := menu.card.get_global_rect()
				if not root.get_visible_rect().grow(-7).encloses(bounds):
					printerr("Panel ustawień poza ekranem ",session," / ",tab," / ",scale," ",bounds)
					quit(1)
					return
				for button: BaseButton in menu.page.find_children("*","BaseButton",true,false):
					if not bounds.encloses(button.get_global_rect()):
						printerr("Przycisk poza panelem ",button.text)
						quit(1)
						return
	menu.queue_free()
	await process_frame
	print("Sprawdzono suwaki: ",index)
	quit(0 if index == keys.size() else 1)
