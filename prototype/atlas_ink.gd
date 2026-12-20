extends RefCounted

# Small woodcuts drawn in local map units. The baseline passes through the
# world position so widening a building never changes the quest destination.
const COAL := Color("#12131a")
const STONE := Color("#c19562")
const LIT := Color("#ffe4a0")
const SHADE := Color("#65483a")
const SLATE := Color("#3d6567")
const RUST := Color("#a4432d")
const FLAME := Color("#ff8e47")
var page: Control

func landmark(canvas: Control, at: Vector2, scale: float, id: String):
	page = canvas
	page.draw_set_transform(at,0,Vector2.ONE*scale)
	# Lines below the drawing suggest its footprint, not an area of effect.
	page.draw_line(Vector2(-18,6),Vector2(18,6),COAL,3.8,true)
	page.draw_line(Vector2(-13,8),Vector2(11,8),Color(STONE,0.65),1,true)
	page.draw_line(Vector2(-8,10),Vector2(4,10),Color(COAL,0.75),1.3,true)
	match id:
		"Rynek/Ognisko":
			house(0,-2,7,RUST)
			house(-10,6,6,RUST)
			house(9,6,8,RUST)
		"Kaplica":
			house(6,6,10,SLATE)
			house(-7,-3,6,SLATE)
			page.draw_rect(Rect2(-12,-4,10,10),COAL)
			page.draw_rect(Rect2(-11,-4,6,10),STONE)
			page.draw_rect(Rect2(-5,-4,3,10),SHADE)
			stroke(Vector2(-7,-14),Vector2(-7,-22),LIT)
			stroke(Vector2(-10,-19),Vector2(-4,-19),LIT)
		"Mlyn": mill()
		"Jaskinia/Wejscie": mine()
		"Nagrobek1": graves()
		"ObozOrkow": war_camp()
		"Ruina": ruin()
		"Sad": orchard()
	page.draw_set_transform(Vector2.ZERO)

func stroke(a: Vector2, b: Vector2, tint: Color, width := 1.3):
	page.draw_line(a,b,COAL,width+1.9,true)
	page.draw_line(a,b,tint,width,true)

func shape(points: PackedVector2Array, tint: Color):
	points.append(points[0])
	page.draw_polyline(points,COAL,3.6,true)
	page.draw_colored_polygon(points,tint)
	page.draw_polyline(points,STONE,0.9,true)

func house(x: float, y: float, w: float, roof: Color):
	var a := Vector2(x-w*0.8,y)
	var b := Vector2(x+w*0.8,y)
	var eave := Vector2(0,-w)
	var peak := Vector2(x-1,y-w*2)
	shape([a,a+eave,peak,b+eave,b],SHADE)
	page.draw_rect(Rect2(a+eave,Vector2(w*0.8,w)),STONE)
	page.draw_rect(Rect2(x-2,y-w*0.7,3,w*0.7),COAL)
	page.draw_rect(Rect2(x+2,y-w*0.8,1.3,w*0.35),LIT)
	var edge := a+eave+Vector2(-2,0)
	shape([edge,peak,b+eave+Vector2(2,0)],roof)
	page.draw_line(edge,peak,LIT,1.3,true)

func mill():
	shape([Vector2(-8,6),Vector2(-5,-9),Vector2(0,-14),Vector2(6,-8),Vector2(8,6)],SHADE)
	page.draw_colored_polygon([Vector2(-8,6),Vector2(-5,-9),Vector2(0,-12),Vector2(0,6)],STONE)
	page.draw_rect(Rect2(-3,0,4,6),COAL)
	var hub := Vector2(0,-8)
	for i in 4:
		var arm := Vector2.UP.rotated(0.55+i*PI/2)
		var rib := arm.orthogonal()*3
		stroke(hub,hub+arm*16,LIT)
		shape([hub+arm*6,hub+arm*16,hub+arm*15+rib,hub+arm*6+rib],LIT)
	page.draw_circle(hub,3,COAL,true,-1,true)
	page.draw_circle(hub,1.7,LIT,true,-1,true)

func mine():
	shape([Vector2(-17,5),Vector2(-8,-11),Vector2(-3,-8),Vector2(3,-16),Vector2(11,-9),Vector2(17,5)],SLATE)
	page.draw_colored_polygon([Vector2(3,-16),Vector2(-5,-4),Vector2(6,-4)],Color("#96aa97"))
	page.draw_rect(Rect2(-7,-4,14,10),COAL)
	for side: int in [-1,1]:
		stroke(Vector2(side*6,-5),Vector2(side*7,6),LIT,2)
		stroke(Vector2(side*2,3),Vector2(side*4,7),STONE,1)
	stroke(Vector2(-9,-5),Vector2(9,-5),LIT,2)

func graves():
	for i in [-1,1,0]:
		var origin := Vector2(i*11,5)
		var up := Vector2.UP.rotated(i*0.22)*(18 if i == 0 else 11)
		var across := up.orthogonal()*0.32
		var crossbar := origin+up*0.68
		stroke(origin,origin+up,LIT,2.4)
		stroke(crossbar-across,crossbar+across,LIT,2.4)
	stroke(Vector2(-16,5),Vector2(15,5),STONE,1.6)

func war_camp():
	stroke(Vector2(8,5),Vector2(8,-18),LIT)
	shape([Vector2(9,-17),Vector2(18,-15),Vector2(15,-12),Vector2(18,-9),Vector2(9,-10)],RUST)
	shape([Vector2(-16,6),Vector2(-3,-10),Vector2(10,6)],RUST)
	page.draw_colored_polygon([Vector2(-8,6),Vector2(-3,-3),Vector2(2,6)],COAL)
	for side: int in [-1,1]:
		stroke(Vector2(-3+side*13,6),Vector2(-3-side*3,-14),LIT)

func ruin():
	shape([Vector2(-14,6),Vector2(-14,-9),Vector2(-10,-11),Vector2(-10,-3),Vector2(-5,-4),
		Vector2(-5,2),Vector2(3,2),Vector2(3,-7),Vector2(8,-4),Vector2(13,-6),Vector2(13,6)],SHADE)
	page.draw_rect(Rect2(7,-1,3,7),COAL)
	for ember: Vector2 in [Vector2(-3,-5),Vector2(9,-8)]:
		page.draw_colored_polygon([ember+Vector2(-3,1),ember+Vector2(-1,-6),
			ember+Vector2(3,-10),ember+Vector2(1,-5),ember+Vector2(3,0)],FLAME)
		page.draw_line(ember,ember+Vector2(1,-5),LIT,1.5,true)

func orchard():
	# Tangled branches, copper fruit and a broken orchard fence.
	for side: int in [-1,1]:
		stroke(Vector2(side*13,5),Vector2(side*12,-1),STONE)
		stroke(Vector2(side*14,1),Vector2(side*6,2),STONE)
	stroke(Vector2(-2,6),Vector2(1,-9),LIT,2.4)
	stroke(Vector2(0,-2),Vector2(-7,-8),STONE,1.8)
	for at: Vector2 in [Vector2(-7,-9),Vector2(7,-8),Vector2(0,-14)]:
		page.draw_circle(at,6.6,COAL,true,-1,true)
		page.draw_circle(at,5.5,Color("#4a7257"),true,-1,true)
		page.draw_arc(at,5.5,-PI,-0.45,12,STONE,1.2,true)
		page.draw_circle(at+Vector2(0,1.5),1.8,FLAME,true,-1,true)


# The stream and wooden span cross at a playable road node. Their projected
# angles differ on the wide atlas, so draw each along its own screen axis.
func stream(canvas: Control, at: Vector2, bank: Vector2):
	var start := at-bank
	var end := at+bank
	var bend := bank.normalized().orthogonal()*2
	var water := PackedVector2Array([start,start.lerp(at,0.4)+bend,at,at.lerp(end,0.6)-bend,end])
	canvas.draw_polyline(water,COAL,9,true)
	canvas.draw_polyline(water,SLATE,7,true)
	canvas.draw_polyline(water,Color("#88c7ce"),2,true)

func bridge(canvas: Control, at: Vector2, deck: Vector2):
	page = canvas
	var length := maxf(deck.length(),8)
	page.draw_set_transform(at,deck.angle())
	page.draw_rect(Rect2(-length,-5,length*2,10),SHADE)
	for i in range(-floori(length/3),floori(length/3)+1):
		page.draw_line(Vector2(i*3,-5),Vector2(i*3,5),STONE,1.5,true)
	for side in [-6,6]:
		stroke(Vector2(-length,side),Vector2(length,side),LIT,1.3)
		for edge: float in [-length,length]:
			page.draw_circle(Vector2(edge,side),2.3,COAL,true,-1,true)
			page.draw_circle(Vector2(edge,side),1.2,FLAME,true,-1,true)
	page.draw_set_transform(Vector2.ZERO)

# A small house on the overview opens into a roof plan at higher zoom.
# The local ridge points down the page towards the front gable.
func yard(canvas: Control, bounds: Rect2, style: String, yaw: int, detailed: bool):
	page = canvas
	var roof := Color("#4c718d")
	match style:
		"stable","granary": roof = RUST
		"herb","infirmary": roof = Color("#477c68")
		"abbey","vigil","house_graves","winch": roof = Color("#64567a")
		"watch","sheds": roof = SHADE
	var center := bounds.get_center()
	if not detailed:
		page.draw_set_transform(center,0,Vector2.ONE*0.68)
		if style == "ruin":
			stroke(Vector2(-6,4),Vector2(-6,-4),STONE,2.4)
			stroke(Vector2(-6,4),Vector2(6,4),STONE,2.4)
			stroke(Vector2(6,4),Vector2(6,-1),STONE,2.4)
		else: house(0,6,6,roof)
		page.draw_set_transform(Vector2.ZERO)
		return
	var angle := -deg_to_rad(yaw)
	var half := bounds.size*0.5
	if absi(yaw) == 90: half = Vector2(half.y,half.x)
	page.draw_set_transform(center,angle)
	var box := Rect2(-half,half*2)
	page.draw_rect(box.grow(1.7),COAL)
	if style == "ruin":
		page.draw_rect(box,Color("#372c30"))
		var edge := half*Vector2(1,-1)
		page.draw_polyline([half,-edge,-half,edge*0.85],Color("#a7816c"),1.7,true)
		page.draw_line(half,half*Vector2(1,0.48),STONE,1.8,true)
	else:
		page.draw_rect(box,roof)
		page.draw_rect(Rect2(-half,Vector2(half.x,half.y*2)),roof.lightened(0.27))
		page.draw_rect(box,STONE,false,1,true)
		page.draw_line(Vector2(0,-half.y),Vector2(0,half.y),LIT,1.2,true)
		# A dark lintel faces the real threshold, even on a rotated plan.
		var eave := Vector2(0,half.y)
		page.draw_line(eave-Vector2(2,0),eave+Vector2(2,0),COAL,2.8,true)
	page.draw_set_transform(Vector2.ZERO)

func lantern(canvas: Control, at: Vector2):
	canvas.draw_circle(at,10,Color("#ffb03d45"),true,-1,true)
	canvas.draw_circle(at,6,COAL,true,-1,true)
	canvas.draw_arc(at-Vector2(0,5),2,PI,TAU,8,LIT,1,true)
	canvas.draw_rect(Rect2(at-Vector2(3,4),Vector2(6,8)),FLAME)
	canvas.draw_rect(Rect2(at-Vector2(1.5,3),Vector2(3,6)),LIT)
	for sign_y in [-4,4]:
		canvas.draw_line(at+Vector2(-4,sign_y),at+Vector2(4,sign_y),STONE,1.3,true)
