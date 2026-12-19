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
const AMETHYST := Color("#8c47d3")
const LILAC := Color("#edb7ff")
const VENOM := Color("#bbf855")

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
	if minf(size.x,size.y) <= 0.0: return
	_place_art()
	_symbol(talent)

func _place_art(x := 32.0, y := 32.0, zoom := 1.0, angle := 0.0):
	var unit := minf(size.x,size.y) / 64.0
	var center := size*0.5 + Vector2(x-32,y-32)*unit
	draw_set_transform(center - Vector2(32,32).rotated(angle)*unit*zoom,angle,Vector2.ONE*unit*zoom)

# Reuse a base symbol at another size or angle inside a branch or skill icon.
func _stamp(id: String, x: float, y: float, zoom: float, angle := 0.0):
	_place_art(x,y,zoom,angle)
	_symbol(id)
	_place_art()

func _symbol(id: String):
	match id:
		"rage":
			flame()
			shape([6,19, 20,27, 44,27, 58,19, 51,41, 32,57, 13,41],BLOOD,RUBY)
			shape([10,29, 29,36, 23,41, 14,39],SUN,GOLD)
			shape([54,29, 35,36, 41,41, 50,39],SUN,GOLD)
			shape([22,49, 32,43, 42,49, 32,47],SUN)
		"reap":
			shape([17,15, 23,11, 48,55, 42,60],GOLD,FIRE)
			shape([6,29, 13,13, 30,5, 48,10, 58,23, 59,44, 49,30, 34,24, 23,25],SILVER,BLOOD)
			shape([23,25, 34,19, 50,27, 59,44, 46,31, 32,26],SILVER)
			shape([13,15, 20,8, 29,18, 19,25],BLOOD,RUBY)
			spark(17,15,7,SUN)
			spark(14,47,10,BLOOD)
		"block":
			draw_circle(Vector2(28,36),24,GOLD,true,-1,true)
			draw_circle(Vector2(28,36),20,COBALT,true,-1,true)
			draw_circle(Vector2(28,36),13,FROST,false,3,true)
			draw_circle(Vector2(28,36),7,SILVER,true,-1,true)
			shape([7,3, 43,19, 52,61, 36,26],SILVER,FROST)
			spark(44,20,19,SUN)
		"aegis":
			shape([5,6, 16,6, 16,16, 25,16, 25,6, 39,6, 39,16, 48,16, 48,6, 59,6, 59,25, 51,32, 51,56, 13,56, 13,32, 5,25],SILVER,GOLD)
			shape([13,25, 51,25, 46,33, 46,51, 18,51, 18,33],FROST,COBALT)
			shape([32,19, 42,34, 32,48, 22,34],SILVER,GOLD)
			spark(32,34,8,SUN)
		"barrage":
			for i in 3:
				arrow(Vector2(24+i*17,4+i*8),Vector2(5+i*17,42+i*9))
			spark(17,49,12,SUN)
		"ricochet":
			draw_circle(Vector2(21,46),14,JADE,true,-1,true)
			draw_circle(Vector2(21,46),14,AQUA,false,2,true)
			draw_line(Vector2(5,5),Vector2(21,46),GOLD,5,true)
			arrow(Vector2(21,46),Vector2(58,8))
			spark(21,46,12,SUN)
		"flicker":
			shape([6,14, 33,14, 27,19],LILAC,AMETHYST)
			shape([2,26, 29,26, 23,32],LILAC,AMETHYST)
			shape([9,40, 26,36, 22,42],LILAC,AMETHYST)
			shape([49,3, 54,16, 29,44, 21,35],LILAC,AMETHYST)
			shape([49,3, 50,16, 25,40, 21,35],SILVER,LILAC)
			shape([14,30, 36,47, 42,44, 37,54, 25,45, 12,59, 5,53, 18,39, 10,34],SILVER,AMETHYST)
			spark(43,15,9,SILVER)
		"gorge":
			shape([3,5, 15,21, 20,38, 27,47, 37,47, 44,38, 49,21, 61,5, 54,43, 42,56, 22,56, 10,43],LILAC,AMETHYST)
			drop(Vector2(32,23),BLOOD,RUBY)
			spark(31,30,10,SILVER)
		"volley":
			for i in [-1,0,1]:
				var head := Vector2(32+i*23,6+abs(i)*10)
				var tail := Vector2(32+i*11,59-abs(i)*6)
				arrow(tail,head)
		"pin":
			var target := Vector2(26,38)
			draw_circle(target,23,ICE,true,-1,true)
			draw_circle(target,19,JADE,true,-1,true)
			draw_circle(target,15,AQUA,false,2,true)
			draw_circle(target,9,SILVER,true,-1,true)
			arrow(Vector2(60,4),target)
			spark(24,40,9,SUN)
		"ambush":
			shape([3,40, 15,14, 32,4, 49,14, 61,40, 48,55, 32,60, 16,55],LILAC,AMETHYST)
			shape([8,39, 19,23, 32,16, 45,23, 56,39, 32,56],INK)
			shape([15,29, 29,34, 24,39, 18,37],ICE,AQUA)
			shape([49,29, 35,34, 40,39, 46,37],ICE,AQUA)
			shape([11,52, 48,42, 59,34, 51,46, 22,57],SILVER,FROST)
		"venom":
			shape([22,5, 42,5, 42,11, 39,11, 39,22, 53,38, 53,48, 45,57, 19,57, 11,48, 11,38, 25,22, 25,11, 22,11],ICE,AQUA)
			shape([28,12, 36,12, 36,23, 50,39, 50,48, 43,54, 21,54, 14,48, 14,39, 28,23],JADE,INK)
			shape([18,35, 29,38, 43,31, 50,39, 50,48, 43,54, 21,54, 14,48, 14,39],VENOM,JADE)
			for center in [Vector2(32,22),Vector2(9,24),Vector2(51,12)]:
				draw_circle(center,3.8,VENOM,true,-1,true)
			spark(21,41,9,ICE)
		"prism":
			draw_line(Vector2(1,38),Vector2(29,38),ICE,4,true)
			for i in [-1,0,1]:
				var tint: Color = [AQUA,FROST,LILAC][i+1]
				draw_line(Vector2(38,38),Vector2(62,38+i*15),tint,4,true)
			shape([6,54, 29,7, 52,54],ICE,FROST)
			shape([14,50, 29,18, 30,50],FROST,COBALT)
			shape([29,18, 45,50, 30,50],LILAC,AMETHYST)
			spark(29,37,11,SILVER)
		"nova":
			var center := Vector2(32,32)
			draw_circle(center,21,COBALT,true,-1,true)
			for i in 8:
				var ray := Vector2.UP.rotated(i*TAU/8)
				crystal(center+ray*9,center+ray*31,6,FROST,COBALT)
			draw_circle(center,16,ICE,false,2,true)
			spark(32,32,13,SILVER)
		"hunt":
			draw_polyline(PackedVector2Array([Vector2(12,5),Vector2(5,32),Vector2(12,59)]),SILVER,1.8,true)
			shape([6,3, 20,5, 37,15, 44,32, 37,49, 20,59, 6,61, 16,55, 30,44, 35,32, 30,20, 16,9],SUN,FIRE)
			shape([12,3, 29,14, 39,31, 31,21],SILVER,GOLD)
			arrow(Vector2(5,32),Vector2(61,32))
			shape([52,39, 59,50, 59,55, 55,59, 49,59, 45,55, 45,49],BLOOD,RUBY)
			spark(36,32,9,ICE)
		"thorns":
			var center := Vector2(32,32)
			for i in 6:
				var ray := Vector2.UP.rotated(i*TAU/6)
				var shoulder := center+ray*14
				var side := ray.orthogonal()*3
				crystal(center+ray*8,center+ray*31,5,SILVER,LILAC)
				draw_circle(shoulder+side,3.8,SILVER,true,-1,true)
				draw_circle(shoulder-side,3.8,SILVER,true,-1,true)
			draw_circle(center,10,JADE,true,-1,true)
			spark(32,32,12,AQUA)
		"grave":
			shape([4,49, 12,25, 16,10, 32,3, 48,10, 52,25, 60,49, 50,44, 51,57, 39,50, 32,61, 22,48, 9,55, 13,43],ICE,JADE)
			shape([16,35, 20,17, 32,8, 44,17, 48,35, 32,43],JADE,INK)
			shape([17,26, 32,32, 47,26, 46,36, 32,53, 18,36],AQUA,JADE)
			spark(32,20,9,ICE)
		"lich":
			shape([21,3, 43,3, 43,10, 38,13, 38,18, 54,26, 54,47, 32,61, 10,47, 10,26, 26,18, 26,13, 21,10],SUN,FIRE)
			shape([30,12, 34,12, 34,21, 49,29, 49,44, 32,55, 15,44, 15,29, 30,21],AQUA,COBALT)
			shape([32,23, 48,30, 48,43, 32,55, 16,43, 16,30],FROST,COBALT)
			skull(Vector2(32,35),ICE,JADE)
			spark(47,25,8,SUN)
		"revenant":
			shape([60,3, 57,27, 49,42, 30,55, 10,49, 5,28, 8,8, 17,21, 31,8, 30,17, 43,9, 41,19],AQUA,JADE)
			shape([12,36, 13,20, 20,30, 29,15, 31,25, 55,11, 42,34, 31,44],ICE,AQUA)
			skull(Vector2(26,41),SILVER,LILAC)
			spark(35,42,7,AQUA)
		"curse":
			for side in [-1,1]:
				shape([32+side*13,23, 32+side*28,3, 32+side*27,22, 32+side*18,35],LILAC,AMETHYST)
			skull(Vector2(32,36),LILAC,AMETHYST)
			spark(32,26,10,ICE)
		"drain":
			drop(Vector2(32,35),AQUA,JADE)
			for side in [-1,1]:
				shape([32+side*23,8, 32+side*19,28, 32+side*23,25, 32+side*19,42, 32+side*8,56, 32+side*23,48, 32+side*30,25, 32+side*25,27],LILAC,AMETHYST)
			spark(34,40,10,ICE)
		"souls":
			wisp(Vector2(12,40),LILAC)
			wisp(Vector2(52,40),LILAC)
			wisp(Vector2(32,22),AQUA)
		"corpse":
			for i in 10:
				var ray := Vector2.UP.rotated(i*TAU/10)
				crystal(Vector2(32,32)+ray*13,Vector2(32,32)+ray*31,5,AQUA,JADE)
			skull(Vector2(32,33),ICE,JADE)
		"ghost":
			shape([6,57, 11,26, 19,11, 34,5, 47,10, 54,22, 54,39, 61,55, 47,48, 48,59, 31,50, 25,60, 21,48],ICE,JADE)
			shape([13,40, 20,21, 33,13, 46,23, 51,40, 32,47],JADE,INK)
			shape([17,25, 29,32, 25,37, 19,34],ICE,AQUA)
			shape([48,25, 35,32, 39,37, 45,34],ICE,AQUA)
		"bone":
			shape([32,3, 57,14, 54,38, 46,51, 32,61, 18,51, 10,38, 7,14],LILAC,AMETHYST)
			shape([32,8, 52,17, 49,37, 44,47, 32,56, 20,47, 15,37, 12,17],AMETHYST,INK)
			for angle in [-0.74,0.74]:
				var mid := Vector2(32,31)
				var ray := Vector2.UP.rotated(angle)
				draw_line(mid-ray*16,mid+ray*16,SILVER,5,true)
				for side in [-1,1]:
					for edge in [-1,1]:
						draw_circle(mid+ray*16*side+ray.orthogonal()*3*edge,3.8,SILVER,true,-1,true)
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
		_:
			_branch_icon(id)

func _branch_icon(id: String):
	match id:
		# Barbarian
		"blood_spray":
			_rays(BLOOD,RUBY)
			_stamp("bleed",34,32,0.70)
		"hot_blood":
			flame()
			drop(Vector2(32,40),BLOOD,RUBY)
		"rend":
			_stamp("frenzy",25,28,0.84)
			_stamp("bleed",48,44,0.61)
		"carnage":
			_vortex(FIRE,EMBER)
			_stamp("execute",32,30,0.75)
		"skull_crack":
			skull(Vector2(31,35),SILVER,BLOOD)
			shape([28,19, 38,19, 31,26, 36,26, 29,34, 30,29, 24,29],INK)
			spark(12,21,8,GOLD)
			spark(52,42,6,SILVER)
			spark(38,13,9,GOLD)
		"crusher":
			shape([4,54, 18,34, 26,42, 10,59],GOLD,EMBER)
			shape([15,17, 26,5, 37,9, 56,28, 60,39, 48,51, 35,48, 17,30],SILVER,BLOOD)
			shape([15,17, 26,5, 52,31, 41,42],BLOOD,RUBY)
			shape([20,12, 27,5, 55,32, 48,39],SUN,FIRE)
			spark(52,51,11,SUN)
		"war_cry":
			for s in [-1,1]:
				for i in [0,7]:
					draw_arc(Vector2(32,32),21+i,s*1.57-2.25,s*1.57-0.89,12,GOLD,3,true)
			_stamp("rage",32,29,0.72)
			shape([25,40, 39,40, 42,56, 32,51, 22,56],SUN,FIRE)
		"quake":
			shape([2,35, 18,25, 29,40, 24,55, 9,51],BLOOD,RUBY)
			shape([34,39, 49,23, 62,34, 57,50, 37,54],FIRE,RUBY)
			shape([2,35, 18,25, 29,40],SUN,FIRE)
			shape([34,39, 49,23, 62,34],SUN,FIRE)
			_fissure()
			spark(13,15,7,GOLD)
			spark(51,11,5,SILVER)
		# Knight
		"shield_bash":
			_rays(GOLD,FIRE)
			_stamp("block",32,32,0.8)
		"sunburst":
			_rays(GOLD,FIRE,12)
			draw_circle(Vector2(32,32),15,GOLD,true,-1,true)
			spark(32,32,21,SILVER)
		"rally":
			_shield(GOLD,COBALT)
			_plus(32,30,SUN)
		"mirror_shield":
			_shield(FROST,COBALT)
			shape([17,35, 36,12, 44,16, 22,42],ICE,FROST)
			shape([25,46, 47,19, 47,27, 29,48],SILVER,ICE)
			spark(47,17,12,SUN)
		"mercy":
			_wings(SUN,GOLD)
			_stamp("leech",32,40,0.77)
		"zeal":
			_halo(20,GOLD)
			_saber(SUN,FIRE)
		"vigil":
			shape([3,33, 18,17, 32,14, 46,17, 61,33, 46,47, 32,50, 18,47],SUN,GOLD)
			shape([8,33, 22,22, 42,22, 56,33, 42,43, 22,43],COBALT,INK)
			draw_circle(Vector2(32,32),12,FROST,true,-1,true)
			spark(32,32,16,SILVER)
			spark(32,8,6,SUN)
		"consecrate":
			_rays(GOLD,FIRE)
			shape([26,6, 38,6, 38,21, 54,21, 54,32, 38,32, 38,49, 32,60,
				26,49, 26,32, 10,32, 10,21, 26,21],SILVER,GOLD)
			spark(32,26,12,SILVER)
		# Ranger
		"barbs":
			arrow(Vector2(8,56),Vector2(56,8))
			for i in [0,11]:
				shape([19+i,28-i, 33+i,31-i, 36+i,45-i, 41+i,23-i],ICE,AQUA)
			_stamp("bleed",47,48,0.52)
		"longshot":
			shape([3,38, 27,17, 15,33],AQUA,JADE)
			shape([22,59, 39,39, 37,50],SUN,GOLD)
			arrow(Vector2(9,53),Vector2(57,6))
			spark(46,17,10,SUN)
		"snare":
			_stamp("pin",32,27,0.81)
			_prison(GOLD,EMBER)
		"split_arrow":
			arrow(Vector2(31,35),Vector2(6,7))
			arrow(Vector2(33,35),Vector2(58,7))
			arrow(Vector2(32,58),Vector2(32,24))
			spark(32,35,10,SUN)
		"hamstring":
			_stamp("dodge",30,32,0.89)
			_stamp("bleed",45,22,0.62)
		"trail_mana":
			_stamp("bleed",22,37,0.74)
			drop(Vector2(41,28),FROST,COBALT)
			spark(49,31,8,ICE)
		"net":
			for s in [-1,1]:
				for i in range(-1,2):
					var p := Vector2(32+9*i,32-9*i*s)
					var d := Vector2(14,14*s)
					draw_line(p-d,p+d,AQUA,3,true)
				shape([32+s*27,5, 32+s*17,29, 32+s*27,59],ICE,JADE)
			spark(32,32,8,SUN)
		"pack_hunt":
			for p in [Vector2(9,27),Vector2(23,15),Vector2(41,15),Vector2(55,27)]:
				crystal(p+Vector2(0,8),p-Vector2(0,11),6,AQUA,JADE)
			shape([10,48, 25,29, 39,29, 54,48, 48,56, 32,52, 16,56],ICE,JADE)
			spark(32,40,9,SUN)
		# Rogue
		"toxic_cut":
			_saber(VENOM,JADE)
			_stamp("bleed",48,45,0.58)
		"venom_feed":
			_stamp("venom",31,32,1.05)
			_plus(32,38,VENOM)
		"venom_cloud":
			_cloud(VENOM,JADE)
			skull(Vector2(32,39),ICE,VENOM)
		"rupture":
			_rays(VENOM,JADE,8)
			drop(Vector2(32,33),VENOM,JADE)
			spark(37,34,10,ICE)
		"smoke":
			_cloud(LILAC,AMETHYST)
			_stamp("breath",33,41,0.86)
		"poison_reply":
			_vortex(VENOM,JADE)
			_stamp("venom",32,33,0.72)
		"backstep":
			_vortex(LILAC,AMETHYST)
			_stamp("dodge",32,31,0.68,-0.27)
		"shadow_blades":
			for i in 5:
				var ray := Vector2.UP.rotated(i*TAU/5)
				var p := Vector2(32,32)+ray*17
				_stamp("flicker",p.x,p.y,0.45,i*TAU/5+0.38)
			spark(32,32,11,LILAC)
		# Mage
		"flashfire":
			flame()
			_bolt(FROST,COBALT)
		"cauterize":
			flame()
			_plus(32,38,SUN)
		"flareback":
			_vortex(FIRE,EMBER)
			_stamp("interrupt",32,32,0.70)
		"pyre":
			_stamp("blast",32,41,0.71)
			comet(Vector2(42,16))
			spark(13,15,6,GOLD)
			spark(54,44,6,SUN)
		"hoarfrost":
			_saber(FROST,COBALT)
			_stamp("frost",20,20,0.56)
		"icebind":
			_stamp("frost",32,25,0.76)
			_prison(ICE,COBALT)
		"deepwinter":
			_stamp("frost",32,32,0.93)
			drop(Vector2(32,35),FROST,COBALT)
		"glacier":
			for i in range(-2,3):
				crystal(Vector2(32+4*i,57),Vector2(32+14*i,4+6*i*i),8,FROST,COBALT)
			spark(32,41,12,SILVER)
		# Necromancer
		"pestilence":
			_vortex(VENOM,JADE)
			_stamp("curse",32,32,0.75)
		"soul_rend":
			_stamp("ghost",32,32,0.94)
			_fissure()
		"soulwell":
			for y in [37,45,53]:
				draw_arc(Vector2(32,y-17),24,0.58,2.56,16,LILAC,4,true)
			wisp(Vector2(32,19),ICE)
			spark(12,21,7,AQUA)
			spark(51,9,5,LILAC)
		"requiem":
			draw_line(Vector2(18,19),Vector2(46,45),AMETHYST,7,true)
			_stamp("curse",18,19,0.57)
			_stamp("curse",46,45,0.57)
			spark(32,32,8,AQUA)
			spark(48,13,5,LILAC)
			spark(13,49,5,LILAC)
		"ossuary":
			_stamp("bone",26,28,0.91)
			_plus(46,45,AQUA)
		"entomb":
			shape([12,49, 12,17, 20,7, 32,4, 44,7, 52,17, 52,49],LILAC,AMETHYST)
			shape([8,47, 56,47, 60,58, 4,58],LILAC,AMETHYST)
			shape([28,13, 36,13, 36,20, 45,20, 45,27, 36,27, 36,41,
				28,41, 28,27, 19,27, 19,20, 28,20],INK)
			spark(48,46,10,AQUA)
		"bargain":
			_stamp("bone",24,29,0.85)
			drop(Vector2(45,40),FROST,COBALT)
		"ferryman":
			_wings(LILAC,AMETHYST)
			_stamp("grave",32,35,0.88)
			spark(31,12,8,AQUA)
		_:
			_skill_icon(id)

func _skill_icon(id: String):
	match id:
		# Krwawy wir
		"spin_wide":
			_vortex(BLOOD,RUBY)
			shape([4,32, 18,21, 18,28, 46,28, 46,21, 60,32, 46,43, 46,36, 18,36, 18,43],SILVER,GOLD)
		"spin_scars":
			_vortex(BLOOD,RUBY)
			_stamp("frenzy",32,30,0.64)
		"spin_break":
			_vortex(BLOOD,RUBY)
			_fissure()
			spark(47,36,7,SUN)
		"spin_harvest":
			_vortex(BLOOD,RUBY)
			_stamp("leech",32,32,0.68)
		"spin_final":
			_vortex(FIRE,EMBER)
			skull(Vector2(32,32),SUN,BLOOD)
		"spin_chill":
			_stamp("dodge",32,26,0.79)
			_prison(BLOOD,RUBY)
		"spin_clock":
			_hourglass(BLOOD,RUBY)
		"spin_thirst":
			_stamp("reap",30,31,0.95)
			_stamp("breath",21,44,0.65)
		"spin_rend":
			_stamp("cleave",32,36,1.0)
			_stamp("bleed",27,19,0.58)
		"spin_echo":
			for i in 3:
				var p := Vector2(32,11+18*i)
				draw_arc(p,27-8*i,0.04,3.10,16,BLOOD,6,true)
				draw_arc(p,28-8*i,0.04,1.88,12,SUN,3,true)
			shape([5,12, 19,5, 37,4, 59,12, 43,10, 28,16, 36,10],SUN,BLOOD)
			spark(21,27,9,SILVER)
			spark(48,49,6,FIRE)
		# Święta tarcza
		"ward_hold":
			_wings(GOLD,FIRE)
			_stamp("aegis",32,36,0.73)
		"ward_wide":
			_halo(24,GOLD)
			_stamp("veil",32,32,0.59)
		"ward_stop":
			_stamp("interrupt",25,25,0.78)
			_stamp("aegis",44,42,0.6)
		"ward_reflect":
			_shield(GOLD,COBALT)
			_stamp("counter",32,30,0.70)
		"ward_heal":
			_halo(23,GOLD)
			_stamp("leech",32,32,0.71)
		"ward_bind":
			_stamp("block",32,24,0.72)
			_prison(GOLD,FIRE)
		"ward_clock":
			_hourglass(GOLD,FIRE)
		"ward_return":
			_stamp("block",34,28,0.84)
			_stamp("breath",26,44,0.74)
		"ward_allies":
			_stamp("veil",23,27,0.68)
			_stamp("veil",41,37,0.68)
			spark(45,12,9,SUN)
		"ward_echo":
			_rays(SUN,GOLD,10)
			_stamp("aegis",32,32,0.68)
		# Łańcuch błyskawic
		"bolt_extra":
			for s in [-1,1]:
				shape([32,23, 32+22*s,30, 32+16*s,36, 32+29*s,52, 32+4*s,38, 32+9*s,33],ICE,FROST)
			_bolt(FROST,COBALT)
			spark(31,28,10,SILVER)
		"bolt_reach":
			shape([7,47, 21,41, 52,41, 57,48, 47,57, 14,57],FROST,COBALT)
			shape([7,47, 21,41, 52,41, 57,48, 35,51],ICE,FROST)
			_bolt(SUN,FIRE)
			spark(24,46,12,SILVER)
		"bolt_leap":
			shape([11,48, 24,13, 30,30, 41,11, 42,24, 53,12, 39,42, 37,31, 26,51, 23,35],ICE,FROST)
			for p in [Vector2(14,48),Vector2(50,14)]:
				draw_circle(p,10,COBALT,true,-1,true)
				spark(p.x,p.y,11,ICE)
		"bolt_stun":
			for p in [Vector2(13,15),Vector2(51,47),Vector2(49,16)]:
				spark(p.x,p.y,10,GOLD)
			_bolt(LILAC,AMETHYST)
			spark(32,34,8,SILVER)
		"bolt_ice":
			_cloud(ICE,COBALT)
			_stamp("frost",32,39,0.78)
		"bolt_ash":
			_stamp("blast",38,28,0.79)
			skull(Vector2(23,39),SUN,EMBER)
			spark(10,15,7,GOLD)
		"bolt_clock":
			_hourglass(FROST,COBALT)
		"bolt_surge":
			_rays(FROST,COBALT)
			_bolt(SUN,GOLD)
		"bolt_drain":
			_bolt(FROST,COBALT)
			drop(Vector2(46,39),AQUA,JADE)
			spark(51,46,6,ICE)
		"bolt_echo":
			draw_circle(Vector2(32,32),23,COBALT,true,-1,true)
			draw_circle(Vector2(32,32),24,ICE,false,3,true)
			_vortex(FROST,COBALT)
			_bolt(LILAC,AMETHYST)
		# Grad strzał
		"rain_wide":
			_stamp("volley",32,32,1.0,PI)
			spark(32,52,8,SUN)
		"rain_nails":
			_prison(AQUA,JADE)
			arrow(Vector2(32,6),Vector2(32,40))
			spark(32,43,9,SUN)
		"rain_scars":
			for i in [0,14]:
				arrow(Vector2(30+i,6),Vector2(6+i,52))
			_stamp("bleed",46,42,0.66)
		"rain_venom":
			shape([10,42, 17,25, 30,11, 60,4, 54,25, 41,42, 26,48],VENOM,JADE)
			shape([10,42, 23,30, 60,4, 31,34],ICE,VENOM)
			arrow(Vector2(52,12),Vector2(6,57))
			spark(48,40,9,VENOM)
		"rain_break":
			_stamp("interrupt",25,40,0.70)
			arrow(Vector2(57,6),Vector2(35,29))
			spark(36,28,8,SUN)
		"rain_hunt":
			_stamp("hunt",34,30,0.79,-0.41)
			_stamp("breath",23,45,0.72)
		"rain_clock":
			_hourglass(AQUA,JADE)
		"rain_frost":
			_stamp("frost",24,40,0.74)
			arrow(Vector2(57,6),Vector2(31,34))
			spark(47,17,7,ICE)
		"rain_finish":
			skull(Vector2(27,39),SILVER,BLOOD)
			arrow(Vector2(50,5),Vector2(32,34))
			spark(32,30,8,SUN)
		"rain_echo":
			_cloud(AQUA,JADE)
			for i in [-1,0,1]:
				arrow(Vector2(41+i*16,20),Vector2(23+i*16,58))
		# Skok cienia
		"step_reach":
			shape([5,11, 22,11, 45,32, 22,53, 5,53, 26,32],LILAC,AMETHYST)
			shape([32,11, 45,11, 61,32, 45,53, 32,53, 49,32],SILVER,LILAC)
			spark(15,31,8,ICE)
		"step_venom":
			_stamp("flicker",30,29,0.9)
			drop(Vector2(46,39),VENOM,JADE)
			spark(49,43,7,SILVER)
		"step_scars":
			_stamp("ambush",35,26,0.80)
			_stamp("bleed",19,44,0.63)
		"step_veil":
			shape([48,5, 32,16, 27,29, 32,42, 46,48, 59,44, 49,56, 32,59,
				15,53, 5,40, 6,23, 15,10, 30,4],LILAC,AMETHYST)
			spark(44,23,14,ICE)
			spark(54,34,5,LILAC)
		"step_break":
			_stamp("ambush",32,32,1.0)
			shape([6,50, 15,45, 59,12, 52,25, 12,56],SILVER,BLOOD)
			spark(48,24,7,SILVER)
		"step_ambush":
			_halo(23,LILAC)
			_stamp("flicker",32,32,0.92)
		"step_clock":
			_hourglass(LILAC,AMETHYST)
		"step_heal":
			_stamp("flicker",34,28,0.92)
			_stamp("leech",24,43,0.61)
		"step_cloud":
			_cloud(VENOM,JADE)
			_stamp("ambush",32,38,0.78)
		"step_echo":
			_stamp("ambush",21,26,0.61)
			_stamp("ambush",43,39,0.61)
			spark(48,11,8,LILAC)
		# Straż umarłych
		"army_bind":
			_halo(24,AQUA)
			wisp(Vector2(32,29),SILVER)
			spark(42,19,7,LILAC)
		"army_armor":
			_shield(LILAC,AMETHYST)
			skull(Vector2(32,31),ICE,JADE)
		"army_frost":
			_stamp("frost",32,32,0.95)
			skull(Vector2(32,32),SILVER,FROST)
		"army_mark":
			_halo(22,LILAC)
			skull(Vector2(32,32),SILVER,AMETHYST)
			spark(32,21,8,BLOOD)
		"army_reap":
			skull(Vector2(25,34),ICE,JADE)
			shape([8,19, 17,7, 37,6, 51,16, 55,30, 42,19, 26,14],SILVER,LILAC)
			_plus(46,44,AQUA)
		"army_feast":
			wisp(Vector2(16,26),ICE)
			wisp(Vector2(48,26),LILAC)
			drop(Vector2(32,40),FROST,COBALT)
			spark(32,11,6,AQUA)
		"army_clock":
			_hourglass(VENOM,JADE)
		"army_burst":
			_rays(LILAC,AMETHYST,10)
			skull(Vector2(32,32),SILVER,AMETHYST)
			spark(36,24,11,AQUA)
		"army_bulwark":
			_stamp("bone",20,30,0.60,-0.19)
			_stamp("bone",44,30,0.60,0.19)
			_stamp("veil",32,39,0.68)
			spark(32,11,8,ICE)
		"army_legion":
			_stamp("curse",18,23,0.54)
			_stamp("curse",46,23,0.54)
			skull(Vector2(32,42),ICE,JADE)
			spark(32,30,7,SILVER)

# Backgrounds leave room for a second, readable shape at the center.
func _vortex(high: Color, low: Color):
	for s in [-1,1]:
		shape([-30*s,4*s, -26*s,-13*s, -18*s,-21*s, -4*s,-25*s, 12*s,-21*s,
			21*s,-13*s, 10*s,-17*s, -1*s,-16*s, -12*s,-10*s, -22*s,3*s,
			-20*s,-8*s],high,low,Vector2(32,32))
		shape([-29*s,3*s, -25*s,-12*s, -18*s,-19*s, -7*s,-23*s, -19*s,-16*s],
			SILVER,high,Vector2(32,32))

func _rays(high: Color, low: Color, count := 8):
	var center := Vector2(32,32)
	for i in count:
		var ray := Vector2.UP.rotated(i*TAU/count)
		crystal(center+ray*10,center+ray*(30 if i%2 else 26),5,high,low)

func _wings(high: Color, low: Color):
	for s in [-1,1]:
		shape([6*s,18, 8*s,-6, 16*s,-13, 29*s,-21, 28*s,-6, 25*s,3, 17*s,12],
			high,low,Vector2(32,32))
		for y in [0,10,19]:
			shape([9*s,-4+y, (30-y*0.25)*s,-22+y, (26-y*0.25)*s,-11+y, 11*s,-2+y],
				SILVER,high,Vector2(32,32))

func _cloud(high: Color, low: Color):
	for p in [Vector2(16,35),Vector2(33,28),Vector2(48,35)]:
		var radius := 17 if p.x == 33 else 13
		draw_circle(p,radius,high,true,-1,true)
		draw_circle(p+Vector2(0,4),radius-1,low,true,-1,true)
	shape([8,39, 18,32, 30,30, 45,33, 54,40, 50,51, 35,48, 16,51],low,INK)
	spark(10,18,6,high)
	spark(52,11,4,SILVER)

func _halo(radius: float, tint: Color):
	var center := Vector2(32,32)
	draw_circle(center,radius,tint,false,3,true)
	for i in 4:
		var ray := Vector2.UP.rotated(i*PI*0.5)
		crystal(center+ray*(radius-6),center+ray*30,4,tint,INK)

func _shield(edge: Color, field: Color):
	shape([32,3, 56,12, 54,37, 46,51, 32,61, 18,51, 10,37, 8,12],SILVER,edge)
	shape([32,9, 51,16, 49,35, 42,48, 32,55, 22,48, 15,35, 13,16],field,INK)
	shape([32,9, 51,16, 49,35, 42,48, 32,55],Color(edge,0.5),Color(field,0.3))

func _plus(x: float, y: float, tint := SILVER):
	var origin := Vector2(x,y)
	for axis in [Vector2.UP,Vector2.RIGHT]:
		draw_line(origin-axis*14,origin+axis*14,INK,12,true)
	for axis in [Vector2.UP,Vector2.RIGHT]:
		draw_line(origin-axis*12,origin+axis*12,tint,8,true)

func _hourglass(high: Color, low: Color):
	shape([12,10, 52,10, 48,22, 38,32, 48,42, 52,54, 12,54, 16,42, 26,32, 16,22],high,low)
	shape([17,11, 47,11, 44,20, 33,32, 44,44, 47,52, 17,52, 20,44, 31,32, 20,20],INK)
	shape([21,19, 43,19, 32,32],SILVER,high)
	shape([17,52, 32,38, 47,52],SILVER,high)
	draw_line(Vector2(32,30),Vector2(32,44),high,2,true)
	for y in [9,55]:
		draw_line(Vector2(9,y),Vector2(55,y),high,7,true)
		draw_line(Vector2(9,y-2),Vector2(55,y-2),SILVER,2,true)
	spark(49,24,7,high)
	spark(11,39,5,SILVER)

func _bolt(high: Color, low: Color):
	shape([31,4, 56,4, 37,24, 53,24, 13,61, 26,35, 10,35],high,low)
	shape([31,4, 39,4, 20,31, 33,31, 13,61, 26,35, 10,35],SILVER,high)
	shape([37,24, 53,24, 13,61, 43,28],SILVER,high)

func _saber(high: Color, low: Color):
	draw_line(Vector2(8,56),Vector2(27,37),high,8,true)
	draw_line(Vector2(9,55),Vector2(26,38),low,4,true)
	shape([15,36, 44,7, 60,4, 57,20, 28,49],SILVER,high)
	shape([22,42, 60,4, 57,20, 28,49],high,low)
	shape([8,30, 18,32, 32,46, 34,56, 20,44],SUN,GOLD)
	spark(21,43,7,SILVER)

func _fissure():
	shape([26,2, 40,2, 32,22, 44,22, 30,40, 35,42, 18,62, 24,44, 20,42, 27,30, 17,30],INK)
	shape([26,2, 33,2, 25,26, 35,26, 24,42, 29,44, 18,62, 24,44, 20,42, 27,30, 17,30],SUN,FIRE)

func _prison(high: Color, low: Color):
	for s in [-1,1]:
		shape([27*s,-23, 28*s,12, 17*s,23, 0,25, 0,19, 12*s,14, 11*s,0, 17*s,9],
			high,low,Vector2(32,32))
		shape([27*s,-23, 25*s,10, 17*s,18, 0,25, 17*s,23, 28*s,12],
			SILVER,high,Vector2(32,32))
	crystal(Vector2(32,58),Vector2(32,39),6,high,low)

func arrow(tail: Vector2, head: Vector2):
	var dir := (head-tail).normalized()
	var wing := dir.orthogonal()*8
	draw_line(tail,head,AQUA,4,true)
	draw_line(tail+dir*6,head,ICE,1.8,true)
	draw_polygon(PackedVector2Array([head,head-dir*19-wing,head-dir*15,head-dir*19+wing]),PackedColorArray([ICE,JADE,AQUA,ICE]))
	draw_polyline(PackedVector2Array([tail-wing*0.6,tail+dir*9,tail+wing*0.6]),GOLD,3,true)

func skull(pos: Vector2, high: Color, low: Color):
	shape([-18,3, -18,-8, -9,-16, 9,-16, 18,-8, 18,3, 11,9, 10,17, -10,17, -11,9],high,low,pos)
	for side in [-1,1]:
		shape([side*14,-6, side*2,-1, side*6,5, side*13,4],INK,INK,pos)
		draw_line(pos+Vector2(4*side,10),pos+Vector2(4*side,17),INK,2,true)
	shape([-4,8, 0,3, 4,8],INK,INK,pos)

func wisp(pos: Vector2, tint: Color):
	shape([-10,2, -10,-7, -5,-12, 5,-12, 10,-7, 10,3, 3,11, 7,19, -5,12],tint,JADE,pos)
	for side in [-1,1]: draw_circle(pos+Vector2(4*side,-2),2.5,INK,true,-1,true)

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
