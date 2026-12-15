extends "res://camp_screen.gd"

signal submitted(hero_name: String, model: int, oath: String)
signal name_feedback(message: String)

var name_input := LineEdit.new()
var pledges: Array[Button] = []
var submit := Button.new()
var back := Button.new()
var model := People.FIRST_HERO
var oath: String
var effect := Label.new()

func setup():
	var looks: Array = []
	for i in People.HERO_NAMES.size():
		var id := People.FIRST_HERO + i
		var title := People.caption(id)
		if title == "Zakapturzony łotrzyk": title = "Łotr w kapturze"
		looks.append({"id":str(id),"model":id,"name":title})
	build(looks,true)
	stage.picked.connect(func(id: String):
		model = int(id)
		heading.text = "Nowa postać  ·  " + People.caption(model))
	stage.choose(0,false)
	back.text = "Wróć do obozu"
	back.set_meta("caption",back.text)
	back.flat = true
	Style.set_action_icon(back,"back",20)
	tools.add_child(back)

	var identity := VBoxContainer.new()
	identity.alignment = BoxContainer.ALIGNMENT_CENTER
	identity.custom_minimum_size.x = 204
	info.add_child(identity)
	var title := Label.new()
	label(identity,title,Style.GOLD,16,true)
	title.text = "Imię postaci"
	name_input.placeholder_text = "2–20 znaków"
	name_input.max_length = 20
	name_input.text_changed.connect(validate_name)
	identity.add_child(name_input)

	var vows := VBoxContainer.new()
	vows.size_flags_horizontal = SIZE_EXPAND_FILL
	vows.alignment = BoxContainer.ALIGNMENT_CENTER
	vows.add_theme_constant_override("separation",2)
	info.add_child(vows)
	var choices := HBoxContainer.new()
	vows.add_child(choices)
	var group := ButtonGroup.new()
	for key in Journey.OATHS:
		var button := Button.new()
		button.text = Journey.OATHS[key][0]
		button.tooltip_text = Journey.OATHS[key][1]
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		button.toggle_mode = true
		button.button_group = group
		button.toggled.connect(set_oath.bind(key))
		choices.add_child(button)
		pledges.append(button)
	label(vows,effect,Style.PAPER,13)
	effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	effect.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pledges[0].button_pressed = true

	var finish := VBoxContainer.new()
	finish.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_child(finish)
	submit.text = "Stwórz postać"
	Style.set_action_icon(submit,"new",20)
	Style.primary(submit)
	submit.disabled = true
	submit.pressed.connect(func():
		if not submit.disabled: submitted.emit(name_input.text.strip_edges(),model,oath))
	finish.add_child(submit)
	fit()
	name_input.grab_focus()

func validate_name(value: String):
	var clean := value.strip_edges()
	var valid := clean.is_valid_filename()
	submit.disabled = clean.length() < 2 or not valid
	name_feedback.emit("Imię zawiera niedozwolony znak." if not valid and not clean.is_empty() else "")

func set_oath(on: bool, key: String):
	if not on: return
	oath = key
	effect.text = "Przysięga · " + OATH_EFFECT[key]

func _input(event):
	if not is_visible_in_tree() or not event is InputEventKey or not event.pressed or event.echo: return
	if event.keycode not in [KEY_LEFT,KEY_RIGHT]: return
	var focus := get_viewport().gui_get_focus_owner()
	if not focus is Button or focus not in stage.names: return
	var step := 1 if event.keycode == KEY_RIGHT else -1
	stage.choose(posmod(model - People.FIRST_HERO + step,stage.names.size()))
	get_viewport().set_input_as_handled()
