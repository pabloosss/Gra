extends Theme

const INK := Color("#181c20")
const GOLD := Color("#ddbf85")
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

func _init():
	default_font_size = 15
	set_color("font_color","Label",PAPER)
	var normal := surface(Color("#292d2f"),Color("#534e44"),10)
	var hover := surface(Color("#343a3b"),Color("#b28f58"),10)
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
	set_stylebox("panel","PanelContainer",surface(INK,Color("#75654e"),18))
	set_stylebox("panel","PopupMenu",normal)
	set_constant("separation","VBoxContainer",5)
	set_constant("separation","HBoxContainer",8)
