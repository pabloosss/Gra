extends "res://pilgrim_trail.gd"

# Reuse the same batched beams, lanterns and contact shadows as the surface.
# All scenery uses local mine coordinates and the existing movement grid.
const RUST := Color("#895432")
const MICA := Color("#6efff3")
const AURA := Color("#ff963a")
const EDGE := Color("#59606e")
const NAIL := Color("#ada285")
var glow_batch := SurfaceTool.new()
var rng := RandomNumberGenerator.new()
var rubble: Array[Transform3D] = []
var tones := PackedColorArray()

func _ready():
	name = "Obudowa"
	rng.seed = 13480
	var room := get_parent() as Node3D
	var mine := room.get_parent()
	for batch in [canvas,glass,shadows,glow_batch]:
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
		batch.set_smooth_group(-1)
	shore(room)
	haulage()
	minerals(room)
	lanterns(room)
	winch((room.get_node("Zyla6") as Node3D).position)
	for tile: Vector2i in mine.cells:
		for side in [Vector2i.UP,Vector2i.LEFT,Vector2i.DOWN,Vector2i.RIGHT]:
			if not mine.cells.has(tile+side):
				var mid: Vector3 = Vector3(tile.x,0,tile.y)*mine.TILE
				chips(mid,Vector3(side.x,0,side.y),mine.TILE*0.5)
	finish(canvas,false)
	finish(glass,true)
	finish(shadows,true)
	var halos := MeshInstance3D.new()
	halos.name = "Luny"
	halos.mesh = glow_batch.commit()
	var haze := ShaderMaterial.new()
	haze.shader = preload("res://art/mine/halo.gdshader")
	halos.material_override = haze
	halos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halos.extra_cull_margin = 2.5
	add_child(halos)
	commit_rubble()

func flare(at: Vector3, radius: float, color: Color):
	glow_batch.set_color(Color(color,radius/2.5))
	for uv: Vector2 in [Vector2(-1,-1),Vector2(-1,1),Vector2(1,1),Vector2(1,1),Vector2(1,-1),Vector2(-1,-1)]:
		glow_batch.set_uv(uv)
		glow_batch.add_vertex(at)

func pebble(at: Vector3, size: Vector3, tone: Color):
	var basis := Basis(Vector3.UP,rng.randf()*TAU)
	basis = basis.rotated(Vector3.RIGHT,rng.randf_range(-0.2,0.2))
	rubble.append(Transform3D(basis.scaled_local(size),at))
	tones.append(tone)

func chips(mid: Vector3, dir: Vector3, depth: float):
	var tangent := dir.cross(Vector3.UP)
	contact(mid + dir*depth,1.6,1.6)
	for i in 9:
		var w := rng.randf_range(0.09,0.24) if i < 4 else rng.randf_range(0.025,0.089)
		var inset := rng.randf_range(0.06,0.39) if i < 4 else rng.randf_range(0.25,1.53)
		var at := mid + dir*(depth-inset) + tangent*rng.randf_range(-depth,depth)
		pebble(at,Vector3(w,w*rng.randf_range(0.4,1.3),w*1.55),SLATE.lerp(STONE,rng.randf()))
	# Break the straight junction of wall and ceiling with overhanging strata.
	for i in 3:
		var at := mid + dir*depth + tangent*rng.randf_range(-depth,depth) + Vector3.UP*4.44
		var width := rng.randf_range(0.65,1.31)
		pebble(at,Vector3(width,rng.randf_range(0.55,1.44),width),SLATE.lerp(ASH,rng.randf()))

func commit_rubble():
	var stone := SphereMesh.new()
	stone.radial_segments = 4
	stone.rings = 1
	stone.radius = 1.0
	stone.height = 2.0
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.94
	stone.material = mat
	var stones := MultiMesh.new()
	stones.transform_format = MultiMesh.TRANSFORM_3D
	stones.use_colors = true
	stones.mesh = stone
	stones.instance_count = rubble.size()
	for i in rubble.size():
		stones.set_instance_transform(i,rubble[i])
		stones.set_instance_color(i,tones[i])
	var cluster := MultiMeshInstance3D.new()
	cluster.name = "Lupki"
	cluster.multimesh = stones
	cluster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cluster)

func trestle(at: Vector3, angle: float, old := false):
	pose = Transform3D(Basis(Vector3.UP,angle),at)
	if not old:
		timber(Vector3(0,3.7,0),Vector3(3.88,0.27,0.30),RUST)
	for sign_dir: float in [-1,1]:
		var foot := sign_dir*1.73
		if not old: timber(Vector3(sign_dir*1.60,1.84,0),Vector3(0.22,3.74,0.22),WOOD,sign_dir*0.072)
		timber(Vector3(sign_dir*1.03,3.17,0),Vector3(0.20,1.36,0.19),RUST,sign_dir*0.76)
		contact(pose*Vector3(foot,0,0),0.66,0.68)
		for y: float in [0.25,2.54,3.34]:
			var x := foot - y*sign_dir*0.072
			timber(Vector3(x,y,0),Vector3(0.26,0.15,0.27),EDGE,sign_dir*0.072)
			timber(Vector3(x,y,0),Vector3(0.082,0.068,0.303),BRASS,sign_dir*0.072)
		timber(Vector3(sign_dir*1.46,3.68,0),Vector3(0.41,0.37,0.34),IRON)
		timber(Vector3(sign_dir*1.46,3.68,0),Vector3(0.14,0.12,0.39),NAIL)
	pose = Transform3D.IDENTITY

func shore(room: Node3D):
	for num in 4:
		var girder := room.get_node("Dzwigar%d" % num) as MeshInstance3D
		trestle(Vector3(0,0,girder.position.z),0.0,true)
	for z in [-20.0,-25.5]: trestle(Vector3(-12,0,z),0)
	for z in [-23.0,-30.0,-34.0]: trestle(Vector3(16,0,z),0)
	for x in [-5.0,2.0]: trestle(Vector3(x,0,-36),PI/2)
	for x in [-8.0,8.0]: trestle(Vector3(x,0,-16),PI/2)
	# Spare joists hang from the entrance beams above the narrow gauge.
	for x in [-1.22,-0.98,1.22]: timber(Vector3(x,3.97,-5.5),Vector3(0.195,0.23,11.37),WOOD)
	for x in [-0.72,0.37]:
		timber(Vector3(x,0.162,-5.7),Vector3(0.092,0.011,12.05),NAIL)
		for i in 11: timber(Vector3(x,0.083,-i*1.15),Vector3(0.218,0.039,0.147),EDGE)
	for x in [-1.0,1.0]:
		timber(Vector3(x*0.76,2.24,1.26),Vector3(0.17,0.71,0.23),WOOD,x*0.77)
	threshold(room)

func threshold(room: Node3D):
	# Backlit silhouettes in the shaft echo the trees above the workings.
	var doorway := room.get_node("LunaWyjscia") as MeshInstance3D
	doorway.hide()
	var daylight := [Color("#538eaa"), Color("#f6c391"), Color("#658fbf")]
	for y in 2:
		for v: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
			glass.set_color(daylight[int(v.y) + y])
			glass.add_vertex(Vector3((v.x-0.5)*1.79, (v.y+y)*1.226,1.42))
	for layer in 2:
		for i in 10:
			var x := rng.randf_range(-0.88,0.88)
			var h := rng.randf_range(0.39,0.91) + 1.27*absf(x) - 0.4*layer
			var z := 1.4-layer*0.02-i*0.001
			glass.set_color(Color("#466278") if layer == 0 else Color("#243951"))
			for j in 4:
				var apex := h*(1.0-j*0.19)
				var w := (0.057 + j*0.053) * h
				glass.add_vertex(Vector3(x,apex,z))
				for side in [-1,1]: glass.add_vertex(Vector3(clampf(x+side*w,-0.89,0.89),apex-h*0.45,z))
	flare(Vector3(0,1.21,1.36),1.69,Color("#facb91"))
	glow(Vector3(0,1.4,1.24),Color("#83dcfa"),5.9,1.7)

func haulage():
	# A broken line of sleepers leads to the abandoned ore cart.
	for i in 7:
		timber(Vector3(19,0.032,-12.1-i*1.18),Vector3(1.7,0.055,0.23),WOOD)
	for sign_dir: float in [-1,1]:
		var side := 19.0 + sign_dir*0.60
		timber(Vector3(side,0.077,-15.73),Vector3(0.075,0.09,7.63),EDGE)
		for y in [0.62,1.23]:
			timber(Vector3(side,y,-18.6),Vector3(0.09,0.086,1.925),EDGE)
			timber(Vector3(19,y,-18.6+sign_dir*0.93),Vector3(1.28,0.085,0.093),EDGE)
		for z in [-19.44,-17.76]:
			timber(Vector3(side,0.927,z),Vector3(0.109,0.72,0.091),BRASS)
		timber(Vector3(side,0.932,-18.6),Vector3(0.081,0.067,1.87),IRON)
	for i in 16:
		var offset := Vector3(rng.randf_range(-0.43,0.43),0,rng.randf_range(-0.72,0.72))
		pebble(Vector3(19,1.28,-18.6)+offset,Vector3(0.23,0.22,0.26),SLATE.lerp(EDGE,rng.randf()))
	contact(Vector3(19,0,-18.6),1.58,2.05)
	for z in [-29.4,-32.7]: contact(Vector3(-16.7,0,z),1.25,2.3)
	contact(Vector3(20.72,0,-12.4),1.78,1.66)
	contact(Vector3(20.82,0,-10.51),1.43,1.51)

func crystal(at: Vector3, axis: Vector3, radius: float):
	var root := axis.normalized()
	var tangent := root.cross(Vector3.BACK).normalized()
	var tip := at + axis
	for i in 5:
		var edge := tangent.rotated(root,TAU*i/5.0)*radius
		var end := tangent.rotated(root,TAU*(i+1)/5.0)*radius
		var tone := MICA.lerp(Color("#106881"),0.19*(i%4))
		var lip := at + axis*0.74
		for p in [lip+edge,at+edge,at+end,at+end,lip+end,lip+edge]:
			glass.set_color(tone if p.y>at.y+axis.y*0.35 else tone.darkened(0.6))
			glass.add_vertex(p)
		glass.set_color(tone.lightened(0.38))
		for p in [lip+edge,lip+end,tip]: glass.add_vertex(p)

func minerals(room: Node3D):
	for num in 9:
		var vein := room.get_node("Zyla%d" % num) as Node3D
		var base := vein.position
		contact(base,1.69,1.41)
		if num != 6:
			for i in 4:
				var quartz := vein.get_node("Kwarc%d" % i) as Node3D
				quartz.hide()
				var axis := quartz.basis.y
				crystal(base+quartz.position-axis*0.36,axis*1.13,0.112)
			flare(base+Vector3.UP*0.96,1.52,Color("#22c6cc"))
			if not vein.has_node("Poswiata"):
				glow(base+Vector3.UP*0.96,Color("#38e6e3"),4.7,1.64)
	# The quest deposit has an iron core rimmed with the largest crystals.
	var ore := room.get_node("Zyla6") as Node3D
	for i in 12:
		var radial := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/12.0)
		var length := rng.randf_range(0.67,1.72)
		crystal(ore.position+radial*0.97,radial*0.47+Vector3.UP*length,0.139)
	flare(ore.position+Vector3.UP*1.51,2.43,MICA)
	for i in 6:
		var a := Vector3(rng.randf_range(-0.43,0.43),0,rng.randf_range(-0.68,0.68))
		crystal(Vector3(19,1.23,-18.6)+a,a*0.29+Vector3.UP*rng.randf_range(0.23,0.64),0.089)
	flare(Vector3(19,1.54,-18.6),1.24,Color("#39deee"))

# Pin the winding gear to the back wall. The hook and cable remain overhead
# so the ore interaction and the patrol underneath stay unobstructed.
func winch(vein: Vector3):
	pose = Transform3D(Basis(Vector3.UP,-PI/2),vein)
	for side: float in [-1,1]:
		var x := 2.45*side
		timber(Vector3(x,2.12,-2.05),Vector3(0.33,4.24,0.30),WOOD)
		timber(Vector3(x,3.66,-0.44),Vector3(0.26,0.29,3.48),WOOD)
		timber(Vector3(x*0.82,3.38,-2.05),Vector3(0.24,1.42,0.29),RUST,0.78*side)
		timber(Vector3(x,3.92,0.42),Vector3(0.4,0.59,0.4),IRON)
		timber(Vector3(x,3.97,0.42),Vector3(0.11,0.14,0.47),BRASS)
	timber(Vector3(0,3.98,0.42),Vector3(5.89,0.31,0.33),RUST)
	timber(Vector3(0,3.92,-2.05),Vector3(5.89,0.34,0.34),RUST)
	rod(Vector3(0,3.97,0.4),Vector3(0,3.97,1.1),0.19,IRON)
	rod(Vector3(0,3.97,0.66),Vector3(0,3.97,0.94),0.47,BRASS)
	rod(Vector3(0,3.97,0.96),Vector3(0,3.97,0.99),0.32,IRON)
	for i in 4:
		timber(Vector3(0,3.97,1.02),Vector3(0.061,0.846,0.067),RUST,PI*i/4.0)
	rod(Vector3(-0.48,3.97,0.77),Vector3(-0.48,2.87,0.77),0.034,TWINE)
	rod(Vector3(0.48,3.97,0.77),Vector3(2.53,3.18,-1.98),0.038,TWINE)
	var p := Vector3(-0.48,2.46,0.77)
	beacon(p,AMBER)
	flare(pose*p,1.6,AURA)
	glow(p,AMBER,5.68,1.87)
	pose = Transform3D.IDENTITY

func lanterns(room: Node3D):
	for i in 6:
		var holder := room.get_node("Kaganiec%d" % i) as Node3D
		var p := holder.position
		contact(p,0.72,0.71)
		for y in [0.13,0.92]:
			rod(p+Vector3.UP*y,p+Vector3.UP*(y+0.08),0.217,IRON)
		if holder.has_node("Plomien"):
			holder.get_node("Plomien").hide()
			beacon(p+Vector3.UP*1.41,AMBER)
		else:
			rod(p+Vector3.UP*1.24,p+Vector3.UP*1.50,0.083,Color("#ffcc69"),0.081,true)
		var light := holder.get_node("Swiatlo") as OmniLight3D
		light.light_energy = 2.13
		light.light_color = Color("#ff9d50")
		light.light_specular = 0.72
		flare(p+Vector3.UP*1.38,1.28,AURA)
		for j in 17:
			var drift := Vector3(rng.randf_range(-1.3,1.3),rng.randf_range(0.8,2.9),rng.randf_range(-1.3,1.3))
			flare(p+drift,rng.randf_range(0.007,0.019),Color("#ffce88"))
	# An old roof hanger lights the miners' abandoned bunks.
	for z in [-28.0,-32.0]:
		timber(Vector3(-17.72,1.98,z),Vector3(0.25,4.0,0.24),WOOD)
		timber(Vector3(-16.59,3.54,z),Vector3(2.55,0.21,0.30),RUST)
		timber(Vector3(-17.26,3.06,z),Vector3(0.21,1.32,0.24),WOOD,-0.8)
	timber(Vector3(-16.31,3.74,-30),Vector3(0.24,0.22,4.65),WOOD)
	var p := Vector3(-16.31,2.52,-30.83)
	rod(p+Vector3.UP*0.42,p+Vector3.UP*1.14,0.026,IRON)
	beacon(p,AMBER)
	flare(p,1.57,AURA)
	glow(p,AURA,6.12,2.35)
	for key in ["Legowiska/Lampka","Probiernia/Lampa","Zyla6/LatarniaGornika"]:
		var light := room.get_node(key+"/Swiatlo") as OmniLight3D
		var local := room.to_local(light.global_position)
		flare(local,1.1,AURA)
