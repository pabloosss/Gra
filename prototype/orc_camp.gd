extends "res://camp_outpost.gd"

const Fire := preload("res://campfire.gd")
const IVORY := Color("#ebc88e")
const SCARLET := Color("#ad332a")

func _ready():
	# Match the same obstacles on a dedicated server, without generating the camp art.
	var walls := StaticBody3D.new()
	add_child(walls)
	var render := "--server" not in OS.get_cmdline_user_args()
	if render:
		for batch in [canvas,glass,shadows]:
			batch.begin(Mesh.PRIMITIVE_TRIANGLES)
			batch.set_smooth_group(-1)
	for side: float in [-1,1]:
		var doorway := Vector3(side*2.35,0,-1.88 if side < 0 else -2.44)
		var yaw := -side*0.49
		var tent := doorway + Vector3.FORWARD.rotated(Vector3.UP,yaw)*DEPTH*0.5
		obstacle(walls,tent,yaw,Vector3(W*1.86,H*0.75,DEPTH))
		var stakes := Vector3(side*3.05,0,3.17)
		obstacle(walls,stakes,-yaw,Vector3(2.42,1.08,0.42))
		if render:
			pavilion(doorway,yaw,SCARLET if side < 0 else Color("#67537b"))
			barricade(stakes,-yaw)
	var pole := Vector3(0,0,-4.78)
	obstacle(walls,pole,0.0,Vector3(0.24,3.5,0.24))
	if not render: return
	war_banner(pole)
	finish(canvas,false)
	finish(glass,true)
	finish(shadows,true)
	var fire := Fire.new()
	fire.scale = Vector3.ONE*1.48
	add_child(fire)

func obstacle(body: StaticBody3D, at: Vector3, yaw: float, size: Vector3):
	var box := BoxShape3D.new()
	box.size = size
	var collider := CollisionShape3D.new()
	collider.shape = box
	collider.position = at + Vector3.UP*size.y*0.5
	collider.rotation.y = yaw
	body.add_child(collider)

func barricade(at: Vector3, yaw: float):
	pose = Transform3D(Basis(Vector3.UP,yaw),at)
	contact(at,1.46,0.63)
	for i in 7:
		var foot := Vector3((i-3)*0.345,-0.05,0)
		var tip := foot + Vector3(0.012*(i-3),1.01+0.13*cos(i*2.1),0.17)
		rod(foot,tip,0.17,WOOD.darkened(0.07*(i%3)),0.154)
		rod(tip,tip+Vector3(0,0.34,0.06),0.155,SAND,0.005)
		rod(tip-Vector3(0,0.13,0.02),tip,0.163,SCARLET)
	for y in [0.26,0.72]:
		rod(Vector3(-1.28,y,0.28),Vector3(1.28,y,0.28),0.079,WOOD.darkened(0.4))

func war_banner(at: Vector3):
	pose = Transform3D(Basis.IDENTITY,at)
	rod(Vector3.ZERO,Vector3.UP*3.62,0.112,WOOD,0.069)
	rod(Vector3.UP*3.55,Vector3.UP*4.02,0.15,BRASS,0.004)
	rod(Vector3(-1,3.38,0),Vector3(1,3.38,0),0.067,IRON)
	# Twin ivory tusks also mark the camp from across the clearing.
	for side: float in [-1,1]:
		var edge := Vector3(side*0.82,3.36,0.09)
		var tail := Vector3(side*0.77,1.11,0.15)
		var notch := Vector3(0,1.65,0.2)
		panel(SCARLET.darkened(0.2),edge,tail,notch,Vector3(0,3.36,0.15))
		rod(edge,tail,0.021,BRASS)
		rod(tail,notch,0.025,BRASS)
		var tusk := Vector3(side*0.9,3.38,0)
		var bend := tusk+Vector3(side*0.29,0.32,0)
		rod(tusk,bend,0.149,IVORY,0.085)
		rod(bend,bend+Vector3(side*0.07,0.45,0),0.085,IVORY,0.004)
		facet(IVORY,Vector3(side*0.59,2.85,0.21),Vector3(side*0.16,2.53,0.22),Vector3(side*0.1,1.89,0.23))
		facet(BRASS,Vector3(0,3.18,0.21),Vector3(side*0.21,2.91,0.21),Vector3(0,2.64,0.22))
