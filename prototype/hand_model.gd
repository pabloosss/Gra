extends RefCounted

# A separate open hand holds the fireball. Both fists share a mirrored mesh.
const Gloves := preload("res://gloves.gd")
var fists: Array[MeshInstance3D] = []
var opened: MeshInstance3D
var cache := {}

func attach(parent: Node3D, casting: bool, mirror := false):
	var part := MeshInstance3D.new()
	part.name = "Hand"
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if mirror: part.scale.x = -1.0
	parent.add_child(part)
	if casting: opened = part
	else: fists.append(part)

func prepare(id: String):
	if (id.is_empty() or id in Gloves.ITEMS) and not cache.has(id):
		cache[id] = [Shape.new().make(id,false),Shape.new().make(id,true)]

func dress(id: String):
	if fists.is_empty(): return
	if id not in Gloves.ITEMS: id = ""
	prepare(id)
	for fist in fists: fist.mesh = cache[id][0]
	if opened: opened.mesh = cache[id][1]

# Dimensions in millimetres, relative to the grip or the centre of the palm.
class Shape:
	const SLEEVE := Color("#343940")
	var tool := SurfaceTool.new()
	var leather: Color
	var trim: Color
	var cloth: Color
	var mage: bool
	var bare: bool

	func make(id: String, casting: bool) -> ArrayMesh:
		mage = id == "mage_gloves"
		bare = id.is_empty()
		leather = Color("#b17a5a") if bare else (Color("#442576") if mage else Color("#8d4329"))
		trim = Color("#f4b24c") if mage else Color("#d79744")
		cloth = leather.darkened(0.35)
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.vertex_color_is_srgb = true
		material.roughness = 0.78
		material.emission_enabled = true
		material.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		material.emission = Color.WHITE
		material.emission_energy_multiplier = 0.36
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(material)
		if casting:
			palm()
			cuff(Transform3D(Basis.from_euler(Vector3(-1.26,0.32,0)),Vector3(24,-22,96)))
		else:
			grip()
			cuff(Transform3D(Basis.from_euler(Vector3(-0.49,0,0.44)),Vector3(63,-73,52)))
		tool.index()
		return tool.commit()

	func grip():
		oval(Vector3(29,-7,4),Vector3(34,54,38),leather)
		for i in 4:
			var shift := Vector3(3*i,32-24*i,0)
			oval(shift+Vector3(-19,0,13),Vector3(15,12,25),leather)
			oval(shift+Vector3(2,0,34),Vector3(33-i*2,11,15),leather.lightened(0.06))
		oval(Vector3(10,36,-26),Vector3(31,17,19),leather,Vector3(0,0,0.2))

	func palm():
		oval(Vector3.ZERO,Vector3(57,28,65),leather)
		for i in 4:
			var x := 25*i-38
			var reach := 81-6*absi(i-1)
			oval(Vector3(x,9,-49),Vector3(13,17,33),leather,Vector3(0.36,0,0))
			oval(Vector3(x,31,-reach),Vector3(12,14,24),leather.lightened(0.05),Vector3(0.89,0,0))
		oval(Vector3(-49,18,14),Vector3(18,37,21),leather,Vector3(-0.50,0,0.45))

	func cuff(frame: Transform3D):
		cylinder(frame,-355,-29,58,56,SLEEVE)
		cylinder(frame,-32,58,47,45,leather)
		if bare:
			cylinder(frame,-47,13,57,54,SLEEVE.lightened(0.07))
			return
		cylinder(frame,-47,28,55,53,leather.lightened(0.06))
		for y in [-47,26]:
			cylinder(frame,y,y+10,57,55,trim if mage else cloth)
		for i in 6:
			var turn := frame * Transform3D(Basis(Vector3.UP,i*TAU/6),Vector3.ZERO)
			var pin := turn.translated_local(Vector3(0,-5,51)).rotated_local(Vector3.RIGHT,PI/2)
			cylinder(pin,-6,5,14 if mage else 9,23 if mage else 10,trim,4)
			if mage: cylinder(pin,5,10,9,16,Color("#41edee"),4)

	func oval(at: Vector3, radius: Vector3, tint: Color, angles := Vector3.ZERO):
		var frame := Transform3D(Basis.from_euler(angles),at)
		var lo := ring(frame,-radius.y*0.68,radius.x,radius.z,8)
		var hi := ring(frame,radius.y*0.68,radius.x,radius.z,8)
		var bottom := ring(frame,-radius.y,radius.x*0.72,radius.z*0.72,8)
		var top := ring(frame,radius.y,radius.x*0.72,radius.z*0.72,8)
		join(bottom,lo,tint.darkened(0.12))
		join(lo,hi,tint)
		join(hi,top,tint)
		caps(bottom,top,tint)

	func cylinder(frame: Transform3D, low: float, high: float, width: float, depth: float, tint: Color, sides := 10):
		var a := ring(frame,low,width,depth,sides)
		var b := ring(frame,high,width,depth,sides)
		join(a,b,tint)
		caps(a,b,tint)

	func ring(frame: Transform3D, y: float, width: float, depth: float, sides: int) -> PackedVector3Array:
		var result := PackedVector3Array()
		for i in sides:
			var angle := i*TAU/sides
			result.append((frame * Vector3(width*sin(angle),y,depth*cos(angle)))*0.001)
		return result

	func join(a: PackedVector3Array, b: PackedVector3Array, tint: Color):
		for i in a.size():
			var j := (i+1)%a.size()
			tri(a[i],b[i],b[j],tint)
			tri(a[i],b[j],a[j],tint)

	func caps(a: PackedVector3Array, b: PackedVector3Array, tint: Color):
		for i in range(1,a.size()-1):
			tri(a[0],a[i],a[i+1],tint)
			tri(b[0],b[i+1],b[i],tint)

	func tri(a: Vector3, b: Vector3, c: Vector3, tint: Color):
		tool.set_color(tint)
		tool.set_normal((c-a).cross(b-a).normalized())
		tool.add_vertex(a)
		tool.add_vertex(b)
		tool.add_vertex(c)
