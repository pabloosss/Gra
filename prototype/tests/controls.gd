extends SceneTree

const Controls := preload("res://controls.gd")
const Bindings := preload("res://bindings.gd")
const L := preload("res://language.gd")
const Style := preload("res://crypt_theme.gd")

# Reproduce the input order of crypt.gd and the menu without starting a server.
class Game extends Control:
	var keys: Array[Key] = []
	func _input(event: InputEvent):
		if event is InputEventKey and event.pressed: keys.append(event.keycode)

var game := Game.new()
var prefs := ConfigFile.new()
var errors := PackedStringArray()
var commits := 0

func _initialize(): run.call_deferred()

func check(ok: bool, message: String):
	if not ok: errors.append(message)

func press(key: Key):
	var event := InputEventKey.new()
	event.keycode = key
	for down in [true,false]:
		event.pressed = down
		root.push_input(event,true)

func click(button: Button):
	var motion := InputEventMouseMotion.new()
	motion.position = button.get_global_rect().get_center()
	root.push_input(motion,true)
	var event := InputEventMouseButton.new()
	event.position = motion.position
	event.button_index = MOUSE_BUTTON_LEFT
	for down in [true,false]:
		event.pressed = down
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		root.push_input(event,true)

func run():
	var legacy := ConfigFile.new()
	legacy.set_value("bindings","interact",KEY_K)
	legacy.set_value("bindings","skill",KEY_5)
	var migrated := Bindings.layout(legacy)
	check(migrated.interact == KEY_K and migrated.route != KEY_K,"Zachowaj własny klawisz K")
	check(migrated.skill == KEY_5 and migrated.skull != KEY_5,"Zachowaj własny klawisz 5")
	prefs.set_value("game","address","ws://localhost:9001")
	prefs.set_value("journal","hero","quest")
	root.add_child(game)
	game.theme = Style.new()
	for lang in ["pl","en"]:
		L.apply(lang)
		commits = 0
		game.keys.clear()
		var ui := Controls.new()
		game.add_child(ui)
		ui.setup(prefs,func(): commits += 1)
		ui.size = Vector2(640,225)
		for frame in 6: await process_frame
		check(ui.size == Vector2(640,225) and ui.buttons.size() == 12,"Rozmiar i liczba klawiszy")
		check(ui.restore.text == ("Domyślne klawisze" if lang == "pl" else "Reset keys"),"Język klawiatury")
		for action in Bindings.DEFAULTS:
			check(Controls.binding(prefs,action) == Bindings.DEFAULTS[action],"Domyślny klawisz " + action)
			check(ui.get_global_rect().encloses(ui.buttons[action].get_global_rect()),"Przycisk poza kartą " + action)
		click(ui.buttons.interact)
		for key in [KEY_5,KEY_K,KEY_Q,KEY_J,KEY_C,KEY_I,KEY_M,KEY_T,KEY_N,KEY_ENTER,KEY_TAB]:
			press(key)
			check(ui.pending == "interact" and commits == 0,"Zajęty lub zablokowany klawisz " + str(key))
		press(KEY_ESCAPE)
		check(ui.pending.is_empty() and commits == 0 and game.keys.is_empty(),"Esc anuluje przypisywanie bez zamknięcia ustawień")
		press(KEY_T)
		check(game.keys == [KEY_T],"Skróty działają po zakończeniu edycji")
		click(ui.buttons.sprint)
		press(KEY_SPACE)
		click(ui.buttons.forward)
		press(KEY_UP)
		click(ui.buttons.skill)
		press(KEY_F12)
		click(ui.buttons.interact)
		press(KEY_3)
		click(ui.buttons.potion)
		press(KEY_E)
		click(ui.buttons.route)
		press(KEY_G)
		check(L.t("[K] Szlak") == ("[G] Szlak" if lang == "pl" else "[G] Trail"),"Szlak i jego skrót")
		check(commits == 6 and game.keys == [KEY_T],"Jedna zmiana na przypisanie, bez przypadkowej akcji w grze")
		check(Bindings.active.sprint == KEY_SPACE and Bindings.active.forward == KEY_UP,"Sprint i ruch")
		check(L.t("[E] [3] [Q] [M]") == "[3] [F12] [E] [M]","Podpowiedzi po zamianie skrótów")
		var loaded := ConfigFile.new()
		check(loaded.parse(prefs.encode_to_text()) == OK and Bindings.layout(loaded) == Bindings.active,"Układ po ponownym wczytaniu")
		check(Controls.binding(loaded,"interact") == KEY_3,"Klawisz interakcji")
		click(ui.restore)
		check(commits == 7 and Bindings.active == Bindings.DEFAULTS and ui.restore.disabled,"Przywrócenie klawiszy")
		check(not prefs.has_section("bindings") and prefs.get_value("game","address") == "ws://localhost:9001" and
			prefs.get_value("journal","hero") == "quest","Przywrócenie klawiszy nie narusza danych postaci i połączenia")
		ui.free()
	prefs.set_value("bindings","forward",KEY_S)
	prefs.set_value("bindings","sprint",KEY_M)
	prefs.set_value("bindings","potion","error")
	prefs.set_value("bindings","left",KEY_UP)
	var repaired := Bindings.layout(prefs)
	check(repaired.forward == KEY_W and repaired.backward == KEY_S and repaired.sprint == KEY_SHIFT and
		repaired.potion == KEY_Q and repaired.left == KEY_UP,"Naprawa uszkodzonych wpisów bez utraty poprawnych ustawień")
	game.free()
	for error in errors: printerr(error)
	if errors.is_empty(): print("OK · Klawisze, konflikty, zapis, reset i podpowiedzi PL/EN")
	quit(0 if errors.is_empty() else 1)
