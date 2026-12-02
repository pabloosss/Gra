extends ColorRect

signal item_requested(item: String)
var inventory_open := false
var character_stats: Label
var inventory_text: Label
signal logout_requested
signal resume_requested
signal preferences_changed
signal create_requested(character_name: String, model: int)
signal enter_requested(character_id: String)
const People := preload("res://people.gd")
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
	return button

func clear_page():
	for item in page.get_children():
		page.remove_child(item)
		item.queue_free()

func home():
	inventory_open = false
	clear_page()
	settings_open = false
	heading.text = "Krypta" if in_session else "Popielny Trakt"
	lobby.visible = not in_session and not signed_in
	if in_session:
		action(page, "Wróć do gry", "play", func(): resume_requested.emit())
		action(page, "Postać i ekwipunek", "settings", inventory)
	elif signed_in:
		heading.text = "Twoje postacie"
		if roster.is_empty():
			var empty := Label.new()
			empty.text = "Stwórz pierwszą postać, aby wejść do krypty."
			page.add_child(empty)
		else:
			var chooser := OptionButton.new()
			for entry in roster:
				chooser.add_item(entry.name)
			page.add_child(chooser)
			var show_model := preview()
			var update := func(i: int): show_model.call(People.index(roster[i]))
			chooser.item_selected.connect(update)
			update.call(0)
			action(page, "Wejdź do krypty", "play", func(): enter_requested.emit(roster[chooser.selected].id))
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
	label.text = "Sylwetka · model · wariant"
	page.add_child(label)
	var models := OptionButton.new()
	for i in People.COUNT: models.add_item(People.caption(i))
	page.add_child(models)
	var show_model := preview()
	models.item_selected.connect(show_model)
	show_model.call(0)
	action(page, "Utwórz postać", "play", func(): create_requested.emit(edit.text, models.selected))
	action(page, "Wstecz", "back", home)
	edit.grab_focus()

func preview(parent: Control = page, width := 280) -> Callable:
	var display := SubViewportContainer.new()
	display.custom_minimum_size = Vector2(width, 145)
	display.stretch = true
	parent.add_child(display)
	var view := SubViewport.new()
	view.own_world_3d = true
	display.add_child(view)
	var camera := Camera3D.new()
	view.add_child(camera)
	camera.position = Vector3(0,0.86,3.8)
	camera.fov = 29
	var light := DirectionalLight3D.new()
	view.add_child(light)
	light.rotation_degrees = Vector3(-30,25,0)
	var pivot := Node3D.new()
	view.add_child(pivot)
	display.gui_input.connect(func(event):
		if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			pivot.rotate_y(event.relative.x * 0.018))
	display.tooltip_text = "Przeciągnij, aby obrócić postać"
	return func(i: int):
		pivot.set_meta("selection", i)
		while not People.ready_to_show(i):
			await get_tree().process_frame
			if not is_instance_valid(pivot) or not pivot.is_inside_tree() or pivot.get_meta("selection") != i: return
		for child in pivot.get_children():
			pivot.remove_child(child)
			child.queue_free()
		pivot.add_child(People.spawn(i))

const Economy := preload("res://economy.gd")
var offers := {}
var shop_open := false
const Bag := preload("res://backpack.gd")
const Cell := preload("res://item_cell.gd")
var cells := {}
var preview_model: Callable
var last_model := -1

func add_cell(parent: Control, key: String):
	var cell := Cell.new()
	cell.setup(key)
	parent.add_child(cell)
	cell.moved.connect(func(source,target,item,displaced):
		item_requested.emit("move/%s/%s/%s/%s" % [source,target,item,displaced]))
	cell.consumed.connect(func(): item_requested.emit("potion"))
	cells[key] = cell

func caption(parent: Control, value: String):
	var label := Label.new()
	label.text = value
	parent.add_child(label)


func inventory(shop := false):
	shop_open = shop
	cells.clear()
	last_model = -1
	offers.clear()
	clear_page()
	inventory_open = true
	settings_open = false
	lobby.hide()
	heading.text = "Sklep" if shop else "Ekwipunek"
	character_stats = Label.new()
	page.add_child(character_stats)
	page.add_child(HSeparator.new())
	inventory_text = Label.new()
	page.add_child(inventory_text)
	if shop:
		for key in Economy.STORE_ITEMS: add_offer(key)
		action(page,"Postać i ekwipunek","back",inventory.bind(false))
		action(page,"Wróć do gry","back",func(): resume_requested.emit())
		return
	var upgrades := HBoxContainer.new()
	page.add_child(upgrades)
	for key in ["strength","max_hp","max_mana"]: add_offer(key,upgrades)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation",14)
	page.add_child(columns)
	var portrait := VBoxContainer.new()
	columns.add_child(portrait)
	caption(portrait,"Postać")
	preview_model = preview(portrait,135)
	var portrait_area: Control = portrait.get_child(-1)
	portrait_area.set_drag_forwarding(Callable(),portrait_accepts,portrait_drop)
	var gear := VBoxContainer.new()
	columns.add_child(gear)
	caption(gear,"Założone")
	for key in Bag.NAMES:
		var row := HBoxContainer.new()
		gear.add_child(row)
		add_cell(row,key)
		caption(row,Bag.NAMES[key])
	var storage := VBoxContainer.new()
	columns.add_child(storage)
	caption(storage,"Plecak")
	var grid := GridContainer.new()
	grid.columns = 4
	storage.add_child(grid)
	for i in Bag.SIZE: add_cell(grid,Bag.bag_key(i))
	action(page, "Wróć do gry", "back", func(): resume_requested.emit())

func portrait_accepts(_position: Vector2, data: Variant) -> bool:
	if not data is Dictionary or not Bag.SLOTS.has(data.get("item","")): return false
	var slot: String = Bag.SLOTS[data.item]
	return cells.has(slot) and cells[slot]._can_drop_data(Vector2.ZERO,data)

func portrait_drop(_position: Vector2, data: Variant):
	cells[Bag.SLOTS[data.item]]._drop_data(Vector2.ZERO,data)

func add_offer(key: String, container: Control = null):
	var button := Button.new()
	if key in Economy.STORE_ITEMS:
		button.icon = load("res://art/shop/%s.png" % key)
	button.text = "%s · %d zł." % [Economy.LABELS[key],Economy.PRICES[key]]
	button.pressed.connect(func(): item_requested.emit("buy/" + key))
	(container if container else page).add_child(button)
	offers[key] = button

func update_inventory(p: Dictionary):
	if not inventory_open: return
	character_stats.text = "%s    •    Złoto: %d\nSiła %d    •    HP %d/%d    •    Mana %d/%d" % [p.name,p.gold,p.strength,p.hp,p.max_hp,p.mana,p.max_mana]
	for key in offers: offers[key].disabled = not Economy.available(p,key)
	if shop_open:
		inventory_text.text = "Mikstury: %d    •    Posiadane przedmioty: %d" % [p.potions,p.owned.size()]
		return
	inventory_text.text = "Przeciągnij przedmiot na slot lub do plecaka. Miksturę wypij podwójnym kliknięciem."
	if last_model != p.model:
		last_model = p.model
		preview_model.call(last_model)
	for key in cells:
		var item := Bag.item_at(p,key)
		cells[key].show_item(item,p.potions if item=="potion" else 1)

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
