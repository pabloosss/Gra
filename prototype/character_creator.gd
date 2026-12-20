extends "res://camp_screen.gd"

const Classes := preload("res://hero_classes.gd")
const Gear := preload("res://gear.gd")

const Economy := preload("res://economy.gd")
const Stats := preload("res://character_stats.gd")

signal submitted(hero_name: String, model: int, points: Dictionary)
signal name_feedback(message: String)

var name_input := LineEdit.new()
var identity := VBoxContainer.new()
var points := {}
var rows := {}
var budget := Label.new()
var pips := HBoxContainer.new()
var left := Economy.STARTING_POINTS
var submit := Button.new()
var back := Button.new()
var model := People.FIRST_HERO
var specialty := Label.new()
var description := Label.new()
var emblem := TextureRect.new()
var class_bar := HBoxContainer.new()
var starter_icon := TextureRect.new()
var starter := Label.new()
var choose_class := Button.new()
var change_class := Button.new()

func setup():
	var looks: Array = []
	for i in People.HERO_NAMES.size():
		var id := People.FIRST_HERO + i
		looks.append({"id":str(id),"model":id,"name":People.caption(id)})
	build(looks,true)
	build_class_header()
	build_class_bar()
	stage.picked.connect(show_class)
	stage.choose(0,false)
	back.text = L.t("Wróć do obozu")
	back.set_meta("caption",back.text)
	back.flat = true
	Style.set_action_icon(back,"back",20)
	tools.add_child(back)
	change_class.set_meta("caption","Change class" if L.english() else "Zmień klasę")
	change_class.flat = true
	Style.set_action_icon(change_class,"back",20)
	change_class.pressed.connect(show_details.bind(false))
	tools.add_child(change_class)

	identity.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_child(identity)
	var title := Label.new()
	label(identity,title,Style.GOLD,16,true)
	title.text = L.t("Imię postaci")
	name_input.placeholder_text = L.t("2–20 znaków")
	name_input.max_length = 20
	name_input.text_changed.connect(validate_name)
	identity.add_child(name_input)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = SIZE_EXPAND_FILL
	grid.size_flags_vertical = SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation",10)
	grid.add_theme_constant_override("v_separation",3)
	info.add_child(grid)
	for key in ["strength","max_hp","dexterity","max_mana","spell_power","max_stamina"]:
		add_stat(grid,key)

	var finish := VBoxContainer.new()
	finish.alignment = BoxContainer.ALIGNMENT_CENTER
	finish.add_theme_constant_override("separation",7)
	info.add_child(finish)
	label(finish,budget,Style.GOLD,14,true)
	budget.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	finish.add_child(pips)
	for i in Economy.STARTING_POINTS:
		var pip := ColorRect.new()
		pip.custom_minimum_size.y = 4
		pip.size_flags_horizontal = SIZE_EXPAND_FILL
		pips.add_child(pip)
	submit.text = L.t("Stwórz postać")
	Style.set_action_icon(submit,"new",20)
	Style.primary(submit)
	submit.disabled = true
	submit.pressed.connect(func():
		if info.visible and not submit.disabled: submitted.emit(name_input.text.strip_edges(),model,points.duplicate()))
	finish.add_child(submit)
	refresh_points()
	show_details(false)

func build_class_bar():
	footer.add_child(class_bar)
	class_bar.add_theme_constant_override("separation",16)
	var socket := PanelContainer.new()
	socket.add_theme_stylebox_override("panel",Style.item_socket(false))
	socket.size_flags_vertical = SIZE_SHRINK_CENTER
	class_bar.add_child(socket)
	starter_icon.custom_minimum_size = Vector2(57,57)
	starter_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	starter_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	starter_icon.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	socket.add_child(starter_icon)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	class_bar.add_child(column)
	label(column,starter,Style.GOLD,18,true)
	var hint := Label.new()
	label(column,hint,Style.PAPER,14)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.text = "You start in a tunic. Equip your gear from your bag." if L.english() else "Zaczynasz w tunice. Sprzęt założysz z plecaka."
	choose_class.text = "Choose class" if L.english() else "Wybierz klasę"
	choose_class.custom_minimum_size = Vector2(170,40)
	choose_class.size_flags_vertical = SIZE_SHRINK_CENTER
	Style.set_action_icon(choose_class,"play",20)
	Style.primary(choose_class)
	choose_class.pressed.connect(show_details.bind(true))
	class_bar.add_child(choose_class)

func show_details(active: bool):
	stage.show_starting_look(active)
	back.visible = not active
	class_bar.visible = not active
	info.visible = active
	change_class.visible = active
	fit()
	if active:
		description.text = starter.text
		name_input.grab_focus()
		validate_name(name_input.text)
	else:
		name_feedback.emit("")
		description.text = Classes.description({"model":model})
		stage.names[model-People.FIRST_HERO].grab_focus()

func build_class_header():
	var column := VBoxContainer.new()
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation",1)
	top.add_child(column)
	top.move_child(column,0)
	tools.size_flags_vertical = SIZE_SHRINK_BEGIN
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",10)
	column.add_child(row)
	heading.reparent(row,false)
	heading.clip_text = false
	heading.size_flags_horizontal = SIZE_SHRINK_BEGIN
	row.add_child(VSeparator.new())
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	emblem.custom_minimum_size = Vector2(24,24)
	emblem.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(emblem)
	label(row,specialty,Style.PAPER,16)
	label(column,description,Style.PAPER,15)
	description.add_theme_constant_override("outline_size",3)

func show_class(id: String):
	model = int(id)
	var entry := {"model":model}
	var stat := Classes.stat(entry)
	heading.text = L.t("Klasa · %s") % Classes.title(entry)
	specialty.text = Classes.specialty(entry)
	specialty.add_theme_color_override("font_color",Style.Emblems.tint(stat))
	emblem.texture = Style.Emblems.icon(stat)
	description.text = Classes.description(entry)
	var item: String = Classes.INFO[Classes.id(entry)][2]
	starter.text = ("In your bag · %s" if L.english() else "W plecaku · %s") % Gear.title(item)
	starter_icon.texture = Gear.ui_texture(item)
	refresh_points()

func validate_name(value: String):
	var clean := value.strip_edges()
	var valid := clean.is_valid_filename()
	submit.disabled = left != 0 or clean.length() < 2 or not valid
	name_feedback.emit(L.t("Imię zawiera niedozwolony znak.") if not valid and not clean.is_empty() else "")

func add_stat(grid: GridContainer, key: String):
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = SIZE_EXPAND_FILL
	var skin := Style.surface(Style.PANEL,Style.BORDER,5)
	panel.add_theme_stylebox_override("panel",skin)
	panel.tooltip_text = L.t(Economy.DETAILS[key])
	grid.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",4)
	row.mouse_filter = MOUSE_FILTER_IGNORE
	panel.add_child(row)
	var icon := Stats.symbol(key,20)
	row.add_child(icon)
	var title := Label.new()
	label(row,title,Style.PAPER,14)
	title.text = L.t(Economy.NAMES[key])
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	var minus := step_button(row,key,-1)
	var value := Label.new()
	label(row,value,Style.Emblems.tint(key),16)
	value.custom_minimum_size.x = 25
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var plus := step_button(row,key,1)
	rows[key] = {"skin":skin,"title":title,"minus":minus,"value":value,"plus":plus,"icon":icon}
	points[key] = 0

func step_button(row: HBoxContainer, key: String, delta: int) -> Button:
	var button := Button.new()
	button.text = "+" if delta > 0 else "−"
	button.add_theme_font_size_override("font_size",17)
	button.add_theme_color_override("font_color",Style.GOLD)
	button.add_theme_color_override("font_disabled_color",Color("#726661"))
	for state in ["normal","hover","pressed","disabled"]:
		var shape := get_theme_stylebox(state,"Button").duplicate() as StyleBox
		for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
			shape.set_content_margin(side,1)
		button.add_theme_stylebox_override(state,shape)
	button.tooltip_text = "%s %s%d\n%s" % [L.t(Economy.NAMES[key]),button.text,Economy.training_gain(key),L.t(Economy.DETAILS[key])]
	button.pressed.connect(adjust.bind(key,delta))
	row.add_child(button)
	return button

func adjust(key: String, delta: int):
	if not points.has(key) or delta not in [-1,1]: return
	if left < delta or points[key]+delta < 0: return
	points[key] += delta
	left -= delta
	refresh_points()
	validate_name(name_input.text)

func refresh_points():
	if rows.is_empty(): return
	budget.text = L.t("Wolne punkty · %d") % left if left else L.t("Rozdano 4 punkty")
	for i in pips.get_child_count():
		pips.get_child(i).color = Style.GOLD if i < Economy.STARTING_POINTS-left else Style.BORDER
	var primary := Classes.stat({"model":model})
	for key: String in rows:
		var row: Dictionary = rows[key]
		var tint := Style.Emblems.tint(key)
		var total: int = Economy.BASE_STATS[key] + points[key] * Economy.training_gain(key)
		row.value.text = str(total)
		row.skin.border_color = tint.darkened(0.27) if key == primary else Color("#413638")
		row.skin.bg_color = Style.PANEL.lerp(tint,0.10) if points[key] else Style.PANEL
		row.title.add_theme_color_override("font_color",tint if key == primary else Style.PAPER)
		row.minus.disabled = points[key] == 0
		row.plus.disabled = left == 0

func fit():
	super.fit()
	var compact := size.x < 900
	identity.custom_minimum_size.x = clampf(size.x*0.19,128,220)
	info.add_theme_constant_override("separation",9 if compact else 16)
	# Keep the +/- buttons still when the last point enables submission.
	submit.custom_minimum_size.x = 160 if compact else 180
	submit.add_theme_font_size_override("font_size",13 if compact else 15)
	budget.add_theme_font_size_override("font_size",13 if compact else 14)
	for row in rows.values():
		row.title.add_theme_font_size_override("font_size",12 if compact else 14)
		row.icon.custom_minimum_size = Vector2.ONE*(17 if compact else 21)
		for button in [row.minus,row.plus]:
			button.custom_minimum_size = Vector2(28,26) if compact else Vector2(35,29)

func _input(event):
	if not is_visible_in_tree() or not event is InputEventKey or not event.pressed or event.echo: return
	if info.visible:
		if event.keycode == KEY_ESCAPE:
			show_details(false)
			get_viewport().set_input_as_handled()
		return
	var focus := get_viewport().gui_get_focus_owner()
	if not focus is Button or focus not in stage.names: return
	if event.keycode in [KEY_ENTER,KEY_KP_ENTER]:
		show_details(true)
		get_viewport().set_input_as_handled()
		return
	if event.keycode not in [KEY_LEFT,KEY_RIGHT]: return
	var step := 1 if event.keycode == KEY_RIGHT else -1
	stage.choose(posmod(model - People.FIRST_HERO + step,stage.names.size()))
	get_viewport().set_input_as_handled()
