extends "res://pilgrim_trail.gd"

const Roads := preload("res://backroads.gd")
const BONE := Color("#e8cca2")
const WHEAT := Color("#eab850")
const PAINT := Color("#c52d1e")

# The local positive Z axis faces the trail. Keep the same obstacle when the
# client hides the surface, and when a dedicated server skips the artwork.
func _init(site: String):
	name = site
	var at: Vector2 = Roads.CAMPS[site][0]
	position = Vector3(at.x,0,at.y)
	match site:
		"west": footprint(1.34,Vector3(2.42,1.31,1.8))
		"graves": footprint(1.53,Vector3(2.35,3.01,1.88))
		"east": footprint(-1.91,Vector3(1.49,3.09,1.04))

func footprint(yaw: float, size: Vector3):
	rotation.y = yaw
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	shape.position.y = size.y*0.5
	wall.add_child(shape)
	add_child(wall)

func _ready():
	if "--server" in OS.get_cmdline_user_args(): return
	for batch in [canvas,glass,shadows]:
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
		batch.set_smooth_group(-1)
	match name:
		&"west": cart()
		&"graves": ossuary()
		&"east": totem()
	finish(canvas,false)
	finish(glass,true)
	finish(shadows,true)
	for node in get_children():
		if node is MeshInstance3D: node.visibility_range_end = 63

func wheel(hub: Vector3, broken: bool):
	for i in 12:
		if broken and i in [3,4,5,6,7,8]: continue
		var r := Vector3.UP.rotated(Vector3.BACK,TAU*i/12)
		var s := Vector3.UP.rotated(Vector3.BACK,TAU*(i+1)/12)
		rod(hub,hub+r*0.44,0.034,WOOD.lightened(0.13))
		rod(hub+r*0.465,hub+s*0.465,0.071,WOOD)
		rod(hub+r*0.52,hub+s*0.52,0.039,IRON)
	rod(hub-Vector3.BACK*0.11,hub+Vector3.BACK*0.11,0.137,WOOD)
	rod(hub-Vector3.BACK*0.13,hub+Vector3.BACK*0.13,0.095,BRASS,0.095)

func sack(at: Vector3, tilt: float, cloth: Color):
	var axis := Vector3.UP.rotated(Vector3.BACK,tilt)
	rod(at,at+axis*0.32,0.24,cloth,0.33)
	rod(at+axis*0.32,at+axis*0.77,0.33,cloth,0.095)
	rod(at+axis*0.76,at+axis*0.89,0.092,cloth,0.16)
	rod(at+axis*0.71,at+axis*0.79,0.12,WOOD)

func cart():
	contact(Vector3.ZERO,2.1,1.6)
	# The broken front axle has pitched the load out through the missing rail.
	pose = Transform3D(Basis(Vector3.BACK,-0.23),Vector3(0,0.58,0))
	for x: float in [-0.74,0.74]:
		rod(Vector3(x,-0.21,-0.86),Vector3(x,-0.21,0.86),0.083,IRON)
		for side: int in [-1,1]:
			wheel(Vector3(x,-0.21,side*0.82),x > 0)
			timber(Vector3(x*1.35,0.26,side*0.62),Vector3(0.12,0.91,0.11),WOOD)
		timber(Vector3(x*1.31,0.3,0),Vector3(0.09,0.59,1.29),WOOD.lightened(0.09))
		timber(Vector3(x*1.31,0.62,0),Vector3(0.13,0.064,1.34),IRON)
	timber(Vector3.ZERO,Vector3(2.2,0.14,1.38),WOOD)
	for i in 3:
		timber(Vector3(0,0.155+i*0.18,-0.61),Vector3(2.14,0.167,0.092),WOOD.lightened(0.06*i))
		timber(Vector3(-0.61,0.155+i*0.18,0.61),Vector3(0.89,0.167,0.092),WOOD.lightened(0.1*i))
	sack(Vector3(-0.03,0.07,-0.22),-0.18,SAND)
	sack(Vector3(0.61,0.07,-0.22),0.06,LINEN)
	# The folds in the torn awning match the linen and red sails of the mill.
	for x in [-0.98,-0.17]:
		for side: int in [-1,1]:
			rod(Vector3(x,0,side*0.6),Vector3(x,1.22,side*0.66),0.05,WOOD)
			rod(Vector3(x,1.22,side*0.66),Vector3(x,1.48,0),0.047,WOOD)
	for i in 5:
		var x := -1.08+0.2*i
		var tint := WINE if i%2 == 0 else LINEN
		var step := Vector3.RIGHT*0.2
		for side: int in [-1,1]:
			var peak := Vector3(x,1.52,0)
			var rim := Vector3(x,1.23,side*0.76)
			panel(tint,peak,rim,rim+step,peak+step)
			facet(tint,rim,rim+step,rim+Vector3(0.09,-0.19-i%3*0.045,0.04*side))
	pose = Transform3D.IDENTITY
	rod(Vector3(-0.72,1.98,0.64),Vector3(-0.79,2.1,0.76),0.033,IRON)
	beacon(Vector3(-0.79,1.65,0.76),AMBER)
	glow(Vector3(-0.6,1.6,1.02),AMBER,3.6,2.0)
	sack(Vector3(0.35,0.31,1.21),-1.72,BONE)
	rod(Vector3(1.14,0.01,1.22),Vector3(1.14,0.13,1.22),0.48,WHEAT,0.13)
	for i in 32:
		var grain := Vector3(1.14,0.018,1.22)+Vector3.BACK.rotated(Vector3.UP,i*2.4)*(0.31+i*0.014)
		rod(grain,grain+Vector3(0.056,0,0.016),0.018,WHEAT)

func skull(at: Vector3, scale_factor: float):
	var before := pose
	pose = pose * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*scale_factor),at)
	rod(Vector3.DOWN*0.16,Vector3.UP*0.11,0.19,BONE,0.25)
	rod(Vector3.UP*0.11,Vector3.UP*0.23,0.25,BONE,0.13)
	timber(Vector3(0,-0.18,0.095),Vector3(0.235,0.11,0.17),BONE)
	timber(Vector3(0,-0.19,0.184),Vector3(0.193,0.081,0.017),IRON)
	for i in 5: timber(Vector3((i-2)*0.041,-0.18,0.195),Vector3(0.034,0.07,0.021),BONE)
	for side: int in [-1,1]:
		var eye := Vector3(side*0.1,0,0.21)
		var inner := eye+Vector3(-side*0.07,0.024,0)
		var corner := eye+Vector3(side*0.08,0.103,-0.043)
		var cheek := eye+Vector3(side*0.045,-0.051,-0.018)
		var low := eye+Vector3(-side*0.042,-0.07,0)
		panel(IRON,inner,corner,cheek,low)
		facet(BONE,inner,corner,eye+Vector3(0,0.141,-0.026))
	facet(IRON,Vector3(-0.035,-0.14,0.203),Vector3(0.035,-0.14,0.203),Vector3(0,-0.062,0.226))
	pose = before

func ossuary():
	contact(Vector3.ZERO,2.3,1.85)
	timber(Vector3(0,0.14,0),Vector3(2.49,0.28,1.98),SLATE)
	timber(Vector3(0,0.37,0),Vector3(2.3,0.18,1.75),STONE)
	timber(Vector3(0,1.25,-0.42),Vector3(2.06,1.74,0.75),ASH)
	timber(Vector3(0,1.25,0),Vector3(1.72,1.74,0.12),Color("#14111c"))
	for side: int in [-1,1]:
		for i in 6:
			timber(Vector3(0.94*side,0.6+i*0.29,-0.02),Vector3(0.38,0.281,1.52),STONE.darkened(0.1*(i%3)))
		timber(Vector3(0.94*side,2.14,-0.02),Vector3(0.52,0.19,1.66),SLATE)
		# Steep slate gable over an iron-grilled pointed arch.
		timber(Vector3(0.62*side,2.7,0),Vector3(1.82,0.23,1.94),SLATE,-0.76*side)
		timber(Vector3(0.62*side,2.7,0.94),Vector3(1.84,0.11,0.12),STONE,-0.76*side)
		timber(Vector3(0.94*side,2.33,0.72),Vector3(0.22,0.42,0.22),STONE)
		rod(Vector3(0.94*side,2.53,0.72),Vector3(0.94*side,3.11,0.72),0.2,SLATE,0.01)
		for i in 4:
			var start := Vector3(side*(0.78-i*0.195),1.85+sqrt(i/4.0),0.65)
			var end := Vector3(side*(0.78-(i+1)*0.195),1.85+sqrt((i+1)/4.0),0.65)
			rod(start,end,0.119,STONE.lightened(0.09*(i%2)))
		for i in 3:
			var wax := Vector3(side*(0.71-i*0.138),0.46,0.79)
			var wick := wax+Vector3.UP*(0.26+sin(i*4.0+side)*0.115)
			rod(wax,wick,0.057,LINEN)
			rod(wick,wick+Vector3.UP*0.13,0.044,AMBER.lightened(0.7),0.005,true)
	for z in [-0.79,0.0]:
		facet(ASH,Vector3(-1.05,2.08,z),Vector3(0,3.24,z),Vector3(1.05,2.08,z))
	for i in range(-3,4):
		var head := Vector3(i*0.225,2.8-absf(i)*0.22,0.52)
		rod(Vector3(i*0.225,0.45,0.52),head,0.028,IRON)
		rod(Vector3(i*0.225,1.49,0.13),head-Vector3(0,0.21,0.39),0.099,MINT.darkened(0.42),0.047,true)
	for i in 3:
		for j in 4-i: skull(Vector3((j-1.5+i*0.5)*0.33,0.64+i*0.29,0.3),0.72)
	for y in [0.96,1.48,2.03]:
		rod(Vector3(-0.85,y,0.55),Vector3(0.85,y,0.55),0.04,IRON)
	skull(Vector3(0,2.81,0.85),1.05)
	timber(Vector3(0,3.59,0),Vector3(0.12,0.95,0.12),IRON)
	timber(Vector3(0,3.78,0),Vector3(0.6,0.12,0.13),IRON)
	glow(Vector3(0,0.95,1.18),AMBER,3.5,1.91)

func totem():
	contact(Vector3.ZERO,1.98,1.34)
	rod(Vector3.ZERO,Vector3.UP*3.86,0.24,WOOD,0.125)
	rod(Vector3(-1.04,2.57,0),Vector3(1.04,2.57,0),0.1,WOOD)
	for side: int in [-1,1]:
		var tip := Vector3(side*1.25,2.88,-0.22)
		var spear := Vector3(-side*0.62,0,-0.16)
		var axis := spear.direction_to(tip)
		rod(spear,tip,0.059,WOOD)
		rod(tip-axis*0.27,tip,0.075,PAINT)
		rod(tip,tip+axis*0.59,0.156,STONE.lightened(0.4),0.005)
		var knot := Vector3(side*0.97,2.59,0.03)
		var trophy := Vector3(side*0.97,1.73+side*0.22,0.06)
		rod(knot,trophy,0.032,TWINE)
		skull(trophy,0.82)
		var corner := Vector3(side*0.74,2.55,0.12)
		var tail := Vector3(side*0.58,0.79+side*0.16,0.21)
		var middle := Vector3(0,1.13,0.35)
		panel(WINE,Vector3(0,2.55,0.3),corner,tail,middle)
		rod(corner,tail,0.025,BRASS)
		rod(tail,middle,0.02,BRASS)
		# Paint the sign of the splintered tusk down the hanging hide.
		facet(BONE,Vector3(side*0.57,2.23,0.29),Vector3(side*0.29,1.97,0.39),Vector3(side*0.22,1.38,0.4))
		# Broad curved horns make the trophy legible from the village.
		var root := Vector3(side*0.33,3.28,0.29)
		var bend := root+Vector3(side*0.46,0.04,-0.08)
		var hook := bend+Vector3(side*0.31,0.43,0)
		rod(root,bend,0.219,BONE,0.18)
		rod(bend,hook,0.18,BONE,0.104)
		rod(hook,hook+Vector3(-side*0.09,0.62,0),0.104,BONE,0.004)
		rod(root,bend.lerp(root,0.56),0.228,BRASS,0.213)
	skull(Vector3(0,3.17,0.33),2.52)
	for side: int in [-1,1]:
		var eye := Vector3(side*0.24,3.15,0.875)
		rod(eye,eye+Vector3(side*0.091,0.045,-0.012),0.036,COAL.lightened(0.3),0.029,true)
		var fang := Vector3(side*0.29,2.72,0.76)
		rod(fang,fang+Vector3(side*0.08,-0.54,0.08),0.11,BONE,0.009)
	facet(PAINT,Vector3(-0.119,3.44,0.977),Vector3(0.119,3.44,0.977),Vector3(0,3.17,0.923))
	glow(Vector3(0,2.14,1.03),COAL,4.3,1.19)
