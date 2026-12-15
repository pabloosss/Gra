extends Node3D

# Static camp details are batched by finish, including the ropes and pennants.
const WOOD := Color("#69452e")
const TWINE := Color("#bc925c")
const IRON := Color("#342832")
const BRASS := Color("#c68d45")
const WINE := Color("#953d3b")
const SAND := Color("#bd905e")
const H := 2.19
const W := 1.37
const DEPTH := 2.1

var canvas := SurfaceTool.new()
var glass := SurfaceTool.new()
var shadows := SurfaceTool.new()
var pose := Transform3D.IDENTITY

func _ready():
	for batch in [canvas,glass,shadows]:
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
		batch.set_smooth_group(-1)
	pavilion(Vector3(-2.31,0,-1.92),0.60,WINE)
	pavilion(Vector3(2.40,0,-2.01),-0.64,SAND)
	standard()
	finish(canvas,false)
	finish(glass,true)
	supply(preload("res://art/props/barrel.glb"),Vector3(-3.73,0,-1.32),0.35,0.93)
	supply(preload("res://art/props/bag.glb"),Vector3(-3.19,0,-0.97),-0.52,0.69)
	supply(preload("res://art/props/chest_wood.glb"),Vector3(-1.64,0.017,-1.26),-0.31,0.75)
	supply(preload("res://art/props/barrel.glb"),Vector3(3.67,0,-1.34),-0.11,0.80)
	supply(preload("res://art/props/farmcrate_apple.glb"),Vector3(3.66,0.73,-1.34),-0.42,0.89)
	supply(preload("res://art/props/farmcrate_empty.glb"),Vector3(1.82,0,-1.22),-0.53,0.97)
	supply(preload("res://art/props/bag.glb"),Vector3(2.40,0,-1.22),0.24,0.84)
	finish(shadows,true)

func supply(scene: PackedScene, at: Vector3, yaw: float, factor: float):
	var prop := scene.instantiate() as Node3D
	prop.position = at
	prop.rotation.y = yaw
	prop.scale *= factor
	add_child(prop)
	if at.y < 0.1: contact(at,0.84*factor,0.69*factor)

# Soft contact shadows in one transparent pass, without shadow maps on the lamps.
func contact(at: Vector3, width: float, depth: float):
	var center := Vector3(at.x,0.006,at.z)
	var edge := Vector3(width,0,depth)
	for i in 16:
		shadows.set_color(Color(0.045,0.026,0.045,0.94))
		shadows.add_vertex(center)
		shadows.set_color(Color(0.045,0.026,0.045,0))
		shadows.add_vertex(center + Vector3.RIGHT.rotated(Vector3.UP,TAU*i/16.0)*edge)
		shadows.add_vertex(center + Vector3.RIGHT.rotated(Vector3.UP,TAU*(i+1)/16.0)*edge)

func finish(surface: SurfaceTool, lit: bool):
	surface.generate_normals()
	var skin := StandardMaterial3D.new()
	skin.vertex_color_use_as_albedo = true
	skin.roughness = 1.0
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	if surface == shadows: skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if lit: skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var batch := MeshInstance3D.new()
	batch.mesh = surface.commit()
	batch.material_override = skin
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)
	surface.clear()

func facet(tint: Color, a: Vector3, b: Vector3, c: Vector3):
	canvas.set_color(tint)
	for point in [a,b,c]: canvas.add_vertex(pose * point)

func panel(tint: Color, a: Vector3, b: Vector3, c: Vector3, d: Vector3):
	facet(tint,a,b,c)
	facet(tint,a,c,d)

# Six-sided dowels also form the lantern hoops and tapered hoods.
func rod(a: Vector3, b: Vector3, radius: float, tint: Color, top := -1.0, luminous := false):
	var edge := radius if top < 0 else top
	var batch := glass if luminous else canvas
	var axis := (b-a).normalized()
	var start := axis.cross(Vector3.RIGHT if absf(axis.x) < 0.9 else Vector3.UP).normalized()
	batch.set_color(tint)
	for i in 6:
		var r := start.rotated(axis,TAU*i/6.0)
		var s := start.rotated(axis,TAU*(i+1)/6.0)
		var p := a + r*radius
		var q := a + s*radius
		var u := b + r*edge
		var v := b + s*edge
		for point in [p,u,v,v,q,p,a,p,q,b,v,u]: batch.add_vertex(pose * point)

func pavilion(at: Vector3, yaw: float, cloth: Color):
	pose = Transform3D(Basis(Vector3.UP,yaw),at)
	contact(pose * Vector3(0,0,-0.41),2.02,1.66)
	var peak := Vector3(0,H,0)
	var foot := Vector3(0,0,0.07)
	rod(foot,peak+Vector3(0,0.36,0.07),0.045,WOOD)
	rod(peak+Vector3.FORWARD*(DEPTH+0.07),peak+Vector3.BACK*0.16,0.047,WOOD)
	rod(peak+Vector3(0,0.02,0.07),peak+Vector3(0,0.12,0.07),0.052,TWINE)
	var point := peak+Vector3(0,0.36,0.07)
	facet(WINE if cloth == SAND else BRASS,point,point+Vector3(0,-0.22,0),point+Vector3(0.52,-0.075,0.06))
	# Closed back and shadowed interior keep the clearing from showing through.
	facet(IRON,peak+Vector3.FORWARD*DEPTH,Vector3(-W,0,-DEPTH),Vector3(W,0,-DEPTH))
	facet(Color("#211b21"),peak+Vector3.FORWARD*0.35,Vector3(-W,0,-0.35),Vector3(W,0,-0.35))
	for sign_x: float in [-1,1]:
		var base := Vector3(sign_x*W,0,0)
		# Alternating ridges in the cloth sag towards the middle of the ridgepole.
		for i in 6:
			var z1 := Vector3.FORWARD*DEPTH*i/6.0
			var z2 := Vector3.FORWARD*DEPTH*(i+1)/6.0
			var a := peak+z1-Vector3.UP*sin(i*PI/6)*0.084
			var b := peak+z2-Vector3.UP*sin((i+1)*PI/6)*0.084
			var crease := Vector3(sign_x*0.084,0.02,0)
			var mid_a := a.lerp(base+z1,0.57)-crease*(i%2)
			var mid_b := b.lerp(base+z2,0.57)-crease*((i+1)%2)
			panel(cloth,a,b,mid_b,mid_a)
			panel(cloth.darkened(0.18),mid_a,mid_b,base+z2,base+z1)
		# Gathered doorway with the flap tied back to the side of the tent.
		var knot := Vector3(sign_x*0.73,0.67,0.10)
		var rim := Vector3(sign_x*0.58,0.035,0.10)
		var inset := Vector3(sign_x*0.74,0,0.24)
		var fold := Vector3(sign_x*0.395,1.44,0.082)
		facet(cloth.darkened(0.23),peak,base,fold)
		facet(cloth.lightened(0.08),fold,knot,peak)
		facet(cloth.darkened(0.10),fold,base,knot)
		facet(cloth.darkened(0.27),knot,base,inset)
		facet(cloth,knot,inset,rim)
		rod(knot+Vector3(-sign_x*0.07,-0.04,0.02),knot+Vector3(sign_x*0.14,0.025,-0.04),0.033,TWINE)
		rod(peak+Vector3.BACK*0.04,base,0.027,BRASS)
		rod(peak+Vector3.BACK*0.015,knot,0.014,TWINE)
		var peg := Vector3(sign_x*1.78,0,0.25)
		var tie := peg+Vector3(sign_x*0.06,0.20,0)
		rod(peg,tie+Vector3.UP*0.08,0.033,WOOD)
		rod(peak+Vector3.UP*0.06,tie,0.011,TWINE)
	lantern()

func lantern():
	var hook := Vector3(0,1.90,0.40)
	rod(Vector3(0,1.90,0.04),hook,0.027,WOOD)
	rod(hook,hook-Vector3.UP*0.14,0.012,IRON)
	var lamp := hook-Vector3.UP*0.29
	rod(lamp+Vector3.UP*0.10,lamp+Vector3.UP*0.18,0.14,IRON,0.042)
	rod(lamp-Vector3.UP*0.125,lamp-Vector3.UP*0.10,0.115,BRASS)
	rod(lamp-Vector3.UP*0.10,lamp+Vector3.UP*0.10,0.093,Color("#ffd38b"),0.093,true)
	for i in 6:
		var bar := lamp+Vector3.BACK.rotated(Vector3.UP,TAU*i/6)*0.096
		rod(bar-Vector3.UP*0.1,bar+Vector3.UP*0.1,0.011,IRON)
	var glow := OmniLight3D.new()
	glow.position = pose * lamp
	glow.omni_range = 1.7
	glow.light_color = Color("#ff9438")
	glow.light_energy = 0.56
	add_child(glow)

func standard():
	pose = Transform3D(Basis(Vector3.UP,0.12),Vector3(0.08,0,-4.1))
	contact(pose.origin,0.45,0.38)
	rod(Vector3.ZERO,Vector3.UP*2.39,0.046,WOOD)
	rod(Vector3.UP*2.36,Vector3.UP*2.62,0.09,BRASS,0.004)
	rod(Vector3(-0.54,2.25,0),Vector3(0.54,2.25,0),0.037,WOOD)
	for sign_x: float in [-1,1]:
		var end := Vector3(sign_x*0.425,2.23,0.05)
		var tail := Vector3(sign_x*0.386,1.03,0.095)
		var tip := Vector3(0,0.79,0.133)
		panel(WINE.darkened(0.28),Vector3(0,2.23,0.08),end,tail,tip)
		rod(end,tail,0.017,BRASS)
		rod(tail,tip,0.02,BRASS)
		var corner := Vector3(0.222*sign_x,1.63,0.135)
		rod(Vector3(0,1.96,0.135),corner,0.025,BRASS)
		rod(corner,Vector3(0,1.30,0.135),0.025,BRASS)
	rod(Vector3(0,1.10,0.135),Vector3(0,2.09,0.135),0.018,BRASS)
