extends RefCounted

# Each source uses a different subset of the same 8 × 4 gradient atlas.
# Map just those swatches, keeping the original UVs, shading and bow morph.
const FINISHES := {
	"iron":["#817486","#37323c","#161622"],
	"gold":["#fff4bf","#e49b39","#6a321c"],
	"ivory":["#fffde7","#ecdba9","#93734d"],
	"silver":["#fcffff","#b8cee6","#53617b"],
	"leather":["#964b40","#54242a","#29101a"],
	"ash":["#605153","#362331","#16131c"],
	"vine":["#76eaa3","#217459","#093834"],
	"plum":["#b08df4","#66379b","#322147"],
	"fire":["#fff599","#ff8626","#e7320c"],
	"opal":["#eeffff","#6ce8ff","#1785df"],
	"star":["#fff6ff","#e2baff","#8c46f7"],
	"jade":["#d3ffb0","#5cffad","#0aaa79"],
	"blood":["#ffc1b6","#ff334d","#a50628"],
	"soul":["#e7fffc","#3ff6e2","#069b99"]
}
# The two unused upper swatches are reserved for the new settings and gems.
const METAL := 0
const JEWEL := 1
const PALETTE := {
	"pyre_axe": {METAL:"gold",JEWEL:"fire",14:"iron",21:"fire",20:"ash",22:"leather"},
	"oath_blade": {METAL:"gold",JEWEL:"opal",14:"ivory",24:"ash"},
	"star_staff": {METAL:"gold",JEWEL:"star",10:"gold",18:"star",21:"plum",20:"ash"},
	"thorn_bow": {METAL:"gold",JEWEL:"jade",14:"gold",24:"jade",20:"vine",23:"vine",22:"ash",21:"jade"},
	"dusk_dagger": {METAL:"silver",JEWEL:"blood",13:"silver",20:"leather"},
	"grave_wand": {METAL:"ivory",JEWEL:"soul",14:"ivory",18:"soul",22:"ash",20:"gold"}
}
static var materials := {}
static var settings := {}
static var beacon: GradientTexture2D

# Draw only when a legendary is on the ground. The narrow billboard is
# separate from the icon so the crosshair still tests the actual pickup.
static func mark_loot(icon: Sprite3D):
	if not beacon:
		beacon = GradientTexture2D.new()
		beacon.width = 64
		beacon.height = 256
		beacon.fill = GradientTexture2D.FILL_RADIAL
		beacon.fill_from = Vector2(0.5,1.0)
		beacon.fill_to = Vector2(0.9,0.05)
		beacon.gradient = Gradient.new()
		beacon.gradient.offsets = PackedFloat32Array([0.0,0.11,0.42,1.0])
		beacon.gradient.colors = PackedColorArray([Color("#fff5c3ee"),Color("#ffc64c99"),Color("#ff88104f"),Color("#ff630000")])
	var light := Sprite3D.new()
	light.name = "LegendBeam"
	light.texture = beacon
	light.pixel_size = 0.008
	light.position.y = 0.80
	light.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light.visibility_range_end = 32
	light.render_priority = -1
	icon.add_child(light)
	var pulse := light.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	pulse.tween_property(light,"modulate:a",0.58,0.85)
	pulse.tween_property(light,"modulate:a",1.0,0.85)

static func tint(model: Node3D, id: String):
	if not materials.has(id):
		materials[id] = finish(PALETTE[id])
	# Only the instance changes. Ordinary weapons can share the imported mesh.
	var original: MeshInstance3D = model.find_children("*","MeshInstance3D",true,false).front()
	original.set_surface_override_material(0,materials[id])

static func apply(model: Node3D, id: String):
	if not PALETTE.has(id): return
	tint(model,id)
	if not settings.has(id): settings[id] = setting(id,materials[id])
	var detail := MeshInstance3D.new()
	detail.name = "Inlay"
	detail.mesh = settings[id]
	model.add_child(detail)

static func finish(palette: Dictionary) -> StandardMaterial3D:
	var atlas := Image.create(64,128,false,Image.FORMAT_RGB8)
	var light := Image.create(64,128,false,Image.FORMAT_RGB8)
	for tile: int in palette:
		var colors: Array = FINISHES[palette[tile]]
		var jewel: bool = palette[tile] == palette[JEWEL]
		for row in 32:
			var t := row / 31.0
			var shade := Color(colors[0]).lerp(Color(colors[1]),minf(t*2,1.0))
			var rect := Rect2i(tile%8*8,tile/8*32+row,8,1)
			shade = shade.lerp(Color(colors[2]),maxf(t*2-1,0.0))
			atlas.fill_rect(rect,shade)
			light.fill_rect(rect,shade if jewel else shade.darkened(0.52))
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(atlas)
	mat.emission_enabled = true
	mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	mat.emission_texture = ImageTexture.create_from_image(light)
	mat.emission = Color.WHITE
	mat.emission_energy_multiplier = 0.72
	mat.roughness = 0.49
	mat.metallic = 0.16
	return mat

# A single batch of faceted stones, collars and spines in the original weapon
# coordinates. The first-person fitting pass scales the axe and its inlay together.
static func setting(id: String, mat: Material) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(mat)
	for side in [-1,1]:
		match id:
			"pyre_axe":
				stone(tool,Vector3(0,0.98,side*0.115),Vector3(0.13,0.22,0.065),METAL)
				stone(tool,Vector3(0,0.98,side*0.155),Vector3(0.07,0.15,0.046),JEWEL)
				for edge in [-1,1]:
					stone(tool,Vector3(edge*0.405,0.92,side*0.053),Vector3(0.05,0.21,0.022),JEWEL,edge*0.19)
			"oath_blade":
				stone(tool,Vector3(side*0.118,0.39,0),Vector3(0.053,0.24,0.064),METAL,-0.25*side)
				stone(tool,Vector3(0,0.27,side*0.177),Vector3(0.1,0.139,0.061),METAL)
				stone(tool,Vector3(0,0.27,side*0.211),Vector3(0.055,0.088,0.049),JEWEL)
			"star_staff":
				stone(tool,Vector3(0,1.12,side*0.096),Vector3(0.23,0.052,0.05),JEWEL)
				stone(tool,Vector3(0,1.12,side*0.127),Vector3(0.056,0.23,0.043),JEWEL)
				stone(tool,Vector3(side*0.245,1.139,0),Vector3(0.051,0.174,0.058),METAL,side*0.35)
			"thorn_bow":
				# Thorns grow on the rigid limbs, clear of the string and nock.
				for x in [0.33,0.48]:
					stone(tool,Vector3(side*x,0,0.188),Vector3(0.047,0.173,0.041),METAL,-side*0.47,PI/2)
				stone(tool,Vector3(side*0.323,0,0.159),Vector3(0.093,0.056,0.078),JEWEL)
			"dusk_dagger":
				stone(tool,Vector3(0,0.267,side*0.04),Vector3(0.073,0.121,0.044),JEWEL)
				stone(tool,Vector3(side*0.157,0.329,0),Vector3(0.038,0.106,0.049),JEWEL,-side*0.67)
			"grave_wand":
				stone(tool,Vector3(side*0.109,0.574,0),Vector3(0.036,0.122,0.042),METAL,-side*0.38)
				stone(tool,Vector3(side*0.123,0.726,0),Vector3(0.027,0.105,0.031),METAL,side*0.33)
				stone(tool,Vector3(0,0.491,side*0.088),Vector3(0.045,0.074,0.026),JEWEL)
	tool.generate_normals()
	tool.index()
	return tool.commit()

static func stone(tool: SurfaceTool, center: Vector3, radii: Vector3, tile: int, turn := 0.0, tilt := 0.0):
	var basis := Basis(Vector3.RIGHT,tilt)*Basis(Vector3.BACK,turn)
	var ring := [Vector3.RIGHT,Vector3.BACK,Vector3.LEFT,Vector3.FORWARD]
	for i in 4:
		var a: Vector3 = ring[i]
		var b: Vector3 = ring[(i+1)%4]
		for point: Vector3 in [Vector3.UP,a,b,Vector3.DOWN,b,a]:
			tool.set_uv(Vector2((tile+0.5)/8.0,0.125-point.y*0.102))
			tool.add_vertex(center + basis*(point*radii))
