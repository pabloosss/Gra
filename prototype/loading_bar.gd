extends ProgressBar

# A moving band indicates a pending server response. Only a measured load
# gets a solid fill. The leading spark and the counter share the same value.
const EDGE := Color("#4b3426")
const BRASS := Color("#b18046")
const GOLD := Color("#ffdf9a")
const INK := Color("#0e0e15")
const INSET := 26.0
const HALF := 4.0
var ember := Color("#ef7628")
var light := Color("#ffe090")
var clock := 0.0
var displayed := 0.0
var haze := GradientTexture2D.new()
signal displayed_changed(percent: int)

func _init():
	show_percentage = false
	step = 0.01
	add_theme_stylebox_override("background",StyleBoxEmpty.new())
	add_theme_stylebox_override("fill",StyleBoxEmpty.new())
	mouse_filter = MOUSE_FILTER_IGNORE
	haze.width = 96
	haze.height = 96
	haze.fill = GradientTexture2D.FILL_RADIAL
	haze.fill_from = Vector2(0.5,0.5)
	haze.fill_to = Vector2(1.0,0.5)
	haze.gradient = Gradient.new()
	haze.gradient.offsets = PackedFloat32Array([0.0,0.19,0.48,1.0])
	haze.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0.55),Color(1,1,1,0.19),Color(1,1,1,0)])
	visibility_changed.connect(func(): set_process(is_visible_in_tree()))

func begin(hue: Color, gleam: Color, waiting: bool):
	ember = hue
	light = gleam
	indeterminate = waiting
	value = 0
	displayed = 0
	clock = 0
	displayed_changed.emit(0)
	queue_redraw()

func finish():
	value = 100
	displayed = value
	displayed_changed.emit(100)
	queue_redraw()

func _process(delta: float):
	clock = fmod(clock + delta,120.0)
	if not indeterminate:
		var old := floori(displayed)
		displayed = 100.0 if value >= 100.0 else move_toward(displayed,value,delta*maxf(72.0,(value-displayed)*13.0))
		if floori(displayed) != old: displayed_changed.emit(floori(displayed))
	queue_redraw()

func glow(at: Vector2, width: float, height: float, tint: Color):
	var extent := Vector2(width,height)
	draw_texture_rect(haze,Rect2(at-extent,2*extent),false,tint)

func bevel(pos: Vector2, width: float, height: float, tint: Color):
	var dx := Vector2(width,0)
	var dy := Vector2(0,height)
	draw_colored_polygon(PackedVector2Array([pos-dx,pos-dy,pos+dx,pos+dy]),tint)

func terminal(at: Vector2, side: int, lit: bool):
	draw_set_transform(at,0,Vector2(side,1))
	# Spearhead, two engraved wings and a faceted stone.
	bevel(Vector2(15,0),12,2.7,EDGE)
	bevel(Vector2(15,0),11,1.35,GOLD)
	for d in [-1,1]:
		var y := float(d)
		draw_polyline(PackedVector2Array([Vector2(12,0),Vector2(-1,y*13),Vector2(-13,y*6),Vector2(-29,y*6)]),BRASS,0.8,true)
		draw_colored_polygon(PackedVector2Array([Vector2(5,y*4),Vector2(-1,y*14),Vector2(-7,y*8),Vector2(-1,y*10)]),GOLD)
		draw_line(Vector2(-6,y*6.8),Vector2(-23,y*8.6),GOLD,0.65,true)
	bevel(Vector2.ZERO,11,11,INK)
	bevel(Vector2.ZERO,9,10,GOLD)
	bevel(Vector2.ZERO,8,9,EDGE)
	bevel(Vector2.ZERO,6,7,INK)
	bevel(Vector2.ZERO,4.6,5.6,ember if lit else BRASS.darkened(0.38))
	bevel(Vector2(0,-1),2.6,3,light if lit else GOLD.darkened(0.3))
	if lit: glow(Vector2.ZERO,15,16,Color(ember,0.47))
	draw_set_transform(Vector2.ZERO)

func band(left: float, right: float, top: float, bottom: float, a: Color, b: Color):
	if right <= left: return
	draw_polygon(PackedVector2Array([Vector2(left,top),Vector2(right,top),Vector2(right,bottom),Vector2(left,bottom)]),PackedColorArray([a,a,b,b]))

func spark(at: float):
	var pos := Vector2(at,0)
	var pulse := 0.86 + 0.14*sin(clock*7.0)
	glow(pos,50,21,Color(ember,pulse*0.68))
	glow(pos,14,13,Color(light,pulse*0.84))
	bevel(pos,1.6,10.6*pulse,Color(light,0.96))
	bevel(pos,12*pulse,1.3,Color.WHITE)
	glow(pos,5,7,Color.WHITE)
	for i in 12:
		var t := fmod(i*0.618+clock*(0.6+i%4*0.24),1.0)
		var offset := Vector2(-t*(8+i%5*7),-t*(6+(i*3)%14))
		var p := pos+offset
		if p.x > 0: draw_line(p,p+Vector2(1,1.6),Color(light,1-t),0.88,true)

func _draw():
	var w := size.x-2.0*INSET
	if w <= 0.0: return
	var y := size.y*0.5
	draw_set_transform(Vector2(INSET,y))
	# Two bevels around a recessed, blue-black trough.
	band(0,w,-7,7,Color("#241910"),EDGE)
	band(0,w,-6,6,GOLD,BRASS.darkened(0.32))
	band(0,w,-5,5,Color("#09070c"),Color("#352d31"))
	band(0,w,-HALF,HALF,Color("#090c12"),Color("#24202a"))
	var end := w * displayed * 0.01
	if indeterminate:
		var sweep := (0.5-0.5*cos(clock*PI))*w
		var radius := 0.18*w
		for side in [-1,1]:
			var x := clampf(sweep+side*radius,0.0,w)
			if absf(x-sweep) < 0.001: continue
			var weight := 1.0-absf(x-sweep)/radius
			draw_polygon(PackedVector2Array([Vector2(x,-HALF),Vector2(sweep,-HALF),
				Vector2(sweep,HALF),Vector2(x,HALF)]),
				PackedColorArray([Color(ember,weight),light,ember,Color(ember,weight*0.55)]))
		spark(sweep)
	elif end > 0:
		band(0,end,-HALF,0,light,ember)
		band(0,end,0,HALF,ember,ember.darkened(0.59))
		band(0,end,2.6,3.8,Color(ember,0.6),Color(light,0.85))
		# Irregular lights under the glass of the fill.
		for i in 11:
			var x := fmod(i*101.0+clock*(11+i%3*8),w)
			if x + 3 < end: glow(Vector2(x,0),minf(end-x,23),5,Color(light,0.38))
		spark(end)
	for i in range(1,4):
		var x := w*i*0.25
		for dy in [-1,1]:
			bevel(Vector2(x,dy*5.7),3.7,2.6,EDGE)
			bevel(Vector2(x,dy*5.7),2.5,1.65,GOLD)
	terminal(Vector2(INSET,y),-1,not indeterminate and end>0)
	terminal(Vector2(size.x-INSET,y),1,not indeterminate and displayed>=100)
