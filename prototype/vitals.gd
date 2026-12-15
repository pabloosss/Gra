extends Control

const CryptTheme := preload("res://crypt_theme.gd")
const NAMES := ["Życie", "Mana", "Kondycja"]
const COLORS := [Color("#d7635a"), Color("#67b7df"), Color("#a2bc79")]
const BADGES := [Rect2(76,0,13,14), Rect2(76,16,13,11), Rect2(76,32,13,14)]
const FILL := Rect2(0,47,64,6)
const HEIGHT := 91
var values: Array[int] = [-1, -1, -1]
var limits: Array[int] = [1, 1, 20]
var frame := CryptTheme.surface(Color("#17151af1"), Color("#766046"), 0)
var rail := StyleBoxTexture.new()
var health_trail := 0.0

func _ready():
	set_process(false)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	custom_minimum_size = Vector2(174, HEIGHT)
	frame.set_corner_radius_all(2)
	rail.texture = CryptTheme.HUD_ATLAS
	rail.region_rect = Rect2(0,38,32,7)
	rail.set_texture_margin(SIDE_LEFT,4)
	rail.set_texture_margin(SIDE_RIGHT,4)

func refresh(p: Dictionary):
	set_value(0, p.hp, p.max_hp)
	set_value(1, p.mana, p.max_mana)
	set_value(2, floori(p.stamina), 20)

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
	queue_redraw()

func _process(delta: float):
	var current := float(values[0]) / maxi(1,limits[0])
	health_trail = move_toward(health_trail,current,delta * 1.2)
	if health_trail <= current: set_process(false)
	queue_redraw()

func _draw():
	draw_style_box(frame, Rect2(Vector2.ZERO, size))
	var font := get_theme_default_font()
	for i in NAMES.size():
		var top := 5 + 27*i
		var hue: Color = COLORS[i]
		var badge: Rect2 = BADGES[i]
		draw_texture_rect_region(CryptTheme.HUD_ATLAS,Rect2(Vector2(9,top+3),badge.size),badge)
		draw_string(font, Vector2(30,top+12), NAMES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, CryptTheme.PAPER)
		var amount := "%d / %d" % [maxi(0,values[i]),limits[i]]
		draw_string(font, Vector2(30,top+12), amount, HORIZONTAL_ALIGNMENT_RIGHT, size.x-40, 13, hue.lightened(0.45))
		var track := Rect2(30, top+15, size.x-40, 8)
		draw_style_box(rail,track)
		var ratio := clampf(float(values[i])/maxi(1,limits[i]),0.0,1.0)
		if i == 0 and health_trail > ratio:
			draw_rect(Rect2(track.position+Vector2(2,2),Vector2((track.size.x-4)*health_trail,4)),CryptTheme.GOLD)
		if ratio > 0.0:
			var fill := Rect2(track.position+Vector2(2,2),Vector2(roundf((track.size.x-4)*ratio),4))
			var sample := Rect2(FILL.position,Vector2(FILL.size.x*ratio,FILL.size.y))
			draw_texture_rect_region(CryptTheme.HUD_ATLAS,fill,sample,hue)
