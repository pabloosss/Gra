extends ColorRect

signal switch_requested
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
const CryptTheme := preload("res://crypt_theme.gd")
var selected_id := ""
var creating := false
var stats_open := false
var stat_values := {}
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
	theme = CryptTheme.new()
	color = Color("#120f16df")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var backdrop := preload("res://login_backdrop.gd").new()
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lobby.visibility_changed.connect(func(): backdrop.visible = lobby.visible)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := PanelContainer.new()
	center.add_child(card)
	var stack := VBoxContainer.new()
	card.add_child(stack)
	stack.custom_minimum_size.x = 400
	stack.add_theme_constant_override("separation", 8)
	stack.add_child(heading)
	heading.add_theme_font_size_override("font_size", 29)
	heading.modulate = CryptTheme.GOLD
	stack.add_child(HSeparator.new())
	stack.add_child(lobby)
	caption(lobby,"Serwer")
	lobby.add_child(address)
	address.text = prefs.get_value("game", "address", "ws://localhost:9080")
	address.placeholder_text = "Adres wspólnego serwera"
	caption(lobby,"Klucz konta")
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

func action(parent: Control, caption: String, icon_name: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.icon = load("res://art/menu/%s.png" % icon_name)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func clear_page():
	for item in page.get_children():
		page.remove_child(item)
		item.queue_free()

func show_loading(message: String):
	lobby.hide()
	page.hide()
	heading.text = "Popielny Trakt"
	feedback.text = message
	color = CryptTheme.INK
	show()

func home():
	page.show()
	color = Color("#120f16df")
	creating = false
	stats_open = false
	inventory_open = false
	clear_page()
	settings_open = false
	heading.text = "Popielny Trakt"
	lobby.visible = not in_session and not signed_in
	if in_session:
		action(page, "Wróć do gry", "play", func(): resume_requested.emit())
		action(page, "Ekwipunek", "settings", inventory)
		action(page, "Statystyki i rozwój", "settings", inventory.bind(false,true))
		action(page, "Zmień postać", "back", func(): switch_requested.emit())
	elif signed_in:
		heading.text = "Twoje postacie"
		if roster.is_empty():
			caption(page,"Nie masz jeszcze postaci na tym koncie.")
			action(page, "Stwórz pierwszą postać", "join", creator)
		else:
			character_selection()
	var footer := HBoxContainer.new()
	page.add_child(footer)
	action(footer, "Ustawienia", "settings", settings)
	if signed_in: action(footer, "Wyloguj", "back", func(): logout_requested.emit())
	action(footer, "Wyjdź z gry", "exit", func(): get_tree().quit())

func character_selection():
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation",24)
	page.add_child(columns)
	var list := VBoxContainer.new()
	list.custom_minimum_size.x = 225
	columns.add_child(list)
	caption(list,"Bohaterowie   %d / 4" % roster.size())
	var detail := VBoxContainer.new()
	columns.add_child(detail)
	var portrait := preview(detail,235)
	var summary := Label.new()
	detail.add_child(summary)
	var enter := action(detail,"Wejdź na Trakt","play",func(): enter_requested.emit(selected_id))
	var group := ButtonGroup.new()
	var chosen: Button
	for entry in roster:
		var button := Button.new()
		button.text = entry.name
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.toggle_mode = true
		button.button_group = group
		list.add_child(button)
		button.pressed.connect(func():
			selected_id = entry.id
			summary.text = "%s   ·   %d/%d HP   ·   %d złota" % [entry.name,entry.get("hp",5),entry.get("max_hp",5),entry.get("gold",0)]
			portrait.call(People.index(entry))
			enter.tooltip_text = "Wejdź jako %s" % entry.name)
		if chosen == null or entry.id == selected_id: chosen = button
	chosen.button_pressed = true
	chosen.pressed.emit()
	if roster.size() < 4: action(list,"Nowa postać","join",creator)

func creator():
	clear_page()
	creating = true
	feedback.text = ""
	heading.text = "Nowa postać"
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation",24)
	page.add_child(columns)
	var form := VBoxContainer.new()
	form.custom_minimum_size.x = 195
	columns.add_child(form)
	caption(form,"Imię postaci")
	var edit := LineEdit.new()
	edit.placeholder_text = "2–20 znaków"
	edit.max_length = 20
	form.add_child(edit)
	var body := choice(form,"Sylwetka",People.LABELS)
	var model := choice(form,"Model",["Męski","Żeński"])
	var variant := choice(form,"Wariant",["A","B","C"])
	var detail := VBoxContainer.new()
	columns.add_child(detail)
	var show_model := preview(detail,245)
	var index_for := func(): return body.selected * 6 + model.selected * 3 + variant.selected
	var update := func(_i): show_model.call(index_for.call())
	for picker in [body,model,variant]: picker.item_selected.connect(update)
	update.call(0)
	var submit := action(detail, "Stwórz postać", "play", func(): create_requested.emit(edit.text.strip_edges(),index_for.call()))
	submit.disabled = true
	edit.text_changed.connect(func(value): submit.disabled = value.strip_edges().length() < 2)
	action(detail, "Wróć do listy", "back", home)
	edit.grab_focus()

func choice(parent: Control, title: String, options: Array) -> OptionButton:
	caption(parent,title)
	var picker := OptionButton.new()
	for option in options: picker.add_item(option)
	parent.add_child(picker)
	return picker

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
var chest_open := false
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


func inventory(shop := false, stats := false, chest := false):
	chest_open = chest and shop
	stats_open = stats and not shop
	stat_values.clear()
	shop_open = shop
	cells.clear()
	last_model = -1
	offers.clear()
	clear_page()
	inventory_open = true
	settings_open = false
	lobby.hide()
	heading.text = "Skrzynia osady" if chest_open else "Sklep" if shop else "Statystyki i rozwój" if stats_open else "Ekwipunek"
	character_stats = Label.new()
	page.add_child(character_stats)
	page.add_child(HSeparator.new())
	inventory_text = Label.new()
	page.add_child(inventory_text)
	if shop:
		var goods := GridContainer.new()
		goods.columns = 2 if chest_open else 3
		goods.add_theme_constant_override("h_separation",24)
		goods.add_theme_constant_override("v_separation",6)
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(480,240)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.follow_focus = true
		page.add_child(scroll)
		scroll.add_child(goods)
		caption(goods,"Przedmiot")
		if not chest_open: caption(goods,"Cena")
		caption(goods,"Odbiór" if chest_open else "Zakup")
		for key in Economy.STORE_ITEMS:
			var row := HBoxContainer.new()
			goods.add_child(row)
			var image := TextureRect.new()
			image.texture = load("res://art/shop/%s.png" % key)
			image.custom_minimum_size = Vector2(32,32)
			image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			row.add_child(image)
			caption(row,Economy.LABELS[key])
			row.tooltip_text = Economy.item_tip(key)
			for child in row.get_children(): child.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if not chest_open: caption(goods,"%d złota" % Economy.PRICES[key])
			var button := Button.new()
			goods.add_child(button)
			button.custom_minimum_size.x = 130
			button.disabled = true
			button.text = "Odbierz" if chest_open else "Kup"
			button.tooltip_text = row.tooltip_text
			button.pressed.connect(func(): item_requested.emit(("take/" if chest_open else "buy/") + key))
			offers[key] = button
		action(page,"Postać i ekwipunek","back",inventory.bind(false))
		action(page,"Wróć do gry","back",func(): resume_requested.emit())
		return
	var tabs := HBoxContainer.new()
	page.add_child(tabs)
	var bag_tab := action(tabs,"Ekwipunek  [I]","join",inventory.bind(false,false))
	var stats_tab := action(tabs,"Statystyki  [C]","settings",inventory.bind(false,true))
	bag_tab.disabled = not stats_open
	stats_tab.disabled = stats_open
	if stats_open:
		var table := GridContainer.new()
		table.columns = 3
		table.add_theme_constant_override("h_separation",15)
		table.add_theme_constant_override("v_separation",7)
		page.add_child(table)
		for key in Economy.ATTRIBUTES + ["stamina"]:
			var value := Label.new()
			table.add_child(value)
			stat_values[key] = value
			caption(table,Economy.DETAILS[key])
			if key == "stamina": caption(table,"—")
			else: add_offer(key,table)
		action(page, "Wróć do gry", "back", func(): resume_requested.emit())
		return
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
	var gain := 2 if key in ["max_hp","max_mana"] else 1
	button.text = "+%d   ·   %d złota" % [gain,Economy.PRICES[key]]
	button.tooltip_text = Economy.DETAILS[key]
	button.pressed.connect(func(): item_requested.emit("buy/" + key))
	(container if container else page).add_child(button)
	offers[key] = button

func update_inventory(p: Dictionary):
	if not inventory_open: return
	character_stats.text = "%s     ·     %d złota" % [p.name,p.gold]
	if shop_open:
		inventory_text.text = "Każda postać może odebrać po jednej sztuce." if chest_open else "Mikstury w plecaku: %d" % p.potions
		for key in offers:
			var status := Economy.item_status(p,key,chest_open)
			offers[key].disabled = not status.is_empty()
			offers[key].text = status if not status.is_empty() else ("Odbierz" if chest_open else "Kup")
		return
	if stats_open:
		for key in offers: offers[key].disabled = not Economy.available(p,key)
		for key in stat_values:
			var amount: int = 20 if key=="stamina" else p[key]
			stat_values[key].text = "%s   %d" % [Economy.NAMES[key],amount]
		inventory_text.text = "Obrażenia z wyposażeniem    ·    Miecz %d    ·    Kula ognia %d" % [Economy.sword_damage(p),Economy.spell_damage(p)]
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
