extends TextureRect

var elapsed := 0.0
var shade := GradientTexture2D.new()

func _ready():
	texture = preload("res://art/trakt/obraz_traktu.webp")
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.gradient = Gradient.new()
	shade.gradient.offsets = PackedFloat32Array([0.0,0.28,0.56,0.80,1.0])
	shade.gradient.colors = PackedColorArray([
		Color("#100f12ed"),Color("#171315e6"),Color("#19121599"),
		Color("#27181a0c"),Color("#26141a18")])
	shade.width = 256
	shade.height = 1
	shade.fill_from = Vector2.ZERO
	shade.fill_to = Vector2.RIGHT
	visibility_changed.connect(func(): set_process(is_visible_in_tree()))

func _process(delta):
	elapsed = fmod(elapsed + delta,84.0)
	queue_redraw()

func _draw():
	if not shade.gradient: return
	draw_texture_rect(shade,Rect2(Vector2.ZERO,size),false)
	for i in 20:
		var cycle := fmod(elapsed / 7.0 + i * 0.37,1.0)
		var x := fmod(i * 197.0,960.0) / 960.0
		var point := Vector2(size.x*x + 8.0*sin(cycle*TAU+i),size.y*(0.94-cycle*0.42))
		draw_circle(point,1.2,Color(1.0,0.64,0.32,sin(cycle*PI)*0.63),true,-1.0,true)
