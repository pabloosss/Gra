extends Control

const GUARD := preload("res://art/enemies/skeleton/Idle/Sword/Skeleton_Default_Idle_Sword.png")
var elapsed := 0.0

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visibility_changed.connect(func(): set_process(is_visible_in_tree()))

func _process(delta):
	elapsed += delta
	queue_redraw()

func _draw():
	draw_set_transform(Vector2.ZERO,0,size / Vector2(960,540))
	draw_rect(Rect2(0,0,960,540),Color("#151723"))
	draw_circle(Vector2(138,106),42,Color("#605461"))
	draw_circle(Vector2(138,106),35,Color("#b09a90"))
	for x in [98,862]:
		var origin := Vector2(x,304)
		draw_arc(origin,102,PI,TAU,33,Color("#34303b"),19)
		for side in [-1,1]:
			var column: int = x + side*102
			draw_rect(Rect2(column-10,302,20,150),Color("#34303b"))
		for i in 9:
			var angle := PI + i*PI/8
			var ray := Vector2.from_angle(angle)
			draw_line(origin+ray*93,origin+ray*111,Color("#201e2a"),3)
	draw_rect(Rect2(0,451,960,90),Color("#201c25"))
	for x in [62,898]:
		var flame := Vector2(x,366)
		draw_rect(Rect2(x-4,367,8,84),Color("#55404a"))
		draw_rect(Rect2(x-14,366,28,5),Color("#af7951"))
		for i in 7:
			var phase := fmod(elapsed * 0.7+i/7.0,1.0)
			var pos := flame + Vector2(sin(i+phase*6)*phase*9,-phase*41)
			draw_circle(pos,1+6*(1-phase),Color("#ffc276").lerp(Color("#ad5240"),phase))
	var frame := int(elapsed*6) % (GUARD.get_width()/64)
	draw_texture_rect_region(GUARD,Rect2(724,286,178,178),Rect2(frame*64,0,64,64))
