extends "res://pilgrim_trail.gd"
## Closed roadside buildings. The settlement owns the footprint and collision.
## Bake once per design, then reuse the coloured stone, lit glass and ground shade.
const OAK := Color("#543530")
const PITCH := Color("#281e27")
const MORTAR := Color("#49434d")
const CREAM := Color("#dcc299")
const PLASTER := Color("#c69569")
const BLUE := Color("#385975")
const BRICK := Color("#9c4a34")
const FIR := Color("#38675c")
const LIME := Color("#8e8791")
const BONE := Color("#ffda98")
const SIDES := [-1,1]
static var plans := {}
var rng := RandomNumberGenerator.new()
var kind := ""
var wall := PLASTER
var tile := BLUE
var cloth := WINE
var plate := 3.2
var peak := 6.3
var sacred := false
var store := false
var burned := false

static func build(style: String) -> Node3D:
	if not plans.has(style):
		var maker = new()
		plans[style] = maker.bake(style)
		maker.free()
	var house := Node3D.new()
	for mesh: ArrayMesh in plans[style]:
		var part := MeshInstance3D.new()
		part.mesh = mesh
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.visibility_range_end = 105.0
		part.visibility_range_end_margin = 7.0
		house.add_child(part)
	return house

func bake(style: String) -> Array:
	kind = style
	rng.seed = style.hash()
	sacred = kind in ["abbey","vigil","house_graves"]
	store = kind in ["stable","granary","sheds","winch"]
	burned = kind == "ruin"
	match kind:
		"home": palette(CREAM,BLUE,WINE,3.54,6.83)
		"herb": palette(Color("#d4bb87"),FIR,FIR,3.14,6.48)
		"stable": palette(Color("#ab704b"),BRICK,WINE,3.04,5.15)
		"sheds": palette(Color("#907052"),Color("#674640"),ASH,2.88,4.76)
		"granary": palette(Color("#bc824d"),WINE,BRICK,4.16,7.36)
		"winch": palette(Color("#776360"),Color("#484660"),BRASS,3.81,5.67)
		"guard": palette(Color("#baa380"),BLUE,WINE,3.53,5.78)
		"watch": palette(Color("#7c7880"),Color("#543643"),WINE,3.28,5.4)
		"vigil": palette(Color("#93919c"),Color("#464775"),BLUE,3.9,7.68)
		"abbey": palette(Color("#9a92a2"),Color("#483659"),WINE,4.68,9.3)
		"house_graves": palette(Color("#817d89"),Color("#374556"),SLATE,3.9,6.8)
		"infirmary": palette(Color("#d1c5ae"),Color("#3e555a"),Color("#446f64"),4.23,7.06)
		"ruin": palette(Color("#635555"),ASH,ASH,2.58,4.96)
	for batch in [canvas,glass,shadows]:
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
		batch.set_smooth_group(-1)
	contact(Vector3.ZERO,7.8,6.3)
	timber(Vector3(0,plate*0.5-0.09,0),Vector3(7.46,plate+0.18,5.84),wall)
	for index: int in 4:
		pose = Transform3D(Basis(Vector3.UP,index*PI*0.5),Vector3.ZERO)
		pose = pose.translated_local(Vector3.BACK*(2.92 if index%2 == 0 else 3.73))
		facade(index,3.73 if index%2 == 0 else 2.92)
	pose = Transform3D.IDENTITY
	silhouette()
	var result := []
	for batch in [canvas,glass,shadows]:
		batch.generate_normals()
		batch.index()
		var skin := StandardMaterial3D.new()
		skin.vertex_color_use_as_albedo = true
		skin.roughness = 1.0
		skin.cull_mode = BaseMaterial3D.CULL_DISABLED
		if batch == shadows: skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if batch != canvas: skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		batch.set_material(skin)
		result.append(batch.commit())
	return result

func palette(plaster: Color, shingles: Color, banner: Color, eaves: float, ridge: float):
	wall = plaster
	tile = shingles
	cloth = banner
	plate = eaves
	peak = ridge

func fade(tint: Color, variance := 0.19) -> Color:
	return tint.darkened(rng.randf_range(-variance*0.52,variance))

func facade(index: int, half: float):
	var stone := sacred or kind in ["watch","winch"]
	var beam := PITCH if burned else OAK
	var layers := floori(plate/0.43) if stone else 2
	timber(Vector3(0,layers*0.215,0.01),Vector3(half*2,0.43*layers,0.05),MORTAR)
	for row: int in layers:
		var x := -half
		while x < half-0.02:
			var width := minf(half-x,rng.randf_range(0.7,1.58))
			if half-x-width < 0.4: width = half-x
			var block := wall if stone and row > 1 else LIME.darkened(0.16)
			timber(Vector3(x+width/2,row*0.43+0.215,0.015),Vector3(width-0.026,0.407,rng.randf_range(0.15,0.22)),fade(block,0.26))
			x += width
	if not stone:
		if store or burned:
			var n := ceili(half*5)
			for i: int in n:
				var x := -half+(i+0.5)*2.0*half/n
				timber(Vector3(x,(plate+0.84)/2,0.026),Vector3(2*half/n-0.016,plate-0.8,0.056),fade(wall,0.29))
		else:
			# Patches of worn limewash exposing the bricks near the sill.
			for i: int in 12:
				var x := rng.randf_range(-half+0.47,half-0.47)
				timber(Vector3(x,0.99+rng.randi_range(0,2)*0.154,0.016),Vector3(0.29,0.126,0.044),fade(BRICK,0.21))
		timber(Vector3(0,0.88,0.068),Vector3(2*half,0.158,0.172),beam)
	timber(Vector3(0,plate-0.14,0.064),Vector3(2*half+0.27,0.265,0.23),beam)
	for sign_x: int in SIDES:
		var x := sign_x*(half-0.054)
		timber(Vector3(x,plate/2,0.04),Vector3(0.27,plate,0.23),SLATE if sacred else beam)
		for y: float in [0.26,plate-0.38]:
			timber(Vector3(x,y,0.063),Vector3(0.37,0.3,0.28),SLATE)
			timber(Vector3(x,y,0.077),Vector3(0.39,0.068,0.31),BRASS.darkened(0.49) if burned else BRASS)
		if not stone:
			timber(Vector3(x-0.46*sign_x,plate-0.69,0.085),Vector3(0.16,1.43,0.16),beam,-sign_x*0.76)
	detail(index,half)

func detail(index: int, half: float):
	var front := index == 0
	var gable := index%2 == 0
	if burned:
		for i: int in 8:
			var at := Vector3((i-3.5)*half/4,plate,0.07)
			var length := rng.randf_range(0.35,1.8)
			timber(at+Vector3.UP*length*0.36,Vector3(0.18,length,0.16),fade(PITCH),rng.randf_range(-0.3,0.3))
		if front: doorway(1.0)
		for s: int in SIDES: window(Vector3(s*half*0.57,1.56,0),true)
		return
	if gable:
		var apex := Vector3(0,peak,0.02)
		for s: int in SIDES:
			var end := Vector3(s*half,plate,0.02)
			facet(wall.darkened(0.20 if store else 0.12),apex,end,Vector3(0,plate,0.02))
			var angle := atan((peak-plate)/half)
			var span := apex.distance_to(end)
			timber(end.lerp(apex,0.5)+Vector3.BACK*0.08,Vector3(span,0.21,0.22),OAK,-s*angle)
			for i: int in 3:
				var p := end.lerp(apex,0.14+i*0.18)
				var h := p.y-plate+0.07
				timber(Vector3(p.x,plate+h*0.5,0.065),Vector3(0.12,h,0.12),OAK)
			if not sacred:
				timber(Vector3(s*1.72,plate+0.19*(peak-plate),0.134),Vector3(2.07,0.16,0.13),OAK,s*atan((peak-plate)*0.18))
		timber(Vector3(0,plate,0.14),Vector3(2*half+0.37,0.24,0.17),SLATE if sacred else PITCH)
		timber(Vector3(0,(peak+plate)/2,0.08),Vector3(0.24,peak-plate,0.18),OAK)
		if sacred or kind in ["stable","granary","herb"]:
			medallion(Vector3(0,plate+(peak-plate)*0.36,0.23),minf(0.98,(peak-plate)*0.265))
		elif peak-plate>2.36:
			window(Vector3(0,plate+1.02,0.07),kind=="infirmary")
	if front: doorway(1.28 if store else 0.81)
	if not front:
		timber(Vector3(0,plate*0.5,0.091),Vector3(0.21,plate,0.17),SLATE if sacred else OAK)
	for s: int in SIDES:
		var center := s*half*0.64
		if sacred:
			chapel_window(Vector3(center,0.94,0.17))
			var x := s*(half-0.31)
			timber(Vector3(x,plate*0.43,0.115),Vector3(0.39,plate*0.86,0.24),MORTAR)
			for j: int in 3:
				timber(Vector3(x,0.76+j*1.24,0.14),Vector3(0.49,0.16,0.26),LIME)
		elif kind == "infirmary" and front:
			window(Vector3(center,1.64,0),true)
			banner(Vector3(center,plate+0.12,0.31),1.81)
		elif store and not front:
			timber(Vector3(s*half*0.5,plate*0.55,0.077),Vector3(0.2,plate*1.13,0.16),OAK,s*0.70)
			for i: int in 5: timber(Vector3(s*half*0.5+(i-2)*0.23,plate-0.73,0.13),Vector3(0.15,0.48,0.034),PITCH)
		elif kind in ["guard","watch"] and front:
			banner(Vector3(center,plate+0.19,0.275),2.16)
		else:
			window(Vector3(center,1.77,0),kind in ["infirmary","sheds","stable","watch"])
		if front and kind != "watch":
			var hook := Vector3(s*(1.71 if store else 1.33),2.54,0.13)
			rod(hook,hook+Vector3.BACK*0.32,0.053,IRON)
			var lamp := hook+Vector3(0,-0.48,0.31)
			beacon(lamp,MINT if sacred else AMBER)

func doorway(w: float):
	var h := minf(plate-0.42,2.52)
	var wood := PITCH if burned else OAK
	timber(Vector3(0,h/2,0.111),Vector3(w*2+0.27,h,0.082),PITCH)
	for s: int in SIDES:
		var tone := wood if not sacred else SLATE
		timber(Vector3(s*(w+0.071),h/2,0.166),Vector3(0.185,h,0.17),tone)
		for j: int in 5:
			var plank := fade(wood.lightened(0.13 if not burned else 0.05),0.19)
			timber(Vector3(s*(j+0.5)*w*0.2,h/2,0.156),Vector3(w*0.2-0.014,h-0.06,0.053),plank)
		for y: float in [0.26,h*0.52,h-0.24]:
			timber(Vector3(s*w*0.59,y,0.206),Vector3(w*0.86,0.106,0.061),IRON)
			for stud: float in [0.34,0.89]:
				var nail := Vector3(s*w*stud,y,0.24)
				rod(nail,nail+Vector3.BACK*0.026,0.038,BRASS,0.019)
		if store:
			timber(Vector3(s*w*0.49,h*0.48,0.201),Vector3(0.142,h*0.91,0.07),wood,-0.52*s)
		else:
			timber(Vector3(s*0.188,h*0.45,0.201),Vector3(0.21,0.21,0.056),BRASS,PI/4)
			var stud := Vector3(s*0.188,h*0.45,0.23)
			rod(stud,stud+Vector3.BACK*0.045,0.071,PITCH)
	timber(Vector3(0,h,0.13),Vector3(2*w+0.53,0.23,0.24),wood)
	timber(Vector3(0,0.066,0.186),Vector3(2*w+0.48,0.13,0.21),MORTAR)
	if kind in ["ruin","infirmary","stable","sheds"]:
		for s: int in SIDES:
			timber(Vector3(0,1.21+0.27*s,0.26),Vector3(2*w+0.52,0.19,0.064),fade(WOOD),s*0.279)
	if sacred:
		for i: int in 11:
			var a := (i+0.5)*PI/11.0
			timber(Vector3(cos(a),h+sin(a),0.175),Vector3(0.33,0.284,0.23),fade(LIME),a)
		timber(Vector3(0,h+1.02,0.229),Vector3(0.33,0.48,0.24),BRASS)
	elif not burned:
		timber(Vector3(0,h+0.177,0.32),Vector3(2*w+0.75,0.127,0.77),tile)
		timber(Vector3(0,h+0.135,0.68),Vector3(2*w+0.84,0.14,0.12),wood)

func window(at: Vector3, boarded := false):
	var foot := at+Vector3.BACK*0.14
	timber(foot,Vector3(1.17,1.23,0.109),PITCH)
	if not boarded:
		for i: int in 3:
			var mid := foot+Vector3((i-1)*0.299,0,0.041)
			rod(mid-Vector3.UP*0.457,mid+Vector3.UP*0.457,0.137,fade(BONE,0.26),-1,true)
		timber(foot+Vector3.BACK*0.163,Vector3(1.054,0.084,0.044),IRON)
	for s: int in SIDES:
		timber(foot+Vector3(0,s*0.573,0.062),Vector3(1.27,0.118,0.193),OAK)
		timber(foot+Vector3(0.51*s,0,0.071),Vector3(0.104,1.14,0.113),OAK)
		if boarded:
			timber(foot+Vector3(0,s*0.159,0.096),Vector3(1.33,0.182,0.06),fade(WOOD),s*0.38)
		elif kind in ["home","herb"]:
			timber(foot+Vector3(s*0.783,0,-0.063),Vector3(0.36,1.06,0.121),tile)
			for y: float in [-0.32,0.32]: timber(foot+Vector3(s*0.783,y,0.012),Vector3(0.33,0.081,0.039),PITCH)
	if kind == "herb":
		timber(foot+Vector3(0,-0.61,0.16),Vector3(1.21,0.2,0.17),WOOD)
		for i: int in 11:
			var stem := foot+Vector3(-0.51+i*0.102,-0.54,0.17)
			var tip := stem+Vector3(rng.randf_range(-0.141,0.141),rng.randf_range(0.171,0.359),0.03)
			rod(stem,tip,0.08,fade(FIR.lightened(0.14)),0.009)
			if i%2 == 1: rod(tip,tip+Vector3.UP*0.079,0.053,CREAM)

func chapel_window(foot: Vector3):
	var rise := plate-2.27
	var gem := Color("#6fe7eb") if kind != "abbey" else Color("#ff966e")
	timber(foot+Vector3.UP*rise*0.5,Vector3(1.14,rise,0.109),PITCH)
	for s: int in SIDES:
		timber(foot+Vector3(0.548*s,rise/2,0.031),Vector3(0.139,rise,0.127),LIME)
		for i: int in 2:
			var at := foot+Vector3((0.113+i*0.206)*s,0.039,0.03)
			rod(at,at+Vector3.UP*(rise+0.43-i*0.31),0.081,gem.lerp(BONE,0.73*i),-1,true)
		var upper := foot+Vector3(s*0.268,rise+0.352,0.044)
		timber(upper,Vector3(0.144,0.988,0.184),LIME,s*0.661)
	for y: float in [0.0,0.55*rise,rise]: timber(foot+Vector3(0,y,0.106),Vector3(1.18,0.086,0.087),MORTAR)

func banner(at: Vector3, length: float):
	rod(at-Vector3.RIGHT*0.79,at+Vector3.RIGHT*0.79,0.055,BRASS)
	for i: int in 8:
		var x := (i-3.5)*0.146
		var h := length-absf(x)*0.76
		var edge := at+Vector3(x,0,0.037*sin(i*1.47))
		timber(edge-Vector3.UP*h/2,Vector3(0.151,h,0.055),cloth.darkened((i%3)*0.089))
		timber(edge-Vector3.UP*(h-0.14)+Vector3.BACK*0.035,Vector3(0.153,0.082,0.024),CREAM)
	medallion(at+Vector3(0,-length*0.427,0.089),0.42)

func medallion(at: Vector3, radius: float):
	var rim := BRASS if not sacred else BONE
	rod(at,at+Vector3.BACK*0.066,radius,rim)
	at += Vector3.BACK*0.071
	rod(at,at+Vector3.BACK*0.047,radius*0.894,cloth)
	at += Vector3.BACK*0.063
	if kind == "stable":
		for i: int in 10:
			var angle := (i-4.5)*0.455
			timber(at+Vector3(sin(angle),-cos(angle),0)*radius*0.61,Vector3(radius*0.32,radius*0.166,0.052),BONE,angle)
	elif kind in ["herb","granary","infirmary"]:
		rod(at-Vector3.UP*radius*0.725,at+Vector3.UP*radius*0.725,0.042,BONE)
		for i: int in 6:
			var side := 1 if i%2 == 1 else -1
			timber(at+Vector3(side*0.22,(i-2.5)*0.192,0)*radius,Vector3(radius*0.161,radius*0.484,0.037),CREAM,-side*0.751)
	else:
		for i: int in 8:
			var ray := Vector3.UP.rotated(Vector3.BACK,i*PI/4)
			rod(at+ray*radius*0.152,at+ray*radius*(0.788 if i%2 == 0 else 0.581),radius*0.087,rim,0.007)
		rod(at,at+Vector3.BACK*0.036,radius*0.197,MINT if sacred else AMBER,-1,true)

func silhouette():
	if burned:
		collapse()
		return
	var ridge := Vector3.UP*(peak+0.12)
	var run := 4.36
	var pitch := atan((peak-plate)/3.73)
	var reach := run/cos(pitch)
	for s: int in SIDES:
		var fall := Vector3.RIGHT.rotated(Vector3.BACK,-pitch)*Vector3(s,1,1)
		var normal := Vector3.UP.rotated(Vector3.BACK,pitch*-s)
		var edge := ridge+fall*reach
		timber(ridge.lerp(edge,0.5),Vector3(reach,0.154,7.36),PITCH,-pitch*s)
		# Overlapping split-slate courses with staggered seams and a raised drip edge.
		for row: int in 11:
			var start := ridge+fall*(reach*row/11.0)+normal*0.082
			var z := -3.64
			for i: int in 13:
				var next := minf(3.64,z+(0.31 if i == 0 and row%2 == 1 else 0.62))
				if next <= z: break
				var a := start+Vector3.BACK*z
				var b := start+Vector3.BACK*(next-0.01)
				var over := fall*(reach/11+0.03)+normal*0.057
				var color := fade(tile,0.244)
				panel(color,a,b,b+over,a+over)
				panel(color.darkened(0.33),a+over,b+over,b+over-normal*0.085,a+over-normal*0.085)
				z = next
		for end: int in SIDES:
			var mid := ridge.lerp(edge,0.5)+Vector3.BACK*3.682*end
			timber(mid,Vector3(reach+0.068,0.234,0.178),OAK,-pitch*s)
			timber(mid+normal*0.13,Vector3(reach+0.05,0.071,0.202),BRASS if sacred else WOOD,-pitch*s)
		timber(edge,Vector3(0.188,0.231,7.52),OAK)
		for j: int in 9:
			timber(edge+Vector3(-s*0.37,0.007,-3.3+j*0.827),Vector3(0.84,0.153,0.146),WOOD,-pitch*s)
	timber(ridge+Vector3.UP*0.076,Vector3(0.27,0.24,7.626),tile.lightened(0.122))
	match kind:
		"guard","watch": lookout()
		"winch": pulley()
		"abbey","vigil","house_graves": belfry()
		"home","herb","infirmary":
			chimney(Vector3(-2.18,peak+0.78,-1.31))
			if kind == "infirmary": chimney(Vector3(2.18,peak+0.41,1.31))
			for s: int in SIDES: dormer(s)
		"granary":
			timber(Vector3(0,peak-0.68,3.54),Vector3(0.274,0.29,1.71),OAK)
			var hook := Vector3(0,peak-0.68,4.123)
			rod(hook,hook-Vector3.UP*1.59,0.033,TWINE)
			rod(hook-Vector3.UP*1.75,hook-Vector3.UP*1.52,0.143,BRASS,0.056)

func chimney(top: Vector3):
	timber(top-Vector3.UP*1.57,Vector3(0.91,3.18,0.88),SLATE)
	for j: int in 10:
		var p := top-Vector3.UP*(j*0.29+0.16)
		timber(p,Vector3(0.962,0.268,0.935),fade(MORTAR if burned else BRICK))
		for s: int in SIDES:
			timber(p+Vector3(0.178*s,0,0.44*s),Vector3(0.46,0.268,0.116),fade(SLATE if burned else BRICK))
	timber(top,Vector3(1.11,0.21,1.15),LIME)
	timber(top+Vector3.UP*0.09,Vector3(0.83,0.04,0.85),PITCH)

func dormer(s: int):
	pose = Transform3D(Basis(Vector3.UP,s*PI/2),Vector3(s*2.85,plate+1.29,s*0.43))
	timber(Vector3(0,0,-0.79),Vector3(1.53,1.63,1.74),wall)
	facet(wall,Vector3(-0.77,0.8,0.08),Vector3(0.77,0.8,0.08),Vector3(0,1.66,0.08))
	for edge: int in SIDES:
		timber(Vector3(0.47*edge,1.218,-0.817),Vector3(1.39,0.141,2.38),tile,-edge*0.76)
		timber(Vector3(0.47*edge,1.18,0.368),Vector3(1.41,0.145,0.105),OAK,-edge*0.76)
	window(Vector3(0,0.174,0.061),kind=="infirmary")
	pose = Transform3D.IDENTITY

func finial(at: Vector3, radius: float, height: float):
	rod(at,at+Vector3.UP*height,radius,tile,0.052)
	for j: int in 4:
		var p := at+Vector3.UP*height*(j*0.218)
		var r := radius*(1.0-j*0.219)
		rod(p,p+Vector3.UP*0.083,r+0.054,BRASS,r+0.038)
	rod(at+Vector3.UP*(height-0.04),at+Vector3.UP*(height+0.83),0.18,BRASS,0.002)

func belfry():
	var center := Vector3(0,peak+0.19,-1.31)
	if kind != "house_graves":
		timber(center-Vector3.UP*0.408,Vector3(2.11,1.31,2.11),SLATE)
		for s: int in SIDES:
			for z: int in SIDES:
				timber(center+Vector3(0.84*s,0.954,0.84*z),Vector3(0.182,1.9,0.182),LIME)
		rod(center+Vector3.UP*0.682,center+Vector3.UP*1.562,0.61,BRASS,0.277)
		rod(center+Vector3.UP*0.631,center+Vector3.UP*0.76,0.679,BONE)
		rod(center+Vector3.UP*1.54,center+Vector3.UP*1.761,0.091,IRON)
		timber(center+Vector3.UP*1.812,Vector3(2.29,0.214,2.29),MORTAR)
		finial(center+Vector3.UP*1.9,1.642,2.67 if kind == "abbey" else 1.64)
	if kind != "vigil":
		for s: int in SIDES:
			var tip := Vector3(s*3.136,plate+1.044,2.56)
			rod(tip-Vector3.UP*1.85,tip,0.538,MORTAR)
			finial(tip,0.725,2.053 if kind=="abbey" else 0.83)

func lookout():
	var height := peak + (2.92 if kind == "watch" else 1.47)
	var mid := Vector3.UP*height
	timber(Vector3.UP*(height+plate)*0.5,Vector3(3.57,height-plate,3.57),LIME if kind == "watch" else wall)
	for j: int in 4:
		pose = Transform3D(Basis(Vector3.UP,PI*j/2),mid)
		for s: int in SIDES:
			timber(Vector3(1.68*s,-1.55,1.76),Vector3(0.226,3.2,0.22),OAK)
			timber(Vector3(0.73*s,-0.76,1.793),Vector3(0.39,0.943,0.086),PITCH)
		timber(Vector3(0,-0.049,1.89),Vector3(4.44,0.359,0.687),OAK)
		for i: int in 9:
			var post := Vector3((i-4)*0.487,0.52,2.021)
			timber(post,Vector3(0.454,0.96 if i%2 == 0 else 0.61,0.212),fade(SLATE if kind=="watch" else WOOD))
			if i%2==0: timber(post+Vector3.UP*0.48,Vector3(0.483,0.134,0.312),BRASS)
		if j%2==0: banner(Vector3(0,0.646,2.19),2.77)
	pose = Transform3D.IDENTITY
	if kind == "guard":
		for s: int in SIDES:
			for z: int in SIDES: timber(mid+Vector3(1.84*s,1.09,1.84*z),Vector3(0.166,2.14,0.166),WOOD)
		timber(mid+Vector3.UP*2.076,Vector3(4.34,0.194,4.34),OAK)
		finial(mid+Vector3.UP*2.19,3.061,1.91)
	else:
		rod(mid,mid+Vector3.UP*2.99,0.071,OAK)
		var mast := mid+Vector3.UP*2.94
		facet(WINE,mast,mast-Vector3.UP*0.86,mast+Vector3(2.13,-0.46,0.194))

func pulley():
	var hub := Vector3(0,peak+0.43,0.945)
	for s: int in SIDES:
		var base := hub+Vector3.BACK*s*0.674
		timber(base-Vector3.UP*1.175,Vector3(0.346,2.969,0.32),OAK)
		for edge: int in SIDES:
			timber(base+Vector3(edge*1.034,-1.331,0),Vector3(0.263,3.616,0.3),WOOD,edge*0.64)
		for j: int in 20:
			var a := j*TAU/20
			var spoke := Vector3.UP.rotated(Vector3.BACK,a)
			timber(base+spoke*1.843,Vector3(0.64,0.228,0.154),fade(WOOD),a)
			if j%2==0: timber(base+spoke*0.96,Vector3(0.167,1.86,0.183),OAK,a)
			if s>0: timber(hub+spoke*1.88,Vector3(0.248,0.198,1.336),fade(SAND),a)
	rod(hub-Vector3.BACK*1.138,hub+Vector3.BACK*2.853,0.199,BRASS)
	rod(hub+Vector3.BACK*2.822,hub+Vector3(0,-2.81,2.822),0.046,TWINE)

func collapse():
	chimney(Vector3(-2.14,5.451,-1.31))
	for i: int in 8:
		var z := -2.72+i*0.814
		var beam := Vector3(-1.83,3.657,z)
		timber(beam,Vector3(4.93,0.25,0.24),fade(PITCH),0.52)
		if i<4:
			timber(Vector3(1.98,3.66,z),Vector3(4.971,0.22,0.213),fade(PITCH),-0.525)
		else:
			timber(Vector3(2.784,3.103,z),Vector3(2.759,0.267,0.225),fade(ASH),-0.456)
	timber(Vector3(-0.046,4.741,-0.05),Vector3(0.243,0.312,6.544),PITCH)
	for i: int in 9:
		var p := Vector3(-3.811+0.41*i,2.751+0.241*i,-1.11)
		timber(p,Vector3(0.421,0.193,rng.randf_range(3.06,5.53)),fade(ASH,0.39),0.52)
		rod(p+Vector3.UP*0.119,p+Vector3.UP*0.192,0.045,COAL,0.003,true)
