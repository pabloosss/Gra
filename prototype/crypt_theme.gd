extends Theme

const INK := Color("#181516")
const PANEL := Color("#221d20")
const BORDER := Color("#59473c")
const GOLD := Color("#daba84")
const PAPER := Color("#eee8db")
const MUTED := Color("#beb2a4")
const TRACK := Color("#a7bba3")
const EMBER := Color("#de9875")
const HEADER_ART := preload("res://art/trakt/obraz_traktu.webp")
const FRAME_CORNER := preload("res://art/ui/gothic/frames and bars/16px_outer_corner_01.png")
const HUD_ATLAS := preload("res://art/ui/trakt_interface.res")
const ACTION_ICONS := {
	"appearance":preload("res://art/menu/appearance.svg"),
	"new":preload("res://art/menu/new.svg"),
	"delete":preload("res://art/menu/delete.svg"),
	"play":preload("res://art/menu/play.svg"),
	"join":preload("res://art/menu/join.svg"),
	"back":preload("res://art/menu/back.svg"),
	"settings":preload("res://art/menu/settings.svg"),
	"exit":preload("res://art/menu/exit.svg"),
	"map":preload("res://art/ui/gothic/24px/24px_pocketwatch.png"),
	"journal":preload("res://art/ui/gothic/24px/24px_inkwell_and_quill.png"),
	"talents":preload("res://art/ui/gothic/24px/24px_crow.png"),
	"bag":preload("res://art/ui/gothic/24px/24px_satchel.png"),
	"stats":preload("res://art/ui/gothic/24px/24px_potion.png")
}

static func set_action_icon(button: Button, key: String, width := 24):
	button.icon = ACTION_ICONS[key]
	button.add_theme_constant_override("icon_max_width",width)
	button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

static func item_socket(highlighted: bool) -> StyleBoxTexture:
	var skin := StyleBoxTexture.new()
	skin.texture = HUD_ATLAS
	skin.region_rect = Rect2(38 if highlighted else 0,0,36,36)
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
		skin.set_texture_margin(side,11)
		skin.set_content_margin(side,4)
	return skin

static func surface(base: Color, edge: Color, padding: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = base
	box.border_color = edge
	box.set_border_width_all(1)
	box.set_corner_radius_all(2)
	for side in [SIDE_LEFT,SIDE_RIGHT]:
		box.set_content_margin(side,padding)
	for side in [SIDE_TOP,SIDE_BOTTOM]:
		box.set_content_margin(side,padding * 0.5)
	return box

static func heading_font() -> SystemFont:
	var face := SystemFont.new()
	face.font_names = PackedStringArray(["Georgia","Noto Serif","DejaVu Serif"])
	face.disable_embedded_bitmaps = true
	return face

func _init():
	default_font_size = 15
	set_color("font_color","Label",PAPER)
	var normal := surface(Color("#302829"),BORDER,10)
	var hover := surface(Color("#47352f"),Color("#bd966a"),10)
	var active := surface(Color("#50362e"),GOLD,10)
	active.border_width_left = 3
	var focus := surface(Color.TRANSPARENT,Color("#f9d99c"),0)
	focus.draw_center = false
	focus.set_border_width_all(2)
	for type in ["Button","OptionButton"]:
		set_stylebox("normal",type,normal)
		set_stylebox("hover",type,hover)
		set_stylebox("pressed",type,active)
		set_stylebox("hover_pressed",type,active)
		set_stylebox("disabled",type,surface(Color("#292427"),Color("#443c3a"),10))
		set_stylebox("focus",type,focus)
		set_color("font_color",type,PAPER)
		set_color("font_hover_color",type,Color("#fff6e2"))
		set_color("font_pressed_color",type,GOLD)
		set_color("font_disabled_color",type,Color("#b2a59a"))
		set_constant("h_separation",type,8)
	set_type_variation(&"EquipmentSlot",&"Button")
	var socket := item_socket(false)
	var marked_socket := item_socket(true)
	set_stylebox("normal","EquipmentSlot",socket)
	for state in ["hover","pressed","hover_pressed"]:
		set_stylebox(state,"EquipmentSlot",marked_socket)
	set_stylebox("normal","LineEdit",surface(Color("#141214"),Color("#766451"),10))
	set_stylebox("focus","LineEdit",focus)
	set_color("caret_color","LineEdit",GOLD)
	set_color("selection_color","LineEdit",Color("#714c37"))
	set_stylebox("panel","PanelContainer",surface(PANEL,BORDER,16))
	var popup := surface(Color("#231e20"),Color("#9c7951"),12)
	popup.shadow_color = Color("#07050699")
	popup.shadow_size = 6
	set_stylebox("panel","PopupMenu",popup)
	set_stylebox("hover","PopupMenu",hover)
	set_stylebox("panel","TooltipPanel",popup)
	set_color("font_color","TooltipLabel",PAPER)
	var divider := StyleBoxLine.new()
	divider.color = BORDER
	set_stylebox("separator","HSeparator",divider)
	for type in ["HScrollBar","VScrollBar"]:
		set_stylebox("scroll",type,surface(INK,Color("#342c2c"),4))
		set_stylebox("grabber",type,surface(Color("#76614f"),Color("#927656"),3))
		set_stylebox("grabber_highlight",type,surface(Color("#988065"),GOLD,3))
		set_stylebox("grabber_pressed",type,surface(GOLD,GOLD,3))
	var rail := surface(Color("#151215"),Color("#6b5848"),6)
	set_stylebox("slider","HSlider",rail)
	set_stylebox("grabber_area","HSlider",surface(Color("#795038"),Color("#ad8051"),6))
	set_stylebox("grabber_area_highlight","HSlider",surface(Color("#936347"),GOLD,6))
	var handle := preload("res://art/ui/gothic/frames and bars/slider_handle_01.png")
	set_icon("grabber","HSlider",handle)
	set_icon("grabber_highlight","HSlider",handle)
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

static func session_panel() -> StyleBoxFlat:
	var box := surface(Color("#211d1ffc"),Color("#917351"),16)
	box.set_content_margin(SIDE_TOP,10)
	box.set_content_margin(SIDE_BOTTOM,11)
	box.shadow_color = Color("#09070bbb")
	box.shadow_size = 10
	box.set_corner_radius_all(0)
	return box

static func draw_session_header(card: PanelContainer, header_bottom: float):
	var area := Rect2(2,2,card.size.x - 4,header_bottom - 2)
	if area.size.x < 1 or area.size.y < 1: return
	var original := HEADER_ART.get_size()
	var crop_height := minf(original.y,area.size.y*original.x/area.size.x)
	var crop := Rect2(0,(original.y-crop_height)*0.20,original.x,crop_height)
	card.draw_texture_rect_region(HEADER_ART,area,crop,Color("#a99c8ed9"))
	var left := Color("#171317f2")
	var right := Color("#17131738")
	card.draw_polygon(PackedVector2Array([area.position,Vector2(area.end.x,area.position.y),area.end,Vector2(area.position.x,area.end.y)]),PackedColorArray([left,right,right,left]))
	card.draw_line(Vector2(2,header_bottom),Vector2(card.size.x-2,header_bottom),Color("#8d704f"))
	# Mirror the original engraved corner into each corner of the cover.
	for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN,Vector2.ONE]:
		var origin: Vector2 = Vector2(1,1) + corner * (card.size-Vector2(2,2))
		var mirror: Vector2 = Vector2.ONE-corner*2.0
		card.draw_set_transform(origin,0,mirror)
		card.draw_texture(FRAME_CORNER,Vector2.ZERO,Color("#d2b58b"))
	card.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

static func primary(button: Button):
	button.custom_minimum_size.y = 42
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	for state in ["normal","hover","pressed"]:
		var fill: Color = {"normal":Color("#63332c"),"hover":Color("#7f4232"),"pressed":Color("#472921")}[state]
		var trim := surface(fill,GOLD,14)
		trim.set_corner_radius_all(1)
		trim.border_width_bottom = 2
		button.add_theme_stylebox_override(state,trim)
