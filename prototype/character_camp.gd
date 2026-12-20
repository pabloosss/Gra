extends "res://camp_screen.gd"

const Classes := preload("res://hero_classes.gd")
const Quests := preload("res://quests.gd")
const ACTS := ["I","II","III","IV","V"]

signal selected(id: String)
var actions := VBoxContainer.new()
var enter_actions := VBoxContainer.new()
var news := VBoxContainer.new()
var identity := Label.new()
var appearance: Label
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
	build(roster,false)
	stage.picked.connect(show_hero)
	heading.text = L.t("Obóz treningowy" if training else "Obóz wędrowców")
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
		identity.text = L.t("Nie masz jeszcze postaci na tym koncie.")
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
		appearance = Label.new()
		label(actions,appearance,Style.MUTED,13)
		appearance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		appearance.clip_text = true
		appearance.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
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
		summary.mouse_filter = MOUSE_FILTER_STOP
		effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		effect.max_lines_visible = 2
		summary.clip_text = true
		summary.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var first := roster.find_custom(func(entry): return entry.id == preferred)
		stage.choose(maxi(0,first),false)
	fit()

func fit():
	super.fit()
	var narrow := size.x < 760
	if not roster.is_empty():
		news.visible = not narrow
		var stats := identity.get_parent() as VBoxContainer
		stats.size_flags_horizontal = SIZE_EXPAND_FILL if narrow else SIZE_FILL
		stats.custom_minimum_size.x = 0 if narrow else minf(size.x*0.255,290)

func show_hero(id: String):
	current = roster.find_custom(func(entry): return entry.id == id)
	var entry: Dictionary = roster[current]
	var xp := int(entry.get("xp",0))
	var level := Journey.level(xp)
	var key: String = entry.get("oath","spring")
	var look := People.caption(People.index(entry))
	var profession := Classes.title(entry)
	identity.text = L.t("Klasa · %s") % profession
	identity.tooltip_text = "%s  ·  %s\n%s" % [entry.name,profession,Classes.specialty(entry)]
	identity.mouse_filter = MOUSE_FILTER_STOP
	appearance.text = L.t("Wygląd · %s") % look
	appearance.tooltip_text = appearance.text
	appearance.mouse_filter = MOUSE_FILTER_STOP
	progress.text = Journey.level_progress(xp)
	progress.tooltip_text = L.t("Łącznie %d PD") % xp
	progress.mouse_filter = MOUSE_FILTER_STOP
	experience.min_value = Journey.THRESHOLDS[level-1]
	experience.max_value = Journey.THRESHOLDS[level] if level < Journey.THRESHOLDS.size() else experience.min_value+1
	experience.value = xp if level < Journey.THRESHOLDS.size() else experience.max_value
	vitals.text = L.t("Życie  %d / %d     ·     Złoto  %d") % [entry.get("hp",5),entry.get("max_hp",5),entry.get("gold",0)]
	if Journey.OATHS.has(key):
		var pledge: Array = Journey.OATHS[key]
		oath.text = L.t("Przysięga · %s") % L.t(pledge[0])
		effect.text = L.t(OATH_EFFECT[key])
		effect.tooltip_text = L.t(pledge[1])
	else:
		oath.text = Classes.specialty(entry)
		effect.text = Classes.description(entry)
		effect.tooltip_text = effect.text
	show_campaign(entry)
	if enter: enter.tooltip_text = L.t("Wejdź jako %s") % entry.name
	selected.emit(id)

func show_campaign(entry: Dictionary):
	summary.tooltip_text = ""
	if practice:
		summary.text = L.t("Polana treningowa")
		return
	if entry.has("trakt_step"):
		var story := preload("res://corruption_script.gd")
		summary.text = ("II" if entry.trakt_step == 80 else "I") + " · " + story.title(entry.trakt_step)
		summary.tooltip_text = story.objective(entry.trakt_step)
		return
	var states: Dictionary = entry.get("quests",{})
	var chapel: int = entry.get("chapel",0)
	var accepted: bool = entry.get("story_accepted",chapel == 1)
	var bell := Quests.bell_stage(states,chapel,accepted)
	if bell > Quests.goal(Quests.STORY):
		summary.text = L.t("Dzwon znów bije")
		summary.tooltip_text = L.t(Quests.BELL.thanks)
		return
	# A legacy roster can include the bell without the individual quest states.
	if not accepted and not entry.has("quests"):
		summary.text = L.t("Osada pod Dzwonnicą")
		summary.tooltip_text = L.t("Szukaj mieszkańców ze złotym wykrzyknikiem.")
		return
	var id := Quests.STORY if accepted else next_act(states)
	var step := bell if id == Quests.STORY else Quests.progress(states,id)
	summary.text = L.t("Akt %s · %s") % [ACTS[Quests.CHAIN.find(id)],L.t(Quests.job_for(id).title)]
	summary.tooltip_text = L.t(Quests.objective(id,step))

# Old characters could start a later quest while the first one was still offered.
static func next_act(states: Dictionary) -> String:
	var offer := ""
	for act: String in Quests.CHAIN:
		var step := Quests.progress(states,act)
		if step >= 0 and step <= Quests.goal(act): return act
		if step < 0 and offer.is_empty(): offer = act
	return offer if not offer.is_empty() else Quests.STORY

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
