extends HBoxContainer

const Style := preload("res://crypt_theme.gd")
const L := preload("res://language.gd")
signal chosen(code: String)

func _init():
	add_theme_constant_override("separation",1)
	var group := ButtonGroup.new()
	for code: String in ["pl","en"]:
		var button := Button.new()
		button.name = code.to_upper()
		button.text = button.name
		button.tooltip_text = "Polski" if code == "pl" else "English"
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.toggle_mode = true
		button.button_group = group
		button.custom_minimum_size = Vector2(42,27)
		button.add_theme_font_size_override("font_size",13)
		button.add_theme_color_override("font_pressed_color",Color("#241710"))
		button.add_theme_color_override("font_hover_pressed_color",Color("#241710"))
		for state in ["pressed","hover_pressed"]:
			button.add_theme_stylebox_override(state,Style.surface(Style.GOLD,Color("#ffe3a3"),8))
		button.add_theme_stylebox_override("normal",Style.surface(Color("#17151aef"),Style.BORDER,8))
		button.pressed.connect(func(): chosen.emit(code))
		add_child(button)
	sync()

func sync():
	get_node("PL").set_pressed_no_signal(not L.english())
	get_node("EN").set_pressed_no_signal(L.english())
