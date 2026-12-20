extends ColorRect

const L := preload("res://language.gd")
signal heal_requested
signal story_requested
const Journal := preload("res://corruption_journal.gd")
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
const TrophyPage := preload("res://trophy_page.gd")
var trophy_page: TrophyPage
var trophy_button: Button
var vault_lists: Array[VBoxContainer] = []
var vault_snapshot := {}
var vault_counts: Array[Label] = []
var inventory_open := false
const CharacterStats := preload("res://character_stats.gd")
var stats_panel: CharacterStats
var inventory_text: Label
signal logout_requested
signal resume_requested
signal preferences_changed
signal create_requested(character_name: String, model: int, points: Dictionary)
signal appearance_requested(character_id: String, model: int)
signal delete_requested(character_id: String)
signal enter_requested(character_id: String)
const Gear := preload("res://gear.gd")
const Journey := preload("res://journey.gd")
const TalentTree := preload("res://talent_tree.gd")
var tree_panel: TalentTree
const People := preload("res://people.gd")
const Classes := preload("res://hero_classes.gd")
const Camp := preload("res://character_camp.gd")
var camp: Camp
const Creator := preload("res://character_creator.gd")
var builder: Creator
const CryptTheme := preload("res://crypt_theme.gd")
const Chart := preload("res://trakt_chart.gd")
const WaypointChart := preload("res://waypoint_chart.gd")
const Town := preload("res://town.gd")
var chart: Chart
var map_open := false
var map_world: Node3D
var selected_id := ""
var confirming_id := ""
var deleting_id := ""
var creating := false
var stats_open := false
var signed_in := false
var roster: Array = []
var feedback: Label
const GameSettings := preload("res://game_settings.gd")
var prefs := GameSettings.new()
var quest_audio := preload("res://quest_audio.gd").new(prefs)
var completion := preload("res://quest_completion.gd").new()
var fresh_seal := ""
var pointer := preload("res://menu_cursor.gd").new()
var page := VBoxContainer.new()
var lobby := VBoxContainer.new()
var header := HBoxContainer.new()
var heading := Label.new()
var backdrop := preload("res://login_backdrop.gd").new()
var placement := HBoxContainer.new()
var in_session := false
var training := false
var settings_open := false
const PATH := GameSettings.PATH
const Controls := preload("res://controls.gd")
const Reticle := preload("res://reticle.gd")
const LanguagePicker := preload("res://language_picker.gd")
const Guide := preload("res://menu_guide.gd")
const CombatGuide := preload("res://combat_guide.gd")
var languages := LanguagePicker.new()
var sample := AudioStreamPlayer.new()
var save_status: Label
var save_failed := false
var current_tab := 0

var card := PanelContainer.new()
var frame := MarginContainer.new()
var front_columns: BoxContainer
var session_actions: GridContainer
var profiles: HBoxContainer
var sign_in := VBoxContainer.new()
var connection := VBoxContainer.new()
var entry_button: Button
var chapter := Label.new()
var premise := Label.new()
var server_caption := Label.new()
var purse: Label
var bag_count: Label
var server_field: LineEdit
var key_reveal := CheckButton.new()
const LoadingScreen := preload("res://loading_screen.gd")
var loading: LoadingScreen
var title_rule := TextureRect.new()

func setup(account: LineEdit, address: LineEdit, status: Label, join: Callable):
	prefs.load(PATH)
	L.Bindings.apply(prefs)
	L.apply(prefs.language())
	theme = CryptTheme.new()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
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
		if journal_open: return
		if in_session:
			var end := header.size.y + card.get_theme_stylebox("panel").get_content_margin(SIDE_TOP) + 2.0
			CryptTheme.draw_session_header(card,end)
		elif not sign_in.is_visible_in_tree() or not lobby.visible:
			CryptTheme.draw_inlay(card))
	var stack := VBoxContainer.new()
	card.add_child(stack)
	stack.custom_minimum_size.x = 295
	stack.add_theme_constant_override("separation",7)
	stack.add_child(header)
	header.add_theme_constant_override("separation",22)
	header.add_child(heading)
	header.item_rect_changed.connect(card.queue_redraw)
	heading.add_theme_font_override("font",CryptTheme.heading_font())
	heading.add_theme_color_override("font_color",CryptTheme.GOLD)
	heading.add_theme_constant_override("outline_size",3)
	stack.add_child(title_rule)
	title_rule.texture = preload("res://art/menu/rule.svg")
	title_rule.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	title_rule.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	title_rule.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	title_rule.custom_minimum_size.y = 12
	title_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(lobby)
	lobby.add_child(sign_in)
	sign_in.add_theme_constant_override("separation",6)
	chapter.add_theme_font_override("font",CryptTheme.heading_font())
	chapter.add_theme_font_size_override("font_size",21)
	chapter.add_theme_color_override("font_color",CryptTheme.GOLD)
	sign_in.add_child(chapter)
	sign_in.add_child(premise)
	server_caption.add_theme_color_override("font_color",CryptTheme.TRACK)
	server_caption.add_theme_font_size_override("font_size",13)
	server_caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sign_in.add_child(server_caption)
	entry_button = action(sign_in,"Zaloguj się","play",join)
	CryptTheme.primary(entry_button)
	entry_button.custom_minimum_size.y = 48
	entry_button.add_theme_font_size_override("font_size",17)
	var arena := arena_button(sign_in)
	arena.alignment = HORIZONTAL_ALIGNMENT_CENTER
	arena.custom_minimum_size.y = 39
	var options := HBoxContainer.new()
	sign_in.add_child(options)
	action(options,"Połączenie","join",show_connection).tooltip_text = "Adres serwera i klucz konta"
	action(options,"Jak grać","journal",show_guide)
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
	feedback = status
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.modulate = Color("#efce9e")
	stack.add_child(status)
	add_child(sample)
	add_child(quest_audio)
	add_child(completion)
	visibility_changed.connect(func(): completion.present(in_session and not visible))
	preferences_changed.connect(quest_audio.apply_settings)
	add_child(languages)
	languages.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	languages.grow_horizontal = GROW_DIRECTION_BEGIN
	languages.offset_right = -24
	languages.offset_left = -109
	languages.offset_top = 18
	languages.offset_bottom = 45
	languages.sync()
	languages.chosen.connect(change_language)
	pointer.enabled = prefs.option("game_cursor")
	add_child(pointer)
	preferences_changed.connect(func():
		if pointer.enabled != prefs.option("game_cursor"):
			pointer.enabled = prefs.option("game_cursor")
			pointer.sync_menu())
	resized.connect(fit_front)
	fit_front()
	home()

func fit_front():
	fit_map()
	if merchant: merchant.fit(size)
	if loadout: loadout.fit(size)
	if tree_panel: tree_panel.fit(size)
	if stats_panel: stats_panel.fit(size)
	if trophy_page: trophy_page.fit(size)
	var narrow := size.x < 620
	for side in ["margin_left","margin_right"]:
		frame.add_theme_constant_override(side,10 if narrow else 34)
	for side in ["margin_top","margin_bottom"]:
		frame.add_theme_constant_override(side,8)
	if is_instance_valid(session_actions): session_actions.columns = 1 if size.x < 590 else 2
	if is_instance_valid(front_columns):
		front_columns.vertical = narrow
		front_columns.add_theme_constant_override("separation",10 if narrow else 20)

func front_card(landing := false):
	languages.visible = landing
	backdrop.visible = not in_session
	feedback.visible = not in_session
	placement.alignment = BoxContainer.ALIGNMENT_CENTER if in_session else BoxContainer.ALIGNMENT_BEGIN
	if in_session: card.add_theme_stylebox_override("panel",CryptTheme.session_panel())
	else: card.add_theme_stylebox_override("panel",CryptTheme.front_panel(landing))
	heading.add_theme_font_size_override("font_size",46 if landing else 26 if in_session else 30)
	card.queue_redraw()
	title_rule.visible = not in_session
	title_rule.modulate = Color("#bea17e")

# A second menu action can free the old button before the deferred call.
# Check validity before Godot attempts to cast the argument to Control.
func focus_when_shown(control: Variant):
	if is_instance_valid(control) and control is Control and control.is_inside_tree() and control.is_visible_in_tree():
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
	CryptTheme.set_action_icon(button,icon_name)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func shortcut(title: String, key: String, glyph: String, callback: Callable):
	var button := action(session_actions,title,glyph,callback)
	button.custom_minimum_size.x = 234
	var cap := Label.new()
	cap.text = key
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cap.mouse_filter = MOUSE_FILTER_IGNORE
	cap.add_theme_font_size_override("font_size",13)
	cap.add_theme_color_override("font_color",CryptTheme.GOLD)
	cap.add_theme_stylebox_override("normal",CryptTheme.surface(Color("#19171c"),CryptTheme.BORDER,3))
	button.add_child(cap)
	cap.set_anchors_preset(PRESET_CENTER_RIGHT)
	cap.offset_left = -37
	cap.offset_right = -11
	cap.offset_top = -11
	cap.offset_bottom = 11

func arena_button(parent: Control) -> Button:
	var button := action(parent,"Arena testowa","arena",func(): arena_requested.emit())
	button.tooltip_text = L.t("Otwórz lokalną arenę z osobnymi postaciami treningowymi.")
	return button

func clear_page():
	if journal_open:
		header.show()
		if in_session: card.add_theme_stylebox_override("panel",CryptTheme.session_panel())
		card.queue_redraw()
	offer_route = ""
	# Re-sort after rebuilding. Consecutive tabs may have identical final
	# dimensions even though the empty card shrank during removal.
	placement.queue_sort.call_deferred()
	sample.stop()
	save_status = null
	close_camp()
	if merchant: shop_views[merchant.mode] = merchant.filters()
	profiles = null
	session_actions = null
	merchant = null
	trophy_page = null
	trophy_button = null
	loadout = null
	stats_panel = null
	stats_open = false
	tree_panel = null
	for control in header.get_children():
		if control != heading:
			header.remove_child(control)
			control.queue_free()
	if in_session: feedback.hide()
	waypoint_source = ""
	confirming_id = ""
	dialogue_topic = ""
	dialog_npc = ""
	journal_open = false
	vault_open = false
	vault_lists.clear()
	vault_counts.clear()
	vault_snapshot.clear()
	map_open = false
	chart = null
	for item in page.get_children():
		page.remove_child(item)
		item.queue_free()

func show_loading(message: String):
	if loading and loading.preview: close_loading()
	if not loading:
		close_camp()
		front_card()
		settings_open = false
		frame.hide()
		backdrop.hide()
		loading = LoadingScreen.new()
		add_child(loading)
		loading.begin(feedback,true)
		color = CryptTheme.INK
	feedback.text = message
	show()

func show_gallery():
	if loading: return
	frame.hide()
	backdrop.hide()
	loading = LoadingScreen.new()
	add_child(loading)
	loading.closed.connect(close_loading)
	loading.gallery()

func close_loading():
	if not loading: return
	if feedback.get_parent() == loading:
		feedback.reparent(card.get_child(0),false)
		feedback.set_anchors_and_offsets_preset(PRESET_TOP_LEFT)
		feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		feedback.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		feedback.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		feedback.remove_theme_font_size_override("font_size")
		feedback.modulate = Color("#efce9e")
	remove_child(loading)
	loading.queue_free()
	loading = null
	frame.show()
	backdrop.visible = not in_session
	if settings_open: focus_when_shown.call_deferred(page.find_child("Gallery",true,false))

func home():
	chapter.text = L.t("Akt I  ·  Zepsucie")
	premise.text = L.t("Piec w osadzie wygasł.\nWoźnica nie wrócił z żytem.")
	close_loading()
	deleting_id = ""
	front_card(not in_session and not signed_in)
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
		if wearer.has_all(["name","xp"]):
			var player := Label.new()
			player.text = L.t("%s  ·  Poziom %d") % [wearer.name,Journey.level(wearer.xp)]
			player.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			player.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			player.size_flags_horizontal = SIZE_EXPAND_FILL
			header.add_child(player)
		if wearer.has("trophies") and not training:
			trophy_button = action(header,L.t("Trofea %d/10") % TrophyPage.Trophies.count(wearer),"bag",open_trophies.bind(true))
			trophy_button.size_flags_horizontal = SIZE_SHRINK_END
			trophy_button.add_theme_font_size_override("font_size",13)
		session_actions = GridContainer.new()
		session_actions.columns = 1 if size.x < 590 else 2
		session_actions.add_theme_constant_override("h_separation",8)
		session_actions.add_theme_constant_override("v_separation",7)
		page.add_child(session_actions)
		shortcut("Ekwipunek","I","bag",inventory)
		shortcut("Statystyki i rozwój","C","stats",inventory.bind(false,true))
		shortcut("Dziennik zadań","J","journal",open_journal)
		shortcut("Mapa Traktu","M","map",open_map)
		shortcut("Talenty","T","talents",open_talents)
		action(session_actions,"Ustawienia","settings",settings)
		for control: Button in session_actions.get_children():
			control.custom_minimum_size.y = 48
		page.add_child(HSeparator.new())
		var session := HBoxContainer.new()
		page.add_child(session)
		action(session,"Zmień postać","appearance",func(): switch_requested.emit())
		if not training: arena_button(session)
	elif signed_in:
		character_selection()
		return
	var footer := HFlowContainer.new()
	page.add_child(footer)
	if not in_session: action(footer, "Ustawienia", "settings", settings)
	if in_session: action(footer,"Jak grać","journal",show_guide)
	if signed_in: action(footer,"Wyloguj","back",func(): logout_requested.emit())
	action(footer,"Wyjdź z gry","exit",func(): get_tree().quit())
	if in_session or not signed_in:
		for button in footer.get_children(): button.flat = true
	if not signed_in and not in_session:
		var host := server_field.text.strip_edges().get_slice("://",1).get_slice("/",0).get_slice("?",0)
		host = host.get_slice("@",host.get_slice_count("@")-1)
		server_caption.text = "◆   " + (L.t("Świat lokalny") if host in ["localhost:9080","127.0.0.1:9080"] else L.t("Serwer  ·  %s") % host)
		focus_when_shown.call_deferred(entry_button)

func character_selection():
	camp = Camp.new()
	add_child(camp)
	camp.selected.connect(func(id: String): selected_id = id)
	camp.setup(roster,selected_id,training)
	show_camp(camp)
	if not training: arena_button(camp.tools)
	action(camp.tools,"Ustawienia","settings",settings)
	action(camp.tools,"Wyloguj","back",func(): logout_requested.emit())
	action(camp.tools,"Wyjdź z gry","exit",func(): get_tree().quit())
	for button: Button in camp.tools.get_children():
		button.flat = true
		button.set_meta("caption",button.text)
		button.add_theme_font_size_override("font_size",14)
		button.add_theme_constant_override("icon_max_width",18)
	if roster.is_empty():
		selected_id = ""
		var first := action(camp.enter_actions,"Stwórz pierwszą postać","new",creator)
		CryptTheme.primary(first)
		focus_when_shown.call_deferred(first)
	else:
		action(camp.actions,"Zmień wygląd","appearance",edit_appearance).flat = true
		var remove := action(camp.actions,"Usuń postać","delete",confirm_deletion)
		remove.flat = true
		remove.modulate = CryptTheme.EMBER
		if roster.size() < 4: action(camp.enter_actions,"Nowa postać","new",creator)
		camp.enter = action(camp.enter_actions,"Wejdź na arenę" if training else "Wejdź na Trakt","play",func(): enter_requested.emit(selected_id))
		camp.enter.tooltip_text = L.t("Wejdź jako %s") % roster[camp.current].name
		CryptTheme.primary(camp.enter)
	camp.fit()

func show_camp(screen: Control):
	frame.hide()
	backdrop.hide()
	feedback.reparent(screen,false)
	feedback.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	feedback.offset_top = 74 if builder else 54
	feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	feedback.mouse_filter = MOUSE_FILTER_IGNORE

func close_camp():
	var screen: Control = camp if camp else builder
	if not screen: return
	if builder: feedback.text = ""
	feedback.reparent(card.get_child(0),false)
	feedback.set_anchors_and_offsets_preset(PRESET_TOP_LEFT)
	feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	remove_child(screen)
	screen.queue_free()
	camp = null
	builder = null
	frame.show()
	backdrop.visible = not in_session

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
		hero.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
		hero.text = entry.name
		hero.add_theme_font_override("font",CryptTheme.heading_font())
		hero.add_theme_font_size_override("font_size",24)
		hero.modulate = CryptTheme.GOLD
		page.add_child(hero)
		caption(page,L.t("Poziom %d   ·   %s") % [Journey.level(entry.get("xp",0)),Classes.title(entry)])
		var warning := Label.new()
		warning.custom_minimum_size.x = minf(385,maxf(size.x-80,220))
		warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		warning.text = "Trwale usuniesz tę postać wraz ze złotem, postępem zadań i wszystkimi przedmiotami, także w schowku."
		page.add_child(warning)
		var buttons := HFlowContainer.new()
		page.add_child(buttons)
		var cancel := action(buttons,"Anuluj","back",home)
		var remove := action(buttons,"Usuń na stałe","delete",submit_deletion.bind(entry.id))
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
	builder = Creator.new()
	add_child(builder)
	builder.setup()
	builder.back.pressed.connect(home)
	builder.name_feedback.connect(func(message: String): feedback.text = message)
	builder.submitted.connect(create_requested.emit)
	show_camp(builder)

func hero_picker(parent: Control, entry := {}) -> OptionButton:
	caption(parent,"Wygląd bohatera")
	var picker := OptionButton.new()
	picker.fit_to_longest_item = false
	picker.custom_minimum_size.x = 194
	for i in People.HERO_NAMES.size():
		picker.add_item(L.t(People.HERO_NAMES[i]),People.FIRST_HERO + i)
	if not entry.is_empty():
		var original := int(entry.get("model",entry.get("cloak",0)))
		if original >= 0 and original < People.FIRST_HERO:
			picker.add_item(L.t("Pierwotny · %s") % People.caption(original),original)
		picker.select(picker.get_item_index(People.index(entry)))
	parent.add_child(picker)
	return picker

func bind_hero_preview(picker: OptionButton, detail: Control, entry: Dictionary):
	var show_model := preview(detail,260,232)
	picker.item_selected.connect(func(_i): show_model.call(picker.get_selected_id(),entry))
	show_model.call(picker.get_selected_id(),entry)

func edit_appearance():
	for entry in roster:
		if entry.id != selected_id: continue
		clear_page()
		creating = true
		feedback.text = ""
		heading.text = "Wygląd postaci"
		var pledge: String = entry.get("oath","spring")
		if Journey.OATHS.has(pledge):
			caption(page,L.t("%s   ·   %s   ·   Przysięga %s") % [entry.name,Classes.title(entry),L.t(Journey.OATHS[pledge][0])])
		else:
			caption(page,"%s   ·   %s" % [entry.name,Classes.title(entry)])
		front_columns = BoxContainer.new()
		page.add_child(front_columns)
		fit_front()
		var form := VBoxContainer.new()
		front_columns.add_child(form)
		var look := hero_picker(form,entry)
		var hint := Label.new()
		hint.text = "Zmiana wyglądu zachowuje klasę i jej drzewko talentów."
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.custom_minimum_size.x = 212
		hint.add_theme_font_size_override("font_size",14)
		hint.add_theme_color_override("font_color",CryptTheme.MUTED)
		form.add_child(hint)
		var detail := VBoxContainer.new()
		front_columns.add_child(detail)
		bind_hero_preview(look,detail,entry)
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

func preview(parent: Control = page, width := 280, height := 145, dressed := false, angle := 0.0, close_fov := 18.0) -> Callable:
	var display := preload("res://crisp_view.gd").new()
	display.custom_minimum_size = Vector2(width,height)
	parent.add_child(display)
	var view := display.view
	var studio := Environment.new()
	view.transparent_bg = dressed
	studio.background_mode = Environment.BG_CLEAR_COLOR if dressed else Environment.BG_COLOR
	studio.background_color = Color("#282124")
	studio.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	studio.ambient_light_color = Color("#ab9890")
	studio.ambient_light_energy = 0.55
	var camera := Camera3D.new()
	view.add_child(camera)
	camera.position = Vector3(0,0.86,3.8)
	camera.fov = 32 if dressed else 29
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
	pivot.rotation.y = angle
	var full_fov := camera.fov
	display.gui_input.connect(func(event):
		if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			pivot.rotate_y(event.relative.x * 0.018)
		if not event is InputEventMouseButton or not event.pressed: return
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var direction := -1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1
			camera.fov = clampf(camera.fov + 3.0 * direction,close_fov,full_fov)
			camera.position.y = remap(camera.fov,full_fov,18.0,0.86,1.31)
			display.accept_event()
		elif event.button_index == MOUSE_BUTTON_LEFT and event.double_click:
			pivot.rotation.y = angle
			camera.fov = full_fov
			camera.position.y = 0.86)
	display.tooltip_text = L.t("Przeciągnij, aby obrócić postać.\nPrzybliż kółkiem myszy. Dwuklik przywraca widok.")
	var equip := func(actor: Node3D):
		People.preview_outfit(actor,pivot.get_meta("outfit"))
	return func(i: int, outfit: Dictionary = {}):
		pivot.set_meta("outfit",outfit)
		if pivot.get_meta("selection",-1) == i:
			if pivot.get_child_count() and pivot.get_child(0).get_meta("model_id") == i:
				equip.call(pivot.get_child(0))
			return
		pivot.set_meta("selection",i)
		while not People.ready_to_show(i):
			await get_tree().process_frame
			if not is_instance_valid(pivot) or not pivot.is_inside_tree() or pivot.get_meta("selection") != i: return
		for child in pivot.get_children():
			pivot.remove_child(child)
			child.queue_free()
		var actor := People.spawn(i)
		pivot.add_child(actor)
		equip.call(actor)

const Economy := preload("res://economy.gd")
var offers := {}
const Merchant := preload("res://merchant.gd")
var merchant: Merchant
var wearer := {}
var shop_open := false
var chest_open := false
const Bag := preload("res://backpack.gd")
const Loadout := preload("res://loadout.gd")
const Inspector := preload("res://item_inspector.gd")
var cells := {}
var loadout: Loadout
var shop_views := {}

func nearby_trade(item: String):
	inventory(true,false,training,not item.is_empty())
	if not item.is_empty() and merchant:
		merchant.reveal(item)

func caption(parent: Control, value: String):
	var label := Label.new()
	label.text = value
	parent.add_child(label)


func open_talents():
	clear_page()
	inventory_open = false
	settings_open = false
	lobby.hide()
	heading.text = L.t("Talenty")
	tree_panel = TalentTree.new()
	page.add_child(tree_panel)
	header.add_child(tree_panel.bar)
	tree_panel.setup(size)
	tree_panel.requested.connect(item_requested.emit)
	tree_panel.close.connect(resume_requested.emit)
	if wearer.has("talents"): tree_panel.refresh(wearer)

func add_balance(show_capacity: bool):
	var balance := HBoxContainer.new()
	bag_count = Label.new()
	bag_count.visible = show_capacity
	purse = Label.new()
	header.add_child(balance)
	balance.size_flags_horizontal = SIZE_EXPAND_FILL
	balance.alignment = BoxContainer.ALIGNMENT_END
	bag_count.add_theme_color_override("font_color",CryptTheme.PAPER)
	balance.add_child(bag_count)
	balance.add_child(Merchant.Row.coin(22))
	purse.add_theme_color_override("font_color",Merchant.Row.GOLD)
	balance.add_child(purse)

func inventory(shop := false, stats := false, chest := false, sell := false, masters := false):
	chest_open = chest and shop
	shop_open = shop
	cells = {}
	offers = {}
	clear_page()
	stats_open = stats and not shop
	inventory_open = true
	settings_open = false
	lobby.hide()
	add_balance(shop)
	if shop:
		heading.text = L.t("Skrzynia treningowa") if chest_open else L.t("Kram Dobromira")
		merchant = Merchant.new()
		page.add_child(merchant)
		var mode := Merchant.Mode.BUY
		if chest_open: mode = Merchant.Mode.CHEST
		elif sell: mode = Merchant.Mode.SELL
		elif masters: mode = Merchant.Mode.MASTER
		merchant.setup(mode,size,shop_views.get(mode,{}))
		merchant.change_mode.connect(func(tab): inventory(true,false,false,tab == Merchant.Mode.SELL,tab == Merchant.Mode.MASTER))
		merchant.requested.connect(item_requested.emit)
		merchant.equipment.connect(inventory)
		merchant.close.connect(resume_requested.emit)
		offers = merchant.offers
		if wearer.has("bag"): update_inventory(wearer)
		return
	if not stats_open:
		heading.text = L.t("Ekwipunek")
		loadout = Loadout.new()
		page.add_child(loadout)
		loadout.setup(size,preview,training)
		loadout.requested.connect(item_requested.emit)
		loadout.stats.connect(inventory.bind(false,true))
		loadout.talents.connect(open_talents)
		loadout.trade.connect(nearby_trade)
		loadout.close.connect(resume_requested.emit)
		cells = loadout.cells
		if wearer.has("bag"): update_inventory(wearer)
		return
	heading.text = L.t("Statystyki i rozwój")
	stats_panel = CharacterStats.new()
	page.add_child(stats_panel)
	stats_panel.setup(size,preview)
	stats_panel.equipment.connect(inventory)
	stats_panel.talents.connect(open_talents)
	stats_panel.close.connect(resume_requested.emit)
	stats_panel.requested.connect(item_requested.emit)
	offers = stats_panel.offers
	if wearer.has("training_ranks"): update_inventory(wearer)

func update_inventory(p: Dictionary):
	if trophy_button and TrophyPage.Trophies.count(p) != TrophyPage.Trophies.count(wearer):
		trophy_button.text = L.t("Trofea %d/10") % TrophyPage.Trophies.count(p)
	wearer = p
	if trophy_page: trophy_page.refresh(p)
	if tree_panel: tree_panel.refresh(p)
	if not inventory_open: return
	purse.text = L.t("%d złota") % p.gold
	if stats_panel:
		stats_panel.refresh(p)
		return
	if shop_open or loadout:
		bag_count.text = L.t("Plecak  %d / %d     ·") % [p.bag.size(),Bag.SIZE]
		if merchant: merchant.refresh(p)
		if loadout: loadout.refresh(p)

func open_waypoints(source: String, destinations: Array):
	if not in_session or not is_instance_valid(map_world) or not Town.WAYSTONES.has(source): return
	clear_page()
	inventory_open = false
	settings_open = false
	map_open = true
	waypoint_source = source
	heading.text = "Waystones" if L.english() else "Kamienie podróży"
	var travel := WaypointChart.new()
	chart = travel
	page.add_child(travel)
	travel.setup(map_world,training)
	travel.offer(source,destinations)
	travel.chosen.connect(func(id: String): choose_waypoint(source,id))
	var count := Label.new()
	count.size_flags_horizontal = SIZE_EXPAND_FILL
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count.add_theme_color_override("font_color",Chart.GOLD)
	count.text = ("Awakened   %d / %d" if L.english() else "Odkryte   %d / %d") % [travel.known_waystones.size(),travel.waystones.size()]
	header.add_child(count)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation",12)
	page.add_child(footer)
	var hint := Label.new()
	hint.size_flags_horizontal = SIZE_EXPAND_FILL
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_color_override("font_color",Chart.PAPER)
	hint.text = travel.hint()
	footer.add_child(hint)
	travel.preview_changed.connect(func(description: String): hint.text = description)
	var cancel := action(footer,L.t("Zostań tutaj  [Esc]"),"back",func(): resume_requested.emit())
	cancel.size_flags_horizontal = SIZE_SHRINK_END
	fit_map()

func choose_waypoint(source: String, destination: String):
	if not in_session or not map_open or waypoint_source != source: return
	if not chart is WaypointChart or not chart.can_travel(destination): return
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
	var destination := Label.new()
	destination.size_flags_horizontal = SIZE_EXPAND_FILL
	destination.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	destination.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	destination.add_theme_color_override("font_color",Chart.GOLD)
	header.add_child(destination)
	chart.route_changed.connect(func(description): destination.text = description)
	inventory_text = Label.new()
	inventory_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inventory_text.add_theme_color_override("font_color",CryptTheme.PAPER)
	inventory_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(inventory_text)
	var buttons := HFlowContainer.new()
	page.add_child(buttons)
	var plan := Button.new()
	plan.size_flags_horizontal = SIZE_EXPAND_FILL
	plan.alignment = HORIZONTAL_ALIGNMENT_LEFT
	CryptTheme.set_action_icon(plan,"map")
	plan.toggle_mode = true
	plan.text = "Plan osady"
	buttons.add_child(plan)
	plan.toggled.connect(func(on):
		chart.town_plan = on
		heading.text = "Plan osady" if on else map_heading(chart.pos))
	action(buttons,"Dziennik  [J]","journal",open_journal)
	action(buttons,"Wróć do gry  [M]","back",func(): resume_requested.emit())
	fit_map()
	refresh_map_quest()

func fit_map():
	if not map_open or not is_instance_valid(chart): return
	var reserved := 154 if chart is WaypointChart else 177
	chart.custom_minimum_size = Vector2(clampf(size.x-(68 if size.x < 620 else 128),240,960),clampf(size.y-reserved,200,490))

# An invitation can guide the player to its giver without accepting the
# quest or changing a saved HUD preference.
var offer_route := ""

func next_offer() -> String:
	if quest_states.has("trakt_step"):
		if quest_states.trakt_step < 80: return Journal.TRACK
		return Expedition.TRACK if quest_entry(Expedition.TRACK).status == "offered" else ""
	for id in Quests.CHAIN:
		if quest_entry(id).status == "offered": return id
	return Expedition.TRACK if quest_entry(Expedition.TRACK).status == "offered" else ""

func refresh_map_quest():
	if not map_open or not is_instance_valid(chart) or chart is WaypointChart: return
	chart.cellar_seals = quest_states.get("seals",0)
	var id := tracked_npc
	if not offer_route.is_empty() and quest_entry(offer_route).status == "offered": id = offer_route
	elif journal_entries.is_empty(): id = next_offer()
	if id.is_empty():
		chart.target = null
		inventory_text.text = L.t("Wybierz zadanie do śledzenia w dzienniku [J].")
		return
	var target_path := QuestGuide.target_path(id,quest_states,story_stage,expedition,story_accepted)
	chart.target = null if target_path.is_empty() or not map_world else map_world.get_node_or_null(target_path)
	var data := quest_entry(id)
	inventory_text.text = "%s  ·  %s" % [data.title,data.steps[data.index]]

func map_heading(at: Vector2) -> String:
	if Chart.Cellar.inside(at): return "Mill cellar" if L.english() else "Piwnica młyna"
	return "Plan wyrobiska" if Chart.Cave.inside(at) else "Mapa Traktu"

func update_map(p: Dictionary, angle: float):
	if not map_open or chart is WaypointChart: return
	chart.return_seconds = p.get("return_seconds",0)
	chart.locate(p.p,angle,p.chapel,p.get("waystones",[]))
	if not chart.town_plan: heading.text = map_heading(p.p)

func change_language(code: String):
	if code == L.selected: return
	L.apply(code)
	save_value("language",L.selected)
	languages.sync()
	# Rebuild the current page. No character selection, reconnect or reset.
	if settings_open: settings(current_tab)
	else:
		feedback.text = L.t("Błąd zapisu ustawień") if save_failed else ""
		home()

func show_guide():
	guide_page(false)

func guide_page(combat: bool):
	front_card()
	clear_page()
	lobby.hide()
	feedback.hide()
	settings_open = true
	placement.alignment = BoxContainer.ALIGNMENT_CENTER
	heading.text = L.t("Walka" if combat else "Jak grać")
	title_rule.hide()
	var line := HBoxContainer.new()
	if combat:
		var hero := wearer if in_session else {}
		var guide := CombatGuide.new(hero,header)
		page.add_child(guide)
		action(line,"Wstecz","back",show_guide)
		focus_when_shown.call_deferred(guide.tabs.get_node(Classes.id(hero)))
	else:
		page.add_child(Guide.new())
		var back := action(line,"Wstecz","back",home)
		action(line,"Walka","arena",guide_page.bind(true))
		focus_when_shown.call_deferred(back)
	page.add_child(line)
	action(line,"Sterowanie","settings",settings.bind(4))

func options_group(container: Control, title: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel",CryptTheme.surface(Color("#121116ce"),CryptTheme.BORDER,11))
	container.add_child(panel)
	var group := VBoxContainer.new()
	group.add_theme_constant_override("separation",7)
	panel.add_child(group)
	var label := Label.new()
	label.text = title
	label.add_theme_font_override("font",CryptTheme.heading_font())
	label.add_theme_font_size_override("font_size",18)
	label.add_theme_color_override("font_color",CryptTheme.GOLD)
	group.add_child(label)
	group.add_child(HSeparator.new())
	return group

func mark_profile():
	if not is_instance_valid(profiles): return
	for profile: Button in profiles.get_children():
		var changes: Dictionary = GameSettings.PROFILES[profile.get_meta("preset")]
		var current := true
		for key in changes:
			if prefs.option(key) != changes[key]: current = false
		profile.set_pressed_no_signal(current)

func settings(tab := 0):
	current_tab = tab
	front_card()
	clear_page()
	lobby.hide()
	feedback.hide()
	settings_open = true
	placement.alignment = BoxContainer.ALIGNMENT_CENTER
	title_rule.hide()
	heading.text = L.t("Ustawienia")
	var language := Label.new()
	language.text = L.t("Język")
	language.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	language.add_theme_color_override("font_color",CryptTheme.MUTED)
	language.add_theme_font_size_override("font_size",14)
	language.size_flags_horizontal = SIZE_EXPAND_FILL
	header.add_child(language)
	var picker := LanguagePicker.new()
	picker.name = "Language"
	picker.size_flags_vertical = SIZE_SHRINK_CENTER
	header.add_child(picker)
	picker.chosen.connect(change_language)
	var tabs := HBoxContainer.new()
	page.add_child(tabs)
	for i in 5:
		var button := Button.new()
		button.text = L.t(["Obraz","Dźwięk","Gra","Interfejs","Sterowanie"][i])
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.custom_minimum_size.y = 34
		button.add_theme_font_size_override("font_size",14)
		var active := CryptTheme.surface(Color("#503324"),CryptTheme.GOLD,9)
		active.border_width_bottom = 3
		button.add_theme_stylebox_override("pressed",active)
		button.add_theme_stylebox_override("hover_pressed",active)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.toggle_mode = true
		button.button_pressed = tab == i
		button.pressed.connect(settings.bind(i))
		tabs.add_child(button)
		if tab == i: focus_when_shown.call_deferred(button)
	var columns := BoxContainer.new()
	columns.custom_minimum_size = Vector2(656,204 if tab == 0 else 244)
	front_columns = columns
	fit_front()
	if tab == 0:
		profiles = HBoxContainer.new()
		page.add_child(profiles)
		for preset in GameSettings.PROFILES:
			var profile := Button.new()
			profile.set_meta("preset",preset)
			profile.text = L.t(preset)
			profile.tooltip_text = L.t("Profil grafiki · %s") % L.t(preset)
			profile.toggle_mode = true
			profile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			profile.pressed.connect(apply_profile.bind(preset))
			profiles.add_child(profile)
		mark_profile()
	page.add_child(columns)
	match tab:
		0:
			var mode := options_group(columns,"Wyświetlanie")
			var fullscreen := toggle(mode,"Pełny ekran","fullscreen")
			var resolution := option_row(mode,"Rozmiar okna","resolution",[0,960,1280,1600,1920,2560],["Dopasuj","960 × 540","1280 × 720","1600 × 900","1920 × 1080","2560 × 1440"])
			resolution.disabled = fullscreen.button_pressed
			fullscreen.toggled.connect(func(enabled): resolution.disabled = enabled)
			option_row(mode,"Limit FPS","limit",[30,60,90,100,120,144,165,240,0],["30","60","90","100","120","144","165","240","Bez limitu"])
			toggle(mode,"Synchronizacja pionowa","vsync")
			var world := options_group(columns,"Szczegóły świata")
			option_row(world,"Cienie","shadows",[0,25,60,100],["Wyłączone","Bliskie","Dalekie","Bardzo dalekie"])
			option_row(world,"Wygładzanie","msaa",[0,1,2],["Wyłączone","MSAA ×2","MSAA ×4"])
			slider(world,"Zasięg widzenia","distance",45,180," m")
			option_row(world,"FPS w tle","background_fps",[15,30,60,0],["15","30","60","Bez zmian"])
		1:
			var sound := options_group(columns,"Głośność")
			sound.add_theme_constant_override("separation",2)
			slider(sound,"Głośność główna","volume",0,100)
			slider(sound,"Muzyka","music",0,100)
			slider(sound,"Walka i zaklęcia","effects",0,100)
			slider(sound,"Otoczenie i interakcje","world_volume",0,100)
			slider(sound,"Szept czaszki","skull_volume",0,100)
			var listen := options_group(columns,"Odsłuch")
			listen.add_theme_constant_override("separation",4)
			action(listen,"Dźwięk zaklęcia","play",preview_audio.bind(false))
			action(listen,"Dźwięk skrzyni","play",preview_audio.bind(true))
			action(listen,"Odsłuchaj szept","play",preview_whisper).name = "WhisperPreview"
			toggle(listen,"Wycisz grę w tle","mute_background")
			toggle(listen,"Wycisz wszystko","mute_all")
		2:
			var input := options_group(columns,"Kamera i ruch")
			slider(input,"Czułość myszy","sensitivity",25,200)
			slider(input,"Pole widzenia","fov",55,100,"°")
			toggle(input,"Odwróć oś Y myszy","invert_y")
			toggle(input,"Przełączaj sprint","toggle_sprint").tooltip_text = L.t("Naciśnij klawisz sprintu raz, żeby biec, i ponownie, żeby iść.")
			var combat := options_group(columns,"Walka")
			toggle(combat,"Drgania kamery przy trafieniu","shake")
			toggle(combat,"Pauza przy trafieniu","hit_stop").tooltip_text = L.t("Na moment zatrzymuje ruch broni po celnym ciosie.")
			toggle(combat,"Liczby obrażeń","numbers")
			toggle(combat,"Znacznik trafienia","hit_marker")
			toggle(combat,"Kręgi wykrycia i pościgu","ranges")
		3:
			var interface := options_group(columns,"Interfejs gry")
			option_row(interface,"Skala interfejsu","ui_scale",[80,90,100,110,120],["80%","90%","100%","110%","120%"])
			toggle(interface,"Kursor gry w menu","game_cursor")
			toggle(interface,"Pokaż licznik FPS","fps")
			toggle(interface,"Śledzenie zadań na ekranie","quest_tracker")
			var reticle := options_group(columns,"Celownik")
			var preview_row := HBoxContainer.new()
			reticle.add_child(preview_row)
			var show_target := toggle(preview_row,"Pokaż celownik","crosshair")
			show_target.size_flags_horizontal = SIZE_EXPAND_FILL
			var sample_box := PanelContainer.new()
			sample_box.custom_minimum_size = Vector2(56,30)
			sample_box.add_theme_stylebox_override("panel",CryptTheme.surface(Color("#09090b"),CryptTheme.BORDER,2))
			preview_row.add_child(sample_box)
			var target := Reticle.new()
			sample_box.add_child(target)
			target.configure(prefs)
			preferences_changed.connect(target.configure.bind(prefs))
			var shape := option_row(reticle,"Kształt","reticle",[0,1,2,3],["Krzyż","Kropka","Okrąg","Otwarty krzyż"])
			var tint := option_row(reticle,"Kolor","reticle_color",[0,1,2,3,4],["Biały","Złoty","Miętowy","Limonkowy","Koralowy"])
			var width := slider(reticle,"Rozmiar","reticle_size",60,180)
			var enabled := func(on):
				shape.disabled = not on
				tint.disabled = not on
				width.editable = on
			enabled.call(show_target.button_pressed)
			show_target.toggled.connect(enabled)
		4:
			var controls := Controls.new()
			columns.add_child(controls)
			controls.setup(prefs,commit_preferences)
	var footer := HBoxContainer.new()
	page.add_child(footer)
	var back := action(footer,"Wstecz","back",home)
	back.size_flags_horizontal = SIZE_SHRINK_BEGIN
	if tab == 0:
		var gallery := action(footer,"Ekrany ładowania","map",show_gallery)
		gallery.name = "Gallery"
		gallery.size_flags_horizontal = SIZE_SHRINK_BEGIN
	save_status = Label.new()
	save_status.size_flags_horizontal = SIZE_EXPAND_FILL
	save_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	save_status.add_theme_font_size_override("font_size",13)
	update_save_status("Automatyczny zapis")
	footer.add_child(save_status)
	var reset := action(footer,"Domyślne","settings",confirm_reset.bind(tab))
	reset.size_flags_horizontal = SIZE_SHRINK_END

func preview_audio(ambient: bool):
	sample.stop()
	sample.stream = preload("res://art/audio/tommusic/chest.res") if ambient else preload("res://art/audio/tommusic/cast.res")
	sample.volume_db = -4.0 + linear_to_db(maxf(0.00001,prefs.option("world_volume" if ambient else "effects")/100.0))
	sample.play()

func preview_whisper():
	sample.stop()
	var level := clampf(float(prefs.option("skull_volume"))/100.0,0.0,1.0)
	if level <= 0.0: return
	sample.stream = preload("res://skull_voice.gd").preview()
	sample.volume_db = linear_to_db(level)
	sample.play()

func confirm_reset(tab: int):
	var dialog := ConfirmationDialog.new()
	dialog.title = L.t("Przywróć ustawienia")
	dialog.dialog_text = L.t("Przywrócić ustawienia domyślne i klawisze? Język i zapisane postacie pozostaną bez zmian.")
	dialog.ok_button_text = L.t("Przywróć")
	dialog.cancel_button_text = L.t("Anuluj")
	add_child(dialog)
	dialog.confirmed.connect(func():
		prefs.reset_options()
		Controls.reset(prefs)
		commit_preferences()
		settings(tab))
	dialog.visibility_changed.connect(func():
		if not dialog.visible: dialog.queue_free())
	dialog.popup_centered()

func option_row(parent: Control, title: String, key: String, values: Array, labels: Array) -> OptionButton:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var label := Label.new()
	label.text = title
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var picker := OptionButton.new()
	picker.name = key
	picker.custom_minimum_size.x = 143
	for item in labels: picker.add_item(L.t(item))
	picker.select(maxi(0,values.find(int(prefs.option(key)))))
	row.add_child(picker)
	picker.item_selected.connect(func(index): save_value(key,values[index]))
	return picker

func apply_profile(preset: String):
	prefs.apply_profile(preset)
	commit_preferences()
	settings()

func update_save_status(caption_text: String):
	if not is_instance_valid(save_status): return
	save_status.text = L.t("Błąd zapisu ustawień" if save_failed else caption_text)
	save_status.add_theme_color_override("font_color",CryptTheme.EMBER if save_failed else CryptTheme.TRACK)

func commit_preferences():
	save_failed = prefs.save(PATH) != OK
	if save_failed: push_warning("Nie udało się zapisać ustawień.")
	update_save_status("Zapisano")
	mark_profile()
	preferences_changed.emit()

func save_value(key: String, value: Variant):
	prefs.set_value("game",key,value)
	commit_preferences()

func slider(parent: Control, caption: String, key: String, low: int, high: int, unit := "%") -> HSlider:
	var line := HBoxContainer.new()
	parent.add_child(line)
	var label := Label.new()
	label.text = caption
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	line.add_child(label)
	var number := Label.new()
	number.add_theme_color_override("font_color",CryptTheme.GOLD)
	line.add_child(number)
	var bar := HSlider.new()
	bar.name = key
	bar.min_value = low
	bar.max_value = high
	bar.value = prefs.option(key)
	number.text = "%d%s" % [bar.value, unit]
	parent.add_child(bar)
	bar.drag_started.connect(func(): bar.set_meta("dragging",true))
	bar.value_changed.connect(func(value):
		number.text = "%d%s" % [value,unit]
		prefs.set_value("game",key,value)
		if bar.get_meta("dragging",false): preferences_changed.emit()
		else: commit_preferences())
	bar.drag_ended.connect(func(changed):
		bar.set_meta("dragging",false)
		if changed: commit_preferences())
	return bar

func toggle(parent: Control, caption: String, key: String) -> CheckButton:
	var box := CheckButton.new()
	box.name = key
	box.text = L.t(caption)
	if key == "fullscreen":
		box.button_pressed = prefs.fullscreen_for(DisplayServer.screen_get_usable_rect(get_window().current_screen).size)
	else:
		box.button_pressed = prefs.option(key)
	parent.add_child(box)
	box.toggled.connect(func(value): save_value(key, value))
	return box

const QuestGuide := preload("res://quest_guide.gd")
const QuestFolio := preload("res://quest_folio.gd")

# Journal entries contain localized steps and interaction keys. Refresh
# them on a settings change without replacing the selected objective.
var journal_language := ""
var journal_interact := ""

func sync_quests(states: Dictionary, chapel: int, owner: String, contract := {}, total := 0, accepted := false):
	if contract.is_empty(): contract = Expedition.restore({})
	var same_owner := owner == journal_owner and quest_states.has("trakt_step") == states.has("trakt_step")
	var interact := L.Bindings.keycap("interact")
	if same_owner and journal_language == L.selected and journal_interact == interact \
			and states == quest_states and chapel == story_stage and accepted == story_accepted \
			and contract == expedition and total == cave_size: return
	journal_language = L.selected
	journal_interact = interact
	var previous := journal_entries
	quest_states = states.duplicate()
	story_stage = chapel
	story_accepted = accepted
	expedition = contract.duplicate(true)
	cave_size = total
	journal_entries = QuestGuide.journal(states,chapel,contract,total,accepted)
	if states.has("trakt_step"):
		# Older characters may carry a bell stage. Only their mine can be
		# tracked alongside the new campaign.
		journal_entries.erase(Quests.STORY)
		if states.trakt_step < 80: journal_entries[Journal.TRACK] = Journal.entry(states)
	if not same_owner:
		if map_open and is_instance_valid(chart): chart.return_seconds = 0
		journal_owner = owner
		fresh_seal = ""
		completion.clear()
		tracked_npc = prefs.get_value("journal",owner,"")
		if tracked_npc == "off": tracked_npc = ""
		elif not journal_entries.has(tracked_npc): tracked_npc = first_active()
	else:
		# Compare the server's objective index, independent of text and locale.
		for id in previous:
			if id == Expedition.TRACK: continue
			if id == Journal.TRACK:
				var previous_step: int = previous[id].checkpoint
				if states.trakt_step > previous_step and in_session and not owner.is_empty():
					var old := Journal.chapter(previous_step)
					var complete := Journal.chapter(states.trakt_step) > old
					quest_audio.advance(complete)
					if complete:
						# Mark the previous chapter, never the incoming active one.
						fresh_seal = "Z%02d" % (old+1)
						completion.queue_seal(Journal.entry(states,old))
						completion.present(not visible)
				break
			var now := quest_entry(id)
			if now.index > previous[id].index:
				if in_session and not owner.is_empty(): quest_audio.advance(now.status == "done")
				break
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
			"Strazniczka", Quests.RAID: open_job(dialogue_topic)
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
	if not journal_owner.is_empty():
		prefs.set_value("journal",journal_owner,npc if not npc.is_empty() else "off")
		prefs.save(PATH)

func quest_entry(id: String) -> Dictionary:
	if quest_states.has("trakt_step") and id == Journal.TRACK:
		return Journal.entry(quest_states)
	return QuestGuide.entry(id,quest_states,story_stage,expedition,cave_size,story_accepted)

func dialogue_sheet(npc: String, data: Dictionary, words: String) -> HFlowContainer:
	clear_page()
	inventory_open = false
	dialog_npc = npc
	heading.text = Quests.JOBS[npc].name
	var book := QuestFolio.new()
	book.wearer = wearer
	page.add_child(book)
	book.dialogue(npc,data,L.t(words))
	var buttons := HFlowContainer.new()
	buttons.add_theme_constant_override("h_separation",6)
	buttons.add_theme_constant_override("v_separation",5)
	page.add_child(buttons)
	if book.first_option: focus_when_shown.call_deferred(book.first_option)
	else: focus_dialogue.call_deferred(weakref(buttons))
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
	if quest_states.has("trakt_step"):
		open_villager(npc)
		return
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
	var choices := [npc]
	for id in [Quests.RAID,Quests.STORY,Expedition.TRACK]:
		if quest_entry(id).status != "locked": choices.append(id)
	var labels := {"ready":"?   ","offered":"!   ","active":"W toku   ·   ","locked":"Zablokowane   ·   ","done":"Ukończone   ·   "}
	var cards := {}
	for id in choices: cards[id] = quest_entry(id)
	choices.sort_custom(func(a,b): return labels.keys().find(cards[a].status) < labels.keys().find(cards[b].status))
	for id in choices:
		var entry: Dictionary = cards[id]
		var callback := open_job.bind(id)
		if id == Quests.STORY: callback = open_briefing
		elif id == Expedition.TRACK: callback = open_expedition
		var button := action(topics,L.t(labels[entry.status])+entry.title,"journal",callback)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size.y = 44
		if entry.status in ["ready","offered"]: button.add_theme_color_override("font_color",CryptTheme.GOLD)
		else: button.modulate = CryptTheme.MUTED
	action(page,"Zakończ rozmowę","back",func(): resume_requested.emit())
	focus_when_shown.call_deferred(topics.get_child(0))

func open_villager(npc: String):
	clear_page()
	inventory_open = false
	dialog_npc = npc
	heading.text = Quests.JOBS[npc].name
	var step: int = quest_states.trakt_step
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",16)
	row.custom_minimum_size.x = clampf(size.x-120,260,572)
	page.add_child(row)
	var portrait := QuestFolio.face(npc)
	portrait.custom_minimum_size = Vector2(90,116) if size.x < 620 else Vector2(150,185)
	portrait.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(portrait)
	var topics := VBoxContainer.new()
	topics.size_flags_horizontal = SIZE_EXPAND_FILL
	topics.add_theme_constant_override("separation",7)
	row.add_child(topics)
	QuestFolio.label(topics,QuestFolio.ROLES[npc],17,CryptTheme.GOLD,true)
	QuestFolio.divider(topics)
	var relevant := npc == Journal.Story.npc(step)
	var line := Journal.Story.objective(step) if relevant else Journal.greeting(npc,step)
	QuestFolio.label(topics,line,15,CryptTheme.PAPER)
	var focus: Button
	if relevant:
		focus = action(topics,Journal.Story.title(step),"journal",story_requested.emit)
		CryptTheme.primary(focus)
	var service: Button
	match npc:
		"Kupiec": service = action(topics,"Pokaż towary","play",inventory.bind(true))
		"Zielarka": service = action(topics,"Poproś o leczenie","play",func():
			heal_requested.emit()
			resume_requested.emit())
		"Strazniczka":
			var mine := quest_entry(Expedition.TRACK)
			if mine.status != "locked":
				service = action(topics,mine.title,"journal",open_expedition)
				if not relevant and mine.status in ["ready","offered"]: CryptTheme.primary(service)
	if not focus: focus = service
	var back := action(topics,"Zakończ rozmowę","back",resume_requested.emit)
	for control in topics.get_children():
		if control is Button:
			control.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			control.custom_minimum_size.y = 40
	focus_when_shown.call_deferred(focus if focus else back)

func open_job(id: String):
	var job := Quests.job_for(id)
	var npc := "Strazniczka" if id == Quests.RAID else id
	var data := quest_entry(id)
	var words: String = job.offer
	match data.status:
		"locked":
			words = "Trwa leczenie rannych. Zajrzyj do mnie później." if npc == "Zielarka" else "Wróć, gdy dowiesz się, co stało się z gońcem."
			var offer := next_offer()
			if not offer.is_empty(): data.hint = quest_entry(offer).steps[0]
			elif not journal_entries.is_empty():
				var active: Dictionary = journal_entries[first_active()]
				data.hint = active.steps[active.index]
		"offered": data.hint = L.t(job.hints[0])
		"active": words = job.reminders[Quests.progress(quest_states,id)]
		"ready":
			words = job.ready
			data.hint = ""
		"done": words = job.thanks
	var buttons := dialogue_sheet(npc,data,words)
	dialogue_topic = id
	match data.status:
		"offered":
			var request := "quest/accept_orders/Strazniczka" if id == Quests.RAID else "quest/accept/" + npc
			CryptTheme.primary(action(buttons,"Przyjmij zadanie","join",func(): item_requested.emit(request)))
		"ready":
			if data.has("choices"):
				var book := page.get_child(0) as QuestFolio
				var claim := action(buttons,"Odbierz nagrodę","join",func():
					if not book.selected_prize.is_empty():
						item_requested.emit("quest/%s/%s" % [book.selected_prize,npc]))
				CryptTheme.primary(claim)
				claim.disabled = true
				book.prize_selected.connect(func(_action): claim.disabled = false)
			else:
				CryptTheme.primary(action(buttons,"Oddaj zadanie i odbierz nagrodę","join",func(): item_requested.emit("quest/claim/" + npc)))
		"active":
			action(buttons,"Pokaż cel na mapie","map",map_for_quest.bind(id))
		"locked": action(buttons,"Zobacz zadania","journal",open_journal)
		"done":
			if id == "Strazniczka" and Quests.progress(quest_states,Quests.RAID) < 0:
				CryptTheme.primary(action(buttons,"Zapytaj o czerwony wosk","journal",open_job.bind(Quests.RAID)))
			elif id == Quests.RAID and quest_entry(Quests.STORY).status == "offered":
				CryptTheme.primary(action(buttons,"Zapytaj o dzwon","journal",open_briefing))
			elif not next_offer().is_empty():
				action(buttons,"Następny trop","map",map_for_quest.bind(next_offer()))
	match npc:
		"Kupiec": action(buttons,"Pokaż towary","play",inventory.bind(true))
		"Zielarka": action(buttons,"Poproś o leczenie","play",func():
			heal_requested.emit()
			resume_requested.emit())
		"Strazniczka": action(buttons,"Inne sprawy","back",open_dialogue.bind(npc))
	action(buttons,"Zakończ rozmowę","back",func(): resume_requested.emit())

func map_for_quest(id: String):
	if journal_entries.has(id):
		select_track(id)
		open_map()
	elif quest_entry(id).status == "offered":
		open_map()
		offer_route = id
		refresh_map_quest()

func open_briefing():
	var data := quest_entry(Quests.STORY)
	var words: String = Quests.BELL_OFFER
	match data.status:
		"active","ready": words = Quests.bell_words(quest_states,story_stage)
		"done": words = Quests.BELL.thanks
		"locked": words = data.hint
	var buttons := dialogue_sheet("Strazniczka",data,words)
	dialogue_topic = Quests.STORY
	match data.status:
		"offered": CryptTheme.primary(action(buttons,"Przyjmij zadanie","join",func(): item_requested.emit("quest/accept_bell/Strazniczka")))
		"ready": CryptTheme.primary(action(buttons,"Oddaj zadanie i odbierz nagrodę","join",func(): item_requested.emit("quest/claim_bell/Strazniczka")))
		"active": action(buttons,"Pokaż cel na mapie","map",map_for_quest.bind(Quests.STORY))
		"done": CryptTheme.primary(action(buttons,"Zapytaj o wyrobisko","journal",open_expedition))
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
		var count := L.t("całą załogę") if cave_size <= 0 else L.t("wszystkich przeciwników (%d)") % cave_size
		data.hint = L.t("Za młynem zejdź przez wejście z latarnią [E]. Pokonaj %s w obu odnogach. Przed powrotem po zapłatę możesz zabrać próbkę rudy przy żyle.") % count
	elif data.status == "ready":
		data.hint = L.t("Zostaw wolne miejsce w plecaku na zapłatę w sprzęcie.") if not expedition.prize.is_empty() else ""
	var buttons := dialogue_sheet("Strazniczka",data,words)
	dialogue_topic = Expedition.TRACK
	var revision := str(expedition.clears)
	match data.status:
		"offered": CryptTheme.primary(action(buttons,"Przyjmij wyprawę","join",func(): item_requested.emit("cave/accept/"+revision)))
		"ready": CryptTheme.primary(action(buttons,"Odbierz zapłatę","join",func(): item_requested.emit("cave/claim/"+revision)))
		"active": action(buttons,"Pokaż cel na mapie","map",map_for_quest.bind(Expedition.TRACK))
	action(buttons,"Inne sprawy","back",open_dialogue.bind("Strazniczka"))
	action(buttons,"Zakończ rozmowę","back",func(): resume_requested.emit())

const Chronicle := preload("res://quest_chronicle.gd")

func open_journal():
	clear_page()
	inventory_open = false
	journal_open = true
	header.hide()
	settings_open = false
	var pages := {}
	if quest_states.has("trakt_step"):
		pages = Journal.pages(quest_states)
	else:
		for id in Quests.CHAIN: pages[id] = quest_entry(id)
	var mine := quest_entry(Expedition.TRACK)
	if mine.status != "locked": pages[Expedition.TRACK] = mine
	var initial := tracked_npc if not tracked_npc.is_empty() else first_active()
	if initial.is_empty(): initial = next_offer()
	var book := Chronicle.new()
	page.add_child(book)
	book.setup(card,pages,initial,tracked_npc)
	if book.tabs.has(fresh_seal):
		book.tabs[fresh_seal].stamp.imprint()
		fresh_seal = ""
	book.turned.connect(quest_audio.turn)
	book.map_requested.connect(map_for_quest)
	book.close_requested.connect(resume_requested.emit)
	book.track_requested.connect(func(id: String):
		select_track(id)
		book.tracked = tracked_npc
		book.inspect(book.step))

func open_trophies(preview := false):
	clear_page()
	inventory_open = false
	heading.text = L.t("Trofea Traktu")
	trophy_page = TrophyPage.new()
	page.add_child(trophy_page)
	trophy_page.build(wearer,size,preview)
	trophy_page.requested.connect(item_requested.emit)
	trophy_page.closed.connect(resume_requested.emit)

func open_vault():
	clear_page()
	inventory_open = false
	vault_open = true
	heading.text = L.t("Schowek osobisty")
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation",14)
	page.add_child(columns)
	for title in ["Plecak","Schowek"]:
		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel",CryptTheme.surface(Color("#141317"),CryptTheme.BORDER,10))
		columns.add_child(panel)
		var column := VBoxContainer.new()
		panel.add_child(column)
		var line := HBoxContainer.new()
		column.add_child(line)
		var caption := Label.new()
		caption.text = L.t(title)
		caption.add_theme_font_override("font",CryptTheme.heading_font())
		caption.add_theme_font_size_override("font_size",19)
		caption.add_theme_color_override("font_color",CryptTheme.GOLD)
		caption.size_flags_horizontal = SIZE_EXPAND_FILL
		line.add_child(caption)
		var count := Label.new()
		line.add_child(count)
		vault_counts.append(count)
		column.add_child(HSeparator.new())
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(303,220)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.follow_focus = true
		column.add_child(scroll)
		var rows := VBoxContainer.new()
		rows.size_flags_horizontal = SIZE_EXPAND_FILL
		scroll.add_child(rows)
		vault_lists.append(rows)
	caption(page,L.t("Kliknij przedmiot, aby przenieść go na drugą stronę. Mikstury i zwoje zostają w plecaku."))
	action(page,L.t("Wróć do gry  [Esc]"),"back",func(): resume_requested.emit())
	if wearer.has_all(["vault","bag"]): refresh_vault(wearer)

func refresh_vault(p: Dictionary):
	if vault_snapshot.get("bag") == p.bag and vault_snapshot.get("vault") == p.vault: return
	vault_snapshot = {"bag":p.bag.duplicate(),"vault":p.vault.duplicate()}
	for rows in vault_lists:
		for row in rows.get_children():
			rows.remove_child(row)
			row.queue_free()
	for key in p.bag:
		if p.bag[key] not in Bag.STACKS: vault_row(vault_lists[0],key,p.bag[key],p.vault.size() >= Bag.SIZE,p)
	for item in p.vault:
		vault_row(vault_lists[1],"take",item,Bag.first_free(p.bag).is_empty(),p)
	for rows in vault_lists:
		if rows.get_child_count() == 0: caption(rows,L.t("Brak sprzętu"))
	vault_counts[0].text = "%d / %d" % [p.bag.size(),Bag.SIZE]
	vault_counts[1].text = "%d / %d" % [p.vault.size(),Bag.SIZE]

func vault_row(rows: VBoxContainer, source: String, item: String, full: bool, p: Dictionary):
	var button := Inspector.Offer.new(item)
	button.text = Gear.title(Gear.base(item))
	if Gear.rune_count(item):
		button.text += "\n" + Gear.rune_names(item)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.icon = Gear.ui_texture(item)
	button.add_theme_constant_override("icon_max_width",28)
	button.custom_minimum_size.y = 40
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.tooltip_text = Economy.compare_tip(p,item) + (L.t("\nBrak miejsca.") if full else "")
	button.disabled = full
	button.wearer = p
	button.warning = L.t("Brak miejsca.") if full else ""
	for state in ["font_color","font_hover_color","font_disabled_color"]:
		button.add_theme_color_override(state,Gear.COLORS[Gear.tier(item)])
	button.pressed.connect(func(): item_requested.emit("vault/%s/%s" % [source,item]))
	rows.add_child(button)
