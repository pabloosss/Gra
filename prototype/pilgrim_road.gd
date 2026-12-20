extends RefCounted

const Backroads := preload("res://backroads.gd")
const DENSITY := 4 # texels per metre
const RANGE := 3.2
const CAMP_RANGE := 5.0
# At the midpoint of the old wheel track, the bridge and the shallow water
# beneath it share their local coordinate frame.
const FORD := Vector2(-6.5,-48.5)
const FORD_AXIS := Vector2(11,19)

static func main_roads(world: Node3D) -> Array[MeshInstance3D]:
	var roads: Array[MeshInstance3D] = []
	for child in world.get_children():
		if child is MeshInstance3D and child.name.begins_with("Droga"):
			roads.append(child)
	return roads

# A single field on the actual ground. Each channel stores proximity to the
# nearest paved segment, dirt trail, or campsite. The maximum is independent of
# drawing order, including at a fork or a crossing with another trail.
static func mark(data: PackedByteArray, size: Vector2i, a: Vector2, b: Vector2, channel: int):
	var radius := (CAMP_RANGE if channel == 2 else RANGE) * DENSITY
	var pad := Vector2.ONE * radius
	var start := Vector2i((a.min(b) - pad).floor()).max(Vector2i.ZERO)
	var end := Vector2i((a.max(b) + pad).ceil()).min(size)
	var edge := b - a
	var inverse := 1.0 / maxf(edge.length_squared(),0.001)
	for y in range(start.y,end.y):
		var index := (y * size.x + start.x) * 3 + channel
		for x in range(start.x,end.x):
			var delta := Vector2(x+0.5,y+0.5) - a
			var distance := (delta - edge * clampf(delta.dot(edge)*inverse,0.0,1.0)).length()
			if distance < radius:
				data[index] = maxi(data[index],roundi(255.0 * (1.0 - distance/radius)))
			index += 3

static func lay(world: Node3D):
	var ground := world.get_node("Ziemia") as MeshInstance3D
	var floor_size := (ground.mesh as BoxMesh).size
	var area := Vector2(floor_size.x,floor_size.z)
	var origin := Vector2(ground.position.x,ground.position.z) - area*0.5
	var size := Vector2i(area * DENSITY)
	var pixels := PackedByteArray()
	pixels.resize(size.x * size.y * 3)
	var road := ShaderMaterial.new()
	road.shader = preload("res://art/trakt/frontier.gdshader")
	# Preserve authored centre lines for the atlas and verge props. Render
	# everything on Ziemia so no overlapping faces or raised edges remain.
	for path in main_roads(world):
		var length := (path.mesh as BoxMesh).size.z
		var extent := path.basis.z * length * 0.5
		var center := Vector2(path.position.x,path.position.z) - origin
		var half := Vector2(extent.x,extent.z)
		mark(pixels,size,(center-half)*DENSITY,(center+half)*DENSITY,0)
		path.material_override = road
		path.hide()
	var plaza := world.get_node("Dziedziniec") as MeshInstance3D
	var yard := (plaza.mesh as BoxMesh).size
	road.set_shader_parameter("courtyard",Vector4(plaza.position.x,plaza.position.z,yard.x*0.5,yard.z*0.5))
	plaza.material_override = road
	plaza.hide()
	for route: Array in Backroads.TRAILS.values():
		for i in range(1,route.size()):
			mark(pixels,size,(route[i-1]-origin)*DENSITY,(route[i]-origin)*DENSITY,1)
	for camp: Array in Backroads.CAMPS.values():
		var point: Vector2 = (camp[0]-origin)*DENSITY
		mark(pixels,size,point,point,2)

	# Worn earth around the existing orc bonfire, beside the eastern ridge.
	var bonfire := (world.get_node("ObozOrkow") as Node3D).position
	var campfire := (Vector2(bonfire.x,bonfire.z)-origin)*DENSITY
	mark(pixels,size,campfire,campfire,2)

	var distances := Image.create_from_data(size.x,size.y,false,Image.FORMAT_RGB8,pixels)
	distances.generate_mipmaps()
	road.set_shader_parameter("routes",ImageTexture.create_from_image(distances))
	road.set_shader_parameter("bounds",Vector4(origin.x,origin.y,area.x,area.y))
	var along := FORD_AXIS.normalized()
	road.set_shader_parameter("ford",Vector4(FORD.x,FORD.y,along.x,along.y))
	road.set_shader_parameter("reach",Vector3(RANGE,RANGE,CAMP_RANGE))
	# Keep the original grain import untouched. Mipmaps prevent the grit and
	# small stones from sparkling in the distance as the player walks.
	var grain := preload("res://art/trakt/grain.png").get_image()
	if grain:
		grain.generate_mipmaps()
		road.set_shader_parameter("grain",ImageTexture.create_from_image(grain))
	ground.material_override = road
	plant_verges(ground,distances,origin)

# One shared tuft and one opaque draw for the whole network. Keep the centre
# clear even where two paths are close enough for their shoulders to overlap.
static func plant_verges(ground: MeshInstance3D, distances: Image, origin: Vector2):
	var rng := RandomNumberGenerator.new()
	rng.seed = 73819
	var grass := SurfaceTool.new()
	grass.begin(Mesh.PRIMITIVE_TRIANGLES)
	for blade in 12:
		var ray := Vector3.RIGHT.rotated(Vector3.UP,blade*2.4)
		var root := ray * rng.randf_range(0.01,0.135) - Vector3.UP*0.012
		var rim := ray.cross(Vector3.UP)*rng.randf_range(0.017,0.041)
		var tip := root + ray*rng.randf_range(0.055,0.224) + Vector3.UP*rng.randf_range(0.19,0.51)
		grass.set_normal(Vector3.UP)
		grass.set_color(Color(0.54,0.51,0.48))
		grass.add_vertex(root-rim)
		grass.add_vertex(root+rim)
		grass.set_color(Color(1.0,0.96,0.78))
		grass.add_vertex(tip)
	var surface := StandardMaterial3D.new()
	surface.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.vertex_color_use_as_albedo = true
	surface.roughness = 1.0
	surface.vertex_color_is_srgb = true
	grass.set_material(surface)
	var points := PackedVector2Array()
	for route: Array in Backroads.TRAILS.values():
		for i in range(1,route.size()):
			var start: Vector2 = route[i-1]
			var edge: Vector2 = route[i]-start
			var normal := edge.normalized().orthogonal()
			for j in int(edge.length()*2.2):
				var side := -1.0 if j%2 else 1.0
				var base := start + rng.randf()*edge + normal*side*rng.randf_range(1.39,2.38)
				for k in rng.randi_range(1,4):
					var p := base + Vector2.from_angle(rng.randf()*TAU)*rng.randf()*0.54
					var sample := Vector2i((p-origin)*DENSITY)
					if not Rect2i(Vector2i.ZERO,distances.get_size()).has_point(sample): continue
					var coverage := distances.get_pixelv(sample)
					if coverage.r > 0.1 or coverage.g > 0.574 or coverage.b > 0.4: continue
					points.append(p)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = grass.commit()
	batch.use_colors = true
	batch.instance_count = points.size()
	for i in points.size():
		var p := points[i]
		var tint := Color("#ceac66") if p.x < 0 else Color("#bc8560")
		if p.x < -21: tint = Color("#99b371")
		var basis := Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(0.36,1.16))
		batch.set_instance_transform(i,Transform3D(basis,Vector3(p.x,0,p.y)-ground.position))
		batch.set_instance_color(i,tint.darkened(rng.randf_range(0.0,0.21)))
	var verge := MultiMeshInstance3D.new()
	verge.name = "Pobocza"
	verge.multimesh = batch
	verge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.add_child(verge)
