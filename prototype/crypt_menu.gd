extends ColorRect

signal heal_requested
const Expedition := preload("res://expedition.gd")
var expedition: Dictionary = Expedition.restore({})
var cave_size := 0
var dialogue_topic := ""
const Quests := preload("res://quests.gd")
var quest_states := {}
var tracked_npc := ""
var journal_owner := ""
var story_stage := 0
var story_accepted := false
var journal_entries := {}
var journal_open := false
var dialog_npc := ""
signal arena_requested
signal switch_requested
signal item_requested(item: String)
signal waypoint_requested(source: String, destination: String)
var waypoint_source := ""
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
signal appearance_requested(character_id: String, model: int)
signal delete_requested(character_id: String)
signal enter_requested(character_id: String)
const Gear := preload("res://gear.gd")
const Journey := preload("res://journey.gd")
const People := preload("res://people.gd")
const CryptTheme := preload("res://crypt_theme.gd")
const Chart := preload("res://trakt_chart.gd")
const Town := preload("res://town.gd")
var chart: Chart
var map_open := false
var map_world: Node3D
var selected_id := ""
var confirming_id := ""
var deleting_id := ""
var creating := false
var stats_open := false
var stat_values := {}
var signed_in := false
var roster: Array = []
var feedback: Label
const GameSettings := preload("res://game_settings.gd")
var prefs := GameSettings.new()
var page := VBoxContainer.new()
var lobby := VBoxContainer.new()
var heading := Label.new()
var backdrop := preload("res://login_backdrop.gd").new()
var placement := HBoxContainer.new()
var in_session := false
var training := false
var settings_open := false
const PATH := GameSettings.PATH

var card := PanelContainer.new()
var frame := MarginContainer.new()
var front_columns: BoxContainer
var session_actions: GridContainer
var sign_in := VBoxContainer.new()
var connection := VBoxContainer.new()
var entry_button: Button
var server_caption := Label.new()
var bag_capacity: Label
var equipment_summary: Label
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
	card.draw.connect(func():
		if in_session:
			var end := heading.global_position.y - card.global_position.y + heading.size.y + 2.0
			CryptTheme.draw_session_header(card,end))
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
	chapter.add_theme_font_size_override("font_size",21)
	chapter.modulate = CryptTheme.GOLD
	sign_in.add_child(chapter)
	caption(sign_in,"Za młynem milczy dzwonnica.\nObie drogi z osady prowadzą do kaplicy.")
	server_caption.modulate = CryptTheme.MUTED
	server_caption.add_theme_font_size_override("font_size",13)
	server_caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sign_in.add_child(server_caption)
	entry_button = action(sign_in,"Zaloguj się","play",join)
	CryptTheme.primary(entry_button)
	entry_button.custom_minimum_size.y = 48
	arena_button(sign_in)
	action(sign_in,"Serwer i klucz konta","settings",show_connection)
	lobby.add_child(connection)
	caption(connection,"Adres serwera")
	server_field = address
	connection.add_child(address)
	address.text = prefs.get_value("game","address","ws://localhost:9080")
	address.placeholder_text = "Adres wspólnego serwera"
	caption(connection,"Klucz konta")
	connection.add_child(account)
	address.text_submitted.connect(func(_value): join.call())
	account.text_submitted.connect(func(_value): join.call())
	account.secret = true
	account.max_length = 48
	account.placeholder_text = "Klucz konta"
	key_reveal.text = "Pokaż klucz konta"
	key_reveal.toggled.connect(func(on): account.secret = not on)
	connection.add_child(key_reveal)
	CryptTheme.primary(action(connection,"Połącz z serwerem","join",join))
	arena_button(connection)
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
	fit_map()
	var narrow := size.x < 620
	for side in ["margin_left","margin_right"]:
		frame.add_theme_constant_override(side,10 if narrow else 34)
	for side in ["margin_top","margin_bottom"]:
		frame.add_theme_constant_override(side,8)
	if is_instance_valid(session_actions): session_actions.columns = 1 if size.x < 480 else 2
	if is_instance_valid(equipment_columns):
		equipment_columns.columns = 1 if size.x < 510 else 2 if size.x < 735 else 3
		equipment_columns.custom_minimum_size.x = 0 if narrow else minf(640,size.x - 100)
	if is_instance_valid(front_columns):
		front_columns.vertical = narrow
		front_columns.add_theme_constant_override("separation",10 if narrow else 20)

func front_card(landing := false):
	backdrop.visible = not in_session
	feedback.visible = not in_session
	placement.alignment = BoxContainer.ALIGNMENT_CENTER if in_session else BoxContainer.ALIGNMENT_BEGIN
	if in_session: card.add_theme_stylebox_override("panel",CryptTheme.session_panel())
	else: card.add_theme_stylebox_override("panel",CryptTheme.front_panel(landing))
	heading.add_theme_font_size_override("font_size",46 if landing else 26 if in_session else 30)
	card.queue_redraw()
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

const ACTION_ICONS := {
	"play":preload("res://art/menu/play.png"),
	"join":preload("res://art/menu/join.png"),
	"back":preload("res://art/menu/back.png"),
	"settings":preload("res://art/menu/settings.png"),
	"exit":preload("res://art/menu/exit.png"),
	"map":preload("res://art/ui/gothic/24px/24px_pocketwatch.png"),
	"journal":preload("res://art/ui/gothic/24px/24px_inkwell_and_quill.png"),
	"bag":preload("res://art/ui/gothic/24px/24px_satchel.png"),
	"stats":preload("res://art/ui/gothic/24px/24px_potion.png")
}

func action(parent: Control, caption: String, icon_name: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.icon = ACTION_ICONS[icon_name]
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func arena_button(parent: Control):
	var button := action(parent,"Arena testowa","join",func(): arena_requested.emit())
	button.tooltip_text = "Otwórz lokalną arenę z osobnymi postaciami treningowymi."

func clear_page():
	if in_session: feedback.hide()
	waypoint_source = ""
	confirming_id = ""
	dialogue_topic = ""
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
	deleting_id = ""
	front_card(not in_session and not signed_in)
	loading.hide()
	front_columns = null
	key_reveal.button_pressed = false
	connection.hide()
	sign_in.show()
	page.show()
	color = Color("#100e1499") if in_session else Color("#120f16df")
	creating = false
	stats_open = false
	inventory_open = false
	clear_page()
	settings_open = false
	heading.text = "Popielny Trakt"
	lobby.visible = not in_session and not signed_in
	if in_session:
		var resume := action(page,"Wróć do gry","play",func(): resume_requested.emit())
		CryptTheme.primary(resume)
		focus_when_shown.call_deferred(resume)
		session_actions = GridContainer.new()
		session_actions.columns = 1 if size.x < 480 else 2
		session_actions.add_theme_constant_override("h_separation",6)
		session_actions.add_theme_constant_override("v_separation",6)
		page.add_child(session_actions)
		if not training: arena_button(session_actions)
		action(session_actions,"Mapa Traktu  [M]","map",open_map)
		action(session_actions,"Dziennik zadań  [J]","journal",open_journal)
		action(session_actions,"Ekwipunek  [I]","bag",inventory)
		action(session_actions,"Statystyki i rozwój  [C]","stats",inventory.bind(false,true))
		for control: Button in session_actions.get_children():
			control.custom_minimum_size.y = 42
		page.add_child(HSeparator.new())
		action(page,"Zmień postać","back",func(): switch_requested.emit())
	elif signed_in:
		heading.text = "Postacie treningowe" if training else "Twoje postacie"
		if roster.is_empty():
			if not training: arena_button(page)
			selected_id = ""
			caption(page,"Nie masz jeszcze postaci na tym koncie.")
			focus_when_shown.call_deferred(action(page, "Stwórz pierwszą postać", "join", creator))
		else:
			character_selection()
	var footer := HFlowContainer.new()
	page.add_child(footer)
	action(footer, "Ustawienia", "settings", settings)
	if signed_in: action(footer,"Wyloguj","back",func(): logout_requested.emit())
	action(footer,"Wyjdź z gry","exit",func(): get_tree().quit())
	if in_session or not signed_in:
		for button in footer.get_children(): button.flat = true
	if not signed_in and not in_session:
		var host := server_field.text.strip_edges().get_slice("://",1).get_slice("/",0).get_slice("?",0)
		host = host.get_slice("@",host.get_slice_count("@")-1)
		server_caption.text = "Świat lokalny" if host in ["localhost:9080","127.0.0.1:9080"] else "Serwer  ·  " + host
		focus_when_shown.call_deferred(entry_button)

func character_selection():
	front_columns = BoxContainer.new()
	page.add_child(front_columns)
	fit_front()
	var list := VBoxContainer.new()
	list.custom_minimum_size.x = 182
	front_columns.add_child(list)
	caption(list,"Bohaterowie   %d / 4" % roster.size())
	if not training: arena_button(list)
	var detail := VBoxContainer.new()
	var dossier := PanelContainer.new()
	dossier.add_theme_stylebox_override("panel",CryptTheme.surface(Color("#211c1e"),CryptTheme.BORDER,12))
	front_columns.add_child(dossier)
	dossier.add_child(detail)
	detail.custom_minimum_size.x = 244
	detail.add_theme_constant_override("separation",6)
	var nameplate := Label.new()
	nameplate.clip_text = true
	nameplate.add_theme_font_override("font",CryptTheme.heading_font())
	nameplate.add_theme_font_size_override("font_size",22)
	nameplate.modulate = CryptTheme.GOLD
	detail.add_child(nameplate)
	var identity := Label.new()
	identity.modulate = CryptTheme.MUTED
	detail.add_child(identity)
	identity.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var portrait := preview(detail,244,155)
	var oath_effect := Label.new()
	oath_effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	oath_effect.modulate = CryptTheme.GOLD
	oath_effect.add_theme_font_size_override("font_size",13)
	detail.add_child(oath_effect)
	var rank := Label.new()
	rank.modulate = CryptTheme.GOLD
	detail.add_child(rank)
	var experience := ProgressBar.new()
	experience.custom_minimum_size.y = 5
	experience.show_percentage = false
	experience.add_theme_stylebox_override("background",CryptTheme.surface(CryptTheme.INK,CryptTheme.BORDER,0))
	experience.add_theme_stylebox_override("fill",CryptTheme.surface(CryptTheme.GOLD,CryptTheme.GOLD,0))
	detail.add_child(experience)
	var vitals := Label.new()
	detail.add_child(vitals)
	detail.add_child(HSeparator.new())
	var summary := Label.new()
	summary.modulate = CryptTheme.MUTED
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(summary)
	var enter := action(detail,"Wejdź na arenę" if training else "Wejdź na Trakt","play",func(): enter_requested.emit(selected_id))
	CryptTheme.primary(enter)
	var group := ButtonGroup.new()
	var chosen: Button
	for entry in roster:
		var button := Button.new()
		button.text = "%s\nPoz. %d  ·  %s" % [entry.name,Journey.level(entry.get("xp",0)),People.caption(People.index(entry))]
		button.tooltip_text = button.text
		button.custom_minimum_size.y = 48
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
			var xp := int(entry.get("xp",0))
			var level := Journey.level(xp)
			identity.text = "%s  ·  Przysięga: %s" % [People.caption(People.index(entry)),Journey.OATHS[oath][0]]
			oath_effect.text = Journey.OATHS[oath][1]
			rank.text = Journey.progress(xp)
			experience.min_value = Journey.THRESHOLDS[level - 1]
			experience.max_value = Journey.THRESHOLDS[level] if level < Journey.THRESHOLDS.size() else experience.min_value + 1
			experience.value = xp if level < Journey.THRESHOLDS.size() else experience.max_value
			vitals.text = "Życie  %d / %d     ·     Złoto  %d" % [entry.get("hp",5),entry.get("max_hp",5),entry.get("gold",0)]
			if entry.get("story_accepted",false):
				summary.text = Journey.QUEST[entry.chapel]
			elif entry.get("chapel",0) == 2:
				summary.text = "Dzwon znów rozbrzmiewa nad Traktem."
			else:
				summary.text = "Osada pod Dzwonnicą · szukaj mieszkańców ze złotym wykrzyknikiem."
			portrait.call(People.index(entry))
			enter.tooltip_text = "Wejdź jako %s" % entry.name)
		if chosen == null or entry.id == selected_id: chosen = button
	chosen.button_pressed = true
	chosen.pressed.emit()
	focus_when_shown.call_deferred(chosen)
	action(list,"Zmień wygląd","settings",edit_appearance)
	if roster.size() < 4: action(list,"Nowa postać","join",creator)
	var remove := action(list,"Usuń postać","exit",confirm_deletion)
	remove.flat = true
	remove.modulate = CryptTheme.EMBER

func confirm_deletion():
	if not signed_in or in_session or not deleting_id.is_empty(): return
	for entry in roster:
		if entry.id != selected_id: continue
		clear_page()
		confirming_id = entry.id
		creating = true
		feedback.text = ""
		heading.text = "Usunąć postać?"
		var hero := Label.new()
		hero.text = entry.name
		hero.add_theme_font_override("font",CryptTheme.heading_font())
		hero.add_theme_font_size_override("font_size",24)
		hero.modulate = CryptTheme.GOLD
		page.add_child(hero)
		caption(page,"Poziom %d   ·   %s" % [Journey.level(entry.get("xp",0)),People.caption(People.index(entry))])
		var warning := Label.new()
		warning.custom_minimum_size.x = minf(385,maxf(size.x-80,220))
		warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		warning.text = "Trwale usuniesz tę postać wraz ze złotem, postępem zadań i wszystkimi przedmiotami, także w schowku."
		page.add_child(warning)
		var buttons := HFlowContainer.new()
		page.add_child(buttons)
		var cancel := action(buttons,"Anuluj","back",home)
		var remove := action(buttons,"Usuń na stałe","exit",submit_deletion.bind(entry.id))
		remove.modulate = CryptTheme.EMBER
		focus_when_shown(cancel)
		return

func submit_deletion(character_id: String):
	if character_id.is_empty() or not signed_in or in_session or confirming_id != character_id or selected_id != character_id: return
	confirming_id = ""
	deleting_id = character_id
	creating = false
	show_loading("Usuwanie postaci…")
	delete_requested.emit(character_id)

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
	var look := hero_picker(form)
	var detail := VBoxContainer.new()
	front_columns.add_child(detail)
	bind_hero_preview(look,detail)
	var oaths := Journey.OATHS.keys()
	var names := []
	for oath in oaths: names.append(Journey.OATHS[oath][0])
	var pledge := choice(form,"Przysięga",names)
	var effect := Label.new()
	effect.custom_minimum_size.x = 220
	effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	effect.modulate = CryptTheme.GOLD
	effect.text = Journey.OATHS[oaths[0]][1]
	form.add_child(effect)
	pledge.item_selected.connect(func(i): effect.text = Journey.OATHS[oaths[i]][1])
	var submit := action(detail,"Stwórz postać","play",func():
		create_requested.emit(edit.text.strip_edges(),look.get_selected_id(),oaths[pledge.selected]))
	CryptTheme.primary(submit)
	submit.disabled = true
	edit.text_changed.connect(func(value): submit.disabled = value.strip_edges().length() < 2)
	action(form,"Wróć do listy","back",home)
	edit.grab_focus()

func hero_picker(parent: Control, entry := {}) -> OptionButton:
	caption(parent,"Wygląd bohatera")
	var picker := OptionButton.new()
	picker.fit_to_longest_item = false
	picker.custom_minimum_size.x = 194
	for i in People.HERO_NAMES.size():
		picker.add_item(People.HERO_NAMES[i],People.FIRST_HERO + i)
	if not entry.is_empty():
		var original := int(entry.get("model",entry.get("cloak",0)))
		if original >= 0 and original < People.FIRST_HERO:
			picker.add_item("Pierwotny · " + People.caption(original),original)
		picker.select(picker.get_item_index(People.index(entry)))
	parent.add_child(picker)
	return picker

func bind_hero_preview(picker: OptionButton, detail: Control):
	var show_model := preview(detail,250,176)
	picker.item_selected.connect(func(_i): show_model.call(picker.get_selected_id()))
	show_model.call(picker.get_selected_id())

func edit_appearance():
	for entry in roster:
		if entry.id != selected_id: continue
		clear_page()
		creating = true
		feedback.text = ""
		heading.text = "Wygląd postaci"
		caption(page,entry.name + "   ·   " + Journey.OATHS[entry.get("oath","spring")][0])
		front_columns = BoxContainer.new()
		page.add_child(front_columns)
		fit_front()
		var form := VBoxContainer.new()
		front_columns.add_child(form)
		var look := hero_picker(form,entry)
		var detail := VBoxContainer.new()
		front_columns.add_child(detail)
		bind_hero_preview(look,detail)
		var current := People.index(entry)
		var save := action(form,"Zapisz wygląd","play",func():
			appearance_requested.emit(entry.id,look.get_selected_id()))
		CryptTheme.primary(save)
		save.disabled = true
		look.item_selected.connect(func(_i): save.disabled = look.get_selected_id() == current)
		action(form,"Wróć do listy","back",home)
		focus_when_shown.call_deferred(look)
		return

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
	light.light_color = Color("#ffdfbc")
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20,-145,0)
	rim.light_color = Color("#afc3df")
	rim.light_energy = 0.65
	view.add_child(rim)
	var pivot := Node3D.new()
	view.add_child(pivot)
	display.gui_input.connect(func(event):
		if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			pivot.rotate_y(event.relative.x * 0.018))
	display.tooltip_text = "Przeciągnij, aby obrócić postać"
	return func(i: int, weapon: Variant = null, offhand := ""):
		pivot.set_meta("preview_weapon",str(weapon) if weapon != null else "")
		pivot.set_meta("preview_offhand",offhand)
		pivot.set_meta("show_weapon",weapon != null)
		if pivot.get_meta("selection",-1) == i:
			if pivot.get_child_count() and pivot.get_child(0).get_meta("preview_id",-1) == i:
				People.set_weapon(pivot.get_child(0),pivot.get_meta("preview_weapon"),pivot.get_meta("show_weapon"),offhand)
			return
		pivot.set_meta("selection", i)
		while not People.ready_to_show(i):
			await get_tree().process_frame
			if not is_instance_valid(pivot) or not pivot.is_inside_tree() or pivot.get_meta("selection") != i: return
		for child in pivot.get_children():
			pivot.remove_child(child)
			child.queue_free()
		var actor := People.spawn(i)
		actor.set_meta("preview_id",i)
		pivot.add_child(actor)
		if pivot.get_meta("show_weapon"):
			People.set_weapon(actor,pivot.get_meta("preview_weapon"),true,pivot.get_meta("preview_offhand"))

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
const Inspector := preload("res://item_inspector.gd")
var cells := {}
var equipment_columns: GridContainer
var preview_model: Callable
var last_model := -1
var last_weapon := ""
var last_offhand := ""
var bag_hint_until := 0

func add_cell(parent: Control, key: String):
	var cell := Cell.new()
	cell.setup(key)
	parent.add_child(cell)
	cell.moved.connect(func(source,target,item,displaced):
		item_requested.emit("move/%s/%s/%s/%s" % [source,target,item,displaced]))
	cell.consumed.connect(func(): item_requested.emit("potion"))
	cell.bag_full.connect(func(): bag_hint_until = Time.get_ticks_msec() + 2500)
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
	bag_hint_until = 0
	last_model = -1
	offers.clear()
	clear_page()
	inventory_open = true
	settings_open = false
	lobby.hide()
	heading.text = "Skrzynia treningowa" if chest_open else "Sklep" if shop else "Statystyki i rozwój" if stats_open else "Ekwipunek"
	character_stats = Label.new()
	character_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(character_stats)
	page.add_child(HSeparator.new())
	inventory_text = Label.new()
	inventory_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
		scroll.custom_minimum_size = Vector2(480,clampf(get_viewport_rect().size.y-328,160,320))
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.follow_focus = true
		if selling:
			page.add_child(scroll)
			sale_list = VBoxContainer.new()
			scroll.add_child(sale_list)
			goods.free()
			action(page,"Wróć do gry","back",func(): resume_requested.emit())
			return
		if not master_shop:
			var filters := HBoxContainer.new()
			page.add_child(filters)
			caption(filters,"Kategoria")
			var picker := OptionButton.new()
			picker.add_item("Wszystkie")
			var groups := Economy.CATEGORIES.values() + ["Pozostałe"]
			if chest_open: groups.append("Rytowane")
			for group in groups: picker.add_item(group)
			filters.add_child(picker)
			picker.item_selected.connect(func(i: int):
				var group := picker.get_item_text(i)
				for key in offers:
					var shown := i == 0 or Economy.category(key) == group
					var btn: Button = offers[key]
					btn.visible = shown
					btn.get_meta("offer_row").visible = shown
					if btn.has_meta("price_label"): btn.get_meta("price_label").visible = shown
				scroll.scroll_vertical = 0)
		page.add_child(scroll)
		scroll.add_child(goods)
		caption(goods,"Przedmiot")
		if not chest_open: caption(goods,"Cena")
		caption(goods,"Odbiór" if chest_open else "Zakup")
		var products := Economy.STORE_ITEMS
		if chest_open: products = Economy.training_items
		elif master_shop: products = Gear.MASTERWORKS.keys()
		for key in products:
			var row := Inspector.Product.new(key)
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
			var button := Inspector.Offer.new(key)
			if not chest_open:
				var price_label := Inspector.Product.new(key)
				goods.add_child(price_label)
				caption(price_label,"%d złota" % Economy.PRICES[key])
				price_label.tooltip_text = row.tooltip_text
				button.set_meta("price_label",price_label)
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
			var description := Label.new()
			description.text = Economy.DETAILS[key]
			description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			description.custom_minimum_size.x = clampf(size.x - 450,195,350)
			table.add_child(description)
			if key == "stamina": caption(table,"—")
			else: add_offer(key,table)
		action(page, "Wróć do gry", "back", func(): resume_requested.emit())
		return
	equipment_columns = GridContainer.new()
	equipment_columns.add_theme_constant_override("h_separation",14)
	equipment_columns.add_theme_constant_override("v_separation",8)
	page.add_child(equipment_columns)
	fit_front()
	var portrait := equipment_panel("Postać")
	preview_model = preview(portrait,135)
	var portrait_area: Control = portrait.get_child(-1)
	portrait_area.set_drag_forwarding(Callable(),portrait_accepts,portrait_drop)
	equipment_summary = Label.new()
	equipment_summary.modulate = CryptTheme.MUTED
	portrait.add_child(equipment_summary)
	var gear := equipment_panel("Założone")
	var worn := GridContainer.new()
	worn.columns = 3
	worn.add_theme_constant_override("h_separation",6)
	worn.add_theme_constant_override("v_separation",10)
	gear.add_child(worn)
	for key in Bag.NAMES:
		var slot := VBoxContainer.new()
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		worn.add_child(slot)
		add_cell(slot,key)
		var title := Label.new()
		title.text = Bag.NAMES[key]
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_font_size_override("font_size",12)
		title.modulate = CryptTheme.MUTED
		slot.add_child(title)
	var storage := equipment_panel("Plecak")
	bag_capacity = storage.get_child(0)
	var grid := GridContainer.new()
	grid.columns = 4
	storage.add_child(grid)
	for i in Bag.SIZE: add_cell(grid,Bag.bag_key(i))
	action(page, "Wróć do gry", "back", func(): resume_requested.emit())

func equipment_panel(title: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel",CryptTheme.surface(CryptTheme.INK,CryptTheme.BORDER,9))
	equipment_columns.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	var label := Label.new()
	label.text = title
	label.modulate = CryptTheme.GOLD
	label.add_theme_font_override("font",CryptTheme.heading_font())
	column.add_child(label)
	column.add_child(HSeparator.new())
	return column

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
		var loadout := [p.head,p.legs,p.charm,p.ring,p.get("melee_weapon",""),p.get("offhand",""),p.strength,p.spell_power,p.oath]
		if compared_loadout != loadout:
			compared_loadout = loadout
			for key in offers:
				var tip := Economy.compare_tip(p,key)
				offers[key].tooltip_text = tip
				offers[key].get_meta("offer_row").tooltip_text = tip
				if offers[key].has_meta("price_label"):
					offers[key].get_meta("price_label").tooltip_text = tip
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
		inventory_text.text = "Przysięga: %s   ·   %s: %d   ·   Obrona %d\nKula ognia %d   ·   Mikstura +%d HP" % [Journey.OATHS[p.oath][0],Gear.WeaponData.stats(p.get("melee_weapon","")).name,Economy.main_damage(p),Economy.defense(p),Economy.spell_damage(p),Economy.potion_heal(p)]
		return
	inventory_text.text = "Przeciągnij przedmiot lub kliknij go dwa razy, aby go użyć."
	if Time.get_ticks_msec() < bag_hint_until: inventory_text.text = "Zwolnij pole w plecaku na zdejmowany przedmiot."
	bag_capacity.text = "Plecak   %d / %d" % [p.bag.size(),Bag.SIZE]
	equipment_summary.text = "Broń   %d\nKula ognia   %d\nObrona   %d" % [Economy.main_damage(p),Economy.spell_damage(p),Economy.defense(p)]
	var held: String = p.get("melee_weapon","")
	var shield: String = p.get("offhand","")
	if last_model != p.model or last_weapon != held or last_offhand != shield:
		last_model = p.model
		last_weapon = held
		last_offhand = shield
		preview_model.call(last_model,held,shield)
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
		var button := Inspector.Offer.new(item)
		button.text = label
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.tooltip_text = Economy.compare_tip(p,item)
		button.modulate = Gear.COLORS[Gear.tier(item)]
		button.disabled = price == 0
		button.pressed.connect(func(): item_requested.emit("sell/%s/%s" % [key,item]))
		sale_list.add_child(button)

func open_waypoints(source: String, destinations: Array):
	if not in_session or not Town.WAYSTONES.has(source): return
	clear_page()
	inventory_open = false
	settings_open = false
	waypoint_source = source
	heading.text = Town.WAYSTONES[source]
	caption(page,"Wybierz kamień podróży")
	var routes := VBoxContainer.new()
	routes.add_theme_constant_override("separation",5)
	page.add_child(routes)
	for id: String in Town.WAYSTONES:
		if id == source or id not in destinations: continue
		var route := action(routes,Town.WAYSTONES[id],"play",choose_waypoint.bind(source,id))
		route.custom_minimum_size.y = 40
	var cancel := action(page,"Zostań tutaj  [Esc]","back",func(): resume_requested.emit())
	if routes.get_child_count() == 0:
		caption(routes,"Odkryj kolejny kamień na Trakcie.")
		focus_when_shown.call_deferred(cancel)
	else:
		focus_when_shown.call_deferred(routes.get_child(0))

func choose_waypoint(source: String, destination: String):
	if waypoint_source != source or not in_session: return
	waypoint_source = ""
	waypoint_requested.emit(source,destination)
	resume_requested.emit()

func open_map():
	clear_page()
	inventory_open = false
	settings_open = false
	map_open = true
	heading.text = "Mapa Traktu"
	chart = Chart.new()
	page.add_child(chart)
	chart.setup(map_world,training)
	inventory_text = Label.new()
	inventory_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inventory_text.add_theme_color_override("font_color",CryptTheme.PAPER)
	page.add_child(inventory_text)
	var buttons := HFlowContainer.new()
	page.add_child(buttons)
	var plan := Button.new()
	plan.toggle_mode = true
	plan.text = "Plan osady"
	buttons.add_child(plan)
	plan.toggled.connect(func(on):
		chart.town_plan = on
		heading.text = "Plan osady" if on else "Mapa Traktu")
	action(buttons,"Dziennik  [J]","join",open_journal)
	action(buttons,"Wróć do gry  [M]","back",func(): resume_requested.emit())
	fit_map()
	refresh_map_quest()

func fit_map():
	if not map_open or not is_instance_valid(chart): return
	chart.custom_minimum_size = Vector2(clampf(size.x - (68 if size.x < 620 else 142),240,620),clampf(size.y-174,200,300))

func refresh_map_quest():
	if not map_open or not is_instance_valid(chart): return
	if not journal_entries.has(tracked_npc):
		chart.target = null
		inventory_text.text = "Plan osady   ·   !  Dostępne zadanie     ?  Odbiór nagrody" if journal_entries.is_empty() else "Wybierz zadanie do śledzenia w dzienniku [J]."
		return
	var target_path := QuestGuide.target_path(tracked_npc,quest_states,story_stage,expedition)
	chart.target = null if target_path.is_empty() else map_world.get_node_or_null(target_path)
	var data: Dictionary = journal_entries[tracked_npc]
	inventory_text.text = "%s  ·  %s" % [data.title,data.steps[data.index]]

func update_map(p: Dictionary, angle: float):
	if not map_open: return
	chart.locate(p.p,angle,p.chapel,p.get("waystones",[]))
	if not chart.town_plan: heading.text = "Plan wyrobiska" if Chart.Cave.inside(p.p) else "Mapa Traktu"

func settings(tab := 0):
	front_card()
	clear_page()
	lobby.hide()
	settings_open = true
	heading.text = "Ustawienia"
	var tabs := HBoxContainer.new()
	page.add_child(tabs)
	for i in 3:
		var button := Button.new()
		button.text = ["Obraz","Dźwięk","Gra"][i]
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.toggle_mode = true
		button.button_pressed = tab == i
		button.pressed.connect(settings.bind(i))
		tabs.add_child(button)
		if tab == i: focus_when_shown.call_deferred(button)
	match tab:
		0:
			var profiles := HBoxContainer.new()
			page.add_child(profiles)
			for preset in GameSettings.PROFILES:
				var profile := Button.new()
				profile.text = preset
				profile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				profile.pressed.connect(apply_profile.bind(preset))
				profiles.add_child(profile)
			var fullscreen := toggle("Pełny ekran","fullscreen")
			var resolution := option_row("Rozmiar okna","resolution",[0,960,1280,1600,1920,2560],["Dopasuj","960 × 540","1280 × 720","1600 × 900","1920 × 1080","2560 × 1440"])
			resolution.disabled = fullscreen.button_pressed
			fullscreen.toggled.connect(func(enabled): resolution.disabled = enabled)
			option_row("Limit FPS","limit",[30,60,90,100,120,144,165,240,0],["30","60","90","100","120","144","165","240","Bez limitu"])
			toggle("Synchronizacja pionowa","vsync")
			option_row("Cienie","shadows",[0,25,60,100],["Wyłączone","Bliskie","Dalekie","Bardzo dalekie"])
			option_row("Wygładzanie","msaa",[0,1,2],["Wyłączone","MSAA ×2","MSAA ×4"])
			slider("Zasięg widzenia","distance",45,180," m")
		1:
			slider("Głośność główna","volume",0,100)
			slider("Efekty walki i interakcji","effects",0,100)
			toggle("Wycisz grę w tle","mute_background")
		2:
			slider("Czułość myszy","sensitivity",25,200)
			slider("Pole widzenia","fov",55,100,"°")
			option_row("Skala interfejsu","ui_scale",[80,90,100,110,120],["80%","90%","100%","110%","120%"])
			toggle("Pokaż licznik FPS","fps")
			toggle("Pokaż celownik","crosshair")
			toggle("Pokaż obrażenia","numbers")
			toggle("Drgania kamery przy trafieniu","shake")
			toggle("Kręgi wykrycia i pościgu","ranges")
	var footer := HBoxContainer.new()
	page.add_child(footer)
	action(footer,"Wstecz","back",home)
	action(footer,"Domyślne","settings",confirm_reset.bind(tab))

func confirm_reset(tab: int):
	var dialog := ConfirmationDialog.new()
	dialog.title = "Przywróć ustawienia"
	dialog.dialog_text = "Przywrócić domyślne ustawienia obrazu, dźwięku i gry?"
	dialog.ok_button_text = "Przywróć"
	dialog.cancel_button_text = "Anuluj"
	add_child(dialog)
	dialog.confirmed.connect(func():
		prefs.reset_options()
		commit_preferences()
		settings(tab))
	dialog.visibility_changed.connect(func():
		if not dialog.visible: dialog.queue_free())
	dialog.popup_centered()

func option_row(title: String, key: String, values: Array, labels: Array) -> OptionButton:
	var row := HBoxContainer.new()
	page.add_child(row)
	var label := Label.new()
	label.text = title
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var picker := OptionButton.new()
	for item in labels: picker.add_item(item)
	picker.select(maxi(0,values.find(int(prefs.option(key)))))
	row.add_child(picker)
	picker.item_selected.connect(func(index): save_value(key,values[index]))
	return picker

func apply_profile(preset: String):
	prefs.apply_profile(preset)
	commit_preferences()
	settings()

func commit_preferences():
	if prefs.save(PATH) != OK: push_warning("Nie udało się zapisać ustawień.")
	preferences_changed.emit()

func save_value(key: String, value: Variant):
	prefs.set_value("game",key,value)
	commit_preferences()

func slider(caption: String, key: String, low: int, high: int, unit := "%") -> HSlider:
	var label := Label.new()
	var bar := HSlider.new()
	bar.min_value = low
	bar.max_value = high
	bar.value = prefs.option(key)
	label.text = "%s   %d%s" % [caption, bar.value, unit]
	page.add_child(label)
	page.add_child(bar)
	bar.drag_started.connect(func(): bar.set_meta("dragging",true))
	bar.value_changed.connect(func(value):
		label.text = "%s   %d%s" % [caption, value, unit]
		prefs.set_value("game",key,value)
		if bar.get_meta("dragging",false): preferences_changed.emit()
		else: commit_preferences())
	bar.drag_ended.connect(func(changed):
		bar.set_meta("dragging",false)
		if changed: commit_preferences())
	return bar

func toggle(caption: String, key: String) -> CheckButton:
	var box := CheckButton.new()
	box.text = caption
	if key == "fullscreen":
		box.button_pressed = prefs.fullscreen_for(DisplayServer.screen_get_usable_rect(get_window().current_screen).size)
	else:
		box.button_pressed = prefs.option(key)
	page.add_child(box)
	box.toggled.connect(func(value): save_value(key, value))
	return box

const QuestGuide := preload("res://quest_guide.gd")
const QuestFolio := preload("res://quest_folio.gd")
var journal_selection := ""

func sync_quests(states: Dictionary, chapel: int, owner: String, contract := {}, total := 0, accepted := false):
	if contract.is_empty(): contract = Expedition.restore({})
	var same_owner := owner == journal_owner
	if same_owner and states == quest_states and chapel == story_stage and accepted == story_accepted and contract == expedition and total == cave_size: return
	var previous := journal_entries
	quest_states = states.duplicate()
	story_stage = chapel
	story_accepted = accepted
	expedition = contract.duplicate(true)
	cave_size = total
	journal_entries = QuestGuide.journal(states,chapel,contract,total,accepted)
	if not same_owner:
		journal_owner = owner
		tracked_npc = prefs.get_value("journal",owner,"")
		if tracked_npc == "off": tracked_npc = ""
		elif not journal_entries.has(tracked_npc): tracked_npc = first_active()
		journal_selection = tracked_npc
	else:
		var next := tracked_npc
		if not tracked_npc.is_empty() and not journal_entries.has(tracked_npc):
			next = first_active()
		for id in journal_entries:
			if not previous.has(id): next = id
		if next != tracked_npc: select_track(next)
	refresh_map_quest()
	if not dialog_npc.is_empty():
		match dialogue_topic:
			Expedition.TRACK: open_expedition()
			Quests.STORY: open_briefing()
			"Strazniczka": open_job("Strazniczka")
			_: open_dialogue(dialog_npc)
	elif journal_open: open_journal()

func first_active() -> String:
	for id in journal_entries:
		if journal_entries[id].status == "ready": return id
	return "" if journal_entries.is_empty() else journal_entries.keys().front()

func select_track(npc: String):
	if not npc.is_empty() and not journal_entries.has(npc): return
	tracked_npc = npc
	refresh_map_quest()
	if not npc.is_empty(): journal_selection = npc
	if not journal_owner.is_empty():
		prefs.set_value("journal",journal_owner,npc if not npc.is_empty() else "off")
		prefs.save(PATH)

func quest_entry(id: String) -> Dictionary:
	return QuestGuide.entry(id,quest_states,story_stage,expedition,cave_size,story_accepted)

func dialogue_sheet(npc: String, data: Dictionary, words: String) -> HFlowContainer:
	clear_page()
	inventory_open = false
	dialog_npc = npc
	heading.text = Quests.JOBS[npc].name
	var book := QuestFolio.new()
	page.add_child(book)
	book.dialogue(npc,data,words)
	var buttons := HFlowContainer.new()
	buttons.add_theme_constant_override("h_separation",6)
	buttons.add_theme_constant_override("v_separation",5)
	page.add_child(buttons)
	focus_dialogue.call_deferred(weakref(buttons))
	return buttons

func focus_dialogue(pending: WeakRef):
	var buttons := pending.get_ref() as HFlowContainer
	if not is_instance_valid(buttons) or not buttons.is_visible_in_tree() or buttons.get_child_count() == 0: return
	var first := buttons.get_child(0) as Button
	first.grab_focus()
	# The outer menu follows focus. Keep the start of the letter visible on a short screen.
	var scroll := frame.get_child(0) as ScrollContainer
	if scroll: scroll.set_deferred("scroll_vertical",0)

func open_dialogue(npc: String):
	if npc != "Strazniczka":
		open_job(npc)
		return
	clear_page()
	inventory_open = false
	dialog_npc = npc
	heading.text = "Warta"
	var topics := VBoxContainer.new()
	topics.custom_minimum_size.x = clampf(size.x - 110,240,390)
	page.add_child(topics)
	var choices := [Quests.STORY,npc,Expedition.TRACK]
	var labels := {"ready":"?   ","offered":"!   ","active":"W toku   ·   ","locked":"Zablokowane   ·   ","done":"Ukończone   ·   "}
	var cards := {}
	for id in choices: cards[id] = quest_entry(id)
	choices.sort_custom(func(a,b): return labels.keys().find(cards[a].status) < labels.keys().find(cards[b].status))
	for id in choices:
		var entry: Dictionary = cards[id]
		var callback := open_job.bind(npc)
		if id == Quests.STORY: callback = open_briefing
		elif id == Expedition.TRACK: callback = open_expedition
		var button := action(topics,labels[entry.status]+entry.title,"journal",callback)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size.y = 44
		if entry.status in ["ready","offered"]: button.add_theme_color_override("font_color",CryptTheme.GOLD)
		else: button.modulate = CryptTheme.MUTED
	action(page,"Zakończ rozmowę","back",func(): resume_requested.emit())
	focus_when_shown.call_deferred(topics.get_child(0))

func open_job(npc: String):
	var job: Dictionary = Quests.JOBS[npc]
	var data := quest_entry(npc)
	var lines := {"offered":"offer","active":"reminder","ready":"ready","done":"thanks"}
	# Standing beside the giver, show the way out instead of directions back to them.
	if data.status == "offered": data.hint = job.hints[0]
	elif data.status == "ready": data.hint = ""
	var buttons := dialogue_sheet(npc,data,job[lines[data.status]])
	dialogue_topic = npc
	match data.status:
		"offered":
			CryptTheme.primary(action(buttons,"Przyjmij zadanie","join",func(): item_requested.emit("quest/accept/" + npc)))
		"ready":
			CryptTheme.primary(action(buttons,"Oddaj zadanie i odbierz nagrodę","join",func(): item_requested.emit("quest/claim/" + npc)))
		"active":
			action(buttons,"Pokaż cel na mapie","map",map_for_quest.bind(npc))
	match npc:
		"Kupiec": action(buttons,"Pokaż towary","play",inventory.bind(true))
		"Zielarka": action(buttons,"Poproś o leczenie","play",func():
			heal_requested.emit()
			resume_requested.emit())
		"Strazniczka": action(buttons,"Inne sprawy","back",open_dialogue.bind(npc))
	action(buttons,"Zakończ rozmowę","back",func(): resume_requested.emit())

func map_for_quest(id: String):
	select_track(id)
	open_map()

func open_briefing():
	var data := quest_entry(Quests.STORY)
	var words: String = Town.BRIEFING[story_stage]
	if data.status == "offered":
		words = "Od pożaru ani razu nie słyszeliśmy dzwonu. Pokonaj Dzwonnika, zabierz serce dzwonu i pociągnij za linę przy kaplicy. Gdy usłyszę bicie, będę tu na ciebie czekać."
	if data.status == "ready":
		words = "Słyszała go cała osada. Ten amulet nosił pierwszy strażnik dzwonnicy. Teraz należy do ciebie."
	var buttons := dialogue_sheet("Strazniczka",data,words)
	dialogue_topic = Quests.STORY
	match data.status:
		"offered": CryptTheme.primary(action(buttons,"Przyjmij zadanie","join",func(): item_requested.emit("quest/accept_bell/Strazniczka")))
		"ready": CryptTheme.primary(action(buttons,"Oddaj zadanie i odbierz nagrodę","join",func(): item_requested.emit("quest/claim_bell/Strazniczka")))
		"active": action(buttons,"Pokaż cel na mapie","map",map_for_quest.bind(Quests.STORY))
	action(buttons,"Inne sprawy","back",open_dialogue.bind("Strazniczka"))
	action(buttons,"Zakończ rozmowę","back",func(): resume_requested.emit())

func open_expedition():
	var depth := Expedition.depth(expedition)
	var data := quest_entry(Expedition.TRACK)
	var words := "Spod rozstajów słychać kroki. Górnicy zostawili w środku narzędzia. Chcą wrócić, ale żaden nie wejdzie tam pierwszy."
	if depth > 0: words = "Górnicy znaleźli kolejne gniazdo. Na tej głębi nawet stary popielnik potrafi przeżyć kilka dobrych cięć."
	if depth >= 3: words = "Przy błękitnej żyle czeka Nadzorca. Kiedy wokół niego zapłonie krąg, uskocz. Jego cios sięga każdego, kto zostanie w środku."
	if data.status == "locked": words = "Z głębszych chodników niczego tu nie usłyszymy. Najpierw niech znowu odezwie się dzwon kaplicy."
	if data.status == "ready": words = "Pierwszy wóz już zjechał po rudę. Górnicy prosili, żebym ci podziękowała. Oto umówiona zapłata."
	if data.status == "offered":
		var count := "całą załogę" if cave_size <= 0 else "wszystkich przeciwników (%d)" % cave_size
		data.hint = "Za młynem zejdź przez wejście z latarnią [E]. Pokonaj %s w obu odnogach. Przed powrotem po zapłatę możesz zabrać próbkę rudy przy żyle." % count
	elif data.status == "ready":
		data.hint = "Zostaw wolne miejsce w plecaku na zapłatę w sprzęcie." if not expedition.prize.is_empty() else ""
	var buttons := dialogue_sheet("Strazniczka",data,words)
	dialogue_topic = Expedition.TRACK
	var revision := str(expedition.clears)
	match data.status:
		"offered": CryptTheme.primary(action(buttons,"Przyjmij wyprawę","join",func(): item_requested.emit("cave/accept/"+revision)))
		"ready": CryptTheme.primary(action(buttons,"Odbierz zapłatę","join",func(): item_requested.emit("cave/claim/"+revision)))
		"active": action(buttons,"Pokaż cel na mapie","map",map_for_quest.bind(Expedition.TRACK))
	action(buttons,"Inne sprawy","back",open_dialogue.bind("Strazniczka"))
	action(buttons,"Zakończ rozmowę","back",func(): resume_requested.emit())

func open_journal():
	clear_page()
	inventory_open = false
	journal_open = true
	heading.text = "Dziennik zadań"
	heading.text += "   ·   %d" % journal_entries.size()
	var book := QuestFolio.new()
	page.add_child(book)
	book.entry_selected.connect(func(id: String): journal_selection = id)
	book.track_requested.connect(func(id: String):
		select_track(id)
		open_journal())
	book.journal(journal_entries,journal_selection,tracked_npc)
	var actions := HFlowContainer.new()
	page.add_child(actions)
	action(actions,"Mapa Traktu","map",open_map)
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
		if p.bag[key] != "potion": vault_row(vault_lists[0],key,p.bag[key],p.vault.size() >= Bag.SIZE,p)
	for item in p.vault:
		vault_row(vault_lists[1],"take",item,Bag.first_free(p.bag).is_empty(),p)
	for rows in vault_lists:
		if rows.get_child_count() == 0: caption(rows,"Brak sprzętu")
	heading.text = "Schowek osobisty   %d / %d" % [p.vault.size(),Bag.SIZE]

func vault_row(rows: VBoxContainer, source: String, item: String, full: bool, p: Dictionary):
	var button := Inspector.Offer.new(item)
	button.text = Gear.title(item)
	button.custom_minimum_size.x = 238
	button.clip_text = true
	button.tooltip_text = Economy.compare_tip(p,item) + ("\nBrak miejsca." if full else "")
	button.disabled = full
	button.modulate = Gear.COLORS[Gear.tier(item)]
	button.pressed.connect(func(): item_requested.emit("vault/%s/%s" % [source,item]))
	rows.add_child(button)
