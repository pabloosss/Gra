extends RefCounted

const Gloves := preload("res://gloves.gd")
const FIST_CUFF := Vector3(0.026,-0.016,0.043)
const CAST_FRAME := Transform3D(Basis(Vector3(0,-1,0), Vector3(1,0,0),Vector3.BACK),Vector3(0,0.026,0))
const PALM_CUFF := CAST_FRAME * FIST_CUFF
const NOCK := Vector3(0,0.023,-0.047)

var cache := {}
var hands := {}
var sleeves := {}
var poses := {}
var opened: MeshInstance3D

func attach(parent: Node3D, casting: bool, mirror := false):
	var part := MeshInstance3D.new()
	part.name = "Hand"
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if casting:
		part.transform = CAST_FRAME
		opened = part
	if mirror: part.scale.x = -1.0
	parent.add_child(part)
	hands[parent] = part
	poses[parent] = Vector2(0.5 if casting else 0.0,0.0)
	var arm := MeshInstance3D.new()
	arm.name = "Sleeve"
	arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(arm)
	sleeves[parent] = arm
	fit_sleeve(parent,casting,mirror)

func fit_sleeve(parent: Node3D, casting := false, mirror := false):
	var wrist := PALM_CUFF if casting else FIST_CUFF
	if mirror: wrist.x *= -1
	var elbow := Vector3(-0.27 if mirror else 0.27,-0.43,-0.14)
	var axis := (parent.transform * wrist - elbow).normalized()
	var frame := parent.basis.inverse() * Basis(Quaternion(Vector3.UP,axis))
	var arm: MeshInstance3D = sleeves[parent]
	arm.transform = Transform3D(frame,wrist)

# Three joint positions per digit are baked at load time. Passing through
# the half-open pose keeps the fingers from folding through the palm.
func pose(parent: Node3D, openness: float, pinch := 0.0):
	var target := Vector2(openness,pinch).clamp(Vector2.ZERO,Vector2.ONE)
	if poses[parent] == target: return
	poses[parent] = target
	var hand: MeshInstance3D = hands[parent]
	if hand.mesh: _bend(hand,target)

func _bend(hand: MeshInstance3D, target: Vector2):
	var amount := target.x * 2.0
	hand.set_blend_shape_value(0,(1.0-absf(1.0-amount)) * (1.0-target.y))
	hand.set_blend_shape_value(1,maxf(0.0,amount-1.0) * (1.0-target.y))
	hand.set_blend_shape_value(2,target.y)

func prepare(id: String):
	if (id.is_empty() or id in Gloves.ITEMS) and not cache.has(id):
		cache[id] = Shape.new().make(id)

func dress(id: String):
	if hands.is_empty(): return
	if id not in Gloves.ITEMS: id = ""
	prepare(id)
	for parent: Node3D in hands:
		var hand: MeshInstance3D = hands[parent]
		hand.mesh = cache[id][1 if hand == opened else 0]
		_bend(hand,poses[parent])
		sleeves[parent].mesh = cache[id][2]

# Grasp axis is +Y. Units below are millimetres. Every pose uses the
# same cross sections at the knuckles, creases, nail beds and fingertips.
class Shape:
	enum { GRIP, CUP, SPREAD, NOCK }
	var tool: SurfaceTool
	var leather: Color
	var trim: Color
	var cloth: Color
	var mage: bool
	var bare: bool
	var material := StandardMaterial3D.new()

	func make(id: String) -> Array:
		mage = id == "mage_gloves"
		bare = id.is_empty()
		leather = Color("#c48664") if bare else (Color("#553480") if mage else Color("#924f30"))
		trim = Color("#f5bf60") if mage else Color("#d99b50")
		cloth = leather.darkened(0.42)
		material.vertex_color_use_as_albedo = true
		material.vertex_color_is_srgb = true
		material.roughness = 0.80
		material.emission_enabled = true
		material.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		material.emission = Color.WHITE
		material.emission_energy_multiplier = 0.32
		var mesh := ArrayMesh.new()
		mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
		var base := sculpt(GRIP)
		var targets: Array[Array] = []
		for shape in [CUP,SPREAD,NOCK]:
			mesh.add_blend_shape(["Cup","Spread","Hook"][shape-1])
			var target := sculpt(shape)
			target[Mesh.ARRAY_COLOR] = null
			targets.append(target)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,base,targets)
		mesh.surface_set_material(0,material)
		tool = SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(material)
		cuff()
		tool.index()
		return [mesh,mesh.duplicate(),tool.commit()]

	func sculpt(state: int) -> Array:
		tool = SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		palm()
		for i in 4:
			var y := 34.0 - i*22
			var root := Vector3(29,y,-17+[0,-2,2,7][i])
			var reach: float = [1.0,1.08,1.01,0.83][i]
			var a: Vector3
			var b: Vector3
			var c: Vector3
			match state:
				GRIP:
					a = Vector3(-6,y,-30+i)
					b = Vector3(-27+i,y,-10+i)
					c = Vector3(-21+i*2,y,16-(5 if i==3 else 0))
				CUP:
					a = root + Vector3(-15,3-i*2,-32)*reach
					b = a + Vector3(-19,1-i,-15)*reach
					c = b + Vector3(-20,1-i,-1+i*3)*reach
				SPREAD:
					var direction := Vector3(-0.1,0.23-i*0.17,-1).normalized()
					a = root + direction*38*reach
					b = a + (direction+Vector3(-0.09,0,0))*26*reach
					c = b + (direction+Vector3(-0.15,0,0))*22*reach
				NOCK:
					if i < 2:
						a = Vector3(10,y,-54)
						b = Vector3(-12,y,-58)
						c = Vector3(-21,y,-37)
					else:
						a = Vector3(3,y,-40)
						b = Vector3(-16,y,-26)
						c = Vector3(-12,y,-4)
			digit(root,a,b,c,10.9 if i != 3 else 9.6,false)
		var start := Vector3(26,12,31)
		match state:
			GRIP: digit(start,Vector3(4,30,31),Vector3(-21,36,22),Vector3(-39,26,2),13,true)
			CUP: digit(start,Vector3(1,33,26),Vector3(-18,50,12),Vector3(-40,52,-7),13,true)
			SPREAD: digit(start,Vector3(1,36,26),Vector3(-13,61,17),Vector3(-29,83,4),13,true)
			NOCK: digit(start,Vector3(5,30,25),Vector3(-6,42,6),Vector3(-18,42,-19),13,true)
		return tool.commit_to_arrays()

	func palm():
		var frame := Transform3D(Basis(Vector3.RIGHT,PI/2),Vector3.ZERO)
		var rows := [
			[-30,29,6,8,26],[-23,29,5,14,39],[-8,33,2,18,47],
			[9,35,0,19,48],[29,29,-1,23,44],[44,26,-8,22,37],[52,26,-13,20,28],[57,26,-15,14,20],[59,26,-16,8,12]
		]
		var last: PackedVector3Array
		for i in rows.size():
			var r: Array = rows[i]
			var row := ring(frame.translated(Vector3(r[1],r[2],0)),r[0],r[3],r[4],12)
			if i == 0: cap(row,leather.darkened(0.14),false)
			else: join(last,row,leather.darkened(0.13 if i <= 2 else 0.04))
			last = row
		cap(last,cloth,true)
		if not bare:
			var back := Transform3D(Basis(Vector3.UP,PI/2),Vector3(53,0,9))
			if mage: stud(back,14,30)
			else:
				for i in 3:
					stud(back.translated(Vector3(0,20-i*20,0)),5,7)

	func digit(root: Vector3, a: Vector3, b: Vector3, c: Vector3, radius: float, thumb: bool):
		var centers := [root.lerp(a,-0.21),root,root.lerp(a,0.7),a,a.lerp(b,0.24),a.lerp(b,0.78),b,b.lerp(c,0.33),b.lerp(c,0.81),c]
		var sizes := [0.91,1.08,0.97,1.0,0.92,0.84,0.88,0.78,0.73,0.52]
		var side := Vector3.UP if thumb else Vector3.DOWN
		var last: PackedVector3Array
		var nail: Transform3D
		for i in centers.size():
			var p: Vector3 = centers[i]
			var axis: Vector3
			if i == 0: axis = root-p
			elif i == centers.size()-1: axis = p-centers[i-1]
			else: axis = p.direction_to(centers[i+1]) - p.direction_to(centers[i-1])
			axis = axis.normalized()
			var dorsal := side.cross(axis).normalized()
			var frame := Transform3D(Basis(axis.cross(dorsal),axis,dorsal),p)
			var width: float = sizes[i]*radius
			var row := ring(frame,0,width,width*1.04,8)
			if i == 0: cap(row,cloth,false)
			else:
				var tint := leather
				if i in [3,6]: tint = leather.lightened(0.06)
				if i in [4,7]: tint = leather.darkened(0.09 if bare else 0.25)
				if i == 7: nail = frame
				join(last,row,tint)
			last = row
		cap(last,leather.darkened(0.04),true)
		if bare:
			var bed := ring(nail.translated_local(Vector3(0,4,radius*0.62)),0,radius*0.48,radius*0.16,8)
			var tip := ring(nail.translated_local(Vector3(0,12,radius*0.57)),0,radius*0.43,radius*0.13,8)
			cap(bed,leather,false)
			join(bed,tip,Color("#dca78b"))
			cap(tip,Color("#ead3b4"),true)

	func cuff():
		var sleeve := Color("#343741")
		var straps := Color("#684334") if bare else leather
		var seam := straps.darkened(0.39)
		var hem := trim if mage else straps.lightened(0.13)
		var lift := -27 if bare else 0
		var rows := [
			[-1130,77,sleeve],[-222,69,sleeve],[-181,61,sleeve.darkened(0.19)],
			[-160,64,sleeve],[-149,63,sleeve.lightened(0.10)],[-138,55,sleeve.darkened(0.24)],
			[-134,59,seam],[-124,58,trim if mage else straps.darkened(0.22)],[-120,54,hem],
			[-110,53,straps.darkened(0.22)],[-106,54,straps],[-105,54,hem],
			[-93,52,straps],[-89,51,seam],[-86,52,straps.darkened(0.17)],
			[-55+lift,47,straps],[-53+lift,47,hem],[-48+lift,48,straps.darkened(0.26)],
			[-46+lift,50,hem],[-39+lift,50,trim if mage else seam],[-36+lift,36,seam],
			[-29+lift,34,leather.darkened(0.21)],[-20,31,leather.darkened(0.10)],[1,27,leather],[13,21,leather.darkened(0.15)]
		]
		var last: PackedVector3Array
		for i in rows.size():
			var r: Array = rows[i]
			var row := ring(Transform3D.IDENTITY,r[0],r[1],r[1]*0.96,12)
			if i: join(last,row,r[2])
			last = row
		cap(last,cloth,true)
		for i in 6:
			var turn := Basis(Vector3.UP,i*TAU/6)
			var frame := Transform3D(turn,turn*Vector3(0,-83,46))
			if mage: stud(frame,13,22)
			elif bare: stud(frame.translated_local(Vector3(0,-14,3)),5,6)
			else:
				stud(frame.translated_local(Vector3(0,-17,3)),5,6)
				stud(frame.translated_local(Vector3(0,15,0)),8,10)

	func stud(frame: Transform3D, width: float, height: float):
		var face := frame.rotated_local(Vector3.RIGHT,PI/2)
		var base := ring(face,-5,width,height,4)
		var edge := ring(face,4,width,height,4)
		var bevel := ring(face,7,width*0.74,height*0.74,4)
		join(base,edge,trim.darkened(0.55))
		join(edge,bevel,trim)
		var jewel := Color("#4bd3de") if mage else trim
		for i in 4: tri(bevel[i],0.001*(face*Vector3(0,11,0)),bevel[(i+1)%4],jewel.darkened(0.1*i))

	func ring(frame: Transform3D, y: float, width: float, depth: float, sides: int) -> PackedVector3Array:
		var result := PackedVector3Array()
		for i in sides:
			var angle := (i+(0.5 if sides == 8 else 0.0))*TAU/sides
			result.append((frame * Vector3(width*sin(angle),y,depth*cos(angle)))*0.001)
		return result

	func join(a: PackedVector3Array, b: PackedVector3Array, tint: Color):
		for i in a.size():
			var j := (i+1)%a.size()
			tri(a[i],b[i],b[j],tint)
			tri(a[i],b[j],a[j],tint)

	func cap(row: PackedVector3Array, tint: Color, top: bool):
		for i in range(1,row.size()-1):
			if top: tri(row[0],row[i+1],row[i],tint)
			else: tri(row[0],row[i],row[i+1],tint)

	func tri(a: Vector3, b: Vector3, c: Vector3, tint: Color):
		tool.set_color(tint)
		tool.set_normal((c-a).cross(b-a).normalized())
		tool.add_vertex(a)
		tool.add_vertex(b)
		tool.add_vertex(c)
