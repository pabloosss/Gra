extends Control

const CryptTheme := preload("res://crypt_theme.gd")
const NAMES := ["Życie", "Mana", "Kondycja"]
const COLORS := [Color("#cf5d59"), Color("#70acc9"), Color("#94ac76")]
var values: Array[int] = [-1, -1, -1]
var limits: Array[int] = [1, 1, 20]
var frame := CryptTheme.surface(Color("#17151af1"), Color("#766046"), 0)

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(192, 78)
	frame.set_corner_radius_all(2)

func refresh(p: Dictionary):
	set_value(0, p.hp, p.max_hp)
	set_value(1, p.mana, p.max_mana)
	set_value(2, floori(p.stamina), 20)

func set_value(index: int, value: int, maximum: int):
	if values[index] == value and limits[index] == maximum: return
	values[index] = value
	limits[index] = maximum
	queue_redraw()

func _draw():
	draw_style_box(frame, Rect2(Vector2.ZERO, size))
	var font := get_theme_default_font()
	for i in NAMES.size():
		var top := 6 + 23*i
		var hue: Color = COLORS[i]
		var y := float(top + 6)
		var gem := PackedVector2Array([Vector2(12,y-4),Vector2(16,y),Vector2(12,y+4),Vector2(8,y)])
		draw_colored_polygon(gem,hue)
		draw_line(gem[3],gem[0],hue.lightened(0.45),1.0,true)
		draw_string(font, Vector2(22,top+10), NAMES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, CryptTheme.PAPER)
		var amount := "%d / %d" % [maxi(0,values[i]),limits[i]]
		draw_string(font, Vector2(22,top+10), amount, HORIZONTAL_ALIGNMENT_RIGHT, size.x-34, 13, hue.lightened(0.45))
		var track := Rect2(22, top+14, size.x-34, 4)
		draw_rect(track,Color("#4a423d"))
		var ratio := clampf(float(values[i])/maxi(1,limits[i]),0.0,1.0)
		if ratio > 0.0:
			var fill := Rect2(track.position, Vector2(track.size.x*ratio,track.size.y))
			draw_rect(fill, hue.darkened(0.15))
			draw_line(fill.position,Vector2(fill.end.x,fill.position.y),hue.lightened(0.15),1)
