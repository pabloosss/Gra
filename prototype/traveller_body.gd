extends RefCounted

# The adventurers share a skeleton, but their imported torso and limbs include
# permanent armour, belts and sleeves. Keep each original head and bind one
# shared linen outfit underneath the actual items, leaving the GLBs untouched.
static var outfits := {}
static var skin: Skin

static func release():
	outfits.clear()
	skin = null

static func fit(actor: Node3D, tint: Color):
	var rig: Skeleton3D = actor.get_meta("rig")
	var body := rig.get_node_or_null("Linen") as MeshInstance3D
	var outfit: ArrayMesh = outfits.get(tint)
	if body and body.mesh == outfit: return
	if not outfit:
		var tailor := Pattern.new()
		outfit = tailor.make(rig,tint)
		outfits[tint] = outfit
		if not skin: skin = tailor.skin
	if not body: body = replace_costume(actor,rig)
	body.mesh = outfit

static func replace_costume(actor: Node3D, rig: Skeleton3D) -> MeshInstance3D:
	var head := rig.find_child("*_Head",false,false) as MeshInstance3D
	for part: MeshInstance3D in rig.find_children("*_*","MeshInstance3D",false,false):
		if part != head: part.hide()
	# The original bounds include e.g. the mage's high hat. Scale by the
	# uncovered crown so players do not shrink after taking off their gear.
	var model := actor.get_child(0) as Node3D
	model.scale = Vector3.ONE * (1.65 / head.get_aabb().end.y)
	model.position = Vector3.ZERO
	var body := MeshInstance3D.new()
	body.name = "Linen"
	body.skin = skin
	body.skeleton = NodePath("..")
	rig.add_child(body)
	return body

class Pattern:
	const CLOTH := Color("#b09d7c")
	const HEM := Color("#daccab")
	const CORD := Color("#664b35")
	const SKIN := Color("#ffc6a5")
	const BOOT := Color("#593932")
	const PANELS := 12
	var wool := Color("#49404b")
	var skin := Skin.new()
	var tool := SurfaceTool.new()
	var rig: Skeleton3D
	var origin := Vector3.ZERO
	var axis := Basis.IDENTITY

	func make(skeleton: Skeleton3D, tint: Color) -> ArrayMesh:
		rig = skeleton
		if tint.a > 0.0: wool = tint.darkened(0.09)
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.vertex_color_is_srgb = true
		material.roughness = 0.87
		tool.set_material(material)
		tunic()
		for side in [-1,1]:
			var suffix := ".l" if side == 1 else ".r"
			leg(side,suffix)
			arm(side,suffix)
		tool.generate_normals()
		tool.index()
		return tool.commit()

	func bind(joints: Array):
		var slots := PackedInt32Array([0,0,0,0])
		for i in joints.size():
			var joint: String = joints[i]
			slots[i] = skin.get_bind_count()
			skin.add_named_bind(joint,rig.get_bone_global_rest(rig.find_bone(joint)).affine_inverse())
		tool.set_bones(slots)

	# Rows in the adventurer's rest pose (mm) give height, half-width,
	# half-depth, depth offset, colour and weights for the first and last joint.
	func lathe(rows: Array):
		var previous := PackedVector3Array()
		var last_weights := PackedFloat32Array()
		for row in rows:
			var weights := PackedFloat32Array([row[5],1.0-row[5]-row[6],row[6],0])
			var ring := PackedVector3Array()
			for i in PANELS:
				var angle := TAU*i/PANELS
				var p := Vector3(sin(angle)*row[1],row[0],cos(angle)*row[2]+row[3])
				ring.append((origin+axis*p)*0.001)
			if not previous.is_empty():
				tool.set_color(row[4])
				tool.set_smooth_group(0 if row[4] in [CLOTH,wool,SKIN,BOOT] else -1)
				for i in PANELS:
					var a := previous[i-1]
					var b := ring[i-1]
					var c := ring[i]
					var d := previous[i]
					if b != c:
						tool.set_weights(last_weights)
						tool.add_vertex(a)
						tool.set_weights(weights)
						tool.add_vertex(b)
						tool.add_vertex(c)
					if a != d:
						tool.set_weights(weights)
						tool.add_vertex(c)
						tool.set_weights(last_weights)
						tool.add_vertex(d)
						tool.add_vertex(a)
			previous = ring
			last_weights = weights

	func tunic():
		bind(["hips","spine","chest"])
		lathe([
			[395,0,0,0,wool,1,0],[413,184,158,0,wool,1,0],
			[452,300,234,0,wool,1,0],[501,317,244,0,wool,0.73,0],
			[553,313,238,0,wool,0.38,0],[557,321,245,0,CORD,0.38,0],
			[603,320,245,0,CORD,0.22,0],[607,301,229,0,HEM,0.22,0],
			[648,316,236,0,CLOTH,0.15,0],[756,299,230,0,CLOTH,0,0.38],[1000,282,215,0,CLOTH,0,1],
			[1110,261,192,0,CLOTH,0,1],[1178,209,158,0,CLOTH,0,1],
			[1196,194,163,0,HEM,0,1],[1240,158,150,0,HEM,0,1],
			[1310,128,122,0,SKIN,0,1]
		])

		# Two cord ties on the open collar, inset under pendants.
		tool.set_weights(PackedFloat32Array([0,0,1,0]))
		for i in 2:
			for side in [-1,1]:
				var p := Vector3(0,1045+51*i,216-11*i)
				tool.set_color(CORD)
				for v in [Vector2(-1,-1),Vector2(-1,1),Vector2(1,1),Vector2(1,1),Vector2(1,-1),Vector2(-1,-1)]:
					var height: float = v.x*side*21+v.y*9
					tool.add_vertex((p+Vector3(v.x*43,height,-height*0.21+side))*0.001)

	func leg(side: int, suffix: String):
		origin = Vector3(side*171,0,0)
		axis = Basis.IDENTITY
		bind(["foot"+suffix,"lowerleg"+suffix,"upperleg"+suffix])
		lathe([
			[0,0,0,66,BOOT,1,0],[0,114,188,66,BOOT.darkened(0.39),1,0],
			[24,114,188,66,BOOT.darkened(0.39),1,0],[76,113,179,64,BOOT,1,0],
			[113,105,143,32,BOOT,1,0],[136,107,110,0,BOOT,0.8,0],
			[141,114,117,0,CORD,0.72,0],[163,114,117,0,CORD,0.53,0],
			[166,96,98,0,BOOT,0.5,0],[235,102,105,5,wool,0,0],
			[293,106,108,8,wool,0,0.5],[380,105,108,4,wool,0,1],
			[532,108,112,0,wool,0,1]
		])

	func arm(side: int, suffix: String):
		origin = Vector3(0,1107,0)
		axis = Basis(Vector3.BACK,-side*PI/2)
		bind(["upperarm"+suffix,"lowerarm"+suffix,"hand"+suffix])
		lathe([
			[104,72,76,0,CLOTH,1,0],[235,121,123,0,CLOTH,1,0],
			[346,113,115,-6,CLOTH,1,0],[352,118,120,-6,HEM,1,0],
			[394,118,120,-9,HEM,0.94,0],[398,88,89,-9,CLOTH,0.93,0],
			[455,95,95,-14,SKIN,0.5,0],[562,102,102,-8,SKIN,0,0],
			[731,82,82,0,SKIN,0,0.13],[792,86,86,0,SKIN,0,0.65],
			[833,110,110,0,SKIN,0,1],[886,111,111,0,SKIN,0,1],
			[933,92,92,0,SKIN,0,1],[963,52,52,0,SKIN,0,1],
			[971,0,0,0,SKIN,0,1]
		])
