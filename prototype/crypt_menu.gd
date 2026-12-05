extends ColorRect

signal heal_requested
const Expedition := preload("res://expedition.gd")
var expedition: Dictionary = Expedition.restore({})
var cave_size := 0
var cave_dialogue := false
const Quests := preload("res://quests.gd")
var quest_states := {}
var tracked_npc := ""
var journal_owner := ""
var story_stage := 0
var journal_open := false
var dialog_npc := ""
signal switch_requested
signal item_requested(item: String)
var vault_open := false
var vault_lists: Array[VBoxContainer] = []
var vault_snapshot := {}
var inventory_open := false
var character_stats: Label
var inventory_text: Label
signal logout_requested
signal resume_requested
signal preferences_changed
signal create_requested(character_name: String, model: int, oath: String)
signal enter_requested(character_id: String)
const Gear := preload("res://gear.gd")
const Journey := preload("res://journey.gd")
const People := preload("res://people.gd")
const CryptTheme := preload("res://crypt_theme.gd")
const Chart := preload("res://trakt_chart.gd")
var chart: Chart
var map_open := false
var map_world: Node3D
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
var backdrop := preload("res://login_backdrop.gd").new()
var placement := HBoxContainer.new()
var in_session := false
var training := false
var settings_open := false
const PATH := "user://settings.cfg"

var card := PanelContainer.new()
var frame := MarginContainer.new()
var front_columns: BoxContainer
var sign_in := VBoxContainer.new()
var connection := VBoxContainer.new()
var entry_button: Button
var server_field: LineEdit
var key_reveal := CheckButton.new()
var loading := ProgressBar.new()
var title_rule := TextureRect.new()

func setup(account: LineEdit, address: LineEdit, status: Label, join: Callable):
	prefs.load(PATH)
	theme = CryptTheme.new()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var scroll := ScrollContainer.new()
	scroll.follow_focus = true
	frame.add_child(scroll)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(column)
	column.add_child(placement)
	placement.add_child(card)
	var stack := VBoxContainer.new()
	card.add_child(stack)
	stack.custom_minimum_size.x = 295
	stack.add_theme_constant_override("separation",7)
	stack.add_child(heading)
	heading.add_theme_font_override("font",CryptTheme.heading_font())
	heading.modulate = CryptTheme.GOLD
	stack.add_child(title_rule)
	title_rule.texture = preload("res://art/ui/gothic/frames and bars/light_boundary_large.png")
	title_rule.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	title_rule.custom_minimum_size.y = 12
	title_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(lobby)
	lobby.add_child(sign_in)
	sign_in.add_theme_constant_override("separation",10)
	var chapter := Label.new()
	chapter.text = "Milczący dzwon"
	chapter.add_theme_font_override("font",CryptTheme.heading_font())
	chapter.add_theme_font_size_override("font_size",24)
	sign_in.add_child(chapter)
	caption(sign_in,"Za młynem milczy dzwonnica.\nObie drogi z osady prowadzą do kaplicy.")
	entry_button = action(sign_in,"Zaloguj się","play",join)
	CryptTheme.primary(entry_button)
	action(sign_in,"Serwer i klucz konta","settings",show_connection)
	lobby.add_child(connection)
	caption(connection,"Adres serwera")
	server_field = address
	connection.add_child(address)
	address.text = prefs.get_value("game","address","ws://localhost:9080")
	address.placeholder_text = "Adres wspólnego serwera"
	caption(connection,"Klucz konta")
	connection.add_child(account)
	account.secret = true
	account.max_length = 48
	account.placeholder_text = "Klucz konta"
	key_reveal.text = "Pokaż klucz konta"
	key_reveal.toggled.connect(func(on): account.secret = not on)
	connection.add_child(key_reveal)
	CryptTheme.primary(action(connection,"Połącz z serwerem","join",join))
	var practice := action(connection,"Trening lokalny","play",join.bind(true))
	practice.tooltip_text = "Osobny zapis postaci ze skrzynią wyposażenia i przywoływaniem potworów."
	action(connection,"Wróć","back",home)
	stack.add_child(page)
	loading.show_percentage = false
	loading.indeterminate = true
	loading.custom_minimum_size.y = 5
	loading.add_theme_stylebox_override("background",CryptTheme.surface(CryptTheme.INK,CryptTheme.INK,0))
	loading.add_theme_stylebox_override("fill",CryptTheme.surface(CryptTheme.GOLD,CryptTheme.GOLD,0))
	stack.add_child(loading)
	feedback = status
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.modulate = Color("#efce9e")
	stack.add_child(status)
	resized.connect(fit_front)
	fit_front()
	home()

func fit_front():
	var narrow := size.x < 620
	for side in ["margin_left","margin_right"]:
		frame.add_theme_constant_override(side,10 if narrow else 34)
	for side in ["margin_top","margin_bottom"]:
		frame.add_theme_constant_override(side,8)
	if is_instance_valid(front_columns):
		front_columns.vertical = narrow
		front_columns.add_theme_constant_override("separation",10 if narrow else 20)

func front_card(landing := false):
	backdrop.visible = not in_session
	placement.alignment = BoxContainer.ALIGNMENT_CENTER if in_session else BoxContainer.ALIGNMENT_BEGIN
	if in_session: card.remove_theme_stylebox_override("panel")
	else: card.add_theme_stylebox_override("panel",CryptTheme.front_panel(landing))
	heading.add_theme_font_size_override("font_size",46 if landing else 30)
	title_rule.visible = not in_session
	title_rule.modulate = Color("#bea17e")

func focus_when_shown(control: Control):
	if is_instance_valid(control) and control.is_visible_in_tree() and control.is_inside_tree():
		control.grab_focus()

func show_connection():
	front_card()
	settings_open = true
	sign_in.hide()
	page.hide()
	connection.show()
	heading.text = "Połączenie"
	feedback.text = ""
	server_field.grab_focus()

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
	cave_dialogue = false
	dialog_npc = ""
	journal_open = false
	vault_open = false
	vault_lists.clear()
	vault_snapshot.clear()
	map_open = false
	chart = null
	for item in page.get_children():
		page.remove_child(item)
		item.queue_free()

func show_loading(message: String):
	front_card()
	settings_open = false
	lobby.hide()
	page.hide()
	loading.show()
	heading.text = "Popielny Trakt"
	feedback.text = message
	color = CryptTheme.INK
	show()

func home():
	front_card(not in_session and not signed_in)
	loading.hide()
	front_columns = null
	key_reveal.button_pressed = false
	connection.hide()
	sign_in.show()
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
		action(page,"Mapa Traktu  [M]","join",open_map)
		action(page,"Dziennik zadań  [J]","join",open_journal)
		action(page, "Ekwipunek", "settings", inventory)
		action(page, "Statystyki i rozwój", "settings", inventory.bind(false,true))
		action(page, "Zmień postać", "back", func(): switch_requested.emit())
	elif signed_in:
		heading.text = "Postacie treningowe" if training else "Twoje postacie"
		if roster.is_empty():
			caption(page,"Nie masz jeszcze postaci na tym koncie.")
			focus_when_shown.call_deferred(action(page, "Stwórz pierwszą postać", "join", creator))
		else:
			character_selection()
	var footer := HFlowContainer.new()
	page.add_child(footer)
	action(footer, "Ustawienia", "settings", settings)
	if signed_in: action(footer,"Wyloguj","back",func(): logout_requested.emit())
	action(footer,"Wyjdź z gry","exit",func(): get_tree().quit())
	if not signed_in and not in_session:
		for button in footer.get_children(): button.flat = true
		focus_when_shown.call_deferred(entry_button)

func character_selection():
	front_columns = BoxContainer.new()
	page.add_child(front_columns)
	fit_front()
	var list := VBoxContainer.new()
	list.custom_minimum_size.x = 182
	front_columns.add_child(list)
	caption(list,"Bohaterowie   %d / 4" % roster.size())
	var detail := VBoxContainer.new()
	front_columns.add_child(detail)
	var portrait := preview(detail,224,145)
	var nameplate := Label.new()
	nameplate.clip_text = true
	nameplate.add_theme_font_override("font",CryptTheme.heading_font())
	nameplate.add_theme_font_size_override("font_size",22)
	nameplate.modulate = CryptTheme.GOLD
	detail.add_child(nameplate)
	var summary := Label.new()
	summary.custom_minimum_size.x = 250
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(summary)
	var enter := action(detail,"Wejdź na Trakt","play",func(): enter_requested.emit(selected_id))
	CryptTheme.primary(enter)
	var group := ButtonGroup.new()
	var chosen: Button
	for entry in roster:
		var button := Button.new()
		button.text = "%s\nPoziom %d" % [entry.name,Journey.level(entry.get("xp",0))]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.clip_text = true
		button.toggle_mode = true
		button.button_group = group
		list.add_child(button)
		button.pressed.connect(func():
			selected_id = entry.id
			var oath: String = entry.get("oath","spring")
			nameplate.text = entry.name
			nameplate.tooltip_text = entry.name
			summary.text = "%s   ·   %s\n%d/%d życia   ·   %d złota\n%s" % [
				Journey.OATHS[oath][0],Journey.progress(entry.get("xp",0)),
				entry.get("hp",5),entry.get("max_hp",5),entry.get("gold",0),Journey.QUEST[entry.get("chapel",0)]]
			portrait.call(People.index(entry))
			enter.tooltip_text = "Wejdź jako %s" % entry.name)
		if chosen == null or entry.id == selected_id: chosen = button
	chosen.button_pressed = true
	chosen.pressed.emit()
	focus_when_shown.call_deferred(chosen)
	if roster.size() < 4: action(list,"Nowa postać","join",creator)

func creator():
	clear_page()
	creating = true
	feedback.text = ""
	heading.text = "Nowa postać"
	front_columns = BoxContainer.new()
	page.add_child(front_columns)
	fit_front()
	var form := VBoxContainer.new()
	form.custom_minimum_size.x = 176
	front_columns.add_child(form)
	caption(form,"Imię postaci")
	var edit := LineEdit.new()
	edit.placeholder_text = "2–20 znaków"
	edit.max_length = 20
	form.add_child(edit)
	var body := choice(form,"Sylwetka",People.LABELS)
	var model := choice(form,"Model",["Męski","Żeński"])
	var variant := choice(form,"Wariant",["A","B","C"])
	var detail := VBoxContainer.new()
	front_columns.add_child(detail)
	var show_model := preview(detail,220,157)
	var index_for := func(): return body.selected * 6 + model.selected * 3 + variant.selected
	var update := func(_i): show_model.call(index_for.call())
	for picker in [body,model,variant]: picker.item_selected.connect(update)
	update.call(0)
	var oaths := Journey.OATHS.keys()
	var names := []
	for oath in oaths: names.append(Journey.OATHS[oath][0])
	var pledge := choice(detail,"Przysięga",names)
	var effect := Label.new()
	effect.custom_minimum_size.x = 220
	effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	effect.modulate = CryptTheme.GOLD
	effect.text = Journey.OATHS[oaths[0]][1]
	detail.add_child(effect)
	pledge.item_selected.connect(func(i): effect.text = Journey.OATHS[oaths[i]][1])
	var submit := action(detail,"Stwórz postać","play",func():
		create_requested.emit(edit.text.strip_edges(),index_for.call(),oaths[pledge.selected]))
	CryptTheme.primary(submit)
	submit.disabled = true
	edit.text_changed.connect(func(value): submit.disabled = value.strip_edges().length() < 2)
	action(form,"Wróć do listy","back",home)
	edit.grab_focus()

func choice(parent: Control, title: String, options: Array) -> OptionButton:
	caption(parent,title)
	var picker := OptionButton.new()
	for option in options: picker.add_item(option)
	parent.add_child(picker)
	return picker

func preview(parent: Control = page, width := 280, height := 145) -> Callable:
	var display := SubViewportContainer.new()
	display.custom_minimum_size = Vector2(width,height)
	display.stretch = true
	parent.add_child(display)
	var view := SubViewport.new()
	view.own_world_3d = true
	var studio := Environment.new()
	studio.background_mode = Environment.BG_COLOR
	studio.background_color = Color("#282124")
	studio.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	studio.ambient_light_color = Color("#ab9890")
	studio.ambient_light_energy = 0.55
	display.add_child(view)
	var camera := Camera3D.new()
	view.add_child(camera)
	camera.position = Vector3(0,0.86,3.8)
	camera.fov = 29
	camera.environment = studio
	var dais := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.63
	disc.bottom_radius = 0.71
	disc.height = 0.12
	disc.radial_segments = 12
	var bronze := StandardMaterial3D.new()
	bronze.albedo_color = Color("#7d6249")
	disc.material = bronze
	dais.mesh = disc
	dais.position.y = -0.07
	view.add_child(dais)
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
var sale_list: VBoxContainer
var sale_items := {}
var selling := false
var master_shop := false
var compared_loadout := []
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


func inventory(shop := false, stats := false, chest := false, sell := false, masters := false):
	master_shop = shop and not chest and not sell and masters
	compared_loadout.clear()
	selling = shop and not chest and sell
	sale_items.clear()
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
	heading.text = "Skrzynia treningowa" if chest_open else "Sklep" if shop else "Statystyki i rozwój" if stats_open else "Ekwipunek"
	character_stats = Label.new()
	page.add_child(character_stats)
	page.add_child(HSeparator.new())
	inventory_text = Label.new()
	page.add_child(inventory_text)
	if shop:
		if not chest_open:
			var actions := HBoxContainer.new()
			page.add_child(actions)
			action(actions,"Kup","join",inventory.bind(true)).disabled = not selling and not master_shop
			action(actions,"Mistrzowskie","join",inventory.bind(true,false,false,false,true)).disabled = master_shop
			action(actions,"Sprzedaj z plecaka","back",inventory.bind(true,false,false,true)).disabled = selling
		var goods := GridContainer.new()
		goods.columns = 2 if chest_open else 3
		goods.add_theme_constant_override("h_separation",24)
		goods.add_theme_constant_override("v_separation",6)
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(480,180)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.follow_focus = true
		page.add_child(scroll)
		if selling:
			sale_list = VBoxContainer.new()
			scroll.add_child(sale_list)
			goods.free()
			action(page,"Wróć do gry","back",func(): resume_requested.emit())
			return
		scroll.add_child(goods)
		caption(goods,"Przedmiot")
		if not chest_open: caption(goods,"Cena")
		caption(goods,"Odbiór" if chest_open else "Zakup")
		var products := Economy.STORE_ITEMS
		if chest_open: products = Economy.training_items
		elif master_shop: products = Gear.MASTERWORKS.keys()
		for key in products:
			var row := HBoxContainer.new()
			goods.add_child(row)
			var image := TextureRect.new()
			image.texture = Gear.texture(key)
			image.custom_minimum_size = Vector2(32,32)
			image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			row.add_child(image)
			caption(row,Gear.title(key))
			row.tooltip_text = Economy.item_tip(key)
			for child in row.get_children(): child.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if not chest_open: caption(goods,"%d złota" % Economy.PRICES[key])
			var button := Button.new()
			goods.add_child(button)
			button.custom_minimum_size.x = 130
			button.disabled = true
			button.text = "Odbierz" if chest_open else "Kup"
			button.tooltip_text = row.tooltip_text
			button.set_meta("offer_row",row)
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
	if not data is Dictionary: return false
	var slot := Gear.slot(data.get("item",""))
	return cells.has(slot) and cells[slot]._can_drop_data(Vector2.ZERO,data)

func portrait_drop(_position: Vector2, data: Variant):
	cells[Gear.slot(data.item)]._drop_data(Vector2.ZERO,data)

func add_offer(key: String, container: Control = null):
	var button := Button.new()
	button.disabled = true
	button.tooltip_text = Economy.DETAILS[key] + "\nCena rośnie po każdym zakupie tej statystyki."
	button.pressed.connect(func(): item_requested.emit("train/%s/%d" % [key,button.get_meta("price")]))
	(container if container else page).add_child(button)
	offers[key] = button

func update_inventory(p: Dictionary):
	if not inventory_open: return
	character_stats.text = "%s   ·   %s   ·   %d złota" % [p.name,Journey.progress(p.xp),p.gold]
	if shop_open:
		if selling:
			inventory_text.text = "Plecak jest pusty." if p.bag.is_empty() else "Wybierz przedmiot z plecaka, aby go sprzedać."
			if p.bag != sale_items:
				refresh_sales(p)
			return
		inventory_text.text = "Każda postać może odebrać po jednej sztuce." if chest_open else "Mikstury w plecaku: %d" % p.potions
		if master_shop:
			inventory_text.text = "Rozliczone próby głębi: %d. Zamówienia odblokowuje wypłata u Warty." % Economy.veteran_clears(p)
		var loadout := [p.head,p.legs,p.charm,p.ring,p.strength,p.spell_power,p.oath]
		if compared_loadout != loadout:
			compared_loadout = loadout
			for key in offers:
				var tip := Economy.compare_tip(p,key)
				offers[key].tooltip_text = tip
				offers[key].get_meta("offer_row").tooltip_text = tip
		for key in offers:
			var status := Economy.item_status(p,key,chest_open)
			offers[key].disabled = not status.is_empty()
			offers[key].text = status if not status.is_empty() else ("Odbierz" if chest_open else "Kup")
		return
	if stats_open:
		for key in offers:
			var price := Economy.training_price(p,key)
			var button: Button = offers[key]
			var gain := 2 if key in ["max_hp","max_mana"] else 1
			button.set_meta("price",price)
			button.text = "+%d   ·   %d złota" % [gain,price]
			button.disabled = p.hp <= 0 or p.gold < price
		for key in stat_values:
			var amount: int = 20 if key=="stamina" else p[key]
			stat_values[key].text = "%s   %d" % [Economy.NAMES[key],amount]
		inventory_text.text = "Przysięga: %s     Miecz %d     Kula ognia %d     Mikstura +%d HP" % [Journey.OATHS[p.oath][0],Economy.sword_damage(p),Economy.spell_damage(p),Economy.potion_heal(p)]
		return
	inventory_text.text = "Przeciągnij przedmiot na slot lub do plecaka. Miksturę wypij podwójnym kliknięciem."
	if last_model != p.model:
		last_model = p.model
		preview_model.call(last_model)
	for key in cells:
		var item := Bag.item_at(p,key)
		cells[key].wearer = p
		cells[key].show_item(item,p.potions if item=="potion" else 1)

func refresh_sales(p: Dictionary):
	sale_items = p.bag.duplicate()
	for row in sale_list.get_children():
		sale_list.remove_child(row)
		row.queue_free()
	for i in Bag.SIZE:
		var key := Bag.bag_key(i)
		var item := Bag.item_at(p,key)
		if item.is_empty(): continue
		var price := Economy.sell_price(item)
		var label := "%s    ·    %d złota" % [Gear.title(item),price]
		if price == 0: label = Gear.title(item) + "   ·   Relikwia osobista"
		var button := Button.new()
		button.text = label
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.tooltip_text = Economy.item_tip(item)
		button.modulate = Gear.COLORS[Gear.tier(item)]
		button.disabled = price == 0
		button.pressed.connect(func(): item_requested.emit("sell/%s/%s" % [key,item]))
		sale_list.add_child(button)

func open_map():
	clear_page()
	inventory_open = false
	settings_open = false
	map_open = true
	heading.text = "Mapa i dziennik"
	chart = Chart.new()
	page.add_child(chart)
	chart.setup(map_world)
	inventory_text = Label.new()
	inventory_text.custom_minimum_size.x = 510
	inventory_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(inventory_text)
	var buttons := HBoxContainer.new()
	page.add_child(buttons)
	var plan := Button.new()
	plan.toggle_mode = true
	plan.text = "Plan osady"
	buttons.add_child(plan)
	plan.toggled.connect(func(on):
		chart.town_plan = on
		heading.text = "Osada pod Dzwonnicą" if on else "Mapa i dziennik"
		chart.queue_redraw())
	action(buttons,"Zadania  [J]","join",open_journal)
	action(buttons,"Wróć do gry  [M]","back",func(): resume_requested.emit())

func update_map(p: Dictionary, angle: float):
	if not map_open: return
	chart.locate(p.p,angle,p.chapel)
	if tracked_npc == Expedition.TRACK:
		chart.target = map_world.get_node("Rynek/Strazniczka" if expedition.state == "ready" else "Jaskinia/Wejscie")
		inventory_text.text = Expedition.objective(expedition,cave_size,story_stage)
	elif tracked_npc.is_empty():
		chart.target = null
		inventory_text.text = "Milczący dzwon   ·   " + Journey.QUEST[p.chapel]
	else:
		var step := Quests.progress(quest_states,tracked_npc)
		chart.target = map_world.get_node(Quests.target_path(tracked_npc,step))
		inventory_text.text = Quests.JOBS[tracked_npc].title + "   ·   " + Quests.objective(tracked_npc,step)

func settings():
	front_card()
	clear_page()
	lobby.hide()
	settings_open = true
	heading.text = "Ustawienia"
	var volume := slider("Głośność", "volume", 0, 100, 100)
	slider("Czułość myszy", "sensitivity", 25, 200, 100)
	slider("Pole widzenia", "fov", 55, 100, 75, "°")
	toggle("Pełny ekran", "fullscreen", false)
	toggle("Pokaż licznik FPS", "fps", true)
	toggle("Kręgi wykrycia i pościgu potworów", "ranges", true)
	action(page, "Wstecz", "back", home)
	volume.grab_focus()

func save_value(key: String, value: Variant):
	prefs.set_value("game", key, value)
	prefs.save(PATH)
	preferences_changed.emit()

func slider(caption: String, key: String, low: int, high: int, initial: int, unit := "%") -> HSlider:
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
	return bar

func toggle(caption: String, key: String, initial: bool):
	var box := CheckButton.new()
	box.text = caption
	box.button_pressed = prefs.get_value("game", key, initial)
	page.add_child(box)
	box.toggled.connect(func(value): save_value(key, value))

func sync_quests(states: Dictionary, chapel: int, owner: String, contract := {}, total := 0):
	if contract.is_empty(): contract = Expedition.restore({})
	if owner == journal_owner and states == quest_states and chapel == story_stage and contract == expedition and total == cave_size: return
	if owner == journal_owner and expedition.state == "idle" and contract.state == "active": select_track(Expedition.TRACK)
	expedition = contract.duplicate(true)
	cave_size = total
	if owner != journal_owner:
		journal_owner = owner
		tracked_npc = prefs.get_value("journal",owner,"")
	else:
		for npc in states:
			if not quest_states.has(npc): select_track(npc)
	if tracked_npc == Expedition.TRACK:
		if expedition.state == "idle": select_track("")
	elif not tracked_npc.is_empty() and (not states.has(tracked_npc) or states[tracked_npc] > Quests.goal(tracked_npc)):
		select_track("")
	quest_states = states.duplicate()
	story_stage = chapel
	if cave_dialogue and not dialog_npc.is_empty(): open_expedition()
	elif not dialog_npc.is_empty(): open_dialogue(dialog_npc)
	elif journal_open: open_journal()

func select_track(npc: String):
	tracked_npc = npc
	prefs.set_value("journal",journal_owner,npc)
	prefs.save(PATH)

func track_button(entries: Control, npc: String):
	var button := action(entries,"Śledzone" if tracked_npc == npc else "Śledź na mapie","join",func():
		select_track(npc)
		open_journal())
	button.disabled = tracked_npc == npc

func quest_line(parent: Control, text: String, width: int, tint := Color.WHITE):
	var line := Label.new()
	line.text = text
	line.custom_minimum_size.x = width
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.modulate = tint
	parent.add_child(line)

func open_dialogue(npc: String):
	clear_page()
	inventory_open = false
	dialog_npc = npc
	var job: Dictionary = Quests.JOBS[npc]
	var stage := Quests.progress(quest_states,npc)
	var target := Quests.goal(npc)
	heading.text = job.name
	var conversation := HBoxContainer.new()
	conversation.add_theme_constant_override("separation",18)
	page.add_child(conversation)
	var portrait := preview(conversation,142)
	portrait.call(preload("res://town.gd").FOLK[npc])
	var speech := VBoxContainer.new()
	speech.add_theme_constant_override("separation",7)
	conversation.add_child(speech)
	quest_line(speech,job.title,385,CryptTheme.GOLD)
	var words: String = job.offer
	if stage == target: words = job.ready
	elif stage > target: words = job.thanks
	elif stage >= 0: words = job.reminder
	quest_line(speech,words,385)
	if stage >= 0 and stage < target: quest_line(speech,Quests.objective(npc,stage),385,CryptTheme.GOLD)
	if stage <= target: caption(page,"Nagroda · " + Quests.reward_text(npc))
	if stage < 0: action(page,"Przyjmij zadanie","join",func(): item_requested.emit("quest/accept/" + npc))
	elif stage == target: action(page,"Oddaj zadanie i odbierz nagrodę","join",func(): item_requested.emit("quest/claim/" + npc))
	match npc:
		"Kupiec": action(page,"Pokaż towary","play",inventory.bind(true))
		"Zielarka": action(page,"Poproś o leczenie","play",func():
			heal_requested.emit()
			resume_requested.emit())
		"Strazniczka":
			var topics := HBoxContainer.new()
			page.add_child(topics)
			var topic := "Jaskinia pod Traktem"
			if expedition.state == "ready": topic += " · odbierz zapłatę"
			action(topics,topic,"join",open_expedition)
			action(topics,"Zapytaj o dzwonnicę","play",func():
				clear_page()
				heading.text = "Warta przy bramie"
				quest_line(page,preload("res://town.gd").BRIEFING[story_stage],420)
				action(page,"Pokaż trasę","join",open_map)
				action(page,"Wróć do rozmowy","back",open_dialogue.bind(npc)))
	action(page,"Zakończ rozmowę","back",func(): resume_requested.emit())

func open_expedition():
	clear_page()
	inventory_open = false
	cave_dialogue = true
	dialog_npc = "Strazniczka"
	heading.text = "Warta przy bramie"
	var depth := Expedition.depth(expedition)
	var title := Expedition.TITLE if depth == 0 else "Próba głębi %d" % depth
	quest_line(page,title,420,CryptTheme.GOLD)
	var words := "Spod rozstajów słychać kroki. Zejdź do starego wyrobiska i obejdź każdą komorę. Wróć do mnie, kiedy ucichnie ostatnie echo."
	if depth > 0: words = "W kopalni poruszyło się kolejne gniazdo. Na tej głębi potwory są wytrzymalsze i uderzają mocniej. Rynek zapłaci za oczyszczenie komór."
	if depth >= 3: words = "W ostatniej komorze czeka Nadzorca Żyły. Gdy zacznie zamach, wyjdź poza ognisty krąg. Jego cios dosięgnie każdego, kto w nim zostanie."
	if expedition.state == "ready": words = "Pierwszy wóz już zjechał po rudę. Górnicy prosili, żebym ci podziękowała. Oto umówiona zapłata."
	quest_line(page,words,420)
	quest_line(page,Expedition.objective(expedition,cave_size,story_stage),420)
	caption(page,"Zapłata · " + Expedition.terms(expedition))
	if not expedition.prize.is_empty(): quest_line(page,Gear.title(expedition.prize),420,Gear.COLORS[2])
	var revision := str(expedition.clears)
	if expedition.state == "idle" and (depth == 0 or story_stage == 2):
		action(page,"Przyjmij wyprawę","join",func(): item_requested.emit("cave/accept/"+revision))
	elif expedition.state == "ready":
		action(page,"Odbierz zapłatę","join",func(): item_requested.emit("cave/claim/"+revision))
	var footer := HBoxContainer.new()
	page.add_child(footer)
	action(footer,"Inne sprawy","back",open_dialogue.bind("Strazniczka"))
	action(footer,"Zakończ rozmowę","back",func(): resume_requested.emit())

func open_journal():
	clear_page()
	inventory_open = false
	journal_open = true
	heading.text = "Dziennik zadań"
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(504,237)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var entries := VBoxContainer.new()
	entries.add_theme_constant_override("separation",7)
	scroll.add_child(entries)
	quest_line(entries,"Milczący dzwon · główna wyprawa",470,CryptTheme.GOLD)
	quest_line(entries,Journey.QUEST[story_stage],470)
	if (not quest_states.is_empty() or expedition.state != "idle") and story_stage < 2: track_button(entries,"")
	entries.add_child(HSeparator.new())
	quest_line(entries,Expedition.TITLE + (" · głębia %d" % Expedition.depth(expedition) if expedition.clears else ""),470,CryptTheme.GOLD)
	quest_line(entries,Expedition.objective(expedition,cave_size,story_stage),470)
	if expedition.state != "idle": track_button(entries,Expedition.TRACK)
	if quest_states.is_empty(): quest_line(entries,"Porozmawiaj z mieszkańcami osady, aby poznać ich sprawy.",470)
	for npc in Quests.JOBS:
		var stage := Quests.progress(quest_states,npc)
		if stage < 0: continue
		var job: Dictionary = Quests.JOBS[npc]
		entries.add_child(HSeparator.new())
		quest_line(entries,"%s · %s" % [job.title,job.name],470,CryptTheme.GOLD)
		quest_line(entries,Quests.objective(npc,stage),470)
		if stage <= Quests.goal(npc): track_button(entries,npc)
	var actions := HBoxContainer.new()
	page.add_child(actions)
	action(actions,"Mapa Traktu","join",open_map)
	action(actions,"Wróć do gry  [J]","back",func(): resume_requested.emit())

func open_vault():
	clear_page()
	inventory_open = false
	vault_open = true
	heading.text = "Schowek osobisty"
	caption(page,"Wybierz sprzęt, aby przenieść go między plecakiem a schowkiem.")
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation",16)
	page.add_child(columns)
	for title in ["Plecak","Schowek"]:
		var column := VBoxContainer.new()
		columns.add_child(column)
		caption(column,title)
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(260,175)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		column.add_child(scroll)
		var rows := VBoxContainer.new()
		scroll.add_child(rows)
		vault_lists.append(rows)
	action(page,"Zamknij","back",func(): resume_requested.emit())

func refresh_vault(p: Dictionary):
	if vault_snapshot.get("bag") == p.bag and vault_snapshot.get("vault") == p.vault: return
	vault_snapshot = {"bag":p.bag.duplicate(),"vault":p.vault.duplicate()}
	for rows in vault_lists:
		for row in rows.get_children():
			rows.remove_child(row)
			row.queue_free()
	for key in p.bag:
		if p.bag[key] != "potion": vault_row(vault_lists[0],key,p.bag[key],p.vault.size() >= Bag.SIZE)
	for item in p.vault:
		vault_row(vault_lists[1],"take",item,Bag.first_free(p.bag).is_empty())
	for rows in vault_lists:
		if rows.get_child_count() == 0: caption(rows,"Brak sprzętu")
	heading.text = "Schowek osobisty   %d / %d" % [p.vault.size(),Bag.SIZE]

func vault_row(rows: VBoxContainer, source: String, item: String, full: bool):
	var button := Button.new()
	button.text = Gear.title(item)
	button.custom_minimum_size.x = 238
	button.clip_text = true
	button.tooltip_text = ("Brak miejsca.\n" if full else "") + Economy.item_tip(item)
	button.disabled = full
	button.modulate = Gear.COLORS[Gear.tier(item)]
	button.pressed.connect(func(): item_requested.emit("vault/%s/%s" % [source,item]))
	rows.add_child(button)
