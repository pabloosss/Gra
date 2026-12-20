extends RefCounted

# A fitted, skinned outer layer keeps original boots, body textures and hats intact.
# The six adventurers share a rig, as do the six variants of each older build.
const CUFF := Color("#68351f")
const HEM := Color("#d48b48")
const STITCH := Color("#ffde99")
const GOLD := Color("#f8be4c")
const LEATHER := Color("#a45a30")
const LEAF := Color("#36855a")
const INDIGO := Color("#43356e")
const INK := Color("#231c42")
const THREAD := Color("#39dbcf")
const TINT := {"pants":LEATHER,"runner_legs":LEAF,"weave_legs":INDIGO}
const PANELS := 12
static var garments := {}
static var skins := {}
static var outfits := {}

static func release():
	garments.clear()
	skins.clear()
	outfits.clear()

# The older outfits are one mesh. Remap their trouser palette and exposed
# thighs to the white swatch of the atlas, with the fabric color per vertex.
# A cached copy keeps each player's original texture and skeleton untouched.
static func dye_waist(rig: Skeleton3D, model: int, base_id: String):
	var body := rig.find_child("char-*",false,false) as MeshInstance3D
	if not body: return
	if base_id.is_empty():
		if body.has_meta("unworn_mesh"):
			body.mesh = body.get_meta("unworn_mesh")
			body.remove_meta("unworn_mesh")
		return
	if not body.has_meta("unworn_mesh"): body.set_meta("unworn_mesh",body.mesh)
	var key := "%d/%s" % [model,base_id]
	if not outfits.has(key):
		var source: Mesh = body.get_meta("unworn_mesh")
		var data := source.surface_get_arrays(0)
		var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
		var colors := PackedColorArray()
		colors.resize(points.size())
		colors.fill(Color.WHITE)
		var tint: Color = TINT[base_id]
		for i in points.size():
			var cell := Vector2i(uv[i]*8)
			var fabric := cell.y == 2 and cell.x < 2
			var skin := cell == Vector2i.ZERO and points[i].y > 0.165 and points[i].y < 0.77
			if fabric or skin:
				uv[i] = Vector2(4.5,0.5)/8.0
				colors[i] = tint.darkened(0.25) if cell.x == 1 else tint
		data[Mesh.ARRAY_TEX_UV] = uv
		data[Mesh.ARRAY_COLOR] = colors
		var copy := ArrayMesh.new()
		copy.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		var palette := source.surface_get_material(0).duplicate() as StandardMaterial3D
		palette.vertex_color_use_as_albedo = true
		palette.vertex_color_is_srgb = true
		copy.surface_set_material(0,palette)
		outfits[key] = copy
	body.mesh = outfits[key]

static func dress(actor: Node3D, base_id: String):
	if not TINT.has(base_id): base_id = ""
	if actor.get_meta("legs_id","") == base_id: return
	actor.set_meta("legs_id",base_id)
	var rig: Skeleton3D = actor.get_meta("rig")
	var model: int = actor.get_meta("model_id")
	var build := mini(3,model / 6)
	if build < 3: dye_waist(rig,model,base_id)
	var outfit := rig.get_node_or_null("Legwear") as MeshInstance3D
	if base_id.is_empty():
		if outfit: outfit.hide()
		return
	var key := "%d/%s" % [build,base_id]
	if not skins.has(build):
		var skin := Skin.new()
		var bones := ["upperleg.r","lowerleg.r","upperleg.l","lowerleg.l"] if build == 3 else ["UpperLeg.R","LowerLeg.R","UpperLeg.L","LowerLeg.L"]
		for name in bones:
			var rest := rig.get_bone_global_rest(rig.find_bone(name))
			skin.add_named_bind(name,rest.affine_inverse())
		skins[build] = skin
	if not garments.has(key):
		garments[key] = Tailor.new().sew(rig,build,base_id)
	if not outfit:
		outfit = MeshInstance3D.new()
		outfit.name = "Legwear"
		outfit.skeleton = NodePath("..")
		outfit.skin = skins[build]
		rig.add_child(outfit)
	outfit.mesh = garments[key]
	outfit.show()

class Tailor:
	var cloth := SurfaceTool.new()
	var knee: float
	var ankle: float
	var top: float
	var center: float
	var z: float
	var radius: float
	var depth: float
	var side: int


	func sew(rig: Skeleton3D, build: int, id: String) -> ArrayMesh:
		var hero := build == 3
		var bend := rig.get_bone_global_rest(rig.find_bone("lowerleg.l" if hero else "LowerLeg.L")).origin
		knee = bend.y
		ankle = [0.124,0.13,0.125,0.148][build]
		top = [0.743,0.796,0.711,0.504][build]
		center = bend.x
		z = [0.0,0.0,-0.005,0.008][build]
		radius = [0.096,0.119,0.118,0.125][build]
		depth = [0.102,0.131,0.146,0.129][build]
		cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
		for direction in [-1,1]:
			side = direction
			leg(id)
		cloth.index()
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.vertex_color_is_srgb = true
		material.roughness = 0.86
		cloth.set_material(material)
		return cloth.commit()

	# Heights are relative to the knee. Blend the two leg bones through the bend.
	func point(phase: float, h: float, width: float) -> Vector3:
		var y := knee + h * ((top-knee) if h > 0 else (knee-ankle))
		var angle := phase*TAU/PANELS
		return Vector3(side*center + sin(angle)*radius*width,y,z+cos(angle)*depth*width)

	func vertex(p: Vector3):
		var bone := 0 if side < 0 else 2
		var weight := smoothstep(knee-0.052,knee+0.052,p.y)
		cloth.set_bones(PackedInt32Array([bone,bone+1,0,0]))
		cloth.set_weights(PackedFloat32Array([weight,1.0-weight,0,0]))
		cloth.add_vertex(p)

	func panel(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color):
		cloth.set_normal((b-a).cross(d-a).normalized())
		cloth.set_color(color)
		for p in [a,d,c,a,c,b]: vertex(p)

	func band(bottom: float, low_width: float, upper: float, high_width: float, color: Color, tilt := 0.0):
		for i in PANELS:
			var a := tilt*side*sin(i*TAU/PANELS)
			var b := tilt*side*sin((i+1)*TAU/PANELS)
			panel(point(i,bottom+a,low_width),point(i+1,bottom+b,low_width),
				point(i+1,upper+b,high_width),point(i,upper+a,high_width),color)

	func leg(id: String):
		var cloth_tint: Color = TINT[id]
		var arcane := id == "weave_legs"
		var edge := INK if arcane else CUFF
		var trim := GOLD if arcane else HEM
		band(-1.0,0.64,-0.95,1.085,edge)
		band(-0.95,1.085,-0.86,1.085,edge)
		band(-0.86,1.085,-0.8,1.085,trim)
		band(-0.8,1.085,-0.72,1.085,edge)
		band(-0.72,1.085,-0.67,1.0,trim)
		band(-0.67,1,-0.19,1,cloth_tint)
		band(-0.19,1,0.0,1.025,cloth_tint)
		band(0.0,1.025,0.2,1.0,cloth_tint)
		band(0.2,1.0,0.8,1.02,cloth_tint)
		band(0.8,1.02,1.0,0.7,cloth_tint.darkened(0.2))
		if arcane:
			band(-.42,1.04,-.09,1.055,INK)
			band(-.09,1.055,-.02,1.055,THREAD)
			band(-.02,1.055,.16,1.04,INK)
			for row in [[.72,.45,1.11,GOLD],[.49,.33,1.17,INK],[.29,.21,1.22,THREAD]]:
				panel(point(-row[0],-.04,row[2]),point(0,-row[1],row[2]),
					point(row[0],-.04,row[2]),point(0,row[1]*.65,row[2]),row[3])
		elif id == "runner_legs":
			for h: float in [-0.46,-0.07]:
				band(h,1.04,h+0.05,1.067,HEM,0.14)
				band(h+0.05,1.067,h+0.18,1.067,GOLD,0.14)
				band(h+0.18,1.067,h+0.21,1.04,STITCH,0.14)
		else:
			patch(-0.49,0.28,1.05,1.0,CUFF)
			patch(-0.4,0.19,1.1,0.89,Color("#c97b44"))
			for seam: float in [-0.75,0.45]:
				panel(point(seam,-0.05,1.14),point(seam+0.3,-0.05,1.14),
					point(seam+0.3,0.14,1.14),point(seam,0.14,1.14),STITCH)

	func patch(low: float, high: float, width: float, span: float, color: Color):
		for i in range(-2,2):
			var a := i*span
			var b := (i+1)*span
			for range_y in [Vector2(low,0),Vector2(0,high)]:
				panel(point(a,range_y.x,width),point(b,range_y.x,width),
					point(b,range_y.y,width),point(a,range_y.y,width),color)
