extends ColorRect

signal logout_requested
signal resume_requested
signal preferences_changed
signal create_requested(character_name: String, cloak: int)
signal enter_requested(character_id: String)
const CLOAKS := ["Popielaty", "Karmazynowy", "Szmaragdowy", "Szafirowy"]
var signed_in := false
var roster: Array = []
var feedback: Label
var prefs := ConfigFile.new()
var page := VBoxContainer.new()
var lobby := VBoxContainer.new()
var heading := Label.new()
var in_session := false
var settings_open := false
const PATH := "user://settings.cfg"

func setup(account: LineEdit, address: LineEdit, status: Label, join: Callable):
	prefs.load(PATH)
	color = Color("#120f16df")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := PanelContainer.new()
	center.add_child(card)
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("#211b20")
	frame.border_color = Color("#856341")
	frame.set_border_width_all(2)
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		frame.set_content_margin(side, 20)
	card.add_theme_stylebox_override("panel", frame)
	var stack := VBoxContainer.new()
	card.add_child(stack)
	stack.custom_minimum_size.x = 330
	stack.add_theme_constant_override("separation", 8)
	stack.add_child(heading)
	heading.add_theme_font_size_override("font_size", 29)
	heading.modulate = Color("#edcd94")
	stack.add_child(HSeparator.new())
	stack.add_child(lobby)
	lobby.add_child(address)
	address.text = prefs.get_value("game", "address", "ws://localhost:9080")
	address.placeholder_text = "Adres wspólnego serwera"
	lobby.add_child(account)
	account.secret = true
	account.max_length = 48
	account.placeholder_text = "Klucz konta"
	var reveal := CheckButton.new()
	reveal.text = "Pokaż klucz konta"
	reveal.toggled.connect(func(on): account.secret = not on)
	lobby.add_child(reveal)
	action(lobby, "Zaloguj się", "join", join)
	stack.add_child(page)
	feedback = status
	stack.add_child(status)
	home()

func action(parent: Control, caption: String, icon_name: String, callback: Callable):
	var button := Button.new()
	button.text = caption
	button.icon = load("res://art/menu/%s.png" % icon_name)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.pressed.connect(callback)
	parent.add_child(button)

func clear_page():
	for item in page.get_children():
		page.remove_child(item)
		item.queue_free()

func home():
	clear_page()
	settings_open = false
	heading.text = "Krypta" if in_session else "Popielny Trakt"
	lobby.visible = not in_session and not signed_in
	if in_session:
		action(page, "Wróć do gry", "play", func(): resume_requested.emit())
	elif signed_in:
		heading.text = "Twoje postacie"
		if roster.is_empty():
			var empty := Label.new()
			empty.text = "Stwórz pierwszą postać, aby wejść do krypty."
			page.add_child(empty)
		for entry in roster:
			action(page, "%s  ·  %s" % [entry.name, CLOAKS[entry.cloak]], "play", enter_requested.emit.bind(entry.id))
		if roster.size() < 4:
			action(page, "Stwórz postać", "join", creator)
	action(page, "Ustawienia", "settings", settings)
	if signed_in:
		action(page, "Wyloguj", "back", func(): logout_requested.emit())
	action(page, "Wyjdź z gry", "exit", func(): get_tree().quit())

func creator():
	clear_page()
	feedback.text = ""
	heading.text = "Nowa postać"
	var edit := LineEdit.new()
	edit.placeholder_text = "Imię postaci (2–20 znaków)"
	edit.max_length = 20
	page.add_child(edit)
	var label := Label.new()
	label.text = "Kolor płaszcza"
	page.add_child(label)
	var colors := OptionButton.new()
	for color_name in CLOAKS: colors.add_item(color_name)
	page.add_child(colors)
	action(page, "Utwórz postać", "play", func(): create_requested.emit(edit.text, colors.selected))
	action(page, "Wstecz", "back", home)
	edit.grab_focus()

func settings():
	clear_page()
	lobby.hide()
	settings_open = true
	heading.text = "Ustawienia"
	slider("Głośność", "volume", 0, 100, 100)
	slider("Czułość myszy", "sensitivity", 25, 200, 100)
	slider("Pole widzenia", "fov", 55, 100, 75, "°")
	toggle("Pełny ekran", "fullscreen", false)
	toggle("Pokaż licznik FPS", "fps", true)
	action(page, "Wstecz", "back", home)

func save_value(key: String, value: Variant):
	prefs.set_value("game", key, value)
	prefs.save(PATH)
	preferences_changed.emit()

func slider(caption: String, key: String, low: int, high: int, initial: int, unit := "%"):
	var label := Label.new()
	var bar := HSlider.new()
	bar.min_value = low
	bar.max_value = high
	bar.value = prefs.get_value("game", key, initial)
	label.text = "%s   %d%s" % [caption, bar.value, unit]
	page.add_child(label)
	page.add_child(bar)
	bar.value_changed.connect(func(value):
		label.text = "%s   %d%s" % [caption, value, unit]
		save_value(key, value))

func toggle(caption: String, key: String, initial: bool):
	var box := CheckButton.new()
	box.text = caption
	box.button_pressed = prefs.get_value("game", key, initial)
	page.add_child(box)
	box.toggled.connect(func(value): save_value(key, value))
