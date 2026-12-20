extends "res://relic_props.gd"
## Permanent scenery for the current chapter, built in the same batches
## as the smaller clues. No observer-specific walls or collision bodies.
const SAGE := Color("#73bd99")
const BASALT := Color("#262735")
const STONE_BLUE := Color("#657083")
const ROYAL := Color("#951d37")
const EMBER := Color("#ff4746")

func ring(center: Vector3, radius: float, width: float, color: Color, lit := false, axis := Vector3.BACK, facets := 24):
	for i in facets:
		var a := Vector3.RIGHT.rotated(axis,TAU*i/facets)
		var b := Vector3.RIGHT.rotated(axis,TAU*(i+1)/facets)
		rod(center+radius*a,center+radius*b,width,color,-1,lit)

# An open cloister continues the gate to the bell. Its aisles flank the
# existing guard and king positions. Gaps let players leave on either side.
func cloister():
	for side: int in [-1,1]:
		var x := 5.86*side
		for i in 4:
			var foot := Vector3(x,0,-0.23-4.1*i)
			contact(foot,1.52,1.46)
			timber(foot+Vector3.UP*0.27,Vector3(1.34,0.54,1.34),SLATE)
			for j in 8:
				var base := foot+Vector3.UP*(0.54+0.459*j)
				rod(base,base+Vector3.UP*0.45,0.52,STONE_BLUE.darkened(0.06*((i+j)%3)))
			for y in [0.61,3.54,4.14]:
				var trim: Vector3 = foot+Vector3.UP*y
				rod(trim,trim+Vector3.UP*0.2,0.654,BASALT)
				rod(trim+Vector3.UP*0.2,trim+Vector3.UP*0.28,0.682,BRASS)
			timber(foot+Vector3.UP*4.52,Vector3(1.36,0.36,1.36),SLATE)
			rod(foot+Vector3.UP*4.7,foot+Vector3.UP*6.02,0.54,STONE_BLUE,0.1)
			rod(foot+Vector3.UP*5.88,foot+Vector3.UP*6.45,0.137,GOLD,0.001)
			if i in [1,2]: votive(foot+Vector3(-0.74*side,1.76,0))
			if i == 0:
				timber(Vector3(4.23*side,2.88,-0.12),Vector3(3.43,0.42,0.64),SLATE)
				timber(Vector3(4.23*side,3.11,-0.12),Vector3(3.46,0.06,0.69),BRASS)
				pennant(Vector3(4.18*side,2.73,0.11),0.83)
			if i < 3:
				pose = Transform3D(Basis(Vector3.UP,-PI/2*side),foot+Vector3.FORWARD*2.05)
				for arch in 12:
					var a := (arch+0.5)*PI/12
					timber(Vector3(2.05*cos(a),3.97+2.05*sin(a),0),Vector3(0.51,0.52,0.62),STONE_BLUE.darkened(arch%2*0.13),a)
				timber(Vector3(0,6.06,0),Vector3(0.6,0.6,0.7),BRASS,PI/4)
				pennant(Vector3(0,5.62,0.01),1.0)
				pose = Transform3D.IDENTITY
			if i in [1,2,3]:
				var last := foot+Vector3.UP*4.31
				for rib in range(1,10):
					var u := rib/9.0
					var next := foot+Vector3(-x*(1-cos(u*PI/2)),4.31+3.44*sin(u*PI/2),0)
					rod(last,next,0.21,SLATE)
					rod(last-Vector3.UP*0.18,next-Vector3.UP*0.18,0.058,BRASS)
					last = next
		pennant(Vector3(side*2.85,4.71,-10.65),1.09)
		# The chains holding the two back standards attach to the last arch.
		for rope in [-1,1]:
			var end := Vector3(side*2.85+rope,4.71,-10.65)
			rod(end,end+Vector3(0,2.52,-1.88),0.025,BRASS)
	# Gold patterned runner stops at the rope, leaving the lateral path
	# to the chapel waystone clear. The carpet is just above the old cobbles.
	timber(Vector3(0,0.047,-5.27),Vector3(3.85,0.016,11.38),ROYAL.darkened(0.34))
	for side: int in [-1,1]:
		for x in [1.65,1.83]:
			timber(Vector3(side*x,0.059,-5.25),Vector3(0.066,0.008,11.36),BRASS)
		for j in 16:
			var at := Vector3(side*1.74,0.068,-0.27-j*0.69)
			rod(at,at+Vector3.UP*0.003,0.12,GOLD)
	var center := Vector3(0,0.076,-7.95)
	for radius in [1.16,2.45,2.57]:
		ring(center,radius,0.029,BRASS,false,Vector3.UP)
	for i in 24:
		var ray := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/24)
		var tip := center+ray*(1.71+0.52*(i%2))
		var inner := center+ray*1.18
		var cross := ray.cross(Vector3.UP)*0.115
		facet(GOLD,inner+cross,tip,inner-cross)
	for z in [-4.33,-8.43]:
		var at := Vector3(0,6.1,z)
		rod(at,at+Vector3.UP*1.62,0.029,IRON)
		ring(at,1.16,0.049,BRASS,false,Vector3.UP)
		for j in 10:
			var candle_at := at+Vector3.RIGHT.rotated(Vector3.UP,j*TAU/10)*1.16
			if j%2 == 0: rod(candle_at,at+Vector3.UP*0.83,0.023,IRON)
			rod(candle_at,candle_at+Vector3.UP*0.21,0.059,IVORY)
			rod(candle_at+Vector3.UP*0.21,candle_at+Vector3.UP*0.43,0.057,AMBER,0.003,true)
		glow(at-Vector3.UP*0.31,AMBER,7,0.91)

func pennant(at: Vector3, size: float):
	rod(at-Vector3.RIGHT*size,at+Vector3.RIGHT*size,0.058,BRASS)
	for i in 7:
		var x := (i-3)*0.23
		var start := at+Vector3(x,0,cos(5*x)*0.058)*size
		var drop := 2.98-absf(x)*0.98
		timber(start-Vector3.UP*drop*0.5*size,Vector3(0.235,drop,0.054)*size,ROYAL.darkened((i%3)*0.094))
		timber(start+Vector3(0,0.16-drop,0.04)*size,Vector3(0.24,0.1,0.051)*size,GOLD)
	var stamp := at+Vector3(0,-1.23,0.11)*size
	ring(stamp,0.51*size,0.023,GOLD)
	for i in 3:
		var ray := Vector3.UP.rotated(Vector3.BACK,i*PI/3)
		rod(stamp-ray*size*0.43,stamp+ray*size*0.43,0.039*size,GOLD)

func votive(at: Vector3):
	rod(at-Vector3.UP*0.37,at,0.11,IRON,0.39)
	rod(at-Vector3.UP*0.08,at,0.42,GOLD)
	for j in 6:
		var foot := at+Vector3.RIGHT.rotated(Vector3.UP,TAU*j/6)*0.31
		rod(foot,foot+Vector3.UP*0.28,0.044,BRASS,0.007)
	fire(at,1.32,MINT.lightened(0.43),ICE)
	glow(at+Vector3.UP*0.43,ICE,5.83,1.82)

# When the crown breaks, all links and the glowing sigil disappear together.
# The stonework and lit aisles remain until the end of the chapter.
func royal_binding():
	var stamp := Vector3(0,3.48,-10.47)
	ring(stamp,1.24,0.076,BRASS)
	ring(stamp,1.11,0.045,EMBER,true)
	for j in 3:
		var ray := Vector3.UP.rotated(Vector3.BACK,j*PI/3)
		rod(stamp-ray*1.04,stamp+ray*1.04,0.054,EMBER,-1,true)
	rod(stamp-Vector3.UP*0.55,stamp,0.004,ROYAL,0.37,true)
	rod(stamp,stamp+Vector3.UP*0.55,0.37,EMBER,0.005,true)
	glow(stamp+Vector3.BACK*0.7,EMBER,6.1,1.4)
	glimmer(stamp,EMBER)
	for side: int in [-1,1]:
		for j in 19:
			var u := j/18.0
			var link := stamp+Vector3((1.12+4.71*u)*side,0.24-0.64*sin(PI*u)+0.75*u,0)
			ring(link,0.165,0.037,BRASS,false,Vector3.BACK if j%2 == 0 else Vector3.UP,8)

func garlands():
	for edge in [-1,1]:
		var a := Vector3(2.96*edge,3.81,2)
		var b := Vector3(7.86*edge,3.18,9.3)
		var last := a
		for i in 17:
			var t := (i+1)/17.0
			var point := a.lerp(b,t)-Vector3.UP*sin(PI*t)*0.72
			var bottom := point.lerp(last,0.5)-Vector3.UP*0.49
			rod(last,point,0.019,TWINE)
			facet([GOLD,WINE,SAGE][i%3],last,point,bottom)
			if i%6 == 2: beacon(bottom,AMBER)
			last = point

# Open sacks, green bands and heads of wheat distinguish the new harvest
# from the sealed, contaminated flour that the player inspected in Z04.
func clean_grain(at: Vector3):
	rod(at,at+Vector3.UP*0.42,0.22,IVORY,0.32)
	rod(at+Vector3.UP*0.42,at+Vector3.UP*0.68,0.32,LINEN,0.24)
	rod(at+Vector3.UP*0.43,at+Vector3.UP*0.51,0.33,SAGE.darkened(0.27),0.31)
	rod(at+Vector3.UP*0.65,at+Vector3.UP*0.71,0.26,IVORY)
	rod(at+Vector3.UP*0.71,at+Vector3.UP*0.81,0.23,GOLD,0.044)
	for i in 7:
		var base := at+Vector3((i-3)*0.041,0.72,0.05*cos(i))
		var tip := base+Vector3((i-3)*0.035,0.26+sin(2.4*i)*0.11,0.058)
		rod(base,tip,0.012,TWINE)
		rod(tip,tip+(tip-base).normalized()*0.19,0.046,GOLD,0.008)

func repairs():
	# Match the original spars on the facade. Fresh canvas is stretched
	# across the two tears and the old stained fabric, between the battens.
	var hub := Vector3(0,5.22,4)
	for blade in 4:
		pose = Transform3D(Basis(Vector3.BACK,0.46+blade*PI*0.5),hub)
		for slat in 7:
			var start := Vector3(-0.08,1.2+slat*0.49,0.04)
			var corner := start-Vector3.RIGHT*0.79
			var stitch := Vector3.UP*0.49
			panel(SAGE.darkened(0.2) if slat in [1,5] else IVORY,start,corner,corner+stitch,start+stitch)
		timber(Vector3(-0.885,2.91,0.08),Vector3(0.063,3.54,0.053),GOLD)
		timber(Vector3(0,2.41,0.09),Vector3(0.09,4.62,0.07),TWINE)
	pose = Transform3D.IDENTITY
	rod(hub+Vector3.BACK*0.39,hub+Vector3.BACK*0.43,0.26,GOLD,0.21)
	# Cover the grate while the millers refit the wheel.
	for i in 8:
		timber(Vector3(1.0+(i-3.5)*0.23,0.051,5.0),Vector3(0.22,0.09,1.51),WOOD.lightened(0.09*(i%3)))
	for i in [-1,1]:
		timber(Vector3(1.0,0.106,5.0+i*0.52),Vector3(1.79,0.058,0.13),BRASS)
	# This character's repairs remain cosmetic in the shared world.
	for x in [-3.88,-3.12]:
		for z in [-0.71,1.48,3.67]:
			var foot := Vector3(x,0,z)
			rod(foot,foot+Vector3.UP*5.48,0.078,WOOD)
			for y in [2.26,4.39,5.17]:
				rod(foot+Vector3.UP*y,foot+Vector3.UP*(y+0.12),0.105,TWINE)
		for y in [2.22,4.39,5.17]:
			rod(Vector3(x,y,-0.86),Vector3(x,y,3.81),0.073,SAND)
	for i in 2:
		var base := Vector3(-3.88,0.15+i*2.15,-0.7)
		rod(base,base+Vector3(0,2.17,2.18),0.059,WOOD)
		rod(base+Vector3(0,0,4.37),base+Vector3(0,2.17,2.18),0.059,WOOD)
		for j in 4:
			timber(Vector3(-3.88+j*0.25,2.19+i*2.14,1.48),Vector3(0.239,0.12,4.72),LINEN)
	for x in [-3.84,-3.16]:
		rod(Vector3(x,0,4.41),Vector3(x,4.59,3.93),0.065,SAND)
	for rung in 13:
		var step := Vector3(-3.85,0.18+rung*0.347,4.39-rung*0.036)
		rod(step,step+Vector3.RIGHT*0.71,0.048,WOOD)
	beacon(Vector3(-3.9,4.83,3.88),AMBER)
	# The original scaffold and stack of timber stand on the front.
	rod(Vector3(-2.87,0.651,6.03),Vector3(-2.12,0.651,6.17),0.049,WOOD)
	timber(Vector3(-2.12,0.711,6.17),Vector3(0.21,0.22,0.34),IRON)
	contact(Vector3(-3.29,0,7.23),1.72,1.16)
	pose = Transform3D(Basis(Vector3.UP,-0.21),Vector3(-3.29,0,7.23))
	timber(Vector3(0,0.47,0),Vector3(2.15,0.14,0.91),WOOD)
	for edge in [-1,1]:
		var axle := Vector3(0,0.45,0.56*edge)
		ring(axle,0.41,0.052,IRON)
		ring(axle,0.362,0.043,WOOD)
		for spoke in 10:
			rod(axle,axle+Vector3.UP.rotated(Vector3.BACK,spoke*TAU/10)*0.36,0.027,SAND)
		rod(axle,axle+Vector3.BACK*edge*0.113,0.11,BRASS)
		timber(Vector3(0,0.68,0.427*edge),Vector3(2.16,0.24,0.09),SAND)
		timber(Vector3(1.19,0.39,0.31*edge),Vector3(1.42,0.11,0.11),WOOD,-0.1)
	for i in 3: clean_grain(Vector3((i-1)*0.65,0.55,0))
