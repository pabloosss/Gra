extends "res://pilgrim_trail.gd"

# As on the roads, each prop has a single coloured mesh, luminous inlays and
# a soft ground shadow. No collision, per-frame callbacks or extra lights.
const WAX := Color("#af232c")
const IVORY := Color("#f0d7ae")
const ICE := Color("#55c6ff")
const GOLD := Color("#ffd978")
const HALO := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform vec3 tint : source_color;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = UV - 0.5;
	float glow = max(0.0,1.0 - 2.0 * length(p));
	float light = glow * glow * (0.32 + 0.12 * sin(TIME * 2.6));
	for (int i = 0; i < 7; i++) {
		float f = float(i);
		float t = fract(TIME * 0.34 + f * 0.37);
		vec2 path = vec2(0.25 * sin(5.5 * f + t),0.15 - t * 0.55);
		vec2 d = abs(p - path);
		light += (1.0 - smoothstep(0.0,0.008,d.x+0.52*d.y)) * sin(t*3.14159);
	}
	ALBEDO = tint;
	ALPHA = light;
}
"""
static var shimmer: Shader
var key: StringName
var burning: bool

func _init(site: StringName, lit := false):
	key = site
	burning = lit

func _ready():
	for batch in [canvas,glass,shadows]:
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
		batch.set_smooth_group(-1)
	contact(Vector3.ZERO,0.9,0.7)
	match key:
		&"Worek": grain()
		&"Bochen": bread()
		&"Bandaz": bandage()
		&"Kociol": cauldron()
		&"Znicz": candle()
		&"Pieczec": seal()
		&"Rog": warhorn()
		&"Oltarz": brazier()
		&"Lancuch": chain()
	finish(canvas,false)
	finish(glass,true)
	finish(shadows,true)
	for node in get_children():
		if node is MeshInstance3D: node.visibility_range_end = 40.0

func glimmer(at: Vector3, color := GOLD):
	if not shimmer:
		shimmer = Shader.new()
		shimmer.code = HALO
	var halo := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.4,1.4)
	var mat := ShaderMaterial.new()
	mat.shader = shimmer
	mat.set_shader_parameter("tint",color)
	halo.position = at
	halo.mesh = quad
	halo.material_override = mat
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(halo)

func grain():
	rotation.y = 2.12
	rod(Vector3.ZERO,Vector3.UP*0.17,0.31,SAND,0.43)
	rod(Vector3.UP*0.17,Vector3.UP*0.55,0.43,LINEN,0.38)
	rod(Vector3.UP*0.55,Vector3.UP*0.79,0.38,LINEN,0.13)
	rod(Vector3.UP*0.78,Vector3.UP*0.96,0.13,SAND,0.25)
	rod(Vector3.UP*0.96,Vector3.UP*1.04,0.23,GOLD,0.08,true)
	rod(Vector3.UP*0.74,Vector3.UP*0.83,0.18,WAX)
	for edge: int in [-1,1]:
		var stem := Vector3(0,0.18,0.39)
		rod(stem,stem+Vector3(0,0.31,-0.032),0.015,WOOD)
		for i in 3:
			var start := stem+Vector3(0,0.09+i*0.078,-i*0.009)
			rod(start,start+Vector3(0.083*edge,0.08,0),0.04,BRASS,0.008)
		rod(Vector3(0,0.79,0.16),Vector3(edge*0.19,0.56,0.33),0.031,WAX)
	for i in 22:
		var seed := Vector3.BACK.rotated(Vector3.UP,i*2.39)*(0.41+i*0.016)
		rod(seed,seed+Vector3(0.078,0.026,0.02),0.025,GOLD)
	glimmer(Vector3(0,0.8,0.24))

func bread():
	rotation.y = 0.21
	for edge: int in [-1,1]:
		for side: int in [-1,1]:
			timber(Vector3(edge*0.47,0.35,side*0.23),Vector3(0.11,0.7,0.11),WOOD)
		timber(Vector3(0,0.58,edge*0.23),Vector3(1.07,0.13,0.1),ASH)
	for i in 4:
		timber(Vector3(0,0.74,i*0.18-0.27),Vector3(1.28,0.09,0.173),WOOD.lightened(0.08*(i%3)))
	timber(Vector3(0,0.797,0),Vector3(0.99,0.027,0.58),LINEN)
	pose = Transform3D(Basis.IDENTITY.scaled(Vector3(1.48,1,1)),Vector3.ZERO)
	rod(Vector3.UP*0.81,Vector3.UP*0.91,0.22,ASH,0.27)
	rod(Vector3.UP*0.91,Vector3.UP*1.04,0.27,Color("#241d24"),0.19)
	rod(Vector3.UP*1.04,Vector3.UP*1.065,0.19,ASH,0.10)
	for i: int in [-1,0,1]:
		var top := Vector3(i*0.089,1.079-absf(i)*0.006,0)
		for side: int in [-1,1]:
			rod(top,top+Vector3(-0.027*side,-0.029,0.178*side),0.019,AMBER,0.007,true)
	glimmer(Vector3(0,1.09,0.11),AMBER)

func bandage():
	rotation.y = -0.78
	for edge: int in [-1,1]:
		timber(Vector3(0.53*edge,0.54,0),Vector3(0.154,1.1,0.15),WOOD,edge*0.08)
		rod(Vector3(edge*0.49,1.08,0),Vector3(edge*0.45,1.24,0),0.09,SAND,0.006)
		timber(Vector3(edge*0.38,0.34,0.104),Vector3(0.58,0.14,0.09),ASH,-0.3*edge)
	timber(Vector3(0,0.88,0.116),Vector3(1.54,0.17,0.104),WOOD,-0.03)
	timber(Vector3(0,0.976,0.12),Vector3(0.28,0.032,0.24),IVORY)
	for side: int in [-1,1]:
		var z := 0.12+side*0.224
		var knee := Vector3(0,0.72,z)
		var upper := Vector3(0,0.98,0.12+0.11*side)
		var cut := Vector3(-0.093,0.24 if side > 0 else 0.48,z)
		var rim := Vector3.RIGHT*0.14
		panel(IVORY,upper-rim,upper+rim,knee+rim,knee-rim)
		panel(IVORY,knee-rim,knee+rim,cut+rim,cut-rim)
		facet(IVORY,cut-rim,cut+rim,cut+Vector3(0.073,-0.096,0))
		for i in 6:
			var stain := knee.lerp(cut,0.17+i*0.093)+Vector3(0.042*sin(i*2.1),0,side*0.011)
			rod(stain,stain+Vector3.BACK*side*0.005,0.071-i*0.004,WAX.darkened(0.39),0.075-i*0.004,true)
	glimmer(Vector3(0,0.84,0.34))

func cauldron():
	rotation.y = 0.7
	for i in 8:
		var foot := Vector3.BACK.rotated(Vector3.UP,TAU*i/8.0)
		rod(foot*0.51,foot*0.51+Vector3.UP*0.19,0.21,STONE,0.16)
		rod(foot*0.15,Vector3.UP*0.19+foot*0.31,0.083,WOOD)
		rod(foot*0.22,Vector3.UP*(0.39+0.09*sin(i))+foot*0.35,0.096,AMBER,0.002,true)
	rod(Vector3.UP*0.26,Vector3.UP*0.42,0.26,IRON,0.44)
	rod(Vector3.UP*0.42,Vector3.UP*0.75,0.44,SLATE,0.35)
	rod(Vector3.UP*0.74,Vector3.UP*0.81,0.4,BRASS)
	rod(Vector3.UP*0.805,Vector3.UP*0.819,0.325,MINT,0.325,true)
	for edge: int in [-1,1]:
		timber(Vector3(0.42*edge,0.67,0),Vector3(0.18,0.07,0.14),IRON)
		rod(Vector3(edge*0.32,0.26,0),Vector3(edge*0.24,0.41,0),0.045,IRON)
	rod(Vector3(0.14,0.81,0),Vector3(0.38,1.23,-0.05),0.035,WOOD)
	for i in 7:
		var bubble := Vector3.BACK.rotated(Vector3.UP,i*2.4)*0.19+Vector3.UP*0.82
		rod(bubble,bubble+Vector3.UP*(0.03+0.018*cos(i)),0.035,MINT.lightened(0.61),0.021,true)
	glimmer(Vector3.UP*1.02,MINT)

func fire(at: Vector3, factor: float, base: Color, tip: Color):
	var flame := SurfaceTool.new()
	flame.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		var offset := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/5.0)*0.154 if i < 5 else Vector3.ZERO
		for j in 6:
			flame.set_uv(Vector2.ZERO)
			flame.add_vertex(offset*1.24+Vector3.UP*(0.66 if i == 5 else 0.39+0.12*sin(i*1.61)))
			flame.set_uv(Vector2.ONE)
			for k in [j,j+1]:
				flame.add_vertex(offset+Vector3.RIGHT.rotated(Vector3.UP,TAU*k/6.0)*0.113)
	var part := MeshInstance3D.new()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://art/trakt/fire.gdshader")
	mat.set_shader_parameter("hot",base)
	mat.set_shader_parameter("tip",tip)
	part.mesh = flame.commit()
	part.position = at
	part.scale *= factor
	part.material_override = mat
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)

func candle():
	rod(Vector3.ZERO,Vector3.UP*0.095,0.27,SLATE,0.24)
	rod(Vector3.UP*0.095,Vector3.UP*0.15,0.22,BRASS)
	rod(Vector3.UP*0.15,Vector3.UP*0.46,0.19,WAX,0.177)
	rod(Vector3.UP*0.46,Vector3.UP*0.51,0.207,BRASS)
	rod(Vector3.UP*0.51,Vector3.UP*0.58,0.138,IVORY)
	rod(Vector3.UP*0.58,Vector3.UP*0.63,0.019,IRON)
	for i in 6:
		var edge := Vector3.BACK.rotated(Vector3.UP,TAU*i/6.0)*0.188
		rod(edge+Vector3.UP*0.14,edge+Vector3.UP*0.47,0.014,GOLD,0.014,true)
	if burning: fire(Vector3.UP*0.61,0.52,IVORY,AMBER)
	glimmer(Vector3(0,0.63,0.085),AMBER if burning else GOLD)

func seal():
	# A wrought screen on the south side, outside the gravedigger's chest reach.
	rotation.y = 1.23
	var back := Vector3.FORWARD*0.14
	timber(back+Vector3.UP*0.13,Vector3(1.7,0.26,0.52),SLATE)
	for i in range(-2,3):
		var foot := back+Vector3.RIGHT*i*0.225
		var point := foot+Vector3.UP*(2.18-absf(i)*0.14)
		rod(foot,point,0.038,IRON)
		rod(point,point+Vector3.UP*0.18,0.098,BRASS,0.003)
	for y in [0.51,1.48]:
		rod(Vector3(-0.69,y,-0.125),Vector3(0.69,y,-0.125),0.052,IRON)
	for side: int in [-1,1]:
		var post := back+Vector3.RIGHT*side*0.687
		for i in 6:
			timber(post+Vector3.UP*(i*0.27+0.35),Vector3(0.29,0.262,0.38),STONE.darkened(0.13*(i%2)))
		timber(post+Vector3.UP*1.86,Vector3(0.44,0.136,0.51),SLATE)
		rod(post+Vector3.UP*1.93,post+Vector3.UP*2.28,0.223,SLATE,0.002)
		var end := Vector3(side*0.11,0.9,0.035)
		timber(Vector3(side*0.08,1.16,0),Vector3(0.113,0.56,0.044),WINE,side*0.21)
		facet(WAX,end+Vector3.LEFT*0.079,end+Vector3.RIGHT*0.065,end+Vector3.DOWN*0.119)
	var at := Vector3(0,1.48,0.028)
	rod(at-Vector3.BACK*0.18,at,0.298,BRASS)
	rod(at,at+Vector3.BACK*0.072,0.27,WAX,0.236,true)
	for side: int in [-1,1]:
		var root := at+Vector3(side*0.126,0.11,0.084)
		rod(root,at+Vector3(side*0.061,-0.117,0.084),0.059,IVORY,0.004,true)
	glimmer(at+Vector3.BACK*0.099,COAL)

func warhorn():
	rotation.y = -1.96
	for side: int in [-1,1]:
		timber(Vector3(side*0.39,0.6,0),Vector3(0.115,1.2,0.115),WOOD)
		rod(Vector3(side*0.39,1.14,0),Vector3(side*0.39,1.39,0),0.088,IVORY,0.003)
		rod(Vector3(side*0.39,0.95,0),Vector3(side*0.39,1.09,0),0.078,WAX)
	timber(Vector3(0,0.55,0),Vector3(0.91,0.14,0.14),ASH)
	var tube := [Vector3(-0.49,1.19,0.17),Vector3(-0.3,1,0.17),Vector3(-0.034,0.93,0.17),
		Vector3(0.25,0.955,0.18),Vector3(0.47,1.06,0.23),Vector3(0.62,1.25,0.32)]
	for i in 5:
		var radius := 0.044+0.041*i
		rod(tube[i],tube[i+1],radius,IVORY,radius+0.049)
		rod(tube[i],tube[i].lerp(tube[i+1],0.27),radius+0.018,WAX if i == 2 else BRASS,radius+0.024)
	var rim := Vector3(0.65,1.29,0.34)
	rod(tube[5],rim,0.29,GOLD,0.29,true)
	rod(rim,rim+Vector3(0.009,0.012,0.006),0.224,IRON)
	glimmer(Vector3(0.14,1.1,0.34))

func pillar(at: Vector3, h: float):
	rod(at,at+Vector3.UP*0.21,0.347,SLATE,0.32)
	rod(at+Vector3.UP*0.21,at+Vector3.UP*h,0.26,STONE,0.224)
	for y in [0.23,h-0.09]:
		rod(at+Vector3.UP*y,at+Vector3.UP*(y+0.063),0.289,BRASS)

func brazier():
	rotation.y = -0.46
	pillar(Vector3.ZERO,0.82)
	rod(Vector3.UP*0.82,Vector3.UP*1.18,0.22,SLATE,0.48)
	rod(Vector3.UP*1.18,Vector3.UP*1.26,0.5,BRASS)
	rod(Vector3.UP*1.25,Vector3.UP*1.27,0.41,IRON)
	for i in 8:
		var edge := Vector3.BACK.rotated(Vector3.UP,TAU*i/8.0)
		var base := edge*0.199+Vector3.UP*1.27
		var knee := base+Vector3.UP*(0.104+0.059*sin(i*2.39))+edge*0.059
		rod(base,knee,0.07,ICE,0.066,true)
		rod(knee,knee+Vector3.UP*0.16+edge*0.043,0.066,ICE.lightened(0.49),0.002,true)
	if burning: fire(Vector3.UP*1.32,1.31,Color("#d2ffff"),Color("#297cff"))
	glimmer(Vector3(0,1.52,0.16),ICE)

func chain():
	for side: int in [-1,1]:
		var at := Vector3(1.13*side,0,0)
		pillar(at,1.32)
		rod(at+Vector3.UP*1.32,at+Vector3.UP*1.7,0.3,SLATE,0.005)
		for i in range(1 if side > 0 else 0,6):
			# Alternate the plane of adjacent links on a sagging span.
			var ring := Vector3(side*0.164*i,0.81+i*i*0.012,0)
			var horizontal := Vector3(side*0.127,0.018*i,0)
			var vertical := Vector3.UP.rotated(Vector3.RIGHT,0.42 if i%2 == 0 else -0.95)*0.078
			for j in 8:
				var a := TAU*j/8.0
				var b := TAU*(j+1)/8.0
				rod(ring+horizontal*cos(a)+vertical*sin(a),ring+horizontal*cos(b)+vertical*sin(b),0.028,IRON if i%2 == 0 else BRASS)
	var gem := Vector3(0,0.825,0.108)
	timber(gem,Vector3(0.37,0.37,0.126),BRASS,PI/4)
	for i in 4:
		var a := gem+Vector3.UP.rotated(Vector3.BACK,i*PI/2)*0.209+Vector3.BACK*0.07
		var b := gem+Vector3.UP.rotated(Vector3.BACK,(i+1)*PI/2)*0.209+Vector3.BACK*0.07
		glass.set_color(Color("#fd273f").darkened(i*0.14))
		for p in [a,b,gem+Vector3.BACK*0.183]: glass.add_vertex(p)
	glimmer(gem+Vector3.BACK*0.183,COAL)
