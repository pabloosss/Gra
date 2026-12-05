extends TextureRect

var elapsed := 0.0

func _ready():
	texture = preload("res://art/trakt/obraz_traktu.webp")
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visibility_changed.connect(func(): set_process(is_visible_in_tree()))

func _process(delta):
	elapsed = fmod(elapsed + delta,60.0)
	queue_redraw()

func _draw():
	for i in 16:
		var cycle := fmod(elapsed / 6.0 + i * 0.37,1.0)
		var x := fmod(i * 197.0,960.0) / 960.0
		var point := Vector2(size.x*x + 8.0*sin(cycle*TAU+i),size.y*(0.94-cycle*0.42))
		draw_circle(point,1.2,Color(1.0,0.64,0.32,sin(cycle*PI)*0.63))
