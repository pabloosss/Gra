extends "res://pilgrim_trail.gd"
## Batch static pieces with the same timber, lantern and shadow pass as the Trakt.
## Separate meshes only where an individual chain or seal can break.

const Layout := preload("res://mill_layout.gd")
const COPPER := Color("#ac6c36")
const TEAL := Color("#61e9e2")
const RUBY := Color("#ff3921")
const PALE := Color("#ffdf9a")
const BLACK := Color("#16141f")
const SLAB := Color("#555260")
const BASE := Vector3(0,0,-8)
var kind: String
var index: int
var rng := RandomNumberGenerator.new()
var halos := SurfaceTool.new()
var has_halo := false
var seal_light: OmniLight3D

func _init(piece: String, number := 0):
	kind = piece
	index = number

func _ready():
	rng.seed = 15257
	for batch in [canvas,glass,shadows,halos]:
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
		batch.set_smooth_group(-1)
	match kind:
		"hatch": _hatch()
		"room": _interior()
		"seal": _seal()
		"crack": _crack()
		"chain": _fetters()
	if kind == "room":
		var wet_stone := ShaderMaterial.new()
		wet_stone.shader = preload("res://art/skull/mill_stone.gdshader")
		wet_stone.set_shader_parameter("grain",preload("res://art/trakt/grain.png"))
		canvas.generate_normals()
		var shell := MeshInstance3D.new()
		shell.mesh = canvas.commit()
		shell.material_override = wet_stone
		shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(shell)
		canvas.clear()
	else:
		finish(canvas,false)
	if kind != "chain": finish(glass,true)
	if kind == "room": finish(shadows,true)
	if has_halo:
		var light_mesh := MeshInstance3D.new()
		var haze := ShaderMaterial.new()
		haze.shader = preload("res://art/mine/halo.gdshader")
		light_mesh.material_override = haze
		light_mesh.mesh = halos.commit()
		light_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		light_mesh.extra_cull_margin = 2.5
		add_child(light_mesh)

func _flare(at: Vector3, radius: float, color: Color):
	has_halo = true
	halos.set_color(Color(color,radius/2.5))
	for uv: Vector2 in [Vector2(-1,-1),Vector2(-1,1),Vector2(1,1),Vector2(1,1),Vector2(1,-1),Vector2(-1,-1)]:
		halos.set_uv(uv)
		halos.add_vertex(pose*at)

func _arc(at: Vector3, r: float, width: float, tone: Color, start := 0.0, end := TAU, lit := false):
	var count := ceili((end-start)*4.0)
	var a := at + Vector3.RIGHT.rotated(Vector3.BACK,start)*r
	for j in count:
		var b := at + Vector3.RIGHT.rotated(Vector3.BACK,lerpf(start,end,float(j+1)/count))*r
		rod(a,b,width,tone,width,lit)
		a = b

func _hatch():
	timber(Vector3(0,0.038,0),Vector3(1.96,0.09,1.86),BLACK)
	for i in 11:
		var z := (i-5)*0.154
		for side: int in [-1,1]:
			var span := 0.50 if abs(i-5)<3 else 0.95
			timber(Vector3(side*(0.952-span*0.5),0.099,z),Vector3(span,0.107,0.144),WOOD.darkened(rng.randf()*0.36))
	for side: int in [-1,1]:
		for x in [-0.88,0.88]:
			timber(Vector3(x,0.17,side*0.67),Vector3(0.18,0.066,0.36),IRON)
			rod(Vector3(x,0.203,side*0.67),Vector3(x,0.223,side*0.67),0.04,BRASS)
		timber(Vector3(0,0.157,side*0.41),Vector3(1.03,0.059,0.094),COPPER)
		timber(Vector3(side*0.47,0.157,0),Vector3(0.094,0.059,0.81),COPPER)
	rod(Vector3(0,0.075,0),Vector3(0,0.08,0),0.34,TEAL,0.32,true)
	for j in 7: timber(Vector3((j-3)*0.127,0.132,0),Vector3(0.06,0.081,0.83),IRON)
	_flare(Vector3(0,0.24,0),0.81,TEAL)
	glow(Vector3(0,0.38,0),TEAL,2.4,1.8)
	pose = Transform3D(Basis(Vector3.RIGHT,-PI/2),Vector3(0,0.174,0.638))
	_crown(0.11,BRASS)
	rod(Vector3(0.51,0,0),Vector3(0.51,0,0.036),0.084,BLACK)
	_arc(Vector3(0.51,0,0.041),0.084,0.012,COPPER,0.41,TAU-0.8)

func _crown(r: float, tint: Color):
	var points := [Vector2(-0.88,-0.65),Vector2(-1,0.59),Vector2(-0.5,-0.04),Vector2(0,1.0),Vector2(0.5,-0.04),Vector2(1,0.59),Vector2(0.88,-0.65)]
	for i in points.size():
		var a: Vector2 = points[i-1]*r
		var b: Vector2 = points[i]*r
		rod(Vector3(a.x,a.y,0),Vector3(b.x,b.y,0),r*0.09,tint,r*0.09,true)

func _seal():
	rod(Vector3(0,0,-0.14),Vector3.ZERO,0.465,IRON,0.41)
	rod(Vector3.ZERO,Vector3.BACK*0.019,0.39,Color("#751623"))
	_arc(Vector3.BACK*0.024,0.437,0.045,COPPER)
	_arc(Vector3.BACK*0.027,0.385,0.02,RUBY,0.0,TAU,true)
	_arc(Vector3.BACK*0.028,0.278,0.013,PALE,0.0,TAU,true)
	pose.origin = Vector3.BACK*0.055
	_crown(0.181,PALE)
	for i in 16:
		var axis := Vector3.RIGHT.rotated(Vector3.BACK,TAU*i/16.0)
		rod(axis*0.31,axis*(0.5 if i%4 == 0 else 0.349),0.019,RUBY,0.019,true)
	_flare(Vector3.BACK*0.055,0.94,RUBY)
	seal_light = OmniLight3D.new()
	seal_light.position = Vector3.BACK*0.24
	seal_light.light_color = RUBY
	seal_light.omni_range = 3.8
	seal_light.light_energy = 2.73
	seal_light.light_specular = 0.21
	add_child(seal_light)

func command_glow(heat: float):
	seal_light.light_energy = 2.73 + 7.6*heat
	seal_light.omni_range = 3.8 + 1.8*heat
	scale = Vector3.ONE*(1.0+0.12*heat)

func _crack():
	rod(Vector3(0,0,-0.146),Vector3.ZERO,0.43,BLACK,0.39)
	for i in 3:
		pose = Transform3D(Basis(Vector3.BACK,TAU*i/3.0+0.29),Vector3.ZERO)
		_arc(Vector3.ZERO,0.417,0.049,IRON,0.14,1.89)
		rod(Vector3(0,0,0.01),Vector3(0.163,0.078,0.01),0.03,TEAL,0.015,true)
		rod(Vector3(0.163,0.078,0.01),Vector3(0.209,-0.03,0.01),0.019,TEAL,0.014,true)
		rod(Vector3(0.209,-0.03,0.01),Vector3(0.426,0,0.01),0.019,TEAL,0.0,true)

func _fetters():
	var hub := BASE + Vector3.UP*1.63
	if index == 2:
		_arc(hub,0.43,0.041,BRASS)
		for side: int in [-1,1]:
			rod(hub+Vector3(side*0.395,0,0),hub+Vector3(side*0.18,0,0),0.074,IRON)
		return
	var edge := -1.0 if index == 0 else 1.0
	var a := hub + Vector3.RIGHT*edge*0.44
	var b := Vector3(edge*Layout.SIDE_X,1.39,-4)
	var axis := a.direction_to(b)
	var side := axis.cross(Vector3.UP)
	# Alternating links drape between the two machine heads and the collar.
	var intervals := ceili(a.distance_to(b)/0.156)
	for link in intervals+1:
		var t := float(link)/intervals
		var at := a.lerp(b,t) - Vector3.UP*sin(t*PI)*0.47
		var across := side if link%2 == 0 else Vector3.UP
		var prev := at+axis*0.119
		for j in 8:
			var angle := (j+1)*PI/4
			var p := at + axis*(0.119*cos(angle)) + across*(0.057*sin(angle))
			rod(prev,p,0.021,COPPER if j < 4 else STONE)
			prev = p

func _interior():
	_floor()
	for side: int in [-1,1]:
		_wall(Vector3(0,0,10*side),0.0 if side < 0 else PI,int(Layout.WIDTH))
		_wall(Vector3(side*Layout.HALF_WIDTH,0,0),-side*PI/2,20)
		for z in [-6.4,0.0,5.9]:
			var at := Vector3((Layout.HALF_WIDTH-0.61)*side,2.23,z)
			beacon(at,AMBER)
			_flare(at,1.23,AMBER)
			if z != -6.4: glow(at-Vector3.RIGHT*side*0.42,AMBER,8.6,1.88)
		for j in [0,2,3,4]:
			var at := Vector3(side*(Layout.HALF_WIDTH-0.62),0,-8.6+j*3.86+rng.randf_range(-0.5,0.5))
			supply(preload("res://art/props/barrel.glb") if j%2 else preload("res://art/props/bag.glb"),at,rng.randf()*TAU,1.12)
			supply(preload("res://art/props/bag.glb"),at+Vector3(0,0,0.65),rng.randf()*TAU,0.82)
	for j in 6:
		var z := -9.0 + j*3.6
		timber(Vector3(0,4.52,z),Vector3(Layout.WIDTH,0.41,0.41),WOOD)
		for side: int in [-1,1]:
			var x := (Layout.HALF_WIDTH-0.28)*side
			timber(Vector3(x,2.24,z),Vector3(0.34,4.52,0.4),WOOD)
			timber(Vector3((Layout.HALF_WIDTH-1.23)*side,3.59,z),Vector3(0.26,2.52,0.26),WOOD.darkened(0.21),side*0.84)
			for y in [0.22,2.76,4.18]:
				timber(Vector3(x,y,z),Vector3(0.39,0.16,0.45),IRON)
				timber(Vector3(x,y,z),Vector3(0.42,0.052,0.48),COPPER)
	for j in 22: timber(Vector3(0,4.86,-9.6+0.91*j),Vector3(Layout.WIDTH,0.29,0.89),ASH.darkened(rng.randf()*0.26))
	_exit()
	_machines()
	_altar()
	for j in 186:
		_flare(Vector3(rng.randf_range(-Layout.SIDE_X,Layout.SIDE_X),rng.randf_range(0,4.4),rng.randf_range(-9.7,9.7)),rng.randf_range(0.009,0.029),TWINE)

func _floor():
	var floor_mesh := MeshInstance3D.new()
	var slab := PlaneMesh.new()
	slab.size = Vector2(Layout.WIDTH,20)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://art/skull/mill_floor.gdshader")
	mat.set_shader_parameter("grain",preload("res://art/trakt/grain.png"))
	floor_mesh.mesh = slab
	floor_mesh.material_override = mat
	add_child(floor_mesh)
	for side: int in [-1,1]:
		for j in 20:
			var z := j*0.68-4.8
			var at := Vector3(1.54*side,0,z)
			timber(at,Vector3(0.27,0.055,0.65),SLATE.lerp(STONE,rng.randf()))
			if j%4 == 0: rod(at,at+Vector3.UP*0.033,0.063,COPPER)
	# Worn, crooked boards at the bottom of the steps.
	for j in 9:
		timber(Vector3(rng.randf_range(-0.08,0.08),0.048,4.77+j*0.38),Vector3(2.87,0.084,0.354),WOOD.darkened(rng.randf()*0.43))

func _wall(at: Vector3, yaw: float, length: int):
	pose = Transform3D(Basis(Vector3.UP,yaw),at)
	timber(Vector3(0,2.35,-0.19),Vector3(length,4.92,0.3),BLACK)
	for row in 11:
		var x := -length*0.5
		while x < length*0.5-0.05:
			var width := minf(length*0.5-x,rng.randf_range(0.65,1.53))
			var tint := SLATE.lerp(STONE,rng.randf()).darkened(0.35 if row == 0 or row > 7 else 0.13)
			timber(Vector3(x+width*0.5,row*0.448+0.218,-0.04),Vector3(width-0.012,0.435,rng.randf_range(0.18,0.33)),tint)
			x += width
	pose = Transform3D.IDENTITY

func _exit():
	var at := Vector3(0,0,9.8)
	for i in 7: timber(at+Vector3(0,i*0.153,0.15*i-0.98),Vector3(2.51,0.16,0.24),WOOD)
	rod(at+Vector3(0,2.16,-0.16),at+Vector3(0,2.16,-0.18),1.37,Color("#7fa8ba"),1.37,true)
	for j in 9:
		timber(at+Vector3((j-4)*0.295,2.18,-0.28),Vector3(0.077,2.89,0.07),IRON)
	for edge in [-1,1]:
		timber(at+Vector3(1.27*edge,1.87,-0.25),Vector3(0.23,3.56,0.36),WOOD)
	timber(at+Vector3(0,3.49,-0.25),Vector3(2.99,0.31,0.39),WOOD)
	_flare(at+Vector3(0,2.61,-0.37),2.1,TEAL)
	glow(at+Vector3(0,2.33,-0.79),Color("#96d2fa"),6.8,2.44)

func _machines():
	var millstone := Layout.MILLSTONE
	rod(millstone,millstone+Vector3.UP*0.75,0.90,SLATE,0.76)
	rod(millstone+Vector3.UP*0.79,millstone+Vector3.UP*1.12,0.83,STONE)
	rod(millstone+Vector3.UP*1.105,millstone+Vector3.UP*4.68,0.144,WOOD)
	for i in 5:
		var p := millstone+Vector3.UP*(1.71+0.32*i)
		rod(p,p+Vector3.UP*0.11,0.19,BRASS)
	var pipe := Layout.SLUICE
	rod(pipe,pipe+Vector3.RIGHT*1.4,0.53,IRON)
	for j in 3:
		var p := pipe+Vector3.RIGHT*(j*0.54)
		rod(p-Vector3.RIGHT*0.044,p+Vector3.RIGHT*0.044,0.61,COPPER)
	rod(pipe-Vector3.RIGHT*0.059,pipe,0.43,BLACK)
	for j in 13:
		var spout := pipe+Vector3(-0.109,rng.randf_range(-0.19,0.03),(j-6)*0.043)
		var tone := Color("#214655").lerp(Color("#658fa9"),rng.randf())
		for k in range(1,7):
			var t := k/6.0
			var stream := pipe+Vector3(-0.109-t*(0.67+0.07*sin(j*2.7)),-0.117-0.64*t*t,(j-6)*(0.043+t*0.011))
			rod(spout,stream,0.049,tone,0.049,true)
			spout = stream
	for j in 16:
		var spray := Vector3(pipe.x-rng.randf_range(0.49,0.92),0.02,rng.randf_range(-4.65,-4.05))
		rod(spray,spray+Vector3(-0.056,rng.randf_range(0.06,0.19),0),0.036,Color("#7db9c6"),0.0,true)
	for side: int in [-1,1]:
		var place := Vector3(side*4.18,0,-9.36)
		for j in 3:
			var tool := place+Vector3(j*0.54*side,1.07,0)
			timber(tool+Vector3(0,1.34,-0.27),Vector3(0.26,0.068,0.61),COPPER)
			timber(tool+Vector3.UP*0.95,Vector3(0.077,1.96,0.08),TWINE)
			timber(tool,Vector3(0.41,0.64,0.059),WOOD)
			timber(tool-Vector3.UP*0.31,Vector3(0.44,0.088,0.084),COPPER)
		var bowl := place+Vector3(0,0,0.77)
		rod(bowl,bowl+Vector3.UP*0.44,0.41,IRON,0.58)
		for j in 16:
			var shard := bowl+Vector3(rng.randf_range(-0.33,0.33),0.44,rng.randf_range(-0.27,0.27))
			rod(shard,shard+Vector3(rng.randf_range(-0.14,0.14),rng.randf_range(0.16,0.39),0),0.096,BLACK,0.0)

func _altar():
	contact(BASE,2.4,2.05)
	for n in 4:
		var at := BASE + Vector3.UP*(0.104*n)
		rod(at,at+Vector3.UP*0.104,1.96-0.192*n,SLAB.lerp(IRON,n/4.0))
	rod(BASE+Vector3.UP*0.414,BASE+Vector3.UP*1.13,0.61,SLATE,0.49)
	for y: float in [0.42,1.07,1.22]:
		var at := BASE+Vector3.UP*y
		rod(at,at+Vector3.UP*0.108,0.664,COPPER,0.69)
	rod(BASE+Vector3.UP*1.16,BASE+Vector3.UP*1.241,0.76,IRON)
	rod(BASE+Vector3.UP*1.33,BASE+Vector3.UP*1.353,0.636,SLAB,0.61)
	for j in 18:
		var mark := Vector3.RIGHT.rotated(Vector3.UP,TAU*j/18.0)
		rod(BASE+Vector3.UP*1.354+mark*0.44,BASE+Vector3.UP*1.354+mark*0.52,0.01,BRASS)
	rod(BASE+Vector3.UP*1.352,BASE+Vector3.UP*1.409,0.237,BLACK,0.18)
	var back := Vector3(0,1.63,-9.63)
	_arc(back,1.95,0.145,IRON)
	_arc(back+Vector3.BACK*0.13,1.96,0.038,COPPER)
	_arc(back+Vector3.BACK*0.06,1.67,0.047,BRASS)
	for j in 28:
		var axis := Vector3.RIGHT.rotated(Vector3.BACK,TAU*j/28)
		rod(back+axis*1.69,back+axis*2.33,0.072,COPPER,0.025)
	for side: int in [-1,1]:
		var foot := BASE+Vector3(side*2.48,0,-1.34)
		rod(foot,foot+Vector3.UP*4.63,0.27,SLAB)
		for y in [0.5,2.68,3.85]:
			rod(foot+Vector3.UP*y,foot+Vector3.UP*(y+0.18),0.34,COPPER)
		for j in 4:
			var edge := BASE+Vector3(side*(0.72+0.157*j),0.42,-0.15+j*0.13)
			var tip := edge+Vector3.UP*rng.randf_range(0.15,0.42)
			rod(edge,tip,0.063,PALE)
			rod(tip,tip+Vector3.UP*0.142,0.044,PALE,0.001,true)
			_flare(tip+Vector3.UP*0.09,0.48,AMBER)

	glow(BASE+Vector3(0,0.91,1.08),AMBER,4.2,0.87)
	_flare(BASE+Vector3(0,1.7,-0.44),1.43,TEAL)
	glow(BASE+Vector3(0,2.12,0.6),TEAL,4.72,0.87)
