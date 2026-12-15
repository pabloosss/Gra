extends Control

const Stage := preload("res://camp_stage.gd")
const Style := preload("res://crypt_theme.gd")
const People := preload("res://people.gd")
const Journey := preload("res://journey.gd")

signal selected(id: String)
var stage := Stage.new()
var top := HBoxContainer.new()
var tools := HBoxContainer.new()
var footer := PanelContainer.new()
var info := HBoxContainer.new()
var actions := VBoxContainer.new()
var enter_actions := VBoxContainer.new()
var news := VBoxContainer.new()
var heading := Label.new()
var identity := Label.new()
var progress: Label
var experience: ProgressBar
var vitals: Label
var oath: Label
var effect: Label
var summary: Label
var roster: Array
var practice := false
var current := -1
var enter: Button

func setup(heroes: Array, preferred: String, training: bool):
	roster = heroes
	practice = training
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(stage)
	stage.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	stage.setup(roster)
	stage.picked.connect(show_hero)
	add_child(top)
	top.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	top.offset_top = 9
	label(top,heading,Style.GOLD,26,true)
	heading.text = "Postacie treningowe" if training else "Wybierz postać"
	if roster.is_empty(): heading.text = "Obóz treningowy" if training else "Obóz wędrowców"
	heading.size_flags_horizontal = SIZE_EXPAND_FILL
	heading.clip_text = true
	top.add_child(tools)
	tools.add_theme_constant_override("separation",1)
	var skin := Style.surface(Color("#151215"),Color("#866542"),16)
	skin.set_corner_radius_all(0)
	skin.border_width_bottom = 0
	skin.border_width_left = 0
	skin.border_width_right = 0
	skin.shadow_color = Color("#110e1477")
	skin.shadow_size = 8
	add_child(footer)
	footer.add_theme_stylebox_override("panel",skin)
	footer.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	footer.grow_vertical = GROW_DIRECTION_BEGIN
	footer.add_child(info)
	info.add_theme_constant_override("separation",16)
	var stats := VBoxContainer.new()
	stats.alignment = BoxContainer.ALIGNMENT_CENTER
	stats.add_theme_constant_override("separation",3)
	info.add_child(stats)
	info.add_child(news)
	news.size_flags_horizontal = SIZE_EXPAND_FILL
	news.alignment = BoxContainer.ALIGNMENT_CENTER
	news.add_theme_constant_override("separation",3)
	info.add_child(actions)
	info.add_child(enter_actions)
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	enter_actions.alignment = BoxContainer.ALIGNMENT_CENTER
	enter_actions.custom_minimum_size.x = 168
	label(stats,identity,Style.GOLD,20,true)
	identity.clip_text = true
	identity.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if roster.is_empty():
		identity.text = "Nie masz jeszcze postaci na tym koncie."
		stats.size_flags_horizontal = SIZE_EXPAND_FILL
		news.hide()
		actions.hide()
	else:
		progress = Label.new()
		experience = ProgressBar.new()
		vitals = Label.new()
		oath = Label.new()
		effect = Label.new()
		summary = Label.new()
		label(stats,progress,Style.PAPER,13)
		experience.custom_minimum_size.y = 4
		experience.show_percentage = false
		experience.add_theme_stylebox_override("background",Style.surface(Color("#40302a"),Color("#40302a"),0))
		experience.add_theme_stylebox_override("fill",Style.surface(Style.GOLD,Style.GOLD,0))
		stats.add_child(experience)
		label(stats,vitals,Style.MUTED,13)
		label(news,oath,Style.GOLD,15,true)
		label(news,effect,Style.PAPER,13)
		label(news,summary,Style.MUTED,13)
		effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		effect.max_lines_visible = 2
		summary.clip_text = true
		summary.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var first := roster.find_custom(func(entry): return entry.id == preferred)
		stage.choose(maxi(0,first),false)
	resized.connect(fit)
	footer.resized.connect(fit_stage)
	fit()

func label(parent: Control, item: Label, tint: Color, pixels: int, serif := false):
	item.add_theme_color_override("font_color",tint)
	item.add_theme_font_size_override("font_size",pixels)
	if serif: item.add_theme_font_override("font",Style.heading_font())
	parent.add_child(item)

func fit_stage():
	stage.offset_bottom = -footer.size.y

func fit():
	var narrow := size.x < 760
	var margin := 12 if narrow else 21
	top.offset_left = margin
	top.offset_right = -margin
	heading.add_theme_font_size_override("font_size",20 if narrow else 26)
	for button: Button in tools.get_children():
		button.text = "" if narrow else button.get_meta("caption")
		button.tooltip_text = button.get_meta("caption") if narrow else ""
	if not roster.is_empty():
		news.visible = not narrow
		var stats := identity.get_parent() as VBoxContainer
		stats.size_flags_horizontal = SIZE_EXPAND_FILL if narrow else SIZE_FILL
		stats.custom_minimum_size.x = 0 if narrow else minf(size.x*0.255,290)
	footer.offset_top = -clampf(size.y*0.19,102,114)
	fit_stage()

func show_hero(id: String):
	current = roster.find_custom(func(entry): return entry.id == id)
	var entry: Dictionary = roster[current]
	var xp := int(entry.get("xp",0))
	var level := Journey.level(xp)
	var key: String = entry.get("oath","spring")
	var pledge: Array = Journey.OATHS[key]
	var appearance := People.caption(People.index(entry))
	identity.text = "%s  ·  %s" % [entry.name,appearance]
	identity.tooltip_text = identity.text
	if identity.get_theme_font("font").get_string_size(identity.text,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x > 198:
		identity.text = entry.name
	progress.text = Journey.progress(xp)
	experience.min_value = Journey.THRESHOLDS[level-1]
	experience.max_value = Journey.THRESHOLDS[level] if level < Journey.THRESHOLDS.size() else experience.min_value+1
	experience.value = xp if level < Journey.THRESHOLDS.size() else experience.max_value
	vitals.text = "Życie  %d / %d     ·     Złoto  %d" % [entry.get("hp",5),entry.get("max_hp",5),entry.get("gold",0)]
	oath.text = "Przysięga · " + pledge[0]
	effect.text = {"spring":"Mikstury leczą o 2 więcej.","iron":"Broń biała i łuki zadają +1 obrażeń.","ember":"Kula ognia i broń magiczna zadają +1 obrażeń."}[key]
	effect.tooltip_text = pledge[1]
	summary.tooltip_text = ""
	if practice:
		summary.text = "Polana treningowa"
	elif entry.get("story_accepted",false):
		summary.text = ["Pokonaj Dzwonnika","Uruchom dzwon kaplicy","Wróć do Warty po nagrodę"][entry.chapel]
		summary.tooltip_text = Journey.QUEST[entry.chapel]
	elif entry.get("chapel",0) == 2:
		summary.text = "Dzwon znów bije"
	else:
		summary.text = "Osada pod Dzwonnicą"
		summary.tooltip_text = "Szukaj mieszkańców ze złotym wykrzyknikiem."
	if enter: enter.tooltip_text = "Wejdź jako %s" % entry.name
	selected.emit(id)

func _input(event):
	if not is_visible_in_tree() or roster.is_empty() or not event is InputEventKey or not event.pressed or event.echo: return
	match event.keycode:
		KEY_LEFT, KEY_RIGHT:
			var step := 1 if event.keycode == KEY_RIGHT else -1
			stage.choose(posmod(current + step,roster.size()))
		KEY_ENTER, KEY_KP_ENTER:
			var focus := get_viewport().gui_get_focus_owner()
			if focus != null and focus not in stage.names: return
			get_viewport().set_input_as_handled()
			enter.pressed.emit()
			return
		_: return
	get_viewport().set_input_as_handled()
