extends Theme

const INK := Color("#141317")
const PANEL := Color("#1d1b20")
const BORDER := Color("#65513f")
const GOLD := Color("#e5bd80")
const PAPER := Color("#f2ebdd")
const MUTED := Color("#c6baaa")
const TRACK := Color("#a7bba3")
const EMBER := Color("#de9875")
const HEADER_ART := preload("res://art/trakt/obraz_traktu.webp")
const HUD_ATLAS := preload("res://art/ui/trakt_interface.res")
const Emblems := preload("res://stat_emblems.gd")
const ACTION_ICONS := {
	"appearance":preload("res://art/menu/appearance.svg"),
	"new":preload("res://art/menu/new.svg"),
	"delete":preload("res://art/menu/delete.svg"),
	"play":preload("res://art/menu/play.svg"),
	"join":preload("res://art/menu/join.svg"),
	"back":preload("res://art/menu/back.svg"),
	"settings":preload("res://art/menu/settings.svg"),
	"exit":preload("res://art/menu/exit.svg"),
}

static func set_action_icon(button: Button, key: String, width := 24):
	button.icon = ACTION_ICONS[key] if ACTION_ICONS.has(key) else Emblems.icon(key)
	button.add_theme_constant_override("icon_max_width",width)
	button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

# The hero is rendered at the window's native resolution above this static arch.
class Portrait extends Control:
	var named := false

	func _draw():
		var rect := Rect2(Vector2.ZERO,size)
		if not rect.has_area(): return
		var art := HEADER_ART
		var crop := Vector2(minf(art.get_width(),art.get_height()*size.aspect()),art.get_height())
		draw_texture_rect_region(art,rect,Rect2(Vector2((art.get_width()-crop.x)*0.74,0),crop),Color("#af9487"))
		var shadow := Color("#0d0e16ed")
		var middle := Color("#201b2444")
		for side in [0,1]:
			var y: float = size.y*side
			var h: float = size.y*(0.5-side)
			draw_polygon(PackedVector2Array([Vector2(0,y),Vector2(size.x,y),Vector2(size.x,y+h),Vector2(0,y+h)]),
				PackedColorArray([shadow,shadow,middle,middle]))
		for side in [-1,1]:
			var top := 49.0 if named else 4.0
			var center := Vector2(size.x*0.5,top)
			for offset in [0,4]:
				var w: float = size.x*0.5-6-offset
				var arch := PackedVector2Array()
				for i in 25:
					var f := i/24.0
					arch.append(center+Vector2(side*w*(2*f-f*f),offset+(size.y-top)*(0.17*f+0.27*f*f)))
				arch.append(Vector2(center.x+side*w,size.y-5))
				draw_polyline(arch,Color("#deaf6c77") if offset == 0 else Color("#e6bc803f"),1.0,true)
		draw_rect(rect,Color("#94724b"),false,1.0)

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

static var face: SystemFont

static func heading_font() -> SystemFont:
	if face: return face
	face = SystemFont.new()
	face.font_names = PackedStringArray(["Georgia","Noto Serif","DejaVu Serif"])
	face.disable_embedded_bitmaps = true
	return face

static func switch_icon(on: bool) -> ImageTexture:
	var x := 25 if on else 9
	var trim := "#edc284" if on else "#897664"
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="34" height="18">'
	svg += '<rect x="1" y="2" width="32" height="14" rx="6" fill="%s" stroke="%s"/>' % ["#704029" if on else "#120f16",trim]
	svg += '<circle cx="%d" cy="9" r="5" fill="%s"/>' % [x,trim]
	if on: svg += '<path d="M5 9l3 3 6-7" stroke="#ffe0a0" fill="none" stroke-width="2"/>'
	var image := Image.new()
	image.load_svg_from_string(svg+"</svg>")
	return ImageTexture.create_from_image(image)

func _init():
	default_font_size = 15
	set_color("font_color","Label",PAPER)
	var normal := surface(Color("#30282a"),BORDER,10)
	normal.border_width_bottom = 2
	var hover := surface(Color("#503831"),Color("#d9aa67"),10)
	hover.border_width_bottom = 2
	var active := surface(Color("#55352b"),GOLD,10)
	active.border_width_left = 3
	var focus := surface(Color.TRANSPARENT,Color("#f9d99c"),0)
	focus.draw_center = false
	focus.set_border_width_all(2)
	for type in ["Button","OptionButton"]:
		set_stylebox("normal",type,normal)
		set_stylebox("hover",type,hover)
		set_stylebox("pressed",type,active)
		set_stylebox("hover_pressed",type,active)
		set_stylebox("disabled",type,surface(Color("#242127"),Color("#4c4040"),10))
		set_stylebox("focus",type,focus)
		set_color("font_color",type,PAPER)
		set_color("font_hover_color",type,Color("#fff6e2"))
		set_color("font_pressed_color",type,GOLD)
		set_color("font_disabled_color",type,Color("#aea59b"))
		set_constant("h_separation",type,8)
	set_icon("checked","CheckButton",switch_icon(true))
	set_icon("unchecked","CheckButton",switch_icon(false))
	set_stylebox("normal","CheckButton",surface(Color("#211d21"),Color("#433932"),10))
	set_stylebox("pressed","CheckButton",surface(Color("#292427"),Color("#715a40"),10))
	set_stylebox("hover_pressed","CheckButton",hover)
	set_color("font_pressed_color","CheckButton",PAPER)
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
	var upright := StyleBoxLine.new()
	upright.color = BORDER
	upright.vertical = true
	set_stylebox("separator","VSeparator",upright)
	set_color("font_color","PopupMenu",PAPER)
	set_color("font_hover_color","PopupMenu",Color("#fff2d6"))
	set_constant("v_separation","PopupMenu",7)
	set_color("font_selected_color","LineEdit",PAPER)
	set_color("font_placeholder_color","LineEdit",MUTED)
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
	var box := surface(Color("#1b191dfc"),Color("#af8552"),16)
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
	var right := Color("#17131775")
	card.draw_polygon(PackedVector2Array([area.position,Vector2(area.end.x,area.position.y),area.end,Vector2(area.position.x,area.end.y)]),PackedColorArray([left,right,right,left]))
	card.draw_line(Vector2(2,header_bottom),Vector2(card.size.x-2,header_bottom),Color("#8d704f"))
	draw_inlay(card)

# Vector trim stays sharp with fractional window stretch and large UI scales.
static func draw_inlay(card: Control):
	card.draw_rect(Rect2(Vector2(4,4),card.size-Vector2(8,8)),Color("#c7975744"),false,1)
	var glint := Color("#ebc78a")
	var bronze := Color("#9c7041")
	for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN,Vector2.ONE]:
		var origin: Vector2 = Vector2(1,1) + corner * (card.size-Vector2(2,2))
		var mirror: Vector2 = Vector2.ONE-corner*2.0
		card.draw_set_transform(origin,0,mirror)
		card.draw_polyline(PackedVector2Array([Vector2(0,29),Vector2(0,0),Vector2(29,0)]),glint,1.3,true)
		card.draw_polyline(PackedVector2Array([Vector2(2,17),Vector2(6,13),Vector2(6,6),Vector2(13,6),Vector2(17,2)]),bronze,1,true)
		card.draw_colored_polygon(PackedVector2Array([Vector2(1,5),Vector2(5,1),Vector2(9,5),Vector2(5,9)]),glint)
		card.draw_circle(Vector2(5,5),1.6,Color("#673720"),true,-1,true)
	card.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

static func primary(button: Button):
	button.custom_minimum_size.y = 42
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	for state in ["normal","hover","pressed"]:
		var fill: Color = {"normal":Color("#713129"),"hover":Color("#904131"),"pressed":Color("#50211c")}[state]
		var trim := surface(fill,GOLD,14)
		trim.set_corner_radius_all(1)
		trim.border_width_bottom = 2
		button.add_theme_stylebox_override(state,trim)
