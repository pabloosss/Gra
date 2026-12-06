@tool
extends Node3D

const TITLE := "Wyrobisko Głuchych Żył"
const TILE := 4.0
const WIDTH := 11
const ORIGIN := Vector2(160,0)
const GRID_MIN := Vector2i(-4,-11)
# One square is four metres. The two drifts join behind the last chamber.
const PLAN := [
	"......#####",
	"###...#####",
	"###########",
	"###.....#..",
	"###.....#..",
	".#......#..",
	".#..##.###.",
	".#########.",
	"...###.###.",
	"....#......",
	"....#......",
	"....#......"
]
const EXIT_REACH := 2.45
const ORE_SITE := ^"Wnetrze/Zyla6"
const ORE_REACH := 2.3
const WALL_HEIGHT := 4.5
var paths := AStarGrid2D.new()
var next_cells: Dictionary[Vector4i, Vector2i] = {}
var cells: Array[Vector2i] = []
var environment := Environment.new()

func _ready():
	paths.region = Rect2i(GRID_MIN,Vector2i(WIDTH,PLAN.size()))
	paths.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	paths.update()
	for row in PLAN.size():
		for col in WIDTH:
			var cell := GRID_MIN + Vector2i(col,row)
			var solid: bool = PLAN[row][col] == "."
			paths.set_point_solid(cell,solid)
			if not solid: cells.append(cell)
	build_rock()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#181c24")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#b6bbcb")
	environment.ambient_light_energy = 0.62
	environment.fog_enabled = true
	environment.fog_light_color = Color("#3d465c")
	environment.fog_density = 0.014

static func inside(pos: Vector2) -> bool:
	return pos.x > 100.0

func point(key: NodePath) -> Vector2:
	var where: Vector3 = get_node(key).global_position
	return Vector2(where.x,where.z)

func portal(pos: Vector2) -> String:
	var name_at := "Powrot" if inside(pos) else "Wejscie"
	return name_at if point(NodePath(name_at)).distance_squared_to(pos) <= EXIT_REACH*EXIT_REACH else ""

func near_ore(pos: Vector2) -> bool:
	return inside(pos) and point(ORE_SITE).distance_squared_to(pos) <= ORE_REACH * ORE_REACH

static func cell_at(pos: Vector2) -> Vector2i:
	return Vector2i(((pos-ORIGIN)/TILE).round())

func walkable(pos: Vector2) -> bool:
	var cell := cell_at(pos)
	return paths.is_in_boundsv(cell) and not paths.is_point_solid(cell)

func route_point(from: Vector2, to: Vector2) -> Vector2:
	if not walkable(from) or not walkable(to): return from
	var start := cell_at(from)
	var goal := cell_at(to)
	if start == goal: return to
	# The mine grid is static. Enemies crossing the same cells share the next step.
	var key := Vector4i(start.x,start.y,goal.x,goal.y)
	if not next_cells.has(key):
		var route := paths.get_id_path(start,goal)
		next_cells[key] = route[1] if route.size() >= 2 else start
	if next_cells[key] == start: return from
	return ORIGIN + Vector2(next_cells[key])*TILE

func present(camera: Camera3D, underground: bool):
	if $Wnetrze.visible != underground:
		$Wnetrze.visible = underground
		var world := get_parent()
		if world.has_method("set_surface_visible"):
			world.set_surface_visible(not underground)
	if $Wejscie.visible == underground: $Wejscie.visible = not underground
	var ambient: Environment = environment if underground else null
	if camera.environment != ambient: camera.environment = ambient

# Colour and fractures are sampled in world grid coordinates so adjacent facets meet.
static func noise(x: int, z: int, band: int) -> float:
	var sample := sin(x*127.1 + z*311.7 + band*49.7)*43758.5453
	return sample - floorf(sample)

static func wall_corner(p: Vector2i, band: int) -> Vector3:
	var h: float = [0.0,0.82,2.18,3.55,WALL_HEIGHT][band]
	if band == 0 or band == 4:
		return Vector3(p.x*TILE*0.5, h, p.y*TILE*0.5)
	var dy := (noise(p.x,p.y,band+13)-0.5)*0.43
	return Vector3(p.x*TILE*0.5 + (noise(p.x,p.y,band)-0.5)*0.62,
		h+dy,p.y*TILE*0.5 + (noise(p.x,p.y,band+6)-0.5)*0.62)

func tri(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color):
	var normal := (c-a).cross(b-a).normalized()
	for pos in [a,b,c]:
		tool.set_normal(normal)
		tool.set_color(col)
		tool.add_vertex(pos)

func build_rock():
	var room: Node3D = $Wnetrze
	var body := StaticBody3D.new()
	room.add_child(body)
	var rock := SurfaceTool.new()
	rock.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cell in cells:
		var center := Vector3(cell.x*TILE,0,cell.y*TILE)
		var a := center + Vector3(-2,0,-2)
		var b := center + Vector3(2,0,-2)
		var c := center + Vector3(2,0,2)
		var d := center + Vector3(-2,0,2)
		var shade := noise(cell.x,cell.y,4)
		var floor_tone := Color("#534b47").lerp(Color("#746350"),shade)
		tri(rock,a,b,c,floor_tone)
		tri(rock,a,c,d,floor_tone.lightened(0.015))
		var ceil_tone := Color("#333343").lerp(Color("#574c50"),shade)
		var overhead := Vector3.UP*WALL_HEIGHT
		tri(rock,a+overhead,c+overhead,b+overhead,ceil_tone)
		tri(rock,a+overhead,d+overhead,c+overhead,ceil_tone)
		for direction: Vector2i in [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]:
			var neighbor := cell+direction
			if paths.is_in_boundsv(neighbor) and not paths.is_point_solid(neighbor): continue
			wall(rock,body,cell,direction)
	var stone := StandardMaterial3D.new()
	stone.vertex_color_use_as_albedo = true
	stone.vertex_color_is_srgb = true
	# Triplanar stone grain keeps the same scale on floors, fractured walls and roof.
	var grain := FastNoiseLite.new()
	grain.frequency = 0.075
	grain.fractal_octaves = 4
	var tones := Gradient.new()
	tones.colors = PackedColorArray([Color("#aaa3a2"),Color("#e8e1da"),Color.WHITE])
	tones.offsets = PackedFloat32Array([0.0,0.64,1.0])
	var texture := NoiseTexture2D.new()
	texture.width = 256
	texture.height = 256
	texture.seamless = true
	texture.color_ramp = tones
	texture.noise = grain
	stone.albedo_texture = texture
	stone.uv1_triplanar = true
	stone.uv1_scale = Vector3.ONE*0.38
	stone.cull_mode = BaseMaterial3D.CULL_DISABLED
	stone.roughness = 0.94
	rock.set_material(stone)
	var shell := MeshInstance3D.new()
	shell.mesh = rock.commit()
	room.add_child(shell)
	var ground := CollisionShape3D.new()
	var slab := BoxShape3D.new()
	slab.size = Vector3(WIDTH*TILE,0.4,PLAN.size()*TILE)
	ground.shape = slab
	ground.position = Vector3(4,-0.23,-22)
	body.add_child(ground)

func wall(rock: SurfaceTool, body: StaticBody3D, cell: Vector2i, dir: Vector2i):
	var edge := cell*2+dir
	var tangent := Vector2i(-dir.y,dir.x)
	var bands := [Color("#48424a"),Color("#63575b"),Color("#514951"),Color("#3c3b48")]
	for half in 2:
		var p := edge+tangent*(half-1)
		var q := p+tangent
		for k in 4:
			var a := wall_corner(p,k)
			var b := wall_corner(q,k)
			var c := wall_corner(q,k+1)
			var d := wall_corner(p,k+1)
			var shade: Color = bands[k].lerp(Color("#8c7869"),noise(p.x,p.y,k)*0.38)
			tri(rock,a,c,b,shade)
			tri(rock,a,d,c,shade.darkened(noise(q.x,q.y,k)*0.12))
	var hull := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.64,WALL_HEIGHT,TILE+0.20) if dir.x else Vector3(TILE+0.20,WALL_HEIGHT,0.64)
	hull.shape = box
	hull.position = Vector3(edge.x*TILE/2.0,WALL_HEIGHT/2.0,edge.y*TILE/2.0)
	body.add_child(hull)
