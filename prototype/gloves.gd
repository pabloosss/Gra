extends RefCounted

const Classes := preload("res://hero_classes.gd")
const ITEMS := ["leather_gloves","mage_gloves"]
static var meshes := {}
static var skins := {}
static var material: StandardMaterial3D

static func release():
	meshes.clear()
	skins.clear()
	material = null

static func dress(actor: Node3D, base_id: String):
	var id := base_id if base_id in ITEMS else ""
	if actor.get_meta("gloves_id","") == id: return
	var model: int = actor.get_meta("model_id")
	if model < 0 or model >= Classes.FIRST + Classes.IDS.size(): return
	var rig: Skeleton3D = actor.get_meta("rig")
	var pair := rig.get_node_or_null("Gloves") as MeshInstance3D
	actor.set_meta("gloves_id",id)
	if id.is_empty():
		if pair: pair.hide()
		return
	var legacy := model < Classes.FIRST
	var build := model / 6 if legacy else 3
	var fit := build if legacy else model
	# Knight, mage and necromancer use the same wide cuffs.
	if fit in [20,23]: fit = 19
	var key := Vector2i(fit,int(id == "mage_gloves"))
	if not skins.has(build):
		var skin := Skin.new()
		var joints := ["LowerArm","Hand","Fingers"] if legacy else ["lowerarm","hand"]
		for side in ["L","R"]:
			for joint in joints:
				var name: String = joint + "." + (side if legacy else side.to_lower())
				var rest := rig.get_bone_global_rest(rig.find_bone(name))
				skin.add_named_bind(name,rest.affine_inverse())
		skins[build] = skin
	if not meshes.has(key):
		if not material:
			material = StandardMaterial3D.new()
			material.vertex_color_use_as_albedo = true
			material.vertex_color_is_srgb = true
			material.roughness = 0.69
		meshes[key] = Pattern.new().make(skins[build],fit,id == "mage_gloves",material)
	if not pair:
		pair = MeshInstance3D.new()
		pair.name = "Gloves"
		pair.skeleton = NodePath("..")
		pair.skin = skins[build]
		rig.add_child(pair)
	pair.mesh = meshes[key]
	pair.show()

# Both gloves share one surface. Dimensions in mm in each hand’s local
# frame. The cuff overlaps the glove but follows the forearm independently
# so it keeps its shape when drawing a bow or twisting a two-handed grip.
class Pattern:
	const GOLD := Color("#f4b24c")
	const BRASS := Color("#d79744")
	const LEATHER := Color("#8d4329")
	const VIOLET := Color("#472978")
	const PANELS := 12
	var tool := SurfaceTool.new()
	var pose: Transform3D
	var thumb: int
	var build: int
	var magic: bool
	var band: bool
	var fabric: Color
	var trim: Color

	func make(skin: Skin, fit: int, mage: bool, surface: Material) -> ArrayMesh:
		build = fit
		magic = mage
		fabric = VIOLET if magic else LEATHER
		trim = GOLD if magic else BRASS
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(surface)
		var joints := skin.get_bind_count() / 2
		for hand in 2:
			var start := hand*joints
			thumb = 1 if hand == 0 else -1
			pose = skin.get_bind_pose(start+1).affine_inverse()
			tool.set_bones(PackedInt32Array([start,start+1,start+2 if joints == 3 else 0,0]))
			if joints == 3:
				legacy()
			else:
				adventurer()
		tool.index()
		return tool.commit()

	func vertex(p: Vector3):
		if build < Classes.FIRST and not band:
			# The older rig has a separate finger joint that curls around a grip.
			var fingers := smoothstep(67,263,p.y)
			tool.set_weights(PackedFloat32Array([0,1.0-fingers,fingers,0]))
		tool.add_vertex(pose*(p*0.001))

	func tri(a: Vector3, b: Vector3, c: Vector3, color: Color):
		tool.set_color(color)
		tool.set_normal(pose.basis*(c-a).cross(b-a).normalized())
		vertex(a)
		vertex(b)
		vertex(c)

	func join(a: PackedVector3Array, b: PackedVector3Array, color: Color):
		for i in a.size():
			var j := (i+1)%a.size()
			tri(a[i],b[i],b[j],color)
			tri(a[i],b[j],a[j],color)

	func row(y: float, rx: float, rz: float, dz := 0.0) -> PackedVector3Array:
		var points := PackedVector3Array()
		for i in PANELS:
			var theta := TAU*i/PANELS
			points.append(Vector3(rx*sin(theta),y,rz*cos(theta)+dz))
		return points

	func cuff(radius: float, depth: float, height: float):
		band = true
		tool.set_weights(PackedFloat32Array([1,0,0,0]))
		var lip := row(-height,0.34*radius,0.34*depth)
		var lower := row(-height,1.1*radius,1.1*depth)
		var rim := row(-height*0.82,1.11*radius,1.11*depth)
		var top := row(-height*0.14,radius,depth)
		var welt := row(8,radius,depth)
		join(lip,lower,trim.darkened(0.42))
		join(lower,rim,trim if magic else fabric.darkened(0.45))
		join(rim,top,fabric if magic else fabric.lightened(0.09))
		join(top,welt,trim if magic else fabric.darkened(0.32))
		var seam := row(41,0.84*radius,0.84*depth)
		join(welt,seam,fabric.darkened(0.32))
		for q in 6:
			var theta := TAU*q/6
			var turn := Basis(Vector3.UP,theta)
			var pos := Vector3(radius*sin(theta)*1.04,-height*0.46,depth*cos(theta)*1.04)
			if magic:
				jewel(pos,turn,27,42)
			else:
				jewel(pos,turn,23,26)
		for i in PANELS: tri(seam[i],Vector3(0,49,0),seam[(i+1)%PANELS],fabric.darkened(0.35))
		band = false
		tool.set_weights(PackedFloat32Array([0,1,0,0]))

	func jewel(at: Vector3, turn: Basis, width: float, height: float):
		var rim := PackedVector3Array()
		var inner := PackedVector3Array()
		for offset in [Vector3.UP*height,Vector3.RIGHT*width,Vector3.DOWN*height,Vector3.LEFT*width]:
			rim.append(at+turn*(offset+Vector3.FORWARD*5))
			inner.append(at+turn*(offset*0.68+Vector3.BACK*7))
		join(inner,rim,trim)
		var center := at+turn*Vector3.BACK*14
		var tone := Color("#41edee") if magic else Color("#ffcd78")
		for i in 4:
			tri(inner[i],inner[(i+1)%4],center,tone.darkened([0.13,0.4,0.2,0.0][i]))

	func adventurer():
		var r := 171 if build == 21 else 154 if build == 22 else 146
		var c := 170 if build == 19 else 157
		cuff(c,c,144)
		var lower := row(-26,142,142)
		for i in PANELS: tri(lower[i],lower[(i+1)%PANELS],Vector3(0,-95,0),fabric.darkened(0.3))
		var palm := row(43,r,r,-6)
		var knuckle := row(114,r,r,-7)
		var fingers := row(164,112,112,-6)
		var tip := row(198,61,62,-7)
		join(lower,palm,fabric.darkened(0.22))
		join(palm,knuckle,fabric)
		join(knuckle,fingers,fabric.lightened(0.07))
		join(fingers,tip,fabric.darkened(0.18))
		for i in PANELS: tri(tip[i],Vector3(0,203,-7),tip[(i+1)%PANELS],fabric.darkened(0.3))
		if magic:
			jewel(Vector3(0,81,r-6),Basis.IDENTITY,52,64)
		else:
			for i in [-1,0,1]:
				var turn := Basis(Vector3.UP,i*TAU/PANELS)
				jewel(Vector3(0,96,-6)+turn*Vector3.BACK*r,turn,23,24)

	func legacy():
		var c: float = [104,137,142][build]
		cuff(c,c*0.8,120)
		var seam := row(-17,c*0.94,c*0.74)
		for i in PANELS: tri(seam[i],seam[(i+1)%PANELS],Vector3(0,-86,0),fabric.darkened(0.3))
		var width: float = [140,158,158][build]
		var palm := row(56,width,84,6)
		var knuckle := row(152,width,96,7)
		for j in [2,3,4,5]:
			palm[thumb*j].x += thumb*26
			knuckle[thumb*j].x += thumb*26
		var tip := row(300,width*0.83,80,7)
		join(seam,palm,fabric)
		join(palm,knuckle,fabric)
		join(knuckle,tip,fabric.darkened(0.2))
		for i in PANELS: tri(tip[i],Vector3(0,356,-7),tip[(i+1)%PANELS],fabric.darkened(0.3))
		if magic:
			jewel(Vector3(0,109,98),Basis.IDENTITY,45,58)
		else:
			for i in [-1,0,1]:
				jewel(Vector3(i*53,109,98-abs(i)*7),Basis(Vector3.UP,i*0.2),19,21)
