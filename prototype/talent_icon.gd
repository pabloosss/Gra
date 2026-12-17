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
const FROST := Color("#69ceff")
const COBALT := Color("#224fbe")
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
		"fan":
			shape([32,60, 23,16, 25,8, 32,3, 39,8, 41,16],FIRE,EMBER)
			shape([32,46, 27,16, 32,7, 37,16],SUN,FIRE)
			for side in [-1,1]:
				var head := Vector2(32+side*21,25)
				shape([32,58, head.x-7,30, head.x-8,23, head.x-4,17, head.x+4,17, head.x+8,23, head.x+7,30],FIRE,EMBER)
				shape([32+side*8,43, head.x-4,25, head.x+4,25],GOLD,FIRE)
				draw_circle(head,5,SUN,true,-1,true)
			draw_circle(Vector2(32,13),5,SUN,true,-1,true)
		"scatter":
			var impact := Vector2(24,46)
			draw_circle(impact,14,EMBER,true,-1,true)
			draw_circle(impact,13,GOLD,false,3,true)
			draw_circle(impact,7,INK,true,-1,true)
			shape([3,5, 23,29, 25,42, 16,33],FIRE,EMBER)
			shape([5,9, 20,28, 24,42],SUN,FIRE)
			shape([24,46, 34,20, 45,10, 55,25],FIRE,EMBER)
			comet(Vector2(48,17))
			spark(24,46,11,SUN)
		"chain":
			flame()
			shape([23,23, 31,16, 31,8, 41,18, 44,25],GOLD,FIRE)
			shape([17,44, 13,38, 14,29, 21,22, 32,19, 43,22, 50,29, 51,38, 47,44, 41,46, 40,54, 24,54, 23,46],SILVER,GOLD)
			shape([18,30, 30,35, 27,41, 20,40, 17,36],INK)
			shape([46,30, 34,35, 37,41, 44,40, 47,36],INK)
			shape([32,39, 36,46, 28,46],EMBER)
			for x in [29,35]:
				draw_line(Vector2(x,49),Vector2(x,55),EMBER,2,true)
			for side in [-1,1]:
				shape([32+side*18,29, 32+side*28,12, 32+side*29,23],SUN,FIRE)
				shape([32+side*17,44, 32+side*30,49, 32+side*27,56],GOLD,EMBER)
			spark(17,25,6,SUN)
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
		"interrupt":
			var center := Vector2(28,35)
			draw_circle(center,24,SILVER,true,-1,true)
			draw_circle(center,20,RUBY,true,-1,true)
			shape([10,31, 16,20, 28,16, 44,26, 42,44, 30,53, 16,48],BLOOD,RUBY)
			for rivet in [Vector2(12,35),Vector2(20,21),Vector2(40,45),Vector2(31,51)]:
				draw_circle(rivet,1.8,SILVER,true,-1,true)
			draw_circle(center,8,SILVER,true,-1,true)
			shape([36,10, 49,18, 30,32, 38,36, 12,60, 22,40, 17,35],INK)
			shape([60,3, 42,22, 27,33, 35,37, 15,53, 26,38, 22,35, 41,10],SILVER,BLOOD)
			shape([43,22, 61,24, 56,30],BLOOD,RUBY)
			shape([37,20, 23,4, 33,6],BLOOD,RUBY)
			spark(40,20,14,SILVER)
		"shockwave":
			shape([22,34, 52,4, 59,10, 31,40],BLOOD,RUBY)
			shape([45,8, 51,2, 61,10, 55,16],SILVER,BLOOD)
			shape([8,24, 21,10, 48,34, 35,48],SILVER,Color("#a48191"))
			shape([13,30, 27,14, 41,27, 27,43],BLOOD,RUBY)
			shape([21,28, 27,21, 34,27, 27,34],SILVER,BLOOD)
			for side in [-1,1]:
				shape([32+side*9,53, 32+side*24,47, 32+side*29,34, 32+side*29,49, 32+side*21,57],BLOOD,RUBY)
				shape([32,49, 32+side*18,42, 32+side*22,37, 32+side*18,49],SILVER,BLOOD)
			spark(32,48,13,SILVER)
		"execute":
			shape([5,4, 12,30, 17,29],BLOOD,RUBY)
			shape([18,3, 24,23, 29,26],SILVER,BLOOD)
			shape([46,5, 55,8, 36,60, 28,57],BLOOD,RUBY)
			shape([41,9, 60,16, 54,32, 35,25],SILVER,BLOOD)
			shape([9,15, 23,21, 37,16, 40,29, 27,33, 24,40, 27,54, 11,45, 5,34],SILVER,Color("#a48191"))
			shape([9,15, 11,30, 16,38, 28,49, 31,58, 16,52, 7,43, 3,33, 4,23],SILVER,BLOOD)
			shape([9,15, 8,30, 12,39, 19,47, 31,58, 16,52, 7,43, 3,33, 4,23],SILVER)
			shape([34,10, 48,15, 42,32, 28,27],BLOOD,RUBY)
			shape([38,15, 43,22, 37,27, 33,20],SILVER)
			spark(12,44,8,SILVER)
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
		"frost":
			var center := Vector2(32,32)
			for i in 6:
				var ray := Vector2.UP.rotated(i*TAU/6)
				var arm := center + ray*14
				crystal(center,center+ray*30,3.8,FROST,COBALT)
				for side in [-1,1]:
					draw_line(arm,center+ray*22+ray.orthogonal()*side*8,FROST,4,true)
			shape([32,19, 43,26, 43,38, 32,45, 21,38, 21,26],ICE,FROST)
			shape([32,23, 40,28, 40,36, 32,41, 24,36, 24,28],FROST,COBALT)
			spark(32,32,8,SILVER)
		"frostbite":
			shape([17,7, 44,11, 36,32, 45,40, 55,42, 59,47, 57,54, 16,54, 15,44, 22,29],SILVER,Color("#736780"))
			shape([15,6, 46,10, 43,19, 17,15],ICE,FROST)
			shape([21,23, 40,27, 38,31, 21,28],INK)
			shape([30,23, 37,24, 35,32, 29,30],ICE,FROST)
			shape([16,49, 53,50, 59,47, 58,55, 16,55],ICE,FROST)
			crystal(Vector2(19,58),Vector2(4,23),8,FROST,COBALT)
			crystal(Vector2(20,59),Vector2(31,30),7,FROST,COBALT)
			crystal(Vector2(23,58),Vector2(46,39),6,FROST,COBALT)
			spark(11,38,6,ICE)
			spark(50,24,8,FROST)
		"shatter":
			crystal(Vector2(28,29),Vector2(21,3),9,AQUA,JADE)
			crystal(Vector2(37,27),Vector2(56,7),7,AQUA,JADE)
			crystal(Vector2(41,36),Vector2(62,31),6,AQUA,JADE)
			crystal(Vector2(37,42),Vector2(50,60),6,AQUA,JADE)
			crystal(Vector2(26,42),Vector2(9,54),7,AQUA,JADE)
			crystal(Vector2(21,33),Vector2(3,19),6,AQUA,JADE)
			spark(31,35,19,ICE)
			spark(7,38,4,AQUA)
			spark(39,9,4,ICE)
			spark(27,57,4,AQUA)

func crystal(base: Vector2, tip: Vector2, width: float, light: Color, dark: Color):
	var side := (tip-base).normalized().orthogonal()*width
	var ridge := base.lerp(tip,0.42)
	var points := PackedVector2Array([base,ridge+side,tip,ridge-side])
	draw_polygon(points,PackedColorArray([dark,light,ICE,dark]))
	draw_colored_polygon(PackedVector2Array([base,ridge+side,tip]),light)
	draw_line(ridge+side,tip,ICE,1.8,true)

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
