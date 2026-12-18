extends RefCounted

const BodyArmor := preload("res://body_armor.gd")
# Chest-bone coordinates in thousandths of the source model's units. The first
# three entries give centre, half-width and slope of the setting. The remaining
# points follow the collar into the garment. Each legacy body has three skins.
const FIT := [
	[Vector3(0,145,207),41,-0.20,Vector3(48,208,195),Vector3(84,250,177),Vector3(98,288,86)],
	[Vector3(0,148,227),41,-0.38,Vector3(50,203,204),Vector3(81,242,170),Vector3(99,274,76)],
	[Vector3(0,155,247),44,-0.28,Vector3(51,211,235),Vector3(89,257,205),Vector3(105,302,144)],
	[Vector3(0,166,260),44,-0.5,Vector3(49,222,228),Vector3(86,258,197),Vector3(101,294,127)],
	[Vector3(0,157,303),43,-0.75,Vector3(50,216,259),Vector3(89,256,215),Vector3(105,299,151)],
	[Vector3(0,164,333),44,-0.92,Vector3(48,222,284),Vector3(80,255,248),Vector3(96,288,135)],
	# Barbarian, Knight, Mage, Ranger, Rogue and Necromancer.
	[Vector3(0,-49,304),61,-0.15,Vector3(76,53,276),Vector3(139,101,267),Vector3(166,169,224)],
	[Vector3(0,-49,349),63,-0.19,Vector3(72,49,271),Vector3(122,100,254),Vector3(148,173,192)],
	[Vector3(0,14,345),65,-0.30,Vector3(81,103,288),Vector3(136,150,277),Vector3(165,189,203)],
	[Vector3(0,-54,314),60,-0.12,Vector3(80,51,298),Vector3(137,101,273),Vector3(157,157,200)],
	[Vector3(0,-35,341),58,0.07,Vector3(77,53,320),Vector3(141,105,289),Vector3(168,161,190)],
	[Vector3(0,-60,416),63,0.0,Vector3(75,21,385),Vector3(130,61,390),Vector3(163,85,290)]
]
const METAL := {"power":Color("#e59148"),"magic":Color("#c6e4ff"),"bellheart":Color("#ffc354"),"miners_knot":Color("#ffbe4a")}
const RUBY := Color("#fa2646")
static var meshes := {}
static var alloy: StandardMaterial3D

static func release():
	meshes.clear()
	alloy = null

static func dress(actor: Node3D, base_id: String):
	if not actor.has_meta("rig"): return
	var rig: Skeleton3D = actor.get_meta("rig")
	var model: int = actor.get_meta("model_id",-1)
	if not rig or model < 0 or model >= 24: return
	var id := base_id if METAL.has(base_id) else ""
	var armored: bool = actor.get_meta("armor_id","") != ""
	if actor.get_meta("charm_id","") == id and actor.get_meta("pendant_armored",false) == armored: return
	var legacy := model < 18
	var bone := rig.find_bone("Chest" if legacy else "chest")
	if bone < 0: return
	var hook := rig.get_node_or_null("Pendant") as BoneAttachment3D
	if model == 20 or model == 23:
		var clasp := rig.get_node_or_null("Mage_Clasp" if model == 20 else "Necromancer_Clasp") as MeshInstance3D
		if clasp: clasp.visible = id.is_empty() and not armored
	actor.set_meta("charm_id",id)
	actor.set_meta("pendant_armored",armored)
	if id.is_empty():
		if hook: hook.hide()
		return
	if not hook:
		hook = BoneAttachment3D.new()
		hook.name = "Pendant"
		rig.add_child(hook)
		hook.bone_idx = bone
		var jewel := MeshInstance3D.new()
		jewel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hook.add_child(jewel)
	var fit := model / 3 if legacy else model - 12
	var key := "%s/%d/%s" % [id,fit,armored]
	if not meshes.has(key):
		if not alloy:
			alloy = StandardMaterial3D.new()
			alloy.vertex_color_use_as_albedo = true
			alloy.vertex_color_is_srgb = true
			alloy.metallic = 0.18
			alloy.roughness = 0.38
		meshes[key] = Necklace.new().build(id,BodyArmor.pendant_fit(fit) if armored else FIT[fit],alloy)
	var display := hook.get_child(0) as MeshInstance3D
	display.mesh = meshes[key]
	hook.show()

# A single vertex-coloured surface includes the cord, beads and stone. The
# bevels remain visible when the player rotates the equipment preview.
class Necklace:
	var tool := SurfaceTool.new()
	var centre: Vector3
	var width: float
	var slope: float

	func build(id: String, fit: Array, material: Material) -> ArrayMesh:
		centre = fit[0]
		width = fit[1]
		slope = fit[2]
		var metal: Color = METAL[id]
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(material)
		tool.set_smooth_group(-1)
		for side in [-1,1]:
			var start := point(0,0.87,0.13)
			for i in range(3,fit.size()):
				var end: Vector3 = fit[i] * Vector3(side,1,1)
				rod(start,end,width*0.096,metal)
				if i < fit.size()-1: bead(end,width*0.17,metal.lightened(0.13))
				start = end
		bead(point(0,0.89,0.16),width*0.21,metal)
		if id == "bellheart":
			bell(metal)
		else:
			diamond(id,metal)
		tool.generate_normals()
		return tool.commit()

	func point(x: float, y: float, z: float) -> Vector3:
		return centre + width * Vector3(x,y,z+y*slope)

	func face(a: Vector3, b: Vector3, c: Vector3, color: Color):
		tool.set_color(color)
		tool.add_vertex(a*0.001)
		tool.add_vertex(b*0.001)
		tool.add_vertex(c*0.001)

	func join(a: PackedVector3Array, b: PackedVector3Array, color: Color):
		for i in a.size():
			var j := (i+1)%a.size()
			face(a[i],a[j],b[i],color)
			face(b[i],a[j],b[j],color)

	func rod(a: Vector3, b: Vector3, radius: float, color: Color):
		var axis := (b-a).normalized()
		var up := axis.cross(Vector3.BACK).normalized()*radius
		var front := axis.cross(up)
		var lower := PackedVector3Array()
		var upper := PackedVector3Array()
		for i in 6:
			var angle := i*TAU/6
			var offset := cos(angle)*front + sin(angle)*up
			lower.append(a+offset)
			upper.append(b+offset)
		join(lower,upper,color)

	func bead(at: Vector3, radius: float, color: Color):
		var corners := [Vector3.UP,Vector3.RIGHT,Vector3.DOWN,Vector3.LEFT]
		for i in 4:
			var a: Vector3 = at + radius*corners[i]
			var b: Vector3 = at + radius*corners[(i+1)%4]
			face(a,b,at+Vector3.BACK*radius,color)
			face(b,a,at+Vector3.FORWARD*radius,color.darkened(0.15))

	func rim(size: float, depth: float) -> PackedVector3Array:
		return PackedVector3Array([point(0,size,depth),point(size,0,depth),point(0,-1.1*size,depth),point(-size,0,depth)])

	func diamond(id: String, metal: Color):
		var back := rim(1.0,-0.08)
		var base := rim(1.0,0.1)
		var edge := rim(0.79,0.22)
		var inner := rim(0.62,0.2)
		join(back,base,metal.darkened(0.4))
		join(base,edge,metal)
		join(edge,inner,metal.lightened(0.28))
		var knot := id == "miners_knot"
		var gem := Color("#28edef") if id == "power" else RUBY if knot else Color("#bc68ff")
		for side in [-1,1]:
			if knot:
				rod(point(0.77*side,-0.75,0.23),point(-0.74*side,0.74,0.23),width*0.115,metal)
			else:
				bead(point(0.9*side,0,0.15),width*0.21,metal)
		var crown := rim(0.53,0.37 if knot else 0.31)
		join(inner,crown,metal.darkened(0.62))
		var shades := [gem,gem.darkened(0.31),gem.darkened(0.12),gem.lightened(0.52)]
		for i in 4:
			face(crown[i],crown[(i+1)%4],point(-0.1,0.07,0.54),shades[i])

	func bell(metal: Color):
		var previous := PackedVector3Array()
		for row in [Vector3(-0.65,0.99,-0.35),Vector3(-0.45,0.99,0.2),Vector3(-0.36,0.76,-0.16),
				Vector3(0.31,0.58,0),Vector3(0.6,0.43,0.13),Vector3(0.79,0.1,0.4)]:
			var ring := PackedVector3Array()
			for i in 12:
				var angle := i * TAU / 12
				ring.append(point(-sin(angle)*row.y,row.x,0.17+cos(angle)*row.y*0.36))
			if not previous.is_empty():
				join(previous,ring,metal.lightened(row.z) if row.z > 0 else metal.darkened(-row.z))
			previous = ring
		rod(point(0,-0.48,0.23),point(0,-0.82,0.32),width*0.12,metal.darkened(0.35))
		bead(point(0,-0.82,0.32),width*0.31,RUBY)
