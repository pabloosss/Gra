extends "res://camp_outpost.gd"

const Road := preload("res://pilgrim_road.gd")
const ASH := Color("#392d30")
const STONE := Color("#767079")
const SLATE := Color("#3d424f")
const LINEN := Color("#e6bc7e")
const AMBER := Color("#ff963a")
const MINT := Color("#47edda")
const COAL := Color("#ff5113")

# Centre, facing and banner. Keep a bench off the paving on each long leg.
const RESTS := [
	[Vector3(-59,0,-71),2.52,WINE],
	[Vector3(28,0,-89),-2.61,Color("#49613d")],
	[Vector3(-24,0,-190),1.27,WINE],
	[Vector3(-10,0,-350),-0.36,SLATE],
	[Vector3(-68,0,-395),-1.51,SLATE],
	[Vector3(64,0,-396),-1.44,WINE],
	[Vector3(-5,0,-519),-1.2,WINE],
]

# Use existing landmarks as anchors. The road remains clear, with all new
# masonry supported by the same footprints and colliders as before.
func _ready():
	var world := get_parent() as Node3D
	Road.lay(world)
	for area in [mill, crossroads, ford, cemetery, village, chapel]:
		for batch in [canvas,glass,shadows]:
			batch.begin(Mesh.PRIMITIVE_TRIANGLES)
			batch.set_smooth_group(-1)
		area.call(world)
		finish(canvas,false)
		finish(glass,true)
		finish(shadows,true)

func timber(at: Vector3, size: Vector3, tint: Color, tilt := 0.0):
	var x := Vector3.RIGHT.rotated(Vector3.BACK,tilt)*size.x*0.5
	var y := Vector3.UP.rotated(Vector3.BACK,tilt)*size.y*0.5
	var z := Vector3.BACK*size.z*0.5
	panel(tint,at-x-y+z,at-x+y+z,at+x+y+z,at+x-y+z)
	panel(tint,at+x-y-z,at+x+y-z,at-x+y-z,at-x-y-z)
	panel(tint,at+x-y+z,at+x+y+z,at+x+y-z,at+x-y-z)
	panel(tint,at-x-y-z,at-x+y-z,at-x+y+z,at-x-y+z)
	panel(tint,at-x+y+z,at-x+y-z,at+x+y-z,at+x+y+z)
	panel(tint,at-x-y-z,at-x-y+z,at+x-y+z,at+x-y-z)

func glow(at: Vector3, tint: Color, distance: float, power: float):
	var light := OmniLight3D.new()
	light.position = pose * at
	light.light_color = tint
	light.omni_range = distance
	light.light_energy = power
	light.light_specular = 0.21
	light.distance_fade_enabled = true
	light.distance_fade_begin = 20.0
	light.distance_fade_length = 9.0
	add_child(light)

func beacon(at: Vector3, tint: Color):
	rod(at-Vector3.UP*0.22,at-Vector3.UP*0.17,0.197,BRASS)
	rod(at-Vector3.UP*0.17,at+Vector3.UP*0.17,0.16,tint.lightened(0.5),0.18,true)
	rod(at+Vector3.UP*0.17,at+Vector3.UP*0.23,0.22,BRASS)
	rod(at+Vector3.UP*0.23,at+Vector3.UP*0.48,0.24,IRON,0.022)
	for i in 6:
		var frame := at+Vector3.BACK.rotated(Vector3.UP,TAU*i/6.0)*0.178
		rod(frame-Vector3.UP*0.17,frame+Vector3.UP*0.17,0.017,IRON)

# The arrows and lettering are visible from either approach. A zero direction
# marks an objective that can be reached by either branch of the trail.
func signboard(title: String, height: float, side: int, tint: Color, back := ""):
	var center := Vector3(side*0.19,height,0)
	timber(center,Vector3(2.24,0.45,0.31),WOOD.darkened(0.26))
	for face: float in [-1,1]:
		var surface := center+Vector3.BACK*face*0.157
		timber(surface,Vector3(2.22,0.39,0.025),ASH)
		sign_text(back if face < 0 and not back.is_empty() else title,tint,surface+Vector3.BACK*face*0.022,PI if face < 0 else 0.0)
		for edge: float in [-1,1]:
			var trim := surface + Vector3.UP*edge*0.211
			rod(trim-Vector3.RIGHT*1.12,trim+Vector3.RIGHT*1.12,0.018,BRASS)
			var pin := surface+Vector3.RIGHT*1.04*edge
			rod(pin,pin+Vector3.BACK*face*0.048,0.045,BRASS,0.02)
	for direction: int in [-1,1]:
		if side != 0 and direction != side: continue
		var end := center+Vector3.RIGHT*direction*1.12
		var point := end+Vector3.RIGHT*direction*0.31
		var depth := Vector3.BACK*0.155
		for edge: float in [-1,1]:
			var rim := end+Vector3.UP*edge*0.225
			panel(WOOD,rim-depth,rim+depth,point+depth,point-depth)
			facet(WOOD,end-Vector3.UP*0.225+depth*edge,point+depth*edge,end+Vector3.UP*0.225+depth*edge)
			for face: float in [-1,1]:
				rod(rim+depth*face,point+depth*face,0.021,tint,0.021,true)

func sign_text(title: String, tint: Color, at: Vector3, yaw: float):
	var label := Label3D.new()
	label.text = title
	label.pixel_size = 0.00485
	label.font_size = 51
	label.outline_size = 6
	label.modulate = tint.lightened(0.57)
	label.transform = pose * Transform3D(Basis(Vector3.UP,yaw),at)
	label.visibility_range_end = 45
	add_child(label)

func waypost(at: Vector3, yaw: float, top: String, bottom: String, color: Color, returning := ""):
	pose = Transform3D(Basis(Vector3.UP,yaw),at)
	contact(at,0.85,0.69)
	rod(Vector3.ZERO,Vector3.UP*2.83,0.155,WOOD,0.126)
	rod(Vector3.ZERO,Vector3.UP*0.44,0.24,SLATE,0.185)
	for y in [0.41,1.19,2.67]:
		rod(Vector3.UP*y,Vector3.UP*(y+0.075),0.17,BRASS)
	signboard(top,2.31,-1,color)
	signboard(bottom,1.79,1,AMBER,returning)
	beacon(Vector3.UP*3.0,AMBER)
	glow(Vector3(0,2.97,0.56),AMBER,5.9,1.92)

func mill(world: Node3D):
	var house := world.get_node("Mlyn") as Node3D
	for i in 4: house.get_node("Smiglo%d" % i).hide()
	var hub := house.position+Vector3(0,5.22,4.0)
	pose = Transform3D(Basis.IDENTITY,hub)
	rod(Vector3.FORWARD*0.59,Vector3.BACK*0.29,0.43,WOOD,0.31)
	rod(Vector3.BACK*0.29,Vector3.BACK*0.36,0.255,BRASS,0.17)
	for blade in 4:
		pose = Transform3D(Basis(Vector3.BACK,0.46+blade*PI*0.5),hub)
		timber(Vector3(0,2.39,0),Vector3(0.18,4.78,0.16),WOOD)
		timber(Vector3(-0.88,2.91,0),Vector3(0.08,3.54,0.09),ASH)
		for slat in 8:
			var start := Vector3(-0.08,1.2+slat*0.49,0)
			timber(start-Vector3.RIGHT*0.38,Vector3(1.03,0.062,0.13),WOOD)
			if slat == 7 or (slat+blade*3)%11 == 0: continue
			var corner := start-Vector3.RIGHT*0.79
			var stitch := Vector3.UP*0.49
			panel(WINE if slat == 5 else LINEN.darkened(0.05*(slat%3)),start,corner,corner+stitch,start+stitch)
		timber(Vector3(0,0.73,0),Vector3(0.22,0.18,0.21),BRASS)
	pose = house.transform
	contact(house.position,5.9,6.6)
	for edge: float in [-1,1]:
		pose = house.transform.translated_local(Vector3(edge*3.0,0,0))
		pose.basis = Basis(Vector3.UP,edge*PI*0.5)
		for level in [1.73,5.0]:
			for offset in [-1.77,1.77]:
				timber(Vector3(offset,level,0.05),Vector3(1.03,1.31,0.17),IRON)
				for pane: float in [-1,1]:
					var sill := Vector3(offset+pane*0.204,level-0.494,0.123)
					rod(sill,sill+Vector3.UP*0.99,0.155,AMBER.lightened(0.21),0.155,true)
				timber(Vector3(offset,level,0.282),Vector3(1.07,0.12,0.07),ASH)
	pose = house.transform
	glow(Vector3(1.49,2.2,4.3),AMBER,5.3,1.32)
	for side: float in [-1,1]:
		timber(Vector3(1.49*side,7.77,3.947),Vector3(3.78,0.25,0.22),WOOD,-0.48*side)
		timber(Vector3(2.93*side,0.33,0),Vector3(0.35,0.65,7.2),SLATE)
		timber(Vector3(2.93*side,3.32,0),Vector3(0.34,0.22,7.2),WOOD)
		timber(Vector3(2.93*side,6.82,0),Vector3(0.32,0.24,7.3),WOOD)
	facet(ASH,Vector3(-3.01,6.99,3.5),Vector3(0,8.52,3.5),Vector3(3.01,6.99,3.5))
	handcart()
	waypost(Vector3(-30.9,0,-139.65),0.62,"Spalony Młyn","Rozstaje",AMBER,"Osada")

func crossroads(world: Node3D):
	checkpoint()
	waypost(Vector3(-0.54,0,-57.83),-0.18,"Spalony Młyn","Stary sad",AMBER)
	waypost(Vector3(-7.3,0,-240.1),-0.36,"Rozstaje","Wyrobisko",MINT,"Osada")
	waypost(Vector3(-4,0,-255.7),0,"Cmentarz","Wypalona wieś",MINT)
	signboard("Kaplica Popiołu",1.27,0,LINEN)
	var courtyard := world.get_node("Dziedziniec") as MeshInstance3D
	var edge := courtyard.position.z + (courtyard.mesh as BoxMesh).size.z*0.5
	for path in Road.main_roads(world):
		if path.name != &"Droga0": verge(path,edge)
	milestone(Vector3(2.1,0,-15),AMBER)
	milestone(Vector3(-5.7,0,-38),AMBER)
	milestone(Vector3(-5,0,-70),AMBER)
	milestone(Vector3(3.3,0,-86),AMBER)
	milestone(Vector3(-6.3,0,-105),AMBER)
	milestone(Vector3(-17,0,-135),AMBER)
	milestone(Vector3(-23.4,0,-166),AMBER)
	milestone(Vector3(-18.6,0,-203),AMBER)
	milestone(Vector3(-5.3,0,-224),AMBER)
	milestone(Vector3(-14,0,-266),MINT)
	milestone(Vector3(10.3,0,-260),COAL)
	for i in 4: rest_stop(i)
	wayside_shrine(Vector3(-20,0,-353),-0.25,MINT)

# A pair of raised toll bars by the guardhouse. Their counterweights hang
# outside the paving and both arms rise above head height before the road.
func checkpoint():
	pose = Transform3D(Basis(Vector3.UP,0.08),Vector3(-3.12,0,-44))
	for side: int in [-1,1]:
		var post := Vector3(3.27*side,0,0)
		contact(pose*post,0.98,0.79)
		timber(post+Vector3.UP*0.84,Vector3(0.35,1.68,0.42),WOOD)
		timber(post+Vector3.UP*0.27,Vector3(0.56,0.54,0.56),SLATE)
		beacon(post+Vector3.UP*1.89,AMBER)
		var pin := post+Vector3(0,1.31,0.32)
		var angle := side*1.26
		var arm := Vector3(-side,0,0).rotated(Vector3.BACK,-angle)
		timber(pin+arm*1.27,Vector3(3.94,0.176,0.16),WINE,-angle)
		for stripe in 5:
			timber(pin+arm*(0.39+stripe*0.66),Vector3(0.28,0.19,0.18),LINEN,-angle)
		timber(pin-arm*0.63,Vector3(0.52,0.44,0.34),IRON,-angle)
		rod(pin-Vector3.BACK*0.57,pin+Vector3.BACK*0.14,0.13,BRASS)
		var rest := post+Vector3(1.13*side,0,0)
		timber(rest+Vector3.UP*0.65,Vector3(0.22,1.3,0.22),WOOD)
		for h: float in [0.51,1.13]:
			timber(post+Vector3(0.55*side,h,0),Vector3(1.2,0.16,0.18),ASH)

# The granary handcart is smaller than the wreck on the carter's trail.
# Unthreshed sheaves are tied on top, without flour sacks or quest markings.
func handcart():
	pose = Transform3D(Basis(Vector3.UP,0.76),Vector3(-49,0,-143))
	contact(pose.origin,1.58,1.65)
	timber(Vector3(0,0.64,0),Vector3(1.23,0.15,1.75),ASH)
	timber(Vector3(0,0.50,0),Vector3(1.88,0.14,0.14),IRON)
	for side: int in [-1,1]:
		var hub := Vector3(side*0.776,0.5,0)
		rod(hub-Vector3.RIGHT*0.12,hub+Vector3.RIGHT*0.12,0.125,BRASS)
		for i in 12:
			var spoke := Vector3.UP.rotated(Vector3.RIGHT,TAU*i/12.0)*0.45
			var edge := spoke.rotated(Vector3.RIGHT,TAU/12.0)
			rod(hub+spoke,hub+edge,0.061,WOOD)
			if i%2 == 0: rod(hub,hub+spoke,0.04,BRASS)
		timber(Vector3(side*0.45,0.54,0.74),Vector3(0.093,0.11,2.9),WOOD)
		timber(Vector3(side*0.45,0.255,0.71),Vector3(0.13,0.51,0.13),ASH)
		for z: float in [-0.74,0.74]:
			timber(Vector3(side*0.57,0.98,z),Vector3(0.093,0.8,0.093),ASH)
		for height: float in [0.83,1.13]:
			timber(Vector3(side*0.6,height,0),Vector3(0.09,0.19,1.77),WOOD)
			timber(Vector3(0,height,side*0.83),Vector3(1.16,0.19,0.09),WOOD)
	for bundle in 3:
		var tie := Vector3((bundle-1)*0.25,1.02 if bundle != 1 else 1.43,0)
		rod(tie-Vector3.BACK*0.81,tie,0.31,SAND,0.174)
		rod(tie,tie+Vector3.BACK*0.83,0.174,SAND,0.27)
		rod(tie-Vector3.BACK*0.11,tie+Vector3.BACK*0.11,0.215,ASH)
		for i in 11:
			var stalk := Vector3.UP.rotated(Vector3.BACK,TAU*i/11.0)*0.21
			var tip := tie+stalk+Vector3.BACK*(0.74+0.12*sin(i*2.33))
			rod(tip-Vector3.BACK*0.22,tip+Vector3.BACK*0.24,0.053,LINEN,0.018)

# Broken roadside reliquaries repeat the diamond of the pilgrims' gates.
func wayside_shrine(at: Vector3, yaw: float, tint: Color):
	pose = Transform3D(Basis(Vector3.UP,yaw),at)
	contact(at,2.1,1.65)
	timber(Vector3(0,0.16,0),Vector3(2.5,0.32,1.32),SLATE)
	timber(Vector3(0,0.52,0),Vector3(1.98,0.42,0.93),STONE)
	timber(Vector3(0,0.81,0),Vector3(2.19,0.17,1.22),SLATE)
	for side: int in [-1,1]:
		var foot := Vector3(0.74*side,0.88,-0.23)
		var count := 4 if side > 0 else 2
		for i in count:
			timber(foot+Vector3.UP*(0.183+i*0.366),Vector3(0.39,0.356,0.44),STONE.darkened(0.08*i))
		timber(foot+Vector3.UP*(0.08+count*0.366),Vector3(0.55,0.16,0.53),SLATE)
	timber(Vector3(0,1.23,-0.23),Vector3(0.54,0.7,0.48),ASH)
	timber(Vector3(0,1.89,-0.23),Vector3(0.81,0.81,0.41),STONE,PI*0.25)
	timber(Vector3(0,1.89,0),Vector3(0.53,0.53,0.048),BRASS,PI*0.25)
	timber(Vector3(0,1.89,0.04),Vector3(0.41,0.41,0.044),SLATE,PI*0.25)
	beacon(Vector3(0.74,2.71,-0.23),tint)
	timber(Vector3(-1.51,0.215,0.61),Vector3(0.61,0.43,0.43),STONE)
	timber(Vector3(-1.45,0.521,0.69),Vector3(0.64,0.19,0.54),SLATE)
	for i in 5:
		var wax := Vector3((i-2)*0.18,0.89,0.38)
		var point := wax+Vector3.UP*(0.16+0.071*(i%3))
		rod(wax,point,0.057,LINEN)
		rod(point,point+Vector3.UP*0.11,0.034,tint,0.003,true)
	glow(Vector3(0.41,1.35,0.69),tint,5.1,1.32)

# The old pilgrim stops have a bench, a small hood over the lamp, a row
# of votive candles and a cloth panel in the colours of the next landmark.
# Bake into the adjoining area's three surfaces, with no physics bodies.
func rest_stop(index: int):
	var at: Vector3 = RESTS[index][0]
	var yaw: float = RESTS[index][1]
	var cloth: Color = RESTS[index][2]
	pose = Transform3D(Basis(Vector3.UP,yaw),at)
	contact(at,2.1,1.64)
	for side: int in [-1,1]:
		var post := Vector3(1.37*side,0,-0.41)
		timber(post+Vector3.UP*1.22,Vector3(0.18,2.44,0.19),WOOD)
		timber(post+Vector3.UP*0.23,Vector3(0.34,0.46,0.34),SLATE)
		timber(post+Vector3.UP*1.86,Vector3(0.25,0.083,0.24),BRASS)
		timber(Vector3(0.82*side,2.83,0),Vector3(1.95,0.17,2.02),ASH,-side*0.49)
		timber(Vector3(0.82*side,2.84,1.02),Vector3(1.95,0.08,0.072),BRASS,-side*0.49)
		timber(Vector3(side*0.74,0.217,0.29),Vector3(0.21,0.44,0.48),WOOD)
	timber(Vector3(0,0.47,0.29),Vector3(2.07,0.12,0.54),WOOD)
	timber(Vector3(0,0.96,-0.42),Vector3(2.78,0.1,0.38),WOOD)
	timber(Vector3(0,2.49,-0.42),Vector3(3.21,0.18,0.27),WOOD)
	timber(Vector3(0,3.33,0),Vector3(0.14,0.19,2.25),SLATE)
	timber(Vector3(0,1.75,-0.47),Vector3(1.38,1.51,0.08),cloth)
	for side: int in [-1,1]:
		timber(Vector3(0.65*side,1.75,-0.41),Vector3(0.053,1.42,0.048),BRASS)
	# A sewn emblem repeats the silverleaf, cemetery and pilgrim motifs.
	var mark := Vector3(0,1.81,-0.39)
	if cloth == WINE:
		for i in 8:
			var ray := Vector3.UP.rotated(Vector3.BACK,i*PI/4)
			rod(mark+ray*0.14,mark+ray*(0.39 if i%2 else 0.51),0.051,BRASS,0.008)
		rod(mark,mark+Vector3.BACK*0.036,0.13,BRASS)
	elif cloth == SLATE:
		timber(mark,Vector3(0.44,0.44,0.043),BRASS,PI/4)
		timber(mark+Vector3.BACK*0.034,Vector3(0.27,0.27,0.031),SLATE,PI/4)
		timber(mark,Vector3(0.052,1.02,0.043),BRASS)
	else:
		timber(mark,Vector3(0.044,0.93,0.04),LINEN)
		for i in 5:
			var side := 1 if i%2 else -1
			timber(mark+Vector3(0.14*side,0.156*(i-2),0),Vector3(0.086,0.34,0.043),LINEN,-0.93*side)
	for i in 7:
		var wax := Vector3((i-3)*0.286,1.011,-0.31)
		var wick := wax+Vector3.UP*(0.11+0.08*(i%3))
		rod(wax,wick,0.042,LINEN)
		rod(wick,wick+Vector3.UP*0.097,0.033,AMBER,0.003,true)
	rod(Vector3(0,3.29,0.77),Vector3(0,2.56,0.77),0.025,IRON)
	beacon(Vector3(0,2.09,0.77),AMBER)
	glow(Vector3(0,1.78,0.65),AMBER,5.8,1.93)

func milestone(at: Vector3, tint: Color):
	pose = Transform3D(Basis.IDENTITY,at)
	contact(at,0.85,0.76)
	rod(Vector3.ZERO,Vector3.UP*0.26,0.37,SLATE,0.29)
	rod(Vector3.UP*0.26,Vector3.UP*0.76,0.235,STONE,0.196)
	rod(Vector3.UP*0.72,Vector3.UP*0.83,0.29,SLATE)
	beacon(Vector3.UP*1.04,tint)
	# Bake the light pool into the contact batch. No extra light sources
	# competing with the town's fires on the shared terrain mesh.
	var center := at+Vector3.UP*0.023
	for i in 16:
		shadows.set_color(Color(tint,0.31))
		shadows.add_vertex(center)
		shadows.set_color(Color(tint,0))
		shadows.add_vertex(center+Vector3.RIGHT.rotated(Vector3.UP,TAU*i/16.0)*2.22)
		shadows.add_vertex(center+Vector3.RIGHT.rotated(Vector3.UP,TAU*(i+1)/16.0)*2.22)

# Seed locally so the scattering of broken cobbles and grass is repeatable and
# never consumes a random number intended for combat, equipment or loot.
func verge(path: MeshInstance3D, courtyard_edge: float):
	var rng := RandomNumberGenerator.new()
	rng.seed = path.name.hash()
	pose = path.transform
	var span := (path.mesh as BoxMesh).size.z-7.5
	for i in int(span*2.35):
		var side := -1 if i%2 == 0 else 1
		var place := Vector3(side*rng.randf_range(2.19,3.54),0,rng.randf_range(-span,span)*0.5)
		if (pose * place).z < courtyard_edge: continue
		var grass := Color("#9b8453") if i%3 == 0 else Color("#687449")
		for blade in 6:
			var width := rng.randf_range(0.033,0.09)
			var rim := Vector3.RIGHT.rotated(Vector3.UP,blade*1.0)*width
			var start := place+rim*1.65
			var top := start+Vector3.UP*rng.randf_range(0.11,0.47)+rim*1.58
			facet(grass.darkened(0.054*blade),start-rim,start+rim,top)
		var pebble := place-Vector3.RIGHT*side*rng.randf_range(0.1,0.52)
		var radius := rng.randf_range(0.067,0.19)
		var rock := STONE.darkened(rng.randf_range(0.05,0.41))
		var top := pebble+Vector3.UP*radius*0.71
		for face in 5:
			var a := Vector3.RIGHT.rotated(Vector3.UP,TAU*face/5.0)*radius
			var b := Vector3.RIGHT.rotated(Vector3.UP,TAU*(face+1)/5.0)*radius
			facet(rock,pebble+a,pebble+b,top)

# The bridge deck is almost flush with the ground. Keep the centre clear at
# head height and below the quest ribbon, including the two ends of the deck.
func ford(world: Node3D):
	pose = Road.approach(world,3)
	for i in 23:
		var z := (i-11)*0.35
		var plank := Vector3(0,0.016,z)
		var tint := WOOD.lerp(SLATE,0.29+0.18*sin(i*3.47))
		timber(plank,Vector3(5.15+0.22*sin(i*1.17),0.076,0.338),tint)
		for side: int in [-1,1]:
			var pin := plank+Vector3(side*2.08,0.037,0)
			rod(pin,pin+Vector3.UP*0.015,0.037,BRASS)
	for side: int in [-1,1]:
		var sill := Vector3(2.42*side,0,0)
		timber(sill+Vector3.UP*0.114,Vector3(0.23,0.17,8.1),ASH)
		for i in 5:
			var end := i == 0 or i == 4
			var foot := sill+Vector3.BACK*(i-2)*1.95
			var peak := foot+Vector3.UP*(1.71 if end else 1.04)
			timber((peak+foot)*0.5,Vector3(0.25,peak.y,0.25),WOOD)
			for height in [0.26,peak.y-0.09]:
				timber(foot+Vector3.UP*height,Vector3(0.29,0.11,0.29),IRON)
			rod(peak,peak+Vector3.UP*0.08,0.20,BRASS,0.14)
			if end: beacon(peak+Vector3.UP*0.29,AMBER)
			if not i: continue
			for y: float in [0.5,0.83]:
				var start := foot+Vector3.UP*y
				var mid := start+Vector3(0,-0.175,-0.975)
				rod(start,mid,0.029,TWINE)
				rod(mid,start+Vector3.FORWARD*1.95,0.029,TWINE)
		glow(sill+Vector3(-0.41*side,1.81,side*3.66),AMBER,5.1,2.1)
		# A broken line of river stones and rushes along both banks.
		for i in 22:
			var x := (3.09+0.38*i)*side
			var base := Vector3(x,0,(1.0 if i%2 else -1.0)*(2.56-0.016*x*x+sin(i)*0.31))
			var r := 0.19+0.072*cos(i*3.6)
			rod(base,base+Vector3.UP*r,r*1.62,SLATE.lerp(STONE,0.4+sin(i)*0.34),r)
			for j in 4:
				var p := base+Vector3(0.083*j,0,signf(base.z)*0.31)
				var tip := p+Vector3(0.17*cos(j*2.13),0.67+0.29*sin(i+j),0.1)
				facet(Color("#949255"),p,p+Vector3.RIGHT*0.092,tip)

# A matching pair of stone arches leads out of the ruins and cemetery.
# The same sunburst returns above the chapel. Both approaches stay open.
func pilgrims_gate(frame: Transform3D):
	pose = frame
	for side: int in [-1,1]:
		var foot := Vector3(3.24*side,0,0)
		contact(pose*foot,1.17,1.07)
		for i in 7:
			var broad := i < 2 or i == 6
			var span := 1.02 if broad else 0.74
			timber(foot+Vector3.UP*(i*0.42+0.21),Vector3(span,0.411,span),SLATE if broad else STONE.darkened((i%3)*0.1))
		for y in [0.81,2.53]:
			timber(foot+Vector3.UP*y,Vector3(1.05,0.058,1.03),BRASS)
		timber(foot+Vector3.UP*3.94,Vector3(0.63,2.12,0.66),SLATE)
		rod(foot+Vector3.UP*4.97,foot+Vector3.UP*6.37,0.49,IRON,0.03)
		for face: int in [-1,1]:
			var bracket := foot+Vector3(0,1.38,0.51*face)
			timber(bracket,Vector3(0.48,0.174,0.59),IRON)
			beacon(bracket+Vector3(0,0.30,0.112*face),AMBER)
			var cloth := foot+Vector3(0,3.98,0.354*face)
			timber(cloth,Vector3(0.64,1.86,0.022),WINE)
			timber(cloth+Vector3.BACK*0.018*face,Vector3(0.38,0.38,0.022),BRASS,PI/4)
			timber(cloth+Vector3.BACK*0.034*face,Vector3(0.072,1.15,0.02),BRASS)
		glow(foot+Vector3(-0.59*side,1.9,0.95),AMBER,5.8,1.97)
	var center := Vector3.UP*2.91
	for i in 17:
		var angle := (i-8)*PI/17.0
		var point := center+Vector3.UP.rotated(Vector3.BACK,angle)*3.24
		var lintel := Vector3(0.6,0.84,0.82)
		if i == 8: lintel += Vector3(0.11,0.33,0.29)
		timber(point,lintel,BRASS if i == 8 else STONE.darkened((i%4)*0.09),angle)
		for face: int in [-1,1]:
			var strip := Vector3(0,-0.32,0.42*face).rotated(Vector3.BACK,angle)
			timber(point+strip,Vector3(0.55,0.06,0.056),BRASS,angle)
	var sun := center+Vector3.UP*1.79
	rod(sun,sun+Vector3.UP*1.19,0.038,IRON)
	rod(sun-Vector3.BACK*0.115,sun+Vector3.BACK*0.115,0.21,LINEN,0.21,true)
	for j in 12:
		var a := Vector3.UP.rotated(Vector3.BACK,j*PI/6)
		var b := a.rotated(Vector3.BACK,PI/6)
		rod(sun+a*0.22,sun+a*0.66,0.037,BRASS,0.052)
		rod(sun+a*0.64,sun+b*0.64,0.041,BRASS)
		rod(sun+a*0.65,sun+a*(0.82 if j%2 else 1.02),0.094,BRASS,0.01)

# The two branches have different silhouettes and colours. The clinic's
# olive pennant carries the same herb as the worktable in the ruined village.
func fork_marker(frame: Transform3D, infirmary: bool):
	pose = frame
	var tint := AMBER if infirmary else MINT
	for side: int in [-1,1]:
		var foot := Vector3(3.07*side,0,0)
		contact(pose*foot,1.07,0.89)
		var peak := foot+Vector3.UP*3.83
		if infirmary:
			timber(foot+Vector3.UP*1.98,Vector3(0.32,3.96,0.32),ASH)
			timber(peak+Vector3(-side*0.69,0,0),Vector3(2.05,0.18,0.19),WOOD)
			timber(peak+Vector3(-side*0.52,-0.63,0),Vector3(0.16,1.57,0.14),WOOD,-side*PI/4)
			var band := peak+Vector3(-side*0.96,-0.77,0.19)
			timber(band,Vector3(0.86,1.52,0.044),Color("#49613d"))
			for face: int in [-1,1]:
				var stem := band+Vector3.BACK*face*0.032
				timber(stem,Vector3(0.032,0.93,0.025),LINEN)
				for i in 5:
					var d := -1 if i%2 else 1
					timber(stem+Vector3(0.117*d,0.148*(i-2),0),Vector3(0.084,0.288,0.027),LINEN,-0.94*d)
		else:
			timber(foot+Vector3.UP*1.43,Vector3(0.44,2.86,0.44),SLATE)
			timber(foot+Vector3.UP*2.5,Vector3(1.33,0.33,0.46),STONE)
			timber(foot+Vector3.UP*3.16,Vector3(0.68,0.68,0.41),STONE,PI/4)
			timber(foot+Vector3(0,3.16,0.22),Vector3(0.25,0.25,0.041),BRASS,PI/4)
			rod(foot+Vector3.UP*3.5,peak,0.11,BRASS,0.039)
		var lamp := foot+Vector3.BACK*0.52
		rod(lamp,lamp+Vector3.UP*1.6,0.23,SLATE,0.19)
		beacon(lamp+Vector3.UP*1.8,tint)
		glow(lamp+Vector3(-0.39*side,1.81,0.19),tint,5.6,1.86)

func cemetery(world: Node3D):
	fork_marker(Road.approach(world,8),false)
	milestone(Vector3(-41.5,0,-285),MINT)
	milestone(Vector3(-51.7,0,-301),MINT)
	milestone(Vector3(-67.5,0,-329),MINT)
	milestone(Vector3(-77.2,0,-367),MINT)
	rest_stop(4)
	milestone(Vector3(-67.3,0,-416),MINT)
	milestone(Vector3(-57.1,0,-449),MINT)
	milestone(Vector3(-46,0,-465),MINT)
	pilgrims_gate(Road.approach(world,11))
	wayside_shrine(Vector3(-38,0,-479),1.08,AMBER)
	milestone(Vector3(-19.6,0,-493),AMBER)
	for i in 14:
		var grave := world.get_node("Nagrobek%d" % i) as MeshInstance3D
		grave.hide()
		pose = grave.transform
		contact(grave.position,0.87,0.63)
		var rock := STONE.darkened((i%3)*0.092)
		timber(Vector3(0,-0.56,0),Vector3(0.94,0.33,0.57),SLATE)
		timber(Vector3(0,-0.36,0),Vector3(0.88,0.12,0.51),rock)
		timber(Vector3(0,0.12,0),Vector3(0.75,0.92,0.4),rock)
		timber(Vector3(0,0.17,0.207),Vector3(0.55,0.74,0.034),SLATE)
		timber(Vector3(0,0.21,0.24),Vector3(0.075,0.51,0.05),BRASS)
		timber(Vector3(0,0.30,0.24),Vector3(0.34,0.074,0.05),BRASS)
		timber(Vector3(0,0.60,0),Vector3(0.82,0.14,0.46),SLATE)
		if i in [2,8,12]:
			rod(Vector3.UP*0.65,Vector3.UP*1.65,0.26,rock,0.195)
			beacon(Vector3.UP*1.84,MINT)
			glow(Vector3(0.38,1.66,0.33),MINT,5.25,2.1)
		elif i%2 == 0:
			timber(Vector3(0,0.77,0),Vector3(0.43,0.43,0.37),rock,PI*0.25)
		else:
			timber(Vector3(0,0.88,0),Vector3(0.16,0.71,0.23),rock)
			timber(Vector3(0,1.04,0),Vector3(0.49,0.14,0.23),rock)

func smoke(at: Vector3):
	var plume := MeshInstance3D.new()
	var cloud := QuadMesh.new()
	cloud.size = Vector2(5,9)
	var haze := ShaderMaterial.new()
	haze.shader = preload("res://art/village/smoke.gdshader")
	haze.set_shader_parameter("clouds",preload("res://art/village/popiol.webp"))
	plume.mesh = cloud
	plume.material_override = haze
	plume.position = pose * (at+Vector3.UP*4.4)
	plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plume)

func village(world: Node3D):
	fork_marker(Road.approach(world,14),true)
	milestone(Vector3(36,0,-280),COAL)
	milestone(Vector3(55,0,-308),COAL)
	milestone(Vector3(67.5,0,-369),COAL)
	rest_stop(5)
	milestone(Vector3(52,0,-417),COAL)
	milestone(Vector3(49,0,-442),COAL)
	milestone(Vector3(23,0,-472),COAL)
	pilgrims_gate(Road.approach(world,17))
	wayside_shrine(Vector3(37,0,-464),-1.11,AMBER)
	milestone(Vector3(8.6,0,-499),AMBER)
	var house := world.get_node("Ruina") as Node3D
	pose = house.transform
	contact(house.position,5.2,5.6)
	var walls := house.get_node("Mury") as MeshInstance3D
	var soot := walls.get_active_material(0).duplicate() as ShaderMaterial
	soot.set_shader_parameter("low_tone",Color("#271d24"))
	soot.set_shader_parameter("high_tone",Color("#88604d"))
	walls.material_override = soot
	house.get_node("Dach0").hide()
	house.get_node("Dach1").hide()
	# The roof has collapsed. Charred rafters still stand at the gables.
	for side: float in [-1,1]:
		for i in 7:
			var length := 3.17 if i == 0 or i == 6 else 1.36 + sin(3.14*side+i*1.9)
			var foot := Vector3(2.69*side,2.95,3.04-1.014*i)
			var tip := foot + Vector3(-side*0.857,0.52,0)*length
			timber((tip+foot)*0.5,Vector3(length,0.2,0.23),ASH,-side*0.546)
			if i in [1,3,4]: rod(tip,tip+Vector3.UP*0.08,0.08,COAL,0.054,true)
		timber(Vector3(2.5*side,2.95,0),Vector3(0.27,0.26,6.52),IRON)
		timber(Vector3(0,2.87,3.03*side),Vector3(5.18,0.29,0.26),ASH)
		for edge: float in [-1,1]:
			timber(Vector3(2.45*side,1.49,edge*2.99),Vector3(0.29,3.19,0.25),ASH)
		timber(Vector3(side*1.58,1.66,3.06),Vector3(1.05,1.42,0.12),IRON)
		timber(Vector3(side*1.58,1.59,3.15),Vector3(1.42,0.25,0.13),WOOD,-0.42*side)
		rod(Vector3(side*1.62,1.04,3.13),Vector3(side*1.62,1.36,3.13),0.07,COAL,0.025,true)
	timber(Vector3(-0.15,4.55,-2.16),Vector3(0.19,0.18,2.55),ASH)
	timber(Vector3(1.23,4.26,-1.34),Vector3(1.0,2.6,0.9),SLATE)
	timber(Vector3(1.23,5.52,-1.34),Vector3(1.24,0.3,1.12),STONE)
	# Reuse the fire shader from the roadside braziers. The roof needs only
	# one animated surface, with no particles or per-frame script callbacks.
	var flames := SurfaceTool.new()
	flames.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 11:
		var place := house.position+Vector3(1.85*sin(i*1.4),3,i*0.51-2.53)
		for j in 5:
			flames.set_uv(Vector2.ZERO)
			flames.add_vertex(place+Vector3(0.13,0.58+0.42*sin(i),0.06))
			flames.set_uv(Vector2.ONE)
			flames.add_vertex(place+Vector3.RIGHT.rotated(Vector3.UP,TAU*j/5.0)*0.22)
			flames.add_vertex(place+Vector3.RIGHT.rotated(Vector3.UP,TAU*(j+1)/5.0)*0.22)
	var embers := MeshInstance3D.new()
	embers.mesh = flames.commit()
	var fire := ShaderMaterial.new()
	fire.shader = preload("res://art/trakt/fire.gdshader")
	embers.material_override = fire
	embers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(embers)
	glow(Vector3(-1.6,4.12,2.64),COAL,6.55,3.05)
	glow(Vector3(0.5,1.93,3.65),COAL,4.85,2.02)
	glow(Vector3(-2.87,1.12,0.49),COAL,4.7,1.86)
	# Burnt boards on the cart side of the ruin.
	timber(Vector3(-0.4,1.64,-3.04),Vector3(1.56,1.34,0.15),IRON)
	for i in 5:
		var sill := Vector3(-0.98+0.29*i,1.07,-3.11)
		rod(sill,sill+Vector3.UP*(0.66+0.39*sin(i)),0.129,COAL,0.057,true)
	timber(Vector3(-0.42,1.62,-3.25),Vector3(1.98,0.20,0.13),WOOD,0.37)
	smoke(Vector3(0.36,2.3,-0.38))

# Lancets share the same colours as the chapel's rose window and bell tower.
func lancet(at: Vector3):
	timber(at,Vector3(1.05,2.4,0.12),SLATE)
	for side: float in [-1,1]:
		var sill := at+Vector3(0.189*side,-0.98,0.086)
		var crown := at+Vector3(0.189*side,0.87,0.086)
		rod(sill,crown,0.147,AMBER.lightened(0.33),0.147,true)
		rod(crown,crown+Vector3.UP*0.24,0.147,AMBER,0.011,true)
		timber(at+Vector3(0.27*side,1.35,0.06),Vector3(0.89,0.17,0.16),BRASS,-side*0.79)
	for dy in [-1.12,-0.29,0.56]:
		timber(at+Vector3(0,dy,0.24),Vector3(1.06,0.10,0.17),IRON)

func chapel(world: Node3D):
	rest_stop(6)
	var church := world.get_node("Kaplica") as Node3D
	var tower := world.get_node("Dzwonnica") as Node3D
	pose = church.transform
	contact(church.position,6.6,7.1)
	facet(SLATE,Vector3(-4.5,6,5.49),Vector3(0,8.35,5.49),Vector3(4.5,6,5.49))
	for side: float in [-1,1]:
		timber(Vector3(2.27*side,7.16,6.01),Vector3(5.58,0.29,0.28),WOOD,-0.48*side)
		timber(Vector3(2.27*side,7.11,6.154),Vector3(5.58,0.061,0.036),BRASS,-0.48*side)
		timber(Vector3(4.32*side,3.03,5.52),Vector3(0.55,6.07,0.48),SLATE)
		timber(Vector3(4.32*side,0.56,5.53),Vector3(0.79,1.12,0.72),STONE)
		timber(Vector3(4.32*side,5.71,5.53),Vector3(0.79,0.28,0.72),BRASS)
		timber(Vector3(2.62*side,4.52,5.56),Vector3(0.95,2.43,0.07),WINE)
		timber(Vector3(2.62*side,4.47,5.64),Vector3(0.41,0.41,0.069),BRASS,PI*0.25)
		timber(Vector3(2.62*side,4.47,5.64),Vector3(0.09,1.41,0.069),BRASS)
	# Keep the interactive bell and its rope clear below the rosette.
	var rose := Vector3(0,5.89,5.57)
	rod(rose-Vector3.BACK*0.14,rose,1.45,SLATE)
	rod(rose,rose+Vector3.BACK*0.05,1.26,BRASS)
	rod(rose+Vector3.BACK*0.05,rose+Vector3.BACK*0.09,1.15,IRON)
	for i in 12:
		var ray := Vector3.UP.rotated(Vector3.BACK,TAU*i/12)
		var start := rose+Vector3.BACK*0.126
		rod(start+ray*0.26,start+ray*0.78,0.046,AMBER,0.143,true)
		rod(start+ray*0.78,start+ray*1.03,0.143,LINEN,0.015,true)
	rod(rose+Vector3.BACK*0.1,rose+Vector3.BACK*0.24,0.235,LINEN,0.225,true)
	glow(rose+Vector3.BACK*0.8,AMBER,4.8,1.51)
	for side: float in [-1,1]:
		pose = church.transform.translated_local(Vector3(side*4.5,0,0))
		pose.basis = Basis(Vector3.UP,PI*0.5*side)
		timber(Vector3(0,0.5,0),Vector3(11.15,0.95,0.41),SLATE)
		for z in [-3.35,0,3.35]:
			lancet(Vector3(z,3.63,0.094))
	pose = tower.transform
	tower.get_node("Dach0").hide()
	tower.get_node("Dach1").hide()
	timber(Vector3.UP*12.98,Vector3(4.61,0.59,4.61),SLATE)
	timber(Vector3.UP*13.21,Vector3(4.66,0.14,4.66),BRASS)
	rod(Vector3.UP*13.25,Vector3.UP*19.49,2.75,SLATE,0.17)
	rod(Vector3.UP*19.49,Vector3.UP*20.78,0.21,BRASS,0.018)
	for i in 4:
		pose.basis = Basis(Vector3.UP,PI*0.5*i)
		lancet(Vector3(0,11.02,2.05))
		timber(Vector3(1.94,6.32,1.94),Vector3(0.39,12.68,0.39),SLATE)
		rod(Vector3(1.94,13.21,1.94),Vector3(1.94,15.78,1.94),0.43,BRASS,0.026)
