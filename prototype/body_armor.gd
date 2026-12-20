extends RefCounted

# Chest-bone coordinates in thousandths of the source model units.
# Hem and shoulder heights, half-width, front (hem, breast, collar), back.
# The three colour variants of each older build have the same silhouette.
const FIT := [
	[-192,305,252,268,262,213,197],
	[-105,301,238,245,287,247,180],
	[-178,337,306,256,316,272,228],
	[-100,337,276,242,341,290,217],
	[-190,339,367,492,451,306,248],
	[-107,332,333,429,465,362,239],
	# All six modern heroes wear the same fitted base under their gear.
	[-393,180,359,281,265,233,281]
]

static var meshes := {}
static var skins := {}
static var finish: StandardMaterial3D

static func release():
	meshes.clear()
	skins.clear()
	finish = null

static func dress(actor: Node3D, base_id: String):
	var model: int = actor.get_meta("model_id",-1)
	if model < 0 or model >= 24 or not actor.has_meta("rig"): return
	var id := base_id if base_id in ["leather_armor","iron_armor","arcanist_robe"] else ""
	if actor.get_meta("armor_id","") == id: return
	var rig: Skeleton3D = actor.get_meta("rig")
	var bone := rig.find_bone("Chest" if model < 18 else "chest")
	if bone < 0: return
	actor.set_meta("armor_id",id)
	var socket := rig.get_node_or_null("BodyArmor") as MeshInstance3D
	if id.is_empty():
		if socket: socket.hide()
		return
	if not socket:
		socket = MeshInstance3D.new()
		socket.name = "BodyArmor"
		var build := mini(model / 6,3)
		if not skins.has(build):
			skins[build] = make_skin(rig,bone,model >= 18)
		socket.skin = skins[build]
		socket.skeleton = NodePath("..")
		rig.add_child(socket)
	var fit := mini(model / 3,6)
	var key := "%s/%d" % [id,fit]
	if not meshes.has(key):
		if not finish:
			finish = StandardMaterial3D.new()
			finish.vertex_color_use_as_albedo = true
			finish.vertex_color_is_srgb = true
			finish.metallic = 0.14
			finish.roughness = 0.51
		meshes[key] = Cuirass.new(fit).build(id,finish)
	socket.mesh = meshes[key]
	socket.show()

# Hero sleeves are already built in the same T-pose as the base shirt.
# Only the old rigs still need their pauldrons rotated out for skinning.
static func make_skin(rig: Skeleton3D, chest: int, hero: bool) -> Skin:
	var skin := Skin.new()
	var rest := rig.get_bone_global_rest(chest)
	var waist := rig.get_bone_parent(chest)
	skin.add_named_bind(rig.get_bone_name(chest),Transform3D.IDENTITY)
	skin.add_named_bind(rig.get_bone_name(waist),rig.get_bone_global_rest(waist).affine_inverse()*rest)
	for side in [1,-1]:
		var arm := "UpperArm.L" if side > 0 else "UpperArm.R"
		if hero: arm = arm.to_lower()
		var bind := rig.get_bone_global_rest(rig.find_bone(arm)).affine_inverse()*rest
		if not hero:
			var pivot := bind.affine_inverse().origin
			var rot := Basis(Vector3.BACK,side*deg_to_rad(70))
			bind *= Transform3D(rot,pivot-rot*pivot)
		skin.add_named_bind(arm,bind)
	return skin

# All outfits share the same neckline. Lay the necklace over that surface.
static func pendant_fit(fit: int) -> Array:
	var shell := Cuirass.new(fit)
	var centre := shell.point(0,.78,29)
	var top := shell.point(0,.88,29)
	var slope := (top.z - centre.z)/(top.y - centre.y)
	return [centre,shell.width*.155,slope,shell.point(.19,.91,25),
			shell.point(.35,1,19),shell.point(.50,1.13,-116)]

class Cuirass:
	const LINER := Color("#28232b")
	const BRASS := Color("#df9b44")
	const GOLD := Color("#ffd179")
	const STRAP := Color("#5d3024")
	const EDGE := Color("#311c1e")
	const INDIGO := Color("#493781")
	const INK := Color("#231c42")
	const THREAD := Color("#39dbcf")
	var tool := SurfaceTool.new()
	var hem: float
	var shoulder: float
	var width: float
	var front: Vector3
	var back: float
	var hero: bool
	var shoulder_plate := false
	var weights := PackedFloat32Array([1,0,0,0])

	func _init(fit: int):
		var dim: Array = FIT[fit]
		hem = dim[0]
		shoulder = dim[1]
		width = dim[2]
		front = Vector3(dim[3],dim[4],dim[5])
		back = dim[6]
		hero = fit >= 6

	func build(id: String, material: Material) -> ArrayMesh:
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(material)
		tool.set_bones(PackedInt32Array([0,1,0,0]))
		var steel := id == "iron_armor"
		var robe := id == "arcanist_robe"
		var main := INDIGO if robe else Color("#7799b7") if steel else Color("#a3502c")
		var rim := GOLD if robe else Color("#c4deec") if steel else Color("#cd7940")
		if robe:
			vestment()
		else:
			breastplate(main,rim,steel)
		shoulder_plate = true
		var sleeve := 1.0 if hero else .84
		tool.set_weights(PackedFloat32Array([1-sleeve,0,sleeve,0]))
		for side in [-1,1]:
			tool.set_bones(PackedInt32Array([0,1,3 if side < 0 else 2,0]))
			if hero:
				sleeve_cap(side,main,rim,steel,robe)
			else:
				pauldron(side,main,rim,steel,robe)
		tool.index()
		return tool.commit()

	func breastplate(main: Color, rim: Color, steel: bool):
		var low := Color("#455777") if steel else STRAP
		# Overlapping lames, breastplate and a turned inner edge at the neck.
		band(0,-78,0,0,LINER)
		band(0,0,.06,0,LINER)
		band(.06,0,.09,7,rim)
		band(.09,7,.21,0,low)
		band(.21,0,.23,13,LINER)
		band(.23,13,.27,13,rim)
		band(.27,13,.39,0,main.darkened(.16))
		band(.39,0,.41,14,LINER)
		band(.41,14,.49,20,BRASS if steel else rim)
		band(.49,20,.52,10,GOLD if steel else main)
		band(.52,10,.89,2,main)
		band(.89,2,.92,9,low)
		band(.92,9,.96,9,BRASS if steel else STRAP)
		band(.96,9,1,4,rim)
		band(1,4,1.13,-116,LINER)
		if steel:
			var left := point(-.069,.56,7)
			var right := point(.069,.56,7)
			var tip := point(0,.52,23)
			var peak := point(0,.89,16)
			tri(left,peak,tip,rim)
			tri(tip,peak,right,low)
		else:
			sash()
			stud(point(-.57,.33,26),width*.05,BRASS)
			stud(point(.57,.7,24),width*.05,BRASS)

	func vestment():
		band(0,-78,0,0,INK)
		band(0,0,.03,0,BRASS)
		band(.03,0,.09,0,INK)
		band(.09,0,.11,0,THREAD)
		band(.11,0,.28,-7,INDIGO)
		band(.28,-7,.30,6,GOLD)
		band(.30,6,.41,6,INK)
		band(.41,6,.44,0,BRASS)
		band(.44,0,.86,0,INDIGO)
		band(.86,0,.89,2,THREAD)
		band(.89,2,.97,7,INK)
		band(.97,7,1,4,GOLD)
		band(1,4,1.13,-116,INK)
		for angle: float in [0.0,PI]:
			for row in [[.17,.145,10,BRASS],[.13,.115,16,GOLD],[.10,.086,22,INK],[.067,.056,27,THREAD]]:
				# Keep the clasp upright even on a deeply curved hem.
				var centre := point(angle,.35,row[2])
				var offset := Vector3.RIGHT * cos(angle) * width * float(row[0])
				quad(centre-offset,point(angle,.35+row[1],row[2]),
					centre+offset,point(angle,.35-row[1],row[2]),row[3])

	# Angle around the chest, relative height from the waist, surface relief.
	func point(angle: float, h: float, relief := 0.0) -> Vector3:
		var x := sin(angle)
		var z := cos(angle)
		var dip := maxf(0,1.0-absf(x)*1.5) if z > 0 else 0.0
		# Close the collar above the shirt without covering the chin.
		if hero and h >= 1.13:
			return Vector3(x*228,246-24*dip,z*179)
		var cut := dip*(.08+.1*h+.093*sin(h*PI))+.22*pow(absf(x),5)*h
		if hero: cut = dip*(.04+.04*h)+.10*pow(absf(x),5)*h
		var y := lerpf(hem,shoulder,h-cut)
		var w := width * (1-.05*maxf(0,h-.51)*2)
		var d := front.x + (front.y-front.x)*h*2 if h < .5 else lerpf(front.y,front.z,h*2-1)
		if z < 0 and not hero: d = back * (1-.10*h)
		return Vector3(x*(w+relief),y,z*(d+relief))

	func vertex(p: Vector3):
		if not shoulder_plate:
			var waist := smoothstep(-90,-340,p.y) if hero else smoothstep(97,-207,p.y)
			weights[0] = 1-waist
			weights[1] = waist
			tool.set_weights(weights)
		tool.add_vertex(p*.001)

	func tri(a: Vector3,b: Vector3,c: Vector3,color: Color):
		tool.set_color(color)
		tool.set_normal((c-a).cross(b-a).normalized())
		vertex(a)
		vertex(b)
		vertex(c)

	func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,color: Color):
		tri(a,b,c,color)
		tri(c,d,a,color)

	func band(bottom: float,depth: float,top: float,height: float,color: Color):
		for n in 16:
			var a := n*TAU/16
			var b := (n+1)*TAU/16
			quad(point(a,bottom,depth),point(a,top,height),point(b,top,height),point(b,bottom,depth),color)

	func strap(angle: float, shift: float, offset: float) -> Vector3:
		var a := angle + shift*.47
		var h := .52-.34*angle+shift
		var y := lerpf(hem,shoulder,h)
		for _step in 2:
			h += (y-point(a,h).y)/(shoulder-hem)
		return point(a,h,offset-100*smoothstep(.72,.93,-angle)-100*smoothstep(1.02,1.25,angle))

	func strip(a: float,b: float,w: float,depth: float,color: Color):
		quad(strap(a,-w,depth),strap(a,w,depth),strap(b,w,depth),strap(b,-w,depth),color)

	func sash():
		for j in range(-5,7):
			var a := j*.18
			strip(a,a+.18,.087,26,EDGE)
			strip(a,a+.18,.068,29,STRAP)
		strip(-.50,-.22,.11,36,BRASS)
		strip(-.45,-.27,.066,40,EDGE)
		strip(-.38,-.22,.018,43,GOLD)

	func stud(p: Vector3,r: float,color: Color):
		for i in 6:
			var a := TAU*i/6
			var b := TAU*(i+1)/6
			tri(p+Vector3(sin(a),cos(a),-.4)*r,p+Vector3(sin(b),cos(b),-.4)*r,p+Vector3(0,0,.8)*r,color)

	func sleeve_cap(side: int,main: Color,rim: Color,steel: bool,robe: bool):
		var edge := INK if robe else BRASS if steel else EDGE
		var padding := 18.0 if steel else -10.0 if robe else 0.0
		var previous := PackedVector3Array()
		for row in [[118,96,main],[196,158,main],[242,163,rim],[363,158,main],
				[374,171,rim],[407,171,edge],[414,158,rim],[414,68,LINER]]:
			var ring := PackedVector3Array()
			for i in 12:
				var phase := side*TAU*i/12
				var r: float = row[1] + padding
				ring.append(Vector3(side*row[0],134+r*sin(phase),r*cos(phase)-6))
			if not previous.is_empty():
				for i in 12:
					quad(previous[i-1],previous[i],ring[i],ring[i-1],row[2])
			previous = ring

	func pauldron(side: int,main: Color,rim: Color,steel: bool,robe: bool):
		var size := minf(width * .59,160.0)
		var pivot := Vector3(side*width*.91,shoulder-size*.36,18)
		var last := PackedVector3Array()
		for row in [[0,-.52,LINER],[1,-.47,LINER],[1,-.18,INK if robe else BRASS if steel else EDGE],
				[.96,-.11,GOLD if steel else rim],[.8,.26,main],[.56,.44,rim],[0,.49,main]]:
			var ring := PackedVector3Array()
			for i in 8:
				var x := sin(TAU*i/8)*float(row[0])
				ring.append(pivot+size*Vector3(x,float(row[1])-.47*x*side,cos(TAU*i/8)*float(row[0])*1.31))
			if not last.is_empty():
				for i in 8:
					if ring[i] != ring[i-1]: tri(last[i-1],ring[i-1],ring[i],row[2])
					if last[i] != last[i-1]: tri(ring[i],last[i],last[i-1],row[2])
			last = ring
		if not steel: stud(pivot+size*Vector3(0,-.25,1.31),size*.12,THREAD if robe else GOLD)
