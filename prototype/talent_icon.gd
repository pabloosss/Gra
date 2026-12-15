extends Control

# Artwork uses a 64-unit square, shared by the tree and the larger detail panel.
const SUN := Color("#fff9bd")
const GOLD := Color("#ffce48")
const FIRE := Color("#ff6c14")
const EMBER := Color("#bc2516")
const SILVER := Color("#fff9ed")
const BLOOD := Color("#ff5547")
const RUBY := Color("#990635")
const ICE := Color("#d6fff5")
const AQUA := Color("#66edca")
const JADE := Color("#04706e")
const INK := Color("#181125")

var talent: String:
	set(value):
		if value == talent: return
		talent = value
		queue_redraw()

func _init(id: String):
	talent = id
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw():
	var scale_factor := minf(size.x,size.y) / 64.0
	if scale_factor <= 0.0: return
	draw_set_transform(size*0.5 - Vector2.ONE*32*scale_factor,0,Vector2.ONE*scale_factor)
	match talent:
		"twin":
			comet(Vector2(24,16))
			comet(Vector2(45,34))
		"blast":
			for i in 8:
				var ray := Vector2.UP.rotated(i*TAU/8)
				var side := ray.orthogonal()
				var tip := Vector2(32,32) + ray*(30 if i%2 == 0 else 34)
				var base := Vector2(32,32) + ray*10
				var points := PackedVector2Array([base+side*6,tip,base-side*6])
				draw_polygon(points,PackedColorArray([GOLD,FIRE,EMBER]))
				draw_polyline(points,Color(FIRE,0.6),0.7,true)
			draw_circle(Vector2(32,32),15,FIRE,true,-1,true)
			spark(32,32,18,SUN)
			spark(9,24,3,GOLD)
			spark(56,42,3,GOLD)
		"siphon":
			flame()
			drop(Vector2(32,36),Color("#74faff"),Color("#214bd3"))
		"echo":
			flame()
			draw_circle(Vector2(32,39),16,EMBER,true,-1,true)
			draw_circle(Vector2(32,39),13,GOLD,true,-1,true)
			spark(32,39,16,SUN)
			spark(10,14,5,GOLD)
			spark(55,23,4,SUN)
		"bleed":
			shape([25,4, 29,14, 39,29, 41,36, 39,43, 34,49, 26,51, 18,50, 11,45, 8,37, 10,29, 19,17],BLOOD,RUBY)
			shape([23,17, 16,33, 17,39, 23,46, 15,43, 12,37, 13,31],SILVER,BLOOD)
			shape([50,28, 57,43, 55,49, 50,52, 45,50, 43,44],BLOOD,RUBY)
			draw_circle(Vector2(42,56),3,BLOOD,true,-1,true)
			spark(41,17,6,SILVER)
		"cleave":
			shape([3,18, 8,29, 22,40, 40,43, 52,40, 40,51, 24,51, 12,45, 6,36],BLOOD,RUBY)
			shape([4,48, 21,41, 33,33, 42,21, 43,8, 52,16, 51,25, 45,35, 28,46, 13,49],SILVER,Color("#ef8481"))
			shape([4,48, 25,43, 41,34, 52,16, 50,30, 43,39, 23,48],SILVER)
			spark(19,22,11,SILVER)
			spark(52,47,8,BLOOD)
		"leech":
			shape([32,57, 8,33, 5,22, 10,13, 20,10, 27,13, 32,19, 38,13, 46,10, 55,14, 59,23, 55,34],BLOOD,RUBY)
			shape([32,57, 6,28, 17,36, 32,42, 48,36, 56,30],BLOOD,RUBY)
			shape([28,20, 36,20, 36,28, 45,28, 45,36, 36,36, 36,45, 28,45, 28,36, 19,36, 19,28, 28,28],SILVER,SUN)
			spark(51,11,7,SILVER)
		"frenzy":
			for i in 3:
				var offset := Vector2(i*14,i*3-3)
				shape([4,57, 7,35, 17,15, 31,7, 17,27, 21,24, 10,42],BLOOD,RUBY,offset)
				shape([4,57, 12,30, 24,13, 31,7, 18,25, 12,38],SILVER,BLOOD,offset)
		"dodge":
			shape([5,22, 32,22, 25,28],AQUA,JADE)
			shape([2,35, 24,33, 20,40],ICE,JADE)
			shape([5,49, 18,44, 13,50],AQUA,JADE)
			shape([29,7, 52,11, 42,34, 52,41, 59,43, 60,49, 54,54, 19,54, 17,48, 29,34, 35,16],ICE,JADE)
			shape([24,47, 35,35, 45,40, 35,40],JADE)
			shape([20,54, 53,54, 60,49, 55,57, 20,58],ICE,AQUA)
			shape([34,16, 50,19, 47,24, 32,21],JADE)
			spark(49,12,8,ICE)
		"counter":
			shape([4,32, 22,11, 22,23, 39,23, 49,27, 56,37, 57,48, 53,56, 49,43, 39,37, 22,37, 22,46],ICE,JADE)
			shape([4,32, 22,11, 18,27, 41,27, 52,33, 39,31],ICE)
			shape([24,52, 48,7, 57,6, 32,54, 22,59],AQUA,JADE)
			shape([22,59, 48,7, 52,7],ICE)
			spark(38,30,10,SILVER)
		"breath":
			shape([5,34, 10,23, 19,17, 29,18, 37,24, 44,26, 48,22, 48,16, 42,14, 39,17, 40,10, 48,8, 55,14, 56,24, 49,32, 39,34, 23,25, 15,26],ICE,JADE)
			shape([4,46, 11,34, 20,31, 31,35, 41,38, 52,36, 61,29, 55,41, 42,46, 21,39, 13,40],ICE,Color("#4488df"))
			shape([10,55, 16,45, 24,44, 38,50, 49,49, 41,55, 20,51],AQUA,JADE)
			spark(25,11,8,ICE)
		"veil":
			shape([32,4, 56,14, 53,37, 45,50, 32,61, 19,50, 11,37, 8,14],ICE,AQUA)
			shape([32,10, 50,18, 47,35, 42,46, 32,55, 22,46, 17,35, 14,18],JADE,INK)
			shape([32,10, 50,18, 47,35, 42,46, 32,55],AQUA,JADE)
			spark(32,30,17,ICE)
			spark(9,20,7,SILVER)
			spark(54,39,6,AQUA)

func comet(center: Vector2):
	shape([-21,24, -13,5, -12,-3, -6,-10, 4,-12, 12,-5, 12,4, 3,12, -9,14, -16,22, -13,13],FIRE,EMBER,center)
	shape([-15,16, -8,0, -4,-6, 5,-8, 9,-3, 7,5, 1,9, -6,9],SUN,FIRE,center)
	draw_circle(center,5,SUN,true,-1,true)

func flame():
	shape([15,51, 7,38, 11,21, 17,30, 24,19, 27,3, 40,15, 43,23, 49,14, 50,28, 57,33, 54,46, 44,56, 32,60],FIRE,EMBER)
	shape([31,57, 17,48, 14,35, 22,38, 33,15, 41,32, 48,28, 48,42, 43,51],SUN,FIRE)

func drop(center: Vector2, top: Color, bottom: Color):
	shape([0,-23, 12,-3, 14,6, 10,15, 0,19, -10,15, -14,6, -12,-3],top,bottom,center)
	shape([0,-23, 0,9, -10,15, -14,6, -12,-3],SILVER,top,center)
	shape([-10,15, 0,9, 10,15, 0,19],top,bottom,center)

func spark(x: float, y: float, radius: float, tint: Color):
	var points := PackedVector2Array()
	for i in 8:
		points.append(Vector2(x,y) + Vector2.UP.rotated(i*TAU/8) * (radius if i%2 == 0 else radius*0.32))
	draw_colored_polygon(points,tint)
	points.append(points[0])
	draw_polyline(points,Color(tint,0.6),0.7,true)

func shape(coords: Array, high: Color, low := Color.TRANSPARENT, offset := Vector2.ZERO):
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	for i in range(0,coords.size(),2):
		var point := Vector2(coords[i],coords[i+1])+offset
		points.append(point)
		colors.append(high if low.a == 0 else high.lerp(low,point.y/64.0))
	draw_polygon(points,colors)
	points.append(points[0])
	draw_polyline(points,Color(high,0.5),0.7,true)
