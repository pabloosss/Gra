extends SceneTree

const MemoryPanel := preload("res://skull_memory_panel.gd")
const Style := preload("res://crypt_theme.gd")
const L := preload("res://language.gd")
var panel := MemoryPanel.new()
var box := VBoxContainer.new()
var profile := {}
var changes := []
var failures := PackedStringArray()

func _initialize(): run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func record(key: String, value: Variant):
	changes.append(key)
	match key:
		"forget": profile.notes.remove_at(value)
		"clear":
			profile.notes.clear()
			profile.history.clear()
			profile.nickname = ""
		_: profile[key] = value
	panel.present(profile)

func layout():
	for i in 4: await process_frame
	check(panel.size == box.size and panel.size == box.custom_minimum_size,"Panel resized the chat at %s" % box.custom_minimum_size)
	check(panel.page.size.x <= panel.scroll.size.x,"Horizontal overflow on tab %d" % panel._tab)
	for button in panel.find_children("*","Button",true,false):
		if not button.visible: continue
		check(button.size.x <= panel.size.x,"Button text wider than the panel")

func exercise(code: String, limit: Vector2):
	L.apply(code)
	box.custom_minimum_size = limit
	box.size = limit
	changes.clear()
	profile = {"enabled":true,"saved":true,"style":"normal","nickname":"Pablo","humor":true,
		"quiet":false,"notes":["Lubię łuki","W".repeat(200)],"history":[
			{"question":"A","reply":"B"},{"question":"[b]Literally[/b]","reply":"C".repeat(1200)}]}
	panel.show()
	panel.present(profile)
	await layout()
	check(changes.is_empty(),"Initialisation wrote preferences")
	var input: LineEdit = panel.page.find_children("*","LineEdit",true,false).front()
	input.text = "<Łucznik>"
	input.text_changed.emit(input.text)
	input.text_submitted.emit(input.text)
	check(changes.is_empty() and input.get_parent().get_child(1).disabled,"Refuse invalid names on Save and Enter")
	input.text = "  Łucznik  "
	input.text_submitted.emit(input.text)
	check(profile.nickname == "Łucznik","Nickname is trimmed and committed")
	input = panel.page.find_children("*","LineEdit",true,false).front()
	input.get_parent().get_child(2).pressed.emit()
	check(profile.nickname.is_empty(),"Nickname can be forgotten")
	panel.page.get_node("quiet").button_pressed = true
	panel.page.get_node("humor").button_pressed = false
	check(profile.quiet and not profile.humor,"Quiet and humour are independent")
	for row: HBoxContainer in panel.page.find_children("*","HBoxContainer",true,false):
		if row.get_child(0) is Button:
			row.get_child(2).pressed.emit()
			break
	check(profile.style == "detail","Detailed replies")
	panel.tabs.get_child(1).pressed.emit()
	await layout()
	panel.page.find_children("*","Button",true,false).front().pressed.emit()
	check(profile.notes.size() == 1 and profile.notes[0].begins_with("W"),"Remove only selected note")
	panel.tabs.get_child(2).pressed.emit()
	await layout()
	check(panel.page.get_child(1).text == "[b]Literally[/b]","Newest entry first, raw text")
	check(panel.scroll.get_v_scroll_bar().visible,"Long chat can scroll")
	panel.clear.pressed.emit()
	await layout()
	panel.page.get_child(-1).get_child(0).pressed.emit()
	check(not "clear" in changes and panel._tab == 2 and panel.clear.visible,"Cancellation preserves the tab")
	panel.tabs.get_child(0).pressed.emit()
	panel.page.get_node("enabled").button_pressed = false
	check(not profile.enabled and panel.tabs.get_child(1).disabled and panel.tabs.get_child(2).disabled,"Disabled profile is hidden")
	check(not panel._profile.has("history") and profile.history.size() == 2,"Pausing keeps data in storage only")
	panel.clear.pressed.emit()
	panel.page.get_child(-1).get_child(1).pressed.emit()
	check(changes.count("clear") == 1 and profile.history.is_empty(),"Confirm once to clear")
	profile.saved = false
	panel.present(profile)
	await layout()
	check(panel.page.get_child(0).get_theme_color("font_color") == Style.EMBER,"Failed writes are visible")
	panel.hide()
	check(panel._profile.is_empty() and panel.page.get_child_count() == 0,"No other character’s memories survive closing")

func run():
	root.size = Vector2i(530,430)
	box.theme = Style.new()
	root.add_child(box)
	box.add_child(panel)
	panel.changed.connect(record)
	for code in ["pl","en"]:
		for limit in [Vector2(320,170),Vector2(500,400)]:
			await exercise(code,limit)
	box.queue_free()
	await process_frame
	for error in failures: printerr(error)
	if failures.is_empty(): print("OK · Pamięć Kostka, ustawienia, notatki, historia i potwierdzenie PL/EN")
	quit(0 if failures.is_empty() else 1)
