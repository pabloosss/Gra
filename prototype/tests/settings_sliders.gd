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
	var menu := TestMenu.new()
	root.add_child(menu)
	menu.setup(LineEdit.new(),LineEdit.new(),Label.new(),func(): pass)
	menu.prefs.clear()
	menu.preferences_changed.connect(func(): updates += 1)
	var keys := ["distance","volume","effects","sensitivity","fov"]
	var index := 0
	for tab in 3:
		menu.settings(tab)
		for bar: HSlider in menu.page.find_children("*","HSlider",true,false):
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
	if menu.prefs.option("distance") != 180 or menu.prefs.option("volume") != 100 or menu.prefs.option("fov") != 75:
		printerr("Reset nie przywrócił domyślnych wartości.")
		quit(1)
		return
	if (menu.prefs.get_value("game", "address") != "ws://localhost:9001"
			or menu.prefs.get_value("game", "last_character") != "hero"
			or menu.prefs.get_value("journal", "hero") != "quest"):
		printerr("Reset naruszył dane gracza.")
		quit(1)
		return
	menu.queue_free()
	await process_frame
	print("Sprawdzono suwaki: ",index)
	quit(0 if index == keys.size() else 1)
