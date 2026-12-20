extends Control

const L := preload("res://language.gd")
const Economy := preload("res://economy.gd")
const CryptTheme := preload("res://crypt_theme.gd")
const Emblems := preload("res://stat_emblems.gd")
const NAMES := ["Życie", "Mana", "Kondycja"]
const ICONS := ["max_hp","max_mana","stamina"]
const HUES := [Color("#ac253c"), Color("#2263ae"), Color("#197659")]
const LIGHT := [Color("#ff8470"), Color("#75ceff"), Color("#6fe7ae")]
const HEIGHT := 94
const STEP := 30
var values: Array[int] = [-1, -1, -1]
var limits: Array[int] = [1, 1, Economy.BASE_STAMINA]
var amounts: Array[String] = ["","",""]
var emblems: Array[Texture2D] = []
var health_trail := 0.0
var frame := CryptTheme.surface(Color("#19171afa"),Color("#826442"),0)
var rail := CryptTheme.surface(Color("#0d0b10"),Color("#574538"),0)

func _ready():
	set_process(false)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	custom_minimum_size = Vector2(192,HEIGHT)
	frame.shadow_color = Color("#0d090ccd")
	frame.shadow_size = 3
	for key in ICONS: emblems.append(Emblems.icon(key))
	# Keep all engraving and emblems in a static layer during damage animations.
	var art := Control.new()
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.show_behind_parent = true
	add_child(art)
	art.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	art.resized.connect(art.queue_redraw)
	art.draw.connect(draw_frame.bind(art))

func _notification(what: int):
	if what == NOTIFICATION_TRANSLATION_CHANGED: queue_redraw()

func refresh(p: Dictionary):
	set_value(0, p.hp, p.max_hp)
	set_value(1, p.mana, p.max_mana)
	set_value(2, floori(p.stamina), p.get("max_stamina",Economy.BASE_STAMINA))

func set_value(index: int, value: int, maximum: int):
	if values[index] == value and limits[index] == maximum: return
	if index == 0:
		if value < values[0] and maximum == limits[0] and value > 0:
			health_trail = maxf(health_trail, float(values[0]) / maxi(1,maximum))
			set_process(true)
		else:
			health_trail = 0.0
			set_process(false)
	values[index] = value
	limits[index] = maximum
	amounts[index] = "%d / %d" % [maxi(0,value),maximum]
	queue_redraw()

func _process(delta: float):
	var current := float(values[0]) / maxi(1,limits[0])
	health_trail = move_toward(health_trail,current,delta * 1.2)
	if health_trail <= current: set_process(false)
	queue_redraw()

func draw_frame(art: Control):
	art.draw_style_box(frame,Rect2(Vector2.ZERO,size))
	art.draw_line(Vector2(5,2),Vector2(size.x-5,2),Color("#cba27765"))
	for i in NAMES.size():
		var y := 17+i*STEP
		art.draw_style_box(rail,Rect2(23,y-12,size.x-30,24))
		var center := Vector2(18,y)
		art.draw_circle(center,14,Color("#100d0f"),true,-1,true)
		art.draw_circle(center,13,Color("#ad8857"),false,1,true)
		art.draw_circle(center,12,HUES[i].darkened(0.7),true,-1,true)
		art.draw_texture_rect(emblems[i],Rect2(center-Vector2(11,11),Vector2(22,22)),false)

func _draw():
	var font := get_theme_default_font()
	for i in NAMES.size():
		var y := 17+i*STEP
		var length := size.x-41
		var ratio := clampf(float(values[i])/maxi(1,limits[i]),0.0,1.0)
		if i == 0 and health_trail > ratio:
			draw_rect(Rect2(32,y-10,length*health_trail,20),CryptTheme.GOLD)
		if ratio > 0.0:
			var width := length*ratio
			draw_rect(Rect2(32,y-10,width,20),HUES[i])
			draw_rect(Rect2(32,y-10,width,1),LIGHT[i])
			draw_rect(Rect2(32,y-9,width,8),Color("#ffffff14"))
			draw_rect(Rect2(32,y+7,width,3),Color("#1009114d"))
			draw_rect(Rect2(31+width,y-10,1,20),LIGHT[i])
		var start := Vector2(39,y+5)
		var room := size.x-54
		var title := L.t(NAMES[i])
		draw_string_outline(font,start,title,HORIZONTAL_ALIGNMENT_LEFT,room,13,4,Color("#100a12bc"))
		draw_string(font,start,title,HORIZONTAL_ALIGNMENT_LEFT,room,13,CryptTheme.PAPER)
		draw_string_outline(font,start,amounts[i],HORIZONTAL_ALIGNMENT_RIGHT,room,13,4,Color("#100a12bc"))
		draw_string(font,start,amounts[i],HORIZONTAL_ALIGNMENT_RIGHT,room,13,Color("#fffbef"))
