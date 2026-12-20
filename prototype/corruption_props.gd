extends "res://corruption_landmarks.gd"

# Match the low-poly landmarks. Batch all opaque geometry and all glowing
# inlays of a prop separately, even for the eleven sacks or the entire gate.
const People := preload("res://people.gd")
const GRAIN := Color("#e6bc61")
const INK := Color("#241828")
const RUBY := Color("#fa3a33")
const HERB := Color("#64d799")

var boot_path := PackedVector2Array()

func _ready():
	if key == &"Odpryski":
		shards()
		return
	for batch in [canvas,glass,shadows]:
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
		batch.set_smooth_group(-1)
	contact(Vector3.ZERO,0.98,0.71)
	match key:
		&"Koleiny": tracks()
		&"Pyl": flour()
		&"SladyButow": footsteps()
		&"Strumien": creek()
		&"Woznica": driver()
		&"Zarna": millstone()
		&"Sklad": storehouse()
		&"Piec": oven()
		&"Bochny": oven(true)
		&"Spichlerz": storehouse(true)
		&"Naprawa": repairs()
		&"Proporce": garlands()
		&"Kruzganki": cloister()
		&"Peta": royal_binding()
		&"Srebrnik",&"SrebrnikSad": silverleaf()
		&"Suszarnia": drying_rack()
		&"Korba": crank()
		&"Krata": gate()
		&"Notatki": notes()
		&"Lazaret",&"Opatrunki": infirmary(key == &"Opatrunki")
		&"Choragiew": standard_bearer()
		&"Luk": crypt_arch()
		&"Zamek": lock()
		&"Korona": crown()
		&"Rusztowanie": scaffold()
		&"Uczta": supper()
		&"Gornik": miner()
	finish(canvas,false)
	finish(shadows,true)
	if key in [&"Choragiew",&"Luk",&"Korona",&"Rusztowanie",&"Gornik",&"Kruzganki",&"Peta",&"Naprawa",&"Proporce",&"Uczta",&"Srebrnik",&"SrebrnikSad",&"Lazaret",&"Opatrunki"]:
		finish(glass,true)
	for mesh in find_children("*","MeshInstance3D",true,false):
		mesh.visibility_range_end = 36

func tracks():
	var path := [Vector3(0.35,0.02,3.1),Vector3(0.19,0.02,1.8),Vector3(0,0.02,0),
		Vector3(-2,0.02,-1),Vector3(-5,0.02,-2.5),Vector3(-8,0.02,-4)]
	for i in range(1,path.size()):
		var a: Vector3 = path[i-1]
		var b: Vector3 = path[i]
		var edge := a.direction_to(b).cross(Vector3.UP)
		for side: int in [-1,1]:
			var offset := edge * (0.63 * side)
			for j in 9:
				if side > 0 and j in [2,3]: continue
				var seed := float(7*i+j*3+side)
				var start := a.lerp(b,j/9.0)+offset
				var end := a.lerp(b,(j+0.93)/9.0)+offset
				var width := edge * (0.072+0.026*sin(seed))
				panel(Color("#543929").darkened(0.19*cos(seed)),start-width,start+width,end+width*0.64,end-width*0.73)
				if j%2 == 0:
					var mud := start+width*(1.46+sin(seed))
					rod(mud,mud+Vector3.UP*0.032,0.064,WOOD,0.043)
	for i in 7:
		var a := Vector3.RIGHT.rotated(Vector3.UP,0.35*i)
		var b := Vector3.RIGHT.rotated(Vector3.UP,0.35*(i+1))
		rod(a*0.51,b*0.51,0.072,IRON)
		rod(a*0.52+Vector3.UP*0.06,b*0.52+Vector3.UP*0.06,0.025,BRASS)
		if i % 2 == 0: rod(a*0.47,a*0.23+Vector3.UP*0.09,0.043,WOOD)
	glimmer(Vector3.UP*0.18)

func flour():
	rod(Vector3.ZERO,Vector3.UP*0.091,0.42,IVORY,0.14)
	for i in 18:
		var seed := Vector3.BACK.rotated(Vector3.UP,i*2.39)*(0.26+i*0.023)
		rod(seed,seed+Vector3(0.09,0.033,0),0.019,GRAIN)
	glimmer(Vector3.UP*0.19)

func footsteps():
	# Preserve a limping stride on each stretch, even if the road changes
	# length. A single batch of prints and scrapes leads to the receipt.
	var i := 0
	for segment in range(1,boot_path.size()):
		var a := boot_path[segment-1]
		var b := boot_path[segment]
		var steps := maxi(1,roundi(a.distance_to(b)/0.82))
		var boot := Vector3(a.x,0.024,a.y) - position
		for step in steps:
			var at := a.lerp(b,(step+1.0)/steps)
			var next := Vector3(at.x,0.024,at.y) - position
			if step+1 < steps: next += Vector3(0.087*cos(i*1.6),0.0,0.074*sin(i*1.35))
			var stride := boot.direction_to(next)
			var side := stride.cross(Vector3.UP)
			var heel := boot + 0.065*side*sin(2.4*i)
			var mud := Color("#301b19").lightened(0.027+0.026*cos(i*0.7))
			# Flour caught in the tread outlines the heel and dragged toe.
			var dust := IVORY.darkened(0.17+0.1*sin(i*1.1))
			var lip := heel - 0.016*stride
			panel(dust,lip-side*0.069,lip+side*0.055,heel-side*0.036+stride*0.007,heel-side*0.078+stride*0.115)
			panel(mud,heel-side*0.051,heel+side*0.051,heel+side*0.068+stride*0.1,heel-side*0.067+stride*0.1)
			var sole := heel+stride*0.134
			panel(mud,sole-side*0.057,sole+side*0.057,sole+side*0.077+stride*0.102,sole-side*0.082+stride*0.11)
			var toe := sole+stride*0.11
			panel(mud,toe-side*0.082,toe+side*0.077,toe+side*0.039+stride*0.062,toe-side*0.044+stride*0.057)
			facet(dust,sole-side*0.057,toe-side*0.082,toe-side*0.111+stride*0.022)
			var mark := boot+side*(0.29+0.064*sin(i*1.93))
			for j in 3:
				var scrape := mark+stride*(0.118+0.088*absf(sin(i+j)))+side*0.039*cos(1.7*i+2.6*j)
				var w := side*(0.026+0.018*cos(1.35*j+i))
				panel(mud,mark-w,mark+w,scrape+w*0.57,scrape-w*0.46)
				facet(dust,mark+w,mark+w+side*0.023,scrape+w*0.57)
				mark = scrape + stride*0.039
			boot = next
			i += 1

func creek():
	# A shallow bend in the grass below the wreck. The last few sections
	# taper away under the reeds instead of ending in a rectangular pool.
	var a := Vector3(-2.8,0.04,-6.8)
	var width := 0.14
	for i in range(1,23):
		var b := Vector3(-2.14+sin(i*0.63)*0.46,0.04,-6.8+i*0.63)
		var w := minf(0.64,0.08+minf(i,22-i)*0.15)
		panel(Color("#307083"),a-Vector3.RIGHT*width,a+Vector3.RIGHT*width,b+Vector3.RIGHT*w,b-Vector3.RIGHT*w)
		var foam := b+Vector3(0.13*sin(i*1.74),0.013,0)
		rod(foam,foam+Vector3.RIGHT*0.23,0.014,Color("#88b8bf"))
		for side: int in [-1,1]:
			var rock := b+Vector3.RIGHT*w*side
			rod(rock,rock+Vector3.UP*(0.13+0.07*cos(i*side)),0.32,SLATE,0.16)
			for j in 4:
				var stem := rock+Vector3.RIGHT*side*(0.19+j*0.04)
				facet(Color("#748859"),stem,stem+Vector3.BACK*0.06,stem+Vector3(0.13*side,0.51+0.19*sin(i+3*j),0.04*j))
		a = b
		width = w

func driver():
	var body := People.spawn(1)
	body.get_node("Motion").pause()
	body.rotation.x = -PI/2
	body.position = Vector3(-0.45,0.21,0.84)
	add_child(body)
	contact(body.position+Vector3.FORWARD*0.77,0.71,1.17)
	# Waterlogged receipt, the twelve strokes are grouped in fours.
	timber(Vector3(0.09,0.12,0.0),Vector3(0.48,0.045,0.58),IVORY)
	for i in 12:
		var line := Vector3(-0.06+(i%4)*0.064,0.145,-0.19+floorf(i/4.0)*0.115)
		rod(line,line+Vector3(0.012,0.003,0.067),0.008,INK)
	rod(Vector3(0.19,0.147,0.17),Vector3(0.19,0.177,0.17),0.068,WAX)
	glow(Vector3(0.29,0.64,0.19),AMBER,1.45,0.22)
	glimmer(Vector3(0.12,0.27,0.19))

func millstone():
	rod(Vector3.ZERO,Vector3.UP*0.26,0.57,SLATE,0.69)
	rod(Vector3.UP*0.26,Vector3.UP*0.45,0.69,STONE)
	rod(Vector3.UP*0.45,Vector3.UP*0.48,0.58,IVORY)
	rod(Vector3.UP*0.48,Vector3.UP*0.68,0.50,STONE,0.43)
	rod(Vector3.UP*0.68,Vector3.UP*0.93,0.09,IRON)
	rod(Vector3.UP*0.87,Vector3(0.66,0.87,0),0.055,WOOD)
	rod(Vector3(0.66,0.76,0),Vector3(0.66,1.03,0),0.07,BRASS)
	for i in 12:
		var grain := Vector3.BACK.rotated(Vector3.UP,i*0.48)*0.524+Vector3.UP*0.482
		rod(grain,grain+Vector3(0.016,0.048,0.01),0.032,INK,0.01)
	glimmer(Vector3(0,0.62,0.53))

func storehouse(fresh := false):
	rotation.y = PI
	for x in [-1.4,1.4]: timber(Vector3(x,0.99,-0.57),Vector3(0.12,1.98,0.12),WOOD)
	for i in 4: timber(Vector3(0,0.26+0.26*i,-0.62),Vector3(2.84,0.254,0.1),WOOD.darkened(i%2*0.24))
	timber(Vector3(0,1.83,-0.61),Vector3(2.91,0.21,0.12),WOOD)
	for x in [-1.04,-0.52,0.52,1.04]: timber(Vector3(x,1.35,-0.63),Vector3(0.46,0.69,0.11),ASH)
	timber(Vector3(0,1.46,-0.65),Vector3(0.54,0.57,0.04),AMBER)
	timber(Vector3(0,1.46,-0.601),Vector3(0.037,0.55,0.067),IRON)
	timber(Vector3(0,1.46,-0.602),Vector3(0.54,0.046,0.068),IRON)
	glow(Vector3(0,1.31,-0.25),AMBER,2.62,0.86)
	if fresh:
		for i in 4: clean_grain(Vector3(-0.94+i*0.63,0.02,-0.17))
		for edge in [-1,1]:
			supply(preload("res://art/props/farmcrate_apple.glb"),Vector3(edge*0.73,0,0.54),0.14,0.72)
		return
	for i in 11:
		var group := floori(i/4.0)
		var pos := Vector3([-0.96,0.96,0.0][group],0.038,-0.24)
		pos.x += (i%2-0.5)*0.445
		pos.z += floori((i%4)/2.0)*0.47
		var cloth := LINEN.darkened(float(i%3)*0.054)
		rod(pos,pos+Vector3.UP*0.27,0.171,cloth,0.233)
		rod(pos+Vector3.UP*0.27,pos+Vector3.UP*0.59,0.233,cloth,0.108)
		rod(pos+Vector3.UP*0.59,pos+Vector3.UP*0.67,0.089,WAX)
		rod(pos+Vector3.UP*0.67,pos+Vector3.UP*0.84,0.099,cloth,0.142)
		rod(pos+Vector3(0,0.32,0.216),pos+Vector3(0,0.32,0.238),0.056,WAX)
	glimmer(Vector3.UP*1.0)

func oven(fresh := false):
	rotation.y = -0.74
	for row in 4:
		for i in 9:
			var dir := Vector3.BACK.rotated(Vector3.UP,TAU*i/9.0)
			if i in [0,1,8] and row in [2,3]: continue
			var stone := Color("#98574a").darkened((i*3+row)%4*0.085)
			rod(dir*0.47+Vector3.UP*row*0.21,dir*0.47+Vector3.UP*(row+1)*0.21,0.261,stone)
	rod(Vector3.UP*0.835,Vector3.UP*1.29,0.723,ASH,0.36)
	rod(Vector3.UP*1.27,Vector3.UP*1.79,0.253,WOOD)
	rod(Vector3.UP*1.72,Vector3.UP*1.83,0.29,SLATE)
	rod(Vector3.UP*0.42,Vector3.UP*0.49,0.52,IRON)
	supply(preload("res://art/props/bench.glb"),Vector3(0,0.04,0.9),0.0,0.74)
	if fresh:
		fire(Vector3(0,0.49,0.26),0.79,GOLD,AMBER)
		glow(Vector3(0,0.81,0.69),AMBER,3.8,1.52)
		for i in 3:
			var at := Vector3((i-1)*0.33,0.43,0.91)
			rod(at-Vector3.BACK*0.14,at+Vector3.BACK*0.14,0.119,GRAIN)
			for j in 3:
				var cut := at+Vector3(-0.06,0.11,(j-1)*0.09)
				rod(cut,cut+Vector3.RIGHT*0.12,0.013,IVORY)
		return
	rod(Vector3(0,0.49,0.2),Vector3(0,0.65,0.2),0.24,INK,0.157)
	timber(Vector3(0.2,0.12,1.03),Vector3(0.51,0.091,0.6),LINEN)
	rod(Vector3(0.2,0.167,1.24),Vector3(0.2,0.189,1.24),0.068,WAX)
	glimmer(Vector3(0.2,0.26,1.33))

func silverleaf():
	# Three clusters with folded silver-veined leaves and a ring of buds.
	for j in 3:
		var offset := Vector3.RIGHT.rotated(Vector3.UP,2.1*j)
		var root := offset*0.34
		var head := root+offset*0.12+Vector3.UP*(1.07-0.18*j)
		rod(root,head,0.036,HERB.darkened(0.39),0.018)
		for i in 9:
			var ray := Vector3.RIGHT.rotated(Vector3.UP,2.4*i+j)
			var side := ray.cross(Vector3.UP)*(0.092-i*0.005)
			var start := root.lerp(head,0.1+0.078*i)
			var tip := start+ray*(0.43-i*0.029)+Vector3.UP*(0.14+0.012*i)
			var mid := start.lerp(tip,0.52)+Vector3.UP*0.081
			var fold := mid-Vector3.UP*0.046
			for signum: int in [-1,1]:
				var edge := fold+side*signum
				facet(HERB.darkened(0.36-0.019*i),start,edge,mid)
				facet(HERB.lightened(0.13+0.05*i),mid,edge,tip)
			rod(mid,tip,0.011,MINT,0.002,true)
		for i in 7:
			var petal := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/7.0)
			var bud := head+petal*0.134+Vector3.UP*0.044
			rod(head,bud,0.029,Color("#d5fff3"),0.064,true)
			rod(bud,bud+Vector3.UP*0.064,0.064,Color.WHITE,0.001,true)
		rod(head,head+Vector3.UP*0.13,0.078,GRAIN,0.058,true)
	glimmer(Vector3.UP*0.83,MINT)
	glow(Vector3.UP*1.04,Color("#a3e6bf"),2.6,0.82)

func drying_rack():
	rotation.y = -0.75
	for side: int in [-1,1]:
		var foot := Vector3(1.02*side,0,0)
		timber(foot+Vector3.UP*0.89,Vector3(0.13,1.78,0.12),WOOD)
		timber(foot+Vector3.UP*0.09,Vector3(0.24,0.18,0.79),ASH)
	timber(Vector3.UP*1.72,Vector3(2.33,0.13,0.15),WOOD)
	for i in 5:
		var tie := Vector3((i-2)*0.39,1.73,0)
		rod(tie,tie-Vector3.UP*0.45,0.02,TWINE)
		for j in 8:
			var dir := Vector3.RIGHT.rotated(Vector3.UP,j*2.39)
			var tip := tie+dir*0.21-Vector3.UP*(0.78+0.07*sin(j*2.0))
			var rib := dir.cross(Vector3.UP)*0.055
			rod(tie-Vector3.UP*0.31,tip,0.014,HERB)
			facet(HERB.darkened(j%4*0.122),tip-rib,tip+rib,tie-Vector3.UP*0.44)
			rod(tip,tip-Vector3.UP*0.084,0.045,IVORY,0.031)
		rod(tie-Vector3.UP*0.31,tie-Vector3.UP*0.39,0.058,BRASS)
	glimmer(Vector3(0,1.16,0.24),MINT)

func crank():
	timber(Vector3.UP*0.65,Vector3(0.53,1.26,0.43),WOOD)
	for level in [0.2,0.72,1.34]: timber(Vector3.UP*level,Vector3(0.62,0.14,0.49),IRON)
	var axle := Vector3(0,1.15,0.32)
	rod(axle-Vector3.BACK*0.32,axle+Vector3.BACK*0.091,0.112,BRASS)
	for i in 12:
		var a := Vector3.UP.rotated(Vector3.BACK,i*PI/6)
		var b := Vector3.UP.rotated(Vector3.BACK,(i+1)*PI/6)
		rod(axle+a*0.43,axle+b*0.43,0.046,BRASS)
		if i % 2 == 0: rod(axle,axle+a*0.43,0.032,WOOD)
	rod(axle+Vector3.RIGHT*0.4,axle+Vector3(0.4,0,0.28),0.065,WAX)
	rod(Vector3(0,1.39,0),Vector3(-0.15,3.98,-0.79),0.029,TWINE)
	glimmer(axle+Vector3.BACK*0.14)

func gate():
	for i in range(-4,5):
		var base := Vector3(i*0.288,0.28,0)
		rod(base,base+Vector3.UP*2.73,0.058,IRON)
		rod(base,base-Vector3.UP*0.254,0.104,BRASS,0.008)
	for level in [0.35,1.46,2.52]:
		timber(Vector3.UP*level,Vector3(2.59,0.18,0.16),WOOD)
		for i in range(-4,5): rod(Vector3(i*0.288,level,0.075),Vector3(i*0.288,level,0.11),0.043,BRASS)

func notes():
	rotation.y = 0.76
	timber(Vector3.UP*0.43,Vector3(0.91,0.84,0.53),WOOD)
	for i in 3:
		timber(Vector3(0,0.168+i*0.25,0.27),Vector3(0.84,0.215,0.046),ASH)
		rod(Vector3(0,0.17+i*0.25,0.27),Vector3(0,0.17+i*0.25,0.34),0.043,BRASS)
	timber(Vector3(0,0.86,0.32),Vector3(0.89,0.092,0.68),WOOD)
	timber(Vector3(0,0.97,0.65),Vector3(0.91,0.17,0.06),ASH)
	timber(Vector3(0,0.96,0.69),Vector3(0.09,0.088,0.038),BRASS)
	for i in 5: timber(Vector3((i-2)*0.019,1.019,0.69),Vector3(0.015,0.078-i*0.006,0.035),BRASS)
	for side: int in [-1,1]:
		var page := Vector3(side*0.176,0.974,0.323)
		timber(page,Vector3(0.36,0.072,0.45),IVORY,side*0.094)
		for i in 6:
			var a := page+Vector3(-0.132,0.041-0.012*side,-0.16+0.054*i)
			rod(a,a+Vector3(0.19+i%3*0.04,side*0.024,0),0.007,INK)
	for i in 3:
		var wax := Vector3(0.06+i*0.089,0.93,0.73)
		rod(wax,wax+Vector3.UP*0.14,0.012,TWINE)
		rod(wax,wax+Vector3.BACK*0.027,0.044,WAX)
		imprint(wax+Vector3.BACK*0.033,0.32)
	glimmer(Vector3(0,1.15,0.4),MINT)

func infirmary(fresh: bool):
	# The olive cloth and brass sprig repeat the surgeons’ sign on the road.
	rotation.y = -0.61
	for side: int in [-1,1]:
		for end: int in [-1,1]:
			var foot := Vector3(0.94*side,0,0.36*end)
			timber(foot+Vector3.UP*0.44,Vector3(0.14,0.88,0.13),ASH)
			timber(foot+Vector3.UP*0.71,Vector3(0.16,0.08,0.15),BRASS)
		timber(Vector3(0,0.78,side*0.36),Vector3(1.86,0.16,0.12),WOOD)
	for board in 4:
		timber(Vector3(0,0.91,(board-1.5)*0.25),Vector3(2.42,0.13,0.241),ASH.lightened(0.03*board))
	var cloth := Color("#697445")
	timber(Vector3(0,0.984,0.01),Vector3(0.67,0.022,1.02),cloth)
	timber(Vector3(0,0.677,0.514),Vector3(0.67,0.62,0.023),cloth)
	timber(Vector3(0,0.4,0.53),Vector3(0.66,0.028,0.012),GRAIN)
	rod(Vector3(0,0.47,0.53),Vector3(0,0.92,0.53),0.017,GRAIN)
	for i in 3:
		var joint := Vector3(0,0.5+0.109*i,0.54)
		for side: int in [-1,1]:
			facet(GOLD,joint,joint+Vector3(0.061*side,0.114,0),joint+Vector3(0.17*side,0.115,0))
	# Bronze stamp in its stand, scorched papers, bandage and medicine bottles.
	rod(Vector3.UP,Vector3.UP*1.09,0.217,IRON)
	rod(Vector3.UP*1.09,Vector3.UP*1.28,0.077,BRASS,0.047)
	var seal := Vector3(0,1.27,0.06)
	rod(seal-Vector3.BACK*0.16,seal,0.16,BRASS)
	rod(seal,seal+Vector3.BACK*0.022,0.126,WAX)
	imprint(seal+Vector3.BACK*0.027,0.96)
	if fresh:
		# The fixed die stays on the table. Clean dressings replace the notes.
		for band: Vector3 in [Vector3(-0.66,1.076,0),Vector3(-0.66,1.076,0.2),Vector3(-0.66,1.249,0.1)]:
			rod(band-Vector3.RIGHT*0.17,band+Vector3.RIGHT*0.17,0.1,IVORY)
			rod(band-Vector3.RIGHT*0.03,band+Vector3.RIGHT*0.03,0.104,SAGE)
	else:
		timber(Vector3(-0.65,0.99,0.12),Vector3(0.46,0.024,0.53),LINEN)
		for i in 6:
			var line := Vector3(-0.81,1.012,-0.05+0.061*i)
			rod(line,line+Vector3.RIGHT*(0.31-0.018*(i%3)),0.009,INK)
	for i in 3:
		var base := Vector3(0.49+i*0.24,0.972,0.22-i*0.19)
		rod(base,base+Vector3.UP*0.19,0.096,[ROYAL,cloth,STONE_BLUE][i])
		rod(base+Vector3.UP*0.19,base+Vector3.UP*0.246,0.094,GOLD,0.042)
		rod(base+Vector3.UP*0.246,base+Vector3.UP*0.304,0.039,WOOD)
	rod(Vector3(0.81,1.085,0.26),Vector3(1.1,1.085,0.26),0.126,IVORY)
	var lamp := Vector3(-1,1.204,-0.23)
	beacon(lamp,AMBER)
	glow(lamp+Vector3.UP*0.27,AMBER,3.8,1.85)
	if not fresh:
		glimmer(seal+Vector3.BACK*0.11)
		get_child(-1).name = "BlaskPieczeci"
	# The two empty cots recall the patient at the end of the ward.
	# Keep the approach clear. They share the same batches as the table.
	field_cot(Vector3(-2.61,0,-1.16),0.61,1.0,fresh)
	field_cot(Vector3(2.42,0,-1.53),-0.96,0.76,fresh)

func field_cot(at: Vector3, yaw: float, length: float, fresh: bool):
	contact(at,1.35,1.13)
	pose = Transform3D(Basis(Vector3.UP,yaw),at)
	var cloth := Color("#e8ebd3") if fresh else Color("#8f7664")
	var wood := WOOD if fresh else ASH
	var blanket := Color("#33796c") if fresh else Color("#64505a")
	for side: int in [-1,1]:
		var z := side*length*0.76
		for tilt: int in [-1,1]:
			timber(Vector3(0,0.26,z+tilt*0.042),Vector3(1.02,0.086,0.079),wood,tilt*0.52)
		rod(Vector3(0,0.26,z-0.1),Vector3(0,0.26,z+0.1),0.067,BRASS)
		var bar := Vector3(0.41*side,0.51,0)
		rod(bar-Vector3.BACK*(length+0.13),bar+Vector3.BACK*(length+0.13),0.049,wood)
	timber(Vector3(0,0.5,0),Vector3(0.79,0.109,length*1.94),cloth)
	var pillow := Vector3(0,0.62,-0.73*length)
	rod(pillow-Vector3.RIGHT*0.32,pillow+Vector3.RIGHT*0.32,0.128,cloth.lightened(0.17))
	# Short folds and torn edges give way to a neatly tucked green blanket.
	for i in 8:
		var z := (-0.25+i*0.15)*length
		var stripe := fresh and i in [1,6]
		var tint := GRAIN if stripe else blanket.lightened(0.04*(i%2))
		var span := Vector3(0,0,0.15*length)
		var top := Vector3(0,0.59,z)
		var ridge := top+Vector3.UP*(0.008 if fresh else 0.028*absf(sin(i)))
		var next_ridge := top+span+Vector3.UP*(0.008 if fresh else 0.028*absf(sin(i+1)))
		for side: int in [-1,1]:
			var edge := top+Vector3(0.43*side,-0.026,0)
			var corner := edge+Vector3(0.034*side,-0.14 if fresh else -0.19-0.09*cos(i*side*1.57),0)
			panel(tint,ridge,edge,edge+span,next_ridge)
			if not fresh and i in [2,5]:
				facet(tint,edge,edge+span,corner+span*0.31)
			else:
				panel(tint,edge,corner,corner+span,edge+span)
	if length < 1:
		# A carved horse, kept even after the linen is changed.
		var toy := Vector3(-0.093,0.56,-0.36*length)
		for side: int in [-1,1]:
			timber(toy+Vector3(0.085*side,0.058,0),Vector3(0.037,0.12,0.063),SAND)
		timber(toy+Vector3.UP*0.13,Vector3(0.26,0.1,0.085),SAND)
		timber(toy+Vector3(0.102,0.206,0),Vector3(0.07,0.166,0.075),SAND,-0.36)
		timber(toy+Vector3(0.166,0.26,0),Vector3(0.139,0.071,0.081),SAND,-0.25)
		timber(toy+Vector3(0,0.151,0),Vector3(0.089,0.078,0.095),WINE)
	pose = Transform3D.IDENTITY

func imprint(at: Vector3, factor: float):
	for side: int in [-1,1]:
		rod(at+Vector3(-0.09,0.08*side,0)*factor,at+Vector3(0.09,-0.08*side,0)*factor,0.017*factor,GRAIN)
	rod(at+Vector3.UP*(0.1*factor),at-Vector3.UP*(0.1*factor),0.015*factor,IVORY)

func gem(at: Vector3, r: float):
	rod(at-Vector3.UP*r,at,0.003,Color("#872034"),r*0.55,true)
	rod(at,at+Vector3.UP*r,r*0.55,RUBY,0.003,true)
	glimmer(at,RUBY)

func standard_bearer():
	rod(Vector3.ZERO,Vector3.UP*2.85,0.076,WOOD)
	rod(Vector3(-0.81,2.59,0),Vector3(0.81,2.59,0),0.053,BRASS)
	rod(Vector3.UP*2.61,Vector3.UP*3.18,0.169,BRASS,0.003)
	for side: int in [-1,1]:
		var seam := Vector3(0,0.78,0.12)
		var edge := Vector3(0.71*side,1.13,0.13)
		var top := Vector3(0.72*side,2.61,0)
		panel(WINE,Vector3(0,2.61,0),top,edge,seam)
		rod(top,edge,0.019,BRASS)
		rod(edge,seam,0.024,BRASS)
		var tip := Vector3(side*0.43,2.19,0.121)
		facet(GOLD,tip,Vector3(0,1.93,0.136),Vector3(side*0.3,1.57,0.15))
		timber(Vector3(0.16*side,1.55,0.15),Vector3(0.33,0.053,0.04),BRASS)
	gem(Vector3(0,1.81,0.22),0.31)
	glow(Vector3(0,1.8,0.67),RUBY,4.0,1.55)

func crypt_arch():
	for side: int in [-1,1]:
		for i in 7:
			var tint := STONE.darkened((i%3)*0.1)
			timber(Vector3(2.52*side,0.22+0.44*i,0),Vector3(0.79,0.425,0.93),tint)
		for y in [0.16,2.88]: timber(Vector3(2.52*side,y,0),Vector3(1.03,0.29,1.12),SLATE)
		beacon(Vector3(2.5*side,2.16,0.69),MINT)
		glow(Vector3(2.5*side,2.16,0.8),MINT,4,1.53)
		for i in 6:
			var a := Vector3(2.5*cos(i*PI/12)*side,3.12+2*sin(i*PI/12),0)
			var b := Vector3(2.5*cos((i+1)*PI/12)*side,3.12+2*sin((i+1)*PI/12),0)
			timber((a+b)*0.5,Vector3(0.76,a.distance_to(b)*0.974,0.88),SLATE.lightened(i%2*0.14),-a.direction_to(b).signed_angle_to(Vector3.UP,Vector3.BACK))
	timber(Vector3(0,5.04,0),Vector3(0.79,0.79,1.0),BRASS,PI/4)
	gem(Vector3(0,5.04,0.59),0.39)

func lock():
	for side: int in [-1,1]:
		for i in 6:
			var bottom := Vector3(side*(0.18+i*0.357),0.19,0)
			rod(bottom,bottom+Vector3.UP*(4.67-0.141*i),0.083,IRON)
			rod(bottom,bottom-Vector3.UP*0.18,0.143,BRASS,0.007)
		for y in [0.36,2.18,3.84]:
			timber(Vector3(side*1.11,y,0),Vector3(2.21,0.135,0.23),WOOD)
	var at := Vector3(0,1.58,0.18)
	timber(at,Vector3(0.88,0.88,0.29),BRASS,PI/4)
	timber(at+Vector3.BACK*0.16,Vector3(0.68,0.68,0.12),SLATE,PI/4)
	timber(at+Vector3.BACK*0.235,Vector3(0.28,0.28,0.036),INK,PI/4)
	glimmer(at+Vector3.BACK*0.33,RUBY)

func crown():
	var center := Vector3.UP*0.166
	for i in 12:
		var a := Vector3.BACK.rotated(Vector3.UP,i*TAU/12)
		var b := Vector3.BACK.rotated(Vector3.UP,(i+1)*TAU/12)
		panel(BRASS,a*0.37,b*0.37,center+b*0.37,center+a*0.37)
		rod(center+a*0.37,center+b*0.37,0.036,GOLD)
		rod(a*0.37+Vector3.UP*0.049,b*0.37+Vector3.UP*0.049,0.04,GOLD)
		if i%2 == 0:
			var tip := center+a*0.425+Vector3.UP*(0.38 if i == 0 else 0.26)
			facet(GRAIN,center+a*0.37,center+b*0.37,tip)
			rod(center+a*0.37,tip,0.084,BRASS,0.016)
			rod(tip,tip+Vector3.UP*0.036,0.04,IVORY)
	gem(Vector3(0,0.34,0.45),0.196)
	glow(Vector3(0,0.36,0.69),RUBY,2.84,1.81)

func shards():
	for tint in [GOLD,RUBY]:
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = tint
		var chip := PrismMesh.new()
		chip.size = Vector3(0.081,0.138,0.04)
		chip.material = material
		var burst := CPUParticles3D.new()
		burst.mesh = chip
		burst.position.y = 0.25
		burst.amount = 22
		burst.one_shot = true
		burst.explosiveness = 1
		burst.lifetime = 0.65
		burst.direction = Vector3.UP
		burst.spread = 69
		burst.initial_velocity_min = 1.64
		burst.initial_velocity_max = 2.85
		burst.angular_velocity_max = 440
		burst.scale_amount_min = 0.41
		add_child(burst)
		burst.emitting = true

func scaffold():
	for x in [-0.67,1.02]:
		for z in [-0.43,0.41]:
			timber(Vector3(x,1.69,z),Vector3(0.11,3.38,0.11),WOOD)
			for y in [0.4,2.16,3.09]: rod(Vector3(x,y,z),Vector3(x,y+0.13,z),0.103,TWINE)
		timber(Vector3(x,2.16,0),Vector3(0.12,0.16,1.11),WOOD)
	timber(Vector3(0.14,1.21,0.46),Vector3(2.57,0.17,0.07),SAND,0.81)
	for z in [-0.32,0.0,0.32]: timber(Vector3(0.14,2.29,z),Vector3(2.09,0.11,0.298),SAND)
	for i in 6: timber(Vector3(0,0.12+0.086*i,1.51),Vector3(1.95,0.075,0.61),SAND.darkened(i%3*0.064))
	supply(preload("res://art/props/farmcrate_apple.glb"),Vector3(0.32,2.37,0.19),0.0,1.0)
	beacon(Vector3(-0.69,2.59,0.51),AMBER)
	glow(Vector3(-0.69,2.59,0.89),AMBER,3.14,1.49)

func supper():
	rotation.y = 0.12
	for x in [-1.57,1.57]:
		for z in [-0.46,0.46]: timber(Vector3(x,0.44,z),Vector3(0.15,0.88,0.15),WOOD)
	for i in 5: timber(Vector3(0,0.89,(i-2)*0.235),Vector3(3.76,0.15,0.228),WOOD.lightened(0.053*(i%3)))
	timber(Vector3.UP*0.97,Vector3(3.89,0.025,0.61),WINE)
	# The table runner repeats the colours of the pennants over the gate.
	for edge in [-1,1]:
		timber(Vector3(0,0.985,edge*0.28),Vector3(3.88,0.012,0.04),GOLD)
		timber(Vector3(edge*1.9,0.764,0),Vector3(0.055,0.41,0.61),WINE)
		timber(Vector3(edge*1.9,0.585,0),Vector3(0.074,0.04,0.63),GOLD)
		for j in 6:
			var corner := Vector3(edge*1.9,0.55,(j-2.5)*0.103)
			rod(corner,corner-Vector3.UP*0.08,0.017,GOLD)
		var post := Vector3(edge*2.17,0,-0.69)
		rod(post,post+Vector3.UP*2.51,0.057,WOOD)
		rod(post+Vector3.UP*2.52,post+Vector3(0,2.52,0.44),0.047,BRASS)
		beacon(post+Vector3(0,2.04,0.39),AMBER)
		var jug := Vector3(edge*1.48,1.0,0)
		rod(jug,jug+Vector3.UP*0.19,0.097,SAGE.darkened(0.26),0.134)
		rod(jug+Vector3.UP*0.19,jug+Vector3.UP*0.34,0.134,SAGE,0.054)
		rod(jug+Vector3.UP*0.34,jug+Vector3.UP*0.42,0.054,GOLD)
		ring(jug+Vector3(edge*0.13,0.225,0),0.077,0.018,BRASS,false,Vector3.BACK,10)
	for x in [-1.59,-0.61,0.62,1.61]:
		for side: int in [-1,1]:
			var plate := Vector3(x,0.987,0.37*side)
			rod(plate,plate+Vector3.UP*0.047,0.14,BRASS,0.17)
			rod(plate+Vector3.UP*0.047,plate+Vector3.UP*0.059,0.128,IVORY)
			var fruit := plate+Vector3.UP*0.06
			rod(fruit,fruit+Vector3.UP*0.07,0.045,WAX,0.081)
			rod(fruit+Vector3.UP*0.07,fruit+Vector3.UP*0.135,0.081,WAX,0.04)
			rod(fruit+Vector3.UP*0.13,fruit+Vector3(0.043,0.17,0),0.014,HERB)
			var cup := plate+Vector3(0.18,0,-0.21*side)
			rod(cup,cup+Vector3.UP*0.18,0.056,WOOD,0.085)
			rod(cup+Vector3.UP*0.18,cup+Vector3.UP*0.21,0.087,BRASS)
	for x in [-0.86,0.84]:
		var bread_at := Vector3(x,0.99,0)
		rod(bread_at,bread_at+Vector3.UP*0.113,0.245,Color("#935021"),0.172)
		for i in range(-1,2):
			var cut := bread_at+Vector3(i*0.088,0.121,0)
			rod(cut-Vector3.BACK*0.11,cut+Vector3.BACK*0.11,0.018,LINEN)
	# A raised seat for Kostek and the onion he wants moved away.
	rod(Vector3.UP*0.998,Vector3.UP*1.28,0.23,WOOD,0.18)
	rod(Vector3.UP*1.27,Vector3.UP*1.32,0.25,BRASS)
	rod(Vector3.UP*1.32,Vector3.UP*1.36,0.22,WINE)
	var bulb := Vector3(0.34,1.0,0.03)
	rod(bulb,bulb+Vector3.UP*0.093,0.08,SAND,0.122)
	rod(bulb+Vector3.UP*0.093,bulb+Vector3.UP*0.19,0.122,SAND,0.026)
	for i in 3: rod(bulb+Vector3.UP*0.18,bulb+Vector3((i-1)*0.04,0.29,0),0.015,HERB)
	supply(preload("res://art/props/candlestick_triple.glb"),Vector3(-0.32,0.989,-0.12),0.13,0.74)
	glow(Vector3(0,1.63,0),AMBER,3.01,0.67)
	for side: int in [-1,1]:
		var guest := People.spawn(4 if side > 0 else 7)
		guest.position = Vector3(1.11*side,0.04,-1.06)
		guest.rotation.y = -0.42*side
		add_child(guest)

func miner():
	var visitor := People.spawn(8)
	add_child(visitor)
	# Seat the wounded miner by the gate using the villager's existing rig.
	visitor.get_node("Motion").pause()
	var rig := visitor.get_meta("rig") as Skeleton3D
	for side in [".L",".R"]:
		bend(rig,"UpperLeg"+side,-1.34)
		bend(rig,"LowerLeg"+side,1.33)
		bend(rig,"LowerArm"+side,-0.96)
	bend(rig,"Chest",0.17)
	bend(rig,"Head",0.12)
	visitor.position.y = -0.162
	var elbow := to_local(rig.to_global(rig.get_bone_global_pose(rig.find_bone("LowerArm.L")).origin))
	var hand := to_local(rig.to_global(rig.get_bone_global_pose(rig.find_bone("Hand.L")).origin))
	rod(elbow.lerp(hand,0.09),elbow.lerp(hand,0.81),0.085,IVORY)
	rod(elbow.lerp(hand,0.32),elbow.lerp(hand,0.54),0.088,WAX)
	rod(Vector3.ZERO,Vector3.UP*0.36,0.32,WOOD)
	for level in [0.061,0.25]: rod(Vector3.UP*level,Vector3.UP*(level+0.067),0.34,IRON)
	var tool := preload("res://art/props/pickaxe_bronze.glb").instantiate() as Node3D
	tool.position = Vector3(0.63,0.59,0.23)
	tool.rotation.z = 0.31
	add_child(tool)
	supply(preload("res://art/props/bag.glb"),Vector3(-0.49,0.04,0.39),-0.42,0.56)
	gem(Vector3(-0.28,0.34,0.78),0.31)
	imprint(Vector3(-0.28,0.34,0.935),1.0)
	glow(Vector3(-0.26,0.49,1.1),RUBY,2.15,0.47)

func bend(rig: Skeleton3D, bone_name: String, angle: float):
	var bone := rig.find_bone(bone_name)
	var parent := rig.get_bone_global_pose(rig.get_bone_parent(bone))
	var axis := (rig.global_basis * parent.basis).inverse() * Vector3.RIGHT
	rig.set_bone_pose_rotation(bone,Quaternion(axis.normalized(),angle) * rig.get_bone_pose_rotation(bone))
