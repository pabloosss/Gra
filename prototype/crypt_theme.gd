extends Theme

const INK := Color("#181516")
const GOLD := Color("#daba84")
const PAPER := Color("#eee8db")

static func surface(base: Color, edge: Color, padding: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = base
	box.border_color = edge
	box.set_border_width_all(1)
	box.set_corner_radius_all(3)
	for side in [SIDE_LEFT,SIDE_RIGHT]:
		box.set_content_margin(side,padding)
	for side in [SIDE_TOP,SIDE_BOTTOM]:
		box.set_content_margin(side,padding / 2.0)
	return box

static func heading_font() -> SystemFont:
	var face := SystemFont.new()
	face.font_names = PackedStringArray(["Georgia","Noto Serif","DejaVu Serif"])
	return face

func _init():
	default_font_size = 15
	set_color("font_color","Label",PAPER)
	var normal := surface(Color("#302725"),Color("#534e44"),10)
	var hover := surface(Color("#45342b"),Color("#b28f58"),10)
	var active := surface(Color("#514437"),GOLD,10)
	var focus := surface(Color.TRANSPARENT,GOLD,0)
	focus.draw_center = false
	for type in ["Button","OptionButton"]:
		set_stylebox("normal",type,normal)
		set_stylebox("hover",type,hover)
		set_stylebox("pressed",type,active)
		set_stylebox("hover_pressed",type,active)
		set_stylebox("disabled",type,surface(INK,Color("#383c3e"),10))
		set_stylebox("focus",type,focus)
		set_color("font_color",type,PAPER)
		set_color("font_pressed_color",type,GOLD)
	set_stylebox("normal","LineEdit",surface(INK,Color("#716551"),10))
	set_stylebox("focus","LineEdit",focus)
	set_stylebox("panel","PanelContainer",surface(INK,Color("#796347"),18))
	set_stylebox("panel","PopupMenu",normal)
	set_constant("separation","VBoxContainer",5)
	set_constant("separation","HBoxContainer",8)

static func front_panel(landing: bool) -> StyleBoxFlat:
	var box := surface(Color("#181417ed"),Color("#806041"),18)
	box.set_corner_radius_all(0)
	if landing:
		box.bg_color = Color.TRANSPARENT
		box.set_border_width_all(0)
	else:
		box.shadow_color = Color("#07050699")
		box.shadow_size = 8
	return box

static func primary(button: Button):
	button.custom_minimum_size.y = 42
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	for state in ["normal","hover","pressed"]:
		var fill: Color = {"normal":Color("#63332c"),"hover":Color("#7f4232"),"pressed":Color("#472921")}[state]
		var trim := surface(fill,GOLD,14)
		trim.set_corner_radius_all(1)
		trim.border_width_bottom = 2
		button.add_theme_stylebox_override(state,trim)
