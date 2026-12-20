extends Node3D

# Chest faces +Z. All parts are authored together in metres. Only the lid,
# its hinged hasp and the hoard move independently of the box.
const HINGE := Vector3(0,0.61,-0.40)
const CLASP := Vector3(0,0.702,0.441)
const OAK := 0
const SKULL := 1
const QUARTZ := 2
const RELIC := 3
static var sets := {}
var lid: MeshInstance3D
var lock: MeshInstance3D
var hoard: MeshInstance3D

func _init(style: int = OAK):
	if not sets.has(style): sets[style] = Smith.new().forge(style)
	var parts: Array = sets[style]
	mount(self,parts[0],Vector3.ZERO)
	lid = mount(self,parts[1],HINGE)
	lock = mount(lid,parts[2],CLASP-HINGE)
	hoard = mount(self,parts[3],Vector3(0,0.45,0))
	pose_open(-1)

func mount(parent: Node3D, mesh: Mesh, pivot: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = pivot
	part.visibility_range_end = 48.0
	parent.add_child(part)
	return part

# Absolute time from the server-confirmed interaction. Seeking directly to the
# resting pose when entering a loaded game must not replay the release.
func pose_open(seconds: float):
	var spring := smoothstep(0.055,0.18,seconds)
	var swing := smoothstep(0.26,0.72,seconds)
	var stop := smoothstep(0.72,0.87,seconds)
	var settle := smoothstep(0.87,1.08,seconds)
	lid.rotation.x = deg_to_rad(-110.0*swing + 8.0*stop - 2.0*settle)
	lock.rotation.x = deg_to_rad(-65.0*spring + 54.0*smoothstep(0.20,0.60,seconds)
		+ 39.0*smoothstep(0.60,0.79,seconds) - 13.0*smoothstep(0.79,1.04,seconds))
	var taken := smoothstep(0.90,1.43,seconds)
	hoard.position.y = 0.45-0.26*taken
	hoard.scale = Vector3.ONE*(1.0-0.96*taken)
	hoard.visible = taken < 1.0

class Smith:
	const IRON := Color("#392e35")
	const SHADE := Color("#241922")
	const BONE := Color("#ffe4ac")
	const COIN := Color("#ffb322")
	const X := Vector3.RIGHT
	const Y := Vector3.UP
	const Z := Vector3.BACK
	var st := SurfaceTool.new()
	var material := StandardMaterial3D.new()
	var origin := Vector3.ZERO
	var style: int
	var wood: Color
	var metal: Color
	var trim: Color
	var gem: Color

	func forge(index: int) -> Array:
		style = index
		wood = [Color("#ac5328"), Color("#8c2630"), Color("#105763"), Color("#ebe1b9")][style]
		metal = [Color("#75432e"), Color("#464356"), Color("#356087"), Color("#bd7020")][style]
		trim = [Color("#ffb85a"), Color("#cfb790"), Color("#96dbe2"), Color("#ffdf77")][style]
		gem = [Color("#ff9d12"), Color("#f52643"), Color("#25ffea"), Color("#ffb019")][style]
		material.vertex_color_use_as_albedo = true
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.roughness = 0.53
		var parts := []
		for part in [box,cover,hasp,treasure]:
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			st.set_smooth_group(-1)
			st.set_material(material)
			part.call()
			st.generate_normals()
			st.index()
			parts.append(st.commit())
			st.clear()
		return parts

	func face(a: Vector3, b: Vector3, c: Vector3, hue: Color):
		st.set_color(hue)
		st.add_vertex(a-origin)
		st.add_vertex(b-origin)
		st.add_vertex(c-origin)

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, hue: Color):
		face(a,b,c,hue)
		face(c,d,a,hue)

	func block(p: Vector3, size: Vector3, hue: Color, tilt := 0.0):
		var x := X.rotated(Z,tilt)*size.x*0.5
		var y := Y.rotated(Z,tilt)*size.y*0.5
		var z := Z*size.z*0.5
		quad(p-x-y+z,p-x+y+z,p+x+y+z,p+x-y+z,hue)
		quad(p-x-y-z,p-x-y+z,p+x-y+z,p+x-y-z,hue.darkened(0.26))
		quad(p+x+y-z,p+x-y-z,p+x-y+z,p+x+y+z,hue)
		quad(p-x+y-z,p-x+y+z,p-x-y+z,p-x-y-z,hue)
		quad(p+x-y-z,p+x+y-z,p-x+y-z,p-x-y-z,hue)
		quad(p-x+y+z,p-x+y-z,p+x+y-z,p+x+y+z,hue.lightened(0.10))

	func stud(p: Vector3, axis: Vector3, radius: float, hue: Color, taper := 0.75, sides := 6):
		var n := axis.normalized()
		var base := n.cross(Y if absf(n.y) < 0.9 else Z).normalized()*radius
		var a := base
		for i in sides:
			var b := base.rotated(n,TAU*(i+1)/sides)
			quad(p+a,p+a*taper+axis,p+b*taper+axis,p+b,hue)
			face(p+axis,p+axis+b*taper,p+axis+a*taper,hue.lightened(0.28))
			a = b

	# A hollow band leaves the inside and the lip visible from above.
	func rail(height: float, thickness: float, width: float, depth: float, hue: Color):
		for sign: float in [-1,1]:
			block(Vector3(0,height,(depth-0.04)*sign),Vector3(width*2,thickness,0.08),hue)
			block(Vector3((width-0.04)*sign,height,0),Vector3(0.08,thickness,depth*2-0.16),hue)

	func box():
		block(Y*0.15,Vector3(1.245,0.21,0.743),SHADE)
		rail(0.126,0.102,0.679,0.412,metal)
		rail(0.155,0.018,0.687,0.42,trim)
		rail(0.357,0.374,0.633,0.368,IRON)
		for i in 3:
			rail(0.229+i*0.121,0.113,0.645,0.38,wood.darkened(0.14*(i%2)))
		for side: float in [-1,1]:
			for depth: float in [-1,1]:
				var foot := Vector3(0.573*side,0,0.316*depth)
				block(foot+Y*0.05,Vector3(0.206,0.1,0.194),IRON)
				block(foot+Y*0.063,Vector3(0.22,0.032,0.21),trim)
				var brace := Vector3(0.53*side,0.355,0.361*depth)
				block(brace,Vector3(0.142,0.398,0.089),metal)
				block(brace+Z*depth*0.043,Vector3(0.08,0.39,0.018),IRON)
				for high: float in [-0.121,0.121]:
					stud(brace+Z*depth*0.05+Y*high,Z*depth*0.024,0.032,trim)
				block(foot+Y*0.355+X*side*0.07,Vector3(0.058,0.393,0.14),metal)
				if style == SKULL:
					var root := brace-X*side*0.155+Y*0.19
					stud(root,Vector3(side*0.042,-0.219,depth*0.037),0.055,BONE,0.055)
			if style != SKULL:
				var p := Vector3(0.312*side,0.357,0.387)
				block(p,Vector3(0.129,0.129,0.023),metal,PI/4)
				stud(p+Z*0.011,Z*0.032,0.067,trim,0.74,4)
				stud(p+Z*0.044,Z*0.018,0.04,gem,0.16,4)
			var grip := Vector3(0.667*side,0.313,0)
			for end: float in [-1,1]:
				stud(grip+Y*0.087+Z*end*0.106-X*side*0.03,X*side*0.065,0.056,metal)
				block(grip+Z*end*0.106+Y*0.026,Vector3(0.042,0.13,0.044),trim)
			block(grip-Y*0.04,Vector3(0.055,0.052,0.25),metal)
			var pin := Vector3(0.51*side,0.61,-0.4)
			stud(pin-X*0.105,X*0.21,0.048,metal,1.0)
		rail(0.563,0.060,0.677,0.413,metal)
		rail(0.59,0.014,0.684,0.421,trim)
		rail(0.604,0.016,0.646,0.381,IRON)
		for i in 7:
			stud(Vector3(sin(4.0*i)*0.46,0.256,cos(1.37*i)*0.196),Y*0.016,0.048,COIN,0.96,9)

	func band(a: Vector3, b: Vector3, top_a: Vector3, top_b: Vector3, width: float, hue: Color):
		var x := X*width
		quad(top_a-x,top_a+x,top_b+x,top_b-x,hue)
		quad(a-x,b-x,top_b-x,top_a-x,hue)
		quad(a+x,b+x,top_b+x,top_a+x,hue)

	func cover():
		origin = HINGE
		rail(0.655,0.060,0.677,0.414,metal)
		rail(0.627,0.014,0.684,0.421,trim)
		block(Y*0.68,Vector3(1.217,0.09,0.713),wood.darkened(0.57))
		var roof := [Vector2(0.383,0.68),Vector2(0.324,0.81),Vector2(0.181,0.912),Vector2(0,0.94)]
		match style:
			SKULL: roof = [Vector2(0.383,0.68),Vector2(0.355,0.816),Vector2(0.235,0.894),Vector2(0,0.90)]
			QUARTZ: roof = [Vector2(0.383,0.68),Vector2(0.236,0.865),Vector2(0,0.865)]
			RELIC: roof = [Vector2(0.383,0.68),Vector2(0.314,0.768),Vector2(0,0.969)]
		for depth: float in [-1,1]:
			for i in roof.size()-1:
				var a := Vector3(0,roof[i].y,roof[i].x*depth)
				var b := Vector3(0,roof[i+1].y,roof[i+1].x*depth)
				var normal := X.cross(b-a).normalized()*depth
				var end := X*0.642
				quad(a-end,b-end,b+end,a+end,wood.darkened(i%2*0.18))
				var line := a+normal*0.003
				var next := line+(b-a)*0.064
				quad(line-end,next-end,next+end,line+end,IRON)
				if style == OAK:
					for k in 4:
						var grain := line+(b-a)*(0.26+0.192*k)
						grain += X*(sin(4.0*i+k)*0.236-0.108)
						face(grain,grain+X*(0.183+0.061*k),grain+(b-a)*0.046,wood.darkened(0.32))
				for side: float in [-1,1]:
					var cap := end*side
					face(a+cap,b+cap,Y*0.675+cap,wood.darkened(0.29))
					# Continuous bent hoops with a raised double border over the planks.
					var p := a+X*side*0.53
					var q := b+X*side*0.53
					var u := (a-Y*0.59).normalized()
					var v := (b-Y*0.59).normalized()
					band(p,q,p+u*0.026,q+v*0.026,0.074,trim)
					band(p+u*0.025,q+v*0.025,p+u*0.032,q+v*0.032,0.052,metal)
					stud((p+q)*0.5+(u+v)*0.016,normal*0.018,0.03,trim)
					if style == SKULL and i == 1:
						stud((p+q)*0.5,Vector3(side*0.07,0.147,depth*0.088),0.074,BONE,0.045)
			for side: float in [-1,1]:
				if style == QUARTZ:
					var crystal := Vector3(0.265*side,0.85,0.084*depth)
					var axis := Vector3(side*0.061,0.115,depth*0.03)
					stud(crystal,axis,0.071,gem.darkened(0.31),0.81)
					stud(crystal+axis,axis*0.55,0.058,gem,0.05)
				if style == RELIC:
					var foot := Vector3(side*0.309,0.718,depth*0.356)
					stud(foot,Vector3(-side*0.112,0.248,-depth*0.36),0.025,trim,1.0)
		var crown := Y*float(roof.back().y)
		stud(crown-Y*0.094,Y*0.113,0.184,metal,0.87,8)
		stud(crown+Y*0.019,Y*0.015,0.142,trim,0.96,8)
		stud(crown+Y*0.034,Y*0.014,0.108,IRON,0.96,4)
		stud(crown+Y*0.048,Y*0.042,0.085,gem,0.31,4)
		for side: float in [-1,1]:
			stud(crown+X*side*0.111,X*side*0.265,0.046,trim,0.026,4)
			var axle := Vector3(0.64*side,0.769,0)
			stud(axle,X*side*0.03,0.089,metal,0.88,8)
			stud(axle+X*side*0.03,X*side*0.019,0.058,trim,0.27,4)
		# The inner lining and gilded medallion are exposed when the lid swings up.
		rail(0.635,0.022,0.577,0.299,metal)
		rail(0.627,0.01,0.552,0.272,trim)
		for side: float in [-1,1]:
			block(Vector3(0.26*side,0.616,0),Vector3(0.406,0.017,0.033),trim)
			stud(Vector3(0.37*side,0.615,0),-Y*0.022,0.075,trim,0.67,4)
		stud(Y*0.632,-Y*0.017,0.178,trim,0.85,8)
		stud(Y*0.612,-Y*0.017,0.127,IRON,0.9,8)
		stud(Y*0.595,-Y*0.039,0.104,gem,0.36,4)
		block(Vector3(0,0.688,0.399),Vector3(0.184,0.126,0.06),metal)
		stud(CLASP-X*0.117,X*0.234,0.037,trim,1.0)

	func hasp():
		origin = CLASP
		var p := Vector3(0,0.514,0.447)
		block(p+Y*0.123,Vector3(0.124,0.131,0.034),metal)
		stud(p-Z*0.028,Z*0.054,0.164,IRON,0.89,8)
		stud(p+Z*0.026,Z*0.027,0.133,trim,0.85,8)
		if style == SKULL:
			block(p-Y*0.092+Z*0.06,Vector3(0.13,0.083,0.04),BONE)
			for i in 4:
				block(p+Vector3((i-1.5)*0.032,-0.129,0.068),Vector3(0.026,0.048,0.049),BONE)
			for side: float in [-1,1]:
				var eye := p+Vector3(0.049*side,0.008,0.059)
				block(eye,Vector3(0.074,0.058,0.021),SHADE,0.33*side)
				stud(eye+Z*0.011,Z*0.023,0.024,gem,0.34,4)
			stud(p-Y*0.052+Z*0.074,Z*0.015,0.022,SHADE,0.8,3)
		else:
			stud(p+Z*0.053,Z*0.014,0.096,IRON,0.99,4)
			stud(p+Z*0.067,Z*0.031,0.078,gem,0.31,4)
			if style == RELIC:
				for i in 8:
					var beam := X.rotated(Z,i*TAU/8)
					stud(p+beam*0.118,beam*0.103,0.035,trim,0.032,4)

	func treasure():
		origin = Y*0.45
		block(Y*0.411,Vector3(1.083,0.112,0.565),COIN.darkened(0.41))
		for i in 37:
			var r := sqrt(i/37.0)
			var p := Vector3(0.493*r*sin(i*2.4),0.463,0.242*r*cos(i*2.4))
			var height := 0.026+0.091*(1-r*r)
			var axis := Vector3(sin(i)*0.015,height,cos(i)*0.013)
			stud(p,axis,0.069,COIN.darkened(0.13*(i%3)),0.96,8)
			stud(p+axis,Y*0.009,0.042,COIN,0.95,8)
		for i in 5:
			var p := Vector3(0.192*(i-2),0.539-absf(i-2)*0.018,sin(i*3.93+1.57)*0.137)
			stud(p,Y*0.063,0.076,gem if i%2 else Color("#5ce5ff"),0.54,5)
