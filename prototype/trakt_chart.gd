extends Control

const L := preload("res://language.gd")

signal route_changed(description: String)

const Cave := preload("res://cave.gd")
const Cellar := preload("res://mill_layout.gd")
const Portal := preload("res://town_portal.gd")
const Town := preload("res://town.gd")
const Training := preload("res://training_stone.gd")
const CryptTheme := preload("res://crypt_theme.gd")
const Backroads := preload("res://backroads.gd")
const Road := preload("res://pilgrim_road.gd")
const Yards := preload("res://valley_yards.gd")
const AtlasInk := preload("res://atlas_ink.gd")
const EnemySpawn := preload("res://enemy_spawn.gd")
const Journey := preload("res://journey.gd")
const GRAIN := preload("res://art/trakt/grain.png")
const INK := Color("#121419")
const FADED := Color("#846d51")
const GOLD := Color("#ffcf66")
const PAPER := Color("#f6e8cc")
const JADE := Color("#9ffff1")
const BRASS := Color("#dcb878")
const KEY_HEIGHT := 30
const DETAIL_ZOOM := 1.5
const VALLEY_ZOOM := 6.0
const PLACES := {
	"Rynek/Ognisko":"Osada pod Dzwonnicą", "Mlyn":"Spalony Młyn",
	"Jaskinia/Wejscie":"Wyrobisko", "Nagrobek1":"Cmentarz", "Ruina":"Wypalona wieś", "Kaplica":"Kaplica Popiołu",
	"ObozOrkow":"Obóz orków", "Sad":"Stary sad"
}
const SERVICES := {"Kupiec":"Dobromir · handel","Zielarka":"Ruta · leczenie","Strazniczka":"Warta · brama","Schowek":"Kufer","KamienOsady":"Kamień podróży"}
const FIELD := preload("res://valley_layout.gd").BOUNDS
const Sites := preload("res://corruption_sites.gd")

var training_ground := false
var cave: Cave
var cave_foes := PackedVector2Array()
var surface_spawns: Array[EnemySpawn] = []
var hunt_index := -1
var hunt_goal := Vector2.INF
var services := {}
var market: Town
var town_plan := false:
	set(value):
		if town_plan == value: return
		town_plan = value
		reset_view()
		rebuild_route()
var routed_goal := Vector2.INF
var routed_step := -1
var portal_badge := Rect2()
var return_seconds := 0:
	set(value):
		if return_seconds == value: return
		return_seconds = value
		if value <= 0: portal_badge = Rect2()
		queue_redraw()
var cellar_seals := 0:
	set(value):
		if cellar_seals == value: return
		cellar_seals = value
		queue_redraw()
var target: Node3D:
	set(value):
		if target == value and not target_moved(): return
		target = value
		hunt_index = -1
		hunt_goal = Vector2.INF
		rebuild_route()
var roads: Array[PackedVector2Array] = []
var ford := Vector2.ZERO
var bridge_axis := Vector2.ZERO
var ink := AtlasInk.new()
var danger_zones: Array[Rect2] = []
var shelters := PackedVector2Array()
var trees: Array[Vector2] = []
var places := {}
var waystones := {}
var known_waystones := []
var pos := Vector2.ZERO
var yaw := 0.0
var stage := 0
var zoom := 1.0
var pan := Vector2.ZERO
var dragging := false
var trail := PackedVector2Array()
var distance := 0
var paths := AStarGrid2D.new()
var surface_cells := PackedVector2Array()
static var hills: NoiseTexture2D
static var wash: GradientTexture2D

func setup(world: Node3D, training := false):
	training_ground = training
	cave = world.get_node("Jaskinia")
	size_flags_horizontal = SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events = false
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	clip_contents = true
	resized.connect(reset_view)
	for patch in world.get_node("Zagajniki").get_children():
		if not patch.is_in_group("map_trees"): continue
		for tree: Vector4 in patch.placements:
			var point: Vector3 = patch.to_global(Vector3(tree.x,0,tree.y))
			trees.append(Vector2(point.x,point.z))
	trees.sort_custom(func(a,b): return a.y < b.y)
	var crossing := world.global_transform * Road.approach(world,3)
	ford = Vector2(crossing.origin.x,crossing.origin.z)
	bridge_axis = Vector2(crossing.basis.z.x,crossing.basis.z.z).normalized()
	for child in Road.main_roads(world):
		var half := Vector3.BACK * (child.mesh as BoxMesh).size.z * 0.5
		var a: Vector3 = child.to_global(-half)
		var b: Vector3 = child.to_global(half)
		roads.append(PackedVector2Array([Vector2(a.x,a.z),Vector2(b.x,b.z)]))
	market = world.get_node("Rynek")
	market.jobs_changed.connect(queue_redraw)
	for shelter: Node3D in world.get_tree().get_nodes_in_group("camp_shelter"):
		if world.is_ancestor_of(shelter):
			shelters.append(Vector2(shelter.global_position.x,shelter.global_position.z))
	for id in SERVICES: services[id] = market.point(id)
	for id in Town.WAYSTONES: waystones[id] = market.point(id)
	for id in PLACES:
		var point: Vector3 = world.get_node(NodePath(id)).global_position
		places[id] = Vector2(point.x,point.z)
	survey(world.get_node("PunktyStartowe/Potwory"))

# Survey the authored routes once. A pack leaves a broad, stationary ink
# stain even when the party is away or dead. No live surface actors are read.
func survey(markers: Node3D):
	var regions := {}
	surface_spawns.clear()
	for marker in markers.get_children():
		if not marker is EnemySpawn: continue
		# Match the order of the server's encounter snapshots. The old
		# bell keeper exists only on the practice server.
		if not training_ground and marker.name == &"DzwonnikPrzyKaplicy": continue
		surface_spawns.append(marker)
		if marker.pack.is_empty(): continue
		var origin := Vector2(marker.global_position.x,marker.global_position.z)
		var area: Rect2 = regions.get(marker.pack,Rect2(origin,Vector2.ZERO))
		area = area.expand(origin)
		for p in marker.patrol: area = area.expand(p)
		regions[marker.pack] = area
	danger_zones.clear()
	for area: Rect2 in regions.values():
		var center := area.get_center().snapped(Vector2(4,4))
		var radius := area.size*0.5+Vector2(7,8)
		danger_zones.append(Rect2(center-radius,radius*2))

func camp_name(id: String) -> String:
	return Backroads.CAMPS[id][2 if L.english() else 1]

func _get_tooltip(at: Vector2) -> String:
	if return_seconds > 0 and portal_badge.has_point(at):
		return L.t("Wróć przez portal · %d s") % return_seconds
	if town_plan or Cave.inside(pos) or Cellar.inside(pos) or at.y >= size.y-KEY_HEIGHT: return ""
	var nearest := 17.0
	var title := ""
	for id in places:
		var d := at.distance_to(to_page(places[id]))
		if d < nearest:
			nearest = d
			title = L.t(PLACES[id])
	for id in Backroads.CAMPS:
		var d := at.distance_to(to_page(Backroads.CAMPS[id][0]))
		if d < minf(16,nearest):
			nearest = d
			title = camp_name(id)
	for id in waystones:
		var d := at.distance_to(to_page(waystones[id]))
		if d < minf(9,nearest):
			nearest = d
			var state := "Kamień aktywny" if id in known_waystones else "Uśpiony"
			title = L.t(Town.WAYSTONES[id]) + " · " + L.t(state)
	# Only the public place name belongs on the map. The note itself
	# remains at the threshold until the hero inspects it in person.
	if zoom >= DETAIL_ZOOM:
		for yard: Array in Yards.YARDS:
			if yard[3] == "": continue
			var box := yard_bounds(yard)
			var door := to_page(Yards.doorstep(yard))
			var d := minf(at.distance_to(door),at.distance_to(box.get_center()))
			if (box.grow(2).has_point(at) or door.distance_to(at) <= 9) and (title.is_empty() or d < nearest):
				nearest = d
				title = Yards.title(yard[3])
	if title.is_empty() and at.distance_to(to_page(ford)) < 13:
		return "Bridge" if L.english() else "Most"
	return title

# The campaign moves a single marker between objectives. Refresh the atlas
# and ground trail when that point moves, even if the hero stands still.
func target_moved() -> bool:
	if not is_instance_valid(target): return false
	if target.get_meta(&"trakt_step",-1) != routed_step: return true
	var at := target.global_position
	return routed_goal.distance_squared_to(Vector2(at.x,at.z)) >= 0.25

func locate(p: Vector2, angle: float, chapter: int, discovered := []):
	if pos == p and is_equal_approx(yaw,angle) and stage == chapter and discovered == known_waystones and not target_moved(): return
	if Cave.inside(pos) != Cave.inside(p) or Cellar.inside(pos) != Cellar.inside(p):
		cave_foes.clear()
		hunt_index = -1
		hunt_goal = Vector2.INF
		reset_view()
	var moved := not pos.is_equal_approx(p)
	known_waystones = discovered.duplicate()
	pos = p
	yaw = angle
	stage = chapter
	if target_moved() or (moved and is_instance_valid(target) and (trail.is_empty() or trail[0].distance_squared_to(pos) >= 1.0 or town_plan)):
		rebuild_route()
	queue_redraw()

# The server orders surface spawns before the mine and practice enemies.
# Track only the active objective and keep a substitute until it dies.
func mark_surface_enemies(encounters: Array):
	if Cellar.inside(pos):
		mark_cave_enemies(encounters)
		return
	if town_plan or Cave.inside(pos) or not target is EnemySpawn: return
	if not live_spawn(hunt_index,encounters):
		hunt_index = surface_spawns.find(target)
		if hunt_index < 0: return
		if not live_spawn(hunt_index,encounters):
			hunt_index = substitute(encounters)
	if hunt_index < 0:
		if hunt_goal.is_finite():
			hunt_goal = Vector2.INF
			rebuild_route() # Use the home marker until the next spawn.
		return
	var point: Vector2 = encounters[hunt_index].p
	if hunt_goal.distance_squared_to(point) < 1.0: return
	hunt_goal = point
	if trail.is_empty() or not trail[-1].is_equal_approx(point): rebuild_route()

func live_spawn(index: int, encounters: Array) -> bool:
	if index < 0 or index >= encounters.size() or index >= surface_spawns.size(): return false
	var enemy: Dictionary = encounters[index]
	return enemy.hp > 0 and not Cave.inside(enemy.p) and enemy.get("kind",target.species) == target.species

func substitute(encounters: Array) -> int:
	# Any of these kills counts in the target's home region.
	if target.species not in ["rat","skeleton","zombie"]: return -1
	var region := Journey.region(Vector2(target.global_position.x,target.global_position.z))
	var best := INF
	var closest := -1
	for i in surface_spawns.size():
		var spawn := surface_spawns[i]
		if spawn.species != target.species or not live_spawn(i,encounters): continue
		if Journey.region(Vector2(spawn.global_position.x,spawn.global_position.z)) != region: continue
		var d := pos.distance_squared_to(encounters[i].p)
		if d < best:
			closest = i
			best = d
	return closest

func mark_cave_enemies(encounters: Array):
	var live := PackedVector2Array()
	var cellar := Cellar.inside(pos)
	for enemy in encounters:
		if enemy.hp > 0 and (Cellar.inside(enemy.p) if cellar else Cave.inside(enemy.p)): live.append(enemy.p)
	var changed := live.size() != cave_foes.size()
	if not changed:
		for i in live.size():
			if cave_foes[i].distance_squared_to(live[i]) >= 1.0:
				changed = true
				break
	if not changed: return
	cave_foes = live
	if not town_plan and Cave.inside(pos) and target == cave.get_node("Wejscie"): rebuild_route()
	else: queue_redraw()

# Prefer roads but allow a detour to an objective in the woods. Only build
# this one-metre grid for a tracked surface quest. The mine has its own grid.
func weigh_track(track: PackedVector2Array, cost: float, radius := 1):
	var span := Vector2i.ONE*(2*radius+1)
	for part in range(1,track.size()):
		var a := track[part-1]
		var b := track[part]
		var steps := maxi(1,ceili(a.distance_to(b)))*2
		for i in steps+1:
			var tile := Vector2i(a.lerp(b,float(i)/steps).round())
			var strip := Rect2i(tile-Vector2i.ONE*radius,span).intersection(FIELD)
			if strip.has_area(): paths.fill_weight_scale_region(strip,cost)

func build_paths():
	# Share only the immutable terrain grid between the M window and K effect.
	# Each atlas still tracks its own player, target, patrol and trail.
	var world := market.get_parent()
	if world.has_meta(&"surface_paths"):
		paths = world.get_meta(&"surface_paths")
		return
	paths.region = FIELD
	paths.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	paths.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	paths.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	paths.update()
	paths.fill_weight_scale_region(FIELD,1.65)
	for id in Backroads.TRAILS: weigh_track(Backroads.TRAILS[id],1.14)
	# A small penalty along the verge keeps the long route in the middle
	# of the road, especially between the two rails of the bridge.
	for road in roads: weigh_track(road,1.05)
	for road in roads: weigh_track(road,1.0,0)
	for tree in trees:
		if FIELD.has_point(Vector2i(tree.round())): paths.set_point_solid(Vector2i(tree.round()))
	# Woodland batches register their shapes directly on the body. Querying
	# CollisionShape3D nodes alone would miss fallen logs and boulders.
	for body: StaticBody3D in market.get_parent().find_children("*","StaticBody3D",true,false):
		for owner_id in body.get_shape_owners():
			if body.is_shape_owner_disabled(owner_id): continue
			var pose := body.global_transform * body.shape_owner_get_transform(owner_id)
			for index in body.shape_owner_get_shape_count(owner_id):
				block_obstacle(pose,body.shape_owner_get_shape(owner_id,index))
	world.set_meta(&"surface_paths",paths)

func block_obstacle(pose: Transform3D, shape: Shape3D):
	var bounds: AABB
	if shape is BoxShape3D:
		bounds = pose * AABB(-shape.size*0.5,shape.size)
	elif shape is CylinderShape3D:
		# Upright trunks, barrels and campfire. Yaw does not enlarge a circle.
		var extent := Vector3(shape.radius*2.0,shape.height,shape.radius*2.0) * pose.basis.get_scale().abs()
		bounds = AABB(pose.origin-extent*0.5,extent)
	elif shape is ConvexPolygonShape3D:
		var points: PackedVector3Array = shape.points
		if points.is_empty(): return
		bounds = AABB(pose*points[0],Vector3.ZERO)
		for p in points: bounds = bounds.expand(pose*p)
	else: return
	if bounds.end.y < 0.25 or bounds.position.y > 1.7: return
	# Player radius (0.35 m) and the quarter-cell rounding in surface_route.
	var corner := Vector2i(ceili(bounds.position.x-0.60),ceili(bounds.position.z-0.60))
	var end := Vector2i(floori(bounds.end.x+0.60),floori(bounds.end.z+0.60))
	var footprint := Rect2i(corner,end-corner+Vector2i.ONE).intersection(FIELD)
	if footprint.has_area(): paths.fill_solid_region(footprint)

func nearby_cell(point: Vector2) -> Vector2i:
	var cell := Vector2i(point.round())
	if paths.is_in_boundsv(cell) and not paths.is_point_solid(cell): return cell
	var nearest := cell
	var best := INF
	for x in range(cell.x-4,cell.x+5):
		for z in range(cell.y-4,cell.y+5):
			var other := Vector2i(x,z)
			if not paths.is_in_boundsv(other) or paths.is_point_solid(other): continue
			var d := point.distance_squared_to(other)
			if d < best:
				best = d
				nearest = other
	return nearest

func surface_route(goal: Vector2) -> String:
	if not paths.region.has_area(): build_paths()
	var from := nearby_cell(pos)
	var to := nearby_cell(goal)
	if not paths.is_in_boundsv(from) or not paths.is_in_boundsv(to): return ""
	if paths.is_point_solid(from) or paths.is_point_solid(to): return ""
	# Marching along the same route needs only its remaining suffix.
	# Recompute if the player leaves it or the destination changes cell.
	var first := -1
	if not surface_cells.is_empty() and surface_cells[-1] == Vector2(to):
		first = surface_cells.find(Vector2(from))
	if first < 0:
		surface_cells = paths.get_point_path(from,to)
		first = 0
	if surface_cells.is_empty(): return ""
	var path := surface_cells
	trail.append(pos)
	for i in range(first+1,path.size()-1):
		# Omit straight stretches and soften one-cell steps on diagonal paths.
		if path[i]-path[i-1] != path[i+1]-path[i]:
			trail.append((path[i-1]+path[i]*2+path[i+1])*0.25)
	trail.append(goal)
	# A clue can lie between two settlements. Its name must follow the
	# confirmed quest stage, never the closest pin or a later revelation.
	if Sites.SIGNS.has(routed_step) and (goal.is_equal_approx(Sites.SITES[routed_step]) \
			or (routed_step == 41 and goal in Sites.HERBS)):
		return Sites.SIGNS[routed_step][1 if L.english() else 0]
	if goal.is_equal_approx(Cellar.HATCH):
		return "Mill grate" if L.english() else "Krata pod młynem"
	for id in services:
		if goal.is_equal_approx(services[id]): return L.t(SERVICES[id]).get_slice(" · ",0)
	var nearest := ""
	var best := INF
	for id in places:
		var d := goal.distance_squared_to(places[id])
		if d < best:
			best = d
			nearest = PLACES[id]
	for id in Backroads.CAMPS:
		var d := goal.distance_squared_to(Backroads.CAMPS[id][0])
		if d < best and d < 49:
			best = d
			nearest = camp_name(id)
	return nearest

func mine_route(goal: Vector2) -> String:
	if not cave.walkable(pos): return ""
	var origin := Cave.cell_at(pos)
	var title := "Wyjście z wyrobiska"
	var endpoint := cave.point("Powrot")
	if target == cave.get_node("Wejscie"):
		var best := INF
		for foe in cave_foes:
			if not cave.walkable(foe): continue
			var length := cave.paths.get_id_path(origin,Cave.cell_at(foe)).size()
			if length > 0 and length < best:
				best = length
				endpoint = foe
				title = "Najbliższy wróg"
	elif cave.walkable(goal):
		endpoint = goal
		title = "Cel w wyrobisku"
	var path := cave.paths.get_id_path(origin,Cave.cell_at(endpoint))
	trail.append(pos)
	for i in range(1,path.size()-1):
		trail.append(Cave.ORIGIN+Vector2(path[i])*Cave.TILE)
	trail.append(endpoint)
	return title

func on_town_plan(point: Vector2) -> bool:
	return Town.safe(point) or (training_ground and Rect2(-32,0,57,31).has_point(point))

func rebuild_route():
	trail.clear()
	distance = 0
	var destination := ""
	if is_instance_valid(target):
		routed_goal = Vector2(target.global_position.x,target.global_position.z)
		routed_step = target.get_meta(&"trakt_step",-1)
		var goal := routed_goal
		if hunt_goal.is_finite(): goal = hunt_goal
		if town_plan:
			if on_town_plan(pos):
				if on_town_plan(goal): destination = surface_route(goal)
				else:
					surface_route(Vector2(0,2))
					destination = "Brama osady"
		elif Cellar.inside(pos):
			var endpoint := goal if Cellar.inside(goal) else Cellar.EXIT
			trail.append(pos)
			trail.append(endpoint)
			destination = cellar_title(endpoint)
		elif Cave.inside(pos): destination = mine_route(goal)
		elif Cellar.inside(goal): destination = surface_route(Cellar.HATCH)
		else: destination = surface_route(cave.point("Wejscie") if Cave.inside(goal) else goal)
	var metres := 0.0
	for i in range(1,trail.size()): metres += trail[i-1].distance_to(trail[i])
	distance = roundi(metres)
	route_changed.emit("%s   ·   %d m" % [L.t(destination),distance] if not trail.is_empty() else "")
	queue_redraw()

func reset_view():
	zoom = 1.0
	pan = Vector2.ZERO
	dragging = false
	queue_redraw()

func move_view(offset: Vector2):
	var limit := (size-Vector2(0,KEY_HEIGHT))*(zoom-1)
	pan = offset.clamp(-limit,Vector2.ZERO)
	queue_redraw()

func _gui_input(event: InputEvent):
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			dragging = event.pressed and zoom > 1.0
		elif event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
			reset_view()
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var at: Vector2 = event.position.clamp(Vector2.ZERO,size-Vector2(0,KEY_HEIGHT))
			var anchor := (at-pan)/zoom
			var limit := 4.0 if town_plan or Cellar.inside(pos) or Cave.inside(pos) else VALLEY_ZOOM
			zoom = clampf(zoom*(1.25 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.8),1.0,limit)
			move_view(at-anchor*zoom)
		accept_event()
	elif event is InputEventMouseMotion and dragging:
		move_view(pan+event.relative)
		accept_event()

func to_page(point: Vector2) -> Vector2:
	# Keep a narrow illustrated margin beyond each actual ridge.
	var pad := Vector2(size.x*0.09,16.0)
	var span := size-Vector2(0,KEY_HEIGHT)-pad*2
	var uv := (point-Vector2(FIELD.position))/Vector2(FIELD.size)
	return pan + (pad+span*uv)*zoom

func waypoint_position(id: String) -> Vector2:
	return to_page(waystones[id])

func town_page(point: Vector2) -> Vector2:
	var x := (point.x+32.0)/57.0 if training_ground else (point.x+25.0)/50.0
	return pan + Vector2(size.x*x,12 + point.y*(size.y-KEY_HEIGHT-24.0)/31.0)*zoom

func cave_scale() -> float:
	return zoom*minf((size.y-KEY_HEIGHT-40)/48.0,(size.x-88)/48.0)

func cave_page(point: Vector2) -> Vector2:
	return pan + Vector2(size.x*0.5,(size.y-KEY_HEIGHT)*0.5)*zoom + (point-Cave.ORIGIN-Vector2(4,-22))*cave_scale()

func project(point: Vector2) -> Vector2:
	if town_plan: return town_page(point)
	if Cellar.inside(pos): return cellar_page(point)
	return cave_page(point) if Cave.inside(pos) else to_page(point)

func _draw():
	portal_badge = Rect2()
	if not is_instance_valid(cave) or size.x < 120 or size.y < 90: return
	var below := (Cave.inside(pos) or Cellar.inside(pos)) and not town_plan
	draw_terrain(below)
	var font := get_theme_default_font()
	if town_plan: draw_town(font)
	elif Cellar.inside(pos): draw_cellar(font)
	elif below: draw_cave(font)
	else: draw_route(CryptTheme.heading_font())
	draw_compass()
	if zoom > 1.0:
		draw_string_outline(font,Vector2(size.x-66,23),"%d%%" % roundi(zoom*100),HORIZONTAL_ALIGNMENT_RIGHT,52,13,4,INK)
		draw_string(font,Vector2(size.x-66,23),"%d%%" % roundi(zoom*100),HORIZONTAL_ALIGNMENT_RIGHT,52,13,GOLD)
	draw_key(font,below)
	draw_frame()

func draw_frame():
	var sheet := Rect2(Vector2.ZERO,size)
	draw_rect(sheet.grow(-1),FADED,false,1)
	for corner in [Vector2(2,2),Vector2(size.x-2,2)]:
		var side := Vector2.RIGHT if corner.x < 3 else Vector2.LEFT
		draw_polyline(PackedVector2Array([corner+Vector2(0,26),corner+Vector2(0,7),corner+side*7,corner+side*26]),BRASS,1,true)

# Generate a shared relief print once, with a narrow second colour at each
# elevation band. The actual forests and roads come from the playable world.
func draw_terrain(below: bool):
	if not hills:
		var noise := FastNoiseLite.new()
		noise.seed = 466
		noise.frequency = 0.008
		noise.fractal_octaves = 5
		var ramp := Gradient.new()
		ramp.offsets = PackedFloat32Array([0.0,0.28,0.285,0.40,0.41,0.42,0.57,0.58,0.59,0.73,0.74,0.75,1.0])
		ramp.colors = PackedColorArray([Color("#142627"),Color("#253b35"),Color("#3a5043"),
			Color("#304137"),Color("#485442"),Color("#394237"),Color("#504a37"),
			Color("#675c45"),Color("#504537"),Color("#5f5040"),Color("#806d54"),Color("#635240"),Color("#856f57")])
		hills = NoiseTexture2D.new()
		hills.width = 1024
		hills.height = 512
		hills.noise = noise
		hills.color_ramp = ramp
	var area := Rect2(Vector2.ZERO,size-Vector2(0,KEY_HEIGHT))
	draw_rect(area,Color("#34352f"))
	var tint := Color("#536887") if below else Color.WHITE if town_plan else Color("#abb8c0")
	draw_texture_rect(hills,Rect2(pan,area.size*zoom),false,tint)
	draw_texture_rect(GRAIN,area,true,Color(0.9,0.78,0.62,0.08))
	var shade := Color("#090e17cf")
	for side: int in [-1,1]:
		var edge := area.size*Vector2(0.5+0.5*side,0)
		var inner := edge-Vector2(area.size.x*0.24*side,0)
		var down := Vector2(0,area.size.y)
		draw_polygon(PackedVector2Array([edge,inner,inner+down,edge+down]),
			PackedColorArray([shade,Color(shade,0.0),Color(shade,0.0),shade]))

func draw_key(font: Font, below: bool):
	draw_rect(Rect2(0,size.y-KEY_HEIGHT,size.x,KEY_HEIGHT),INK)
	draw_line(Vector2(1,size.y-KEY_HEIGHT),Vector2(size.x-1,size.y-KEY_HEIGHT),FADED)
	var key := Vector2(18,size.y-KEY_HEIGHT*0.5)
	draw_circle(key,7,Color("#193c3b"))
	draw_colored_polygon(PackedVector2Array([key+Vector2(0,-5),key+Vector2(3.5,4),key+Vector2(-3.5,4)]),JADE)
	key_text(font,key,"Ty")
	key.x += 47
	if not trail.is_empty():
		draw_goal(key,6.0)
		key_text(font,key,"Cel")
		key.x += 52
	if below:
		draw_foe(key)
		key_text(font,key,L.t("Wrogowie · %d") % cave_foes.size())
		key.x += 118
	elif town_plan:
		for item in [["!","Zadanie",85],["?","Odbiór",77],["active","W toku",78]]:
			if key.x+item[2] > size.x: break
			draw_job(key,item[0],font)
			key_text(font,key,item[1])
			key.x += item[2]
	else:
		var wide := size.x >= 780
		draw_waystone(key,true)
		key_text(font,key,"Kamień aktywny" if wide else "Aktywny")
		key.x += 130 if wide else 85
		if key.x+85 < size.x:
			draw_waystone(key,false)
			key_text(font,key,"Uśpiony")
			key.x += 85
		if not danger_zones.is_empty() and key.x+101 < size.x:
			draw_texture_rect(wash,Rect2(key-Vector2(12,10),Vector2(24,20)),false)
			if zoom >= DETAIL_ZOOM: draw_claws(key)
			key_text(font,key,"Danger" if L.english() else "Zagrożenie")
			key.x += 85 if L.english() else 101
		if zoom >= DETAIL_ZOOM and key.x+100 < size.x:
			ink.lantern(self,key)
			key_text(font,key,"Lantern" if L.english() else "Latarnia")
			key.x += 82
		if key.x+255 < size.x:
			draw_flag(key)
			key_text(font,key,"Site" if L.english() else "Miejsce")
			key.x += 70
	var hint := "Rolka · zoom     LPM · przesuń     PPM · reset"
	if size.x-key.x < 285: hint = "Rolka · zoom    PPM · reset"
	if size.x-key.x >= 170:
		draw_string(font,Vector2(key.x,key.y+4),L.t(hint),HORIZONTAL_ALIGNMENT_RIGHT,size.x-key.x-13,12,BRASS)

func key_text(font: Font, at: Vector2, text: String):
	draw_string(font,at+Vector2(13,4),L.t(text),HORIZONTAL_ALIGNMENT_LEFT,-1,12,PAPER)

func draw_compass():
	var center := Vector2(49,58)
	var font := CryptTheme.heading_font()
	draw_string(font,center-Vector2(10,31),"N",HORIZONTAL_ALIGNMENT_CENTER,20,14,GOLD)
	draw_circle(center,23,Color("#12171b90"),true,-1,true)
	draw_arc(center,22,0,TAU,60,BRASS,1,true)
	draw_arc(center,19,0,TAU,60,FADED,1,true)
	for i in 8:
		var axis := Vector2.UP.rotated(i*PI/4)
		var arm := center+axis*(30 if i%2 == 0 else 17)
		var shoulder := axis.orthogonal()*(4 if i%2 == 0 else 2)
		draw_colored_polygon(PackedVector2Array([arm,center+shoulder,center]),GOLD if i == 0 else BRASS)
		draw_colored_polygon(PackedVector2Array([arm,center-shoulder,center]),FADED)
	draw_circle(center,4,INK)
	draw_circle(center,2,GOLD)

func draw_trail():
	if trail.size() < 2: return
	var line := PackedVector2Array()
	for point in trail: line.append(project(point))
	line[0] = project(pos)
	draw_polyline(line,Color("#291b16"),5.5,true)
	draw_polyline(line,Color("#ef942d"),2.6,true)
	var next := 5.0
	for i in range(1,line.size()):
		var length := line[i-1].distance_to(line[i])
		while next < length:
			draw_circle(line[i-1].lerp(line[i],next/length),1.9,Color("#fff6ba"),true,-1,true)
			next += 9.0
		next -= length

func draw_target():
	if trail.is_empty(): return
	var at := project(trail[-1])
	if not town_plan and not Cave.inside(pos) and not Cellar.inside(pos):
		if zoom > 1.0 and not Rect2(Vector2.ZERO,size-Vector2(0,KEY_HEIGHT)).has_point(at):
			draw_bearing(at)
			return
		draw_circle(at,10,Color("#302118"),true,-1,true)
		draw_circle(at,3.8,GOLD,true,-1,true)
	draw_goal(at,13 if size.y < 300 else 15)

# Keep the destination visible at high zoom, even when panning away from
# the road. The bearing is relative to the map window, not the camera.
func draw_bearing(goal: Vector2):
	var center := (size-Vector2(0,KEY_HEIGHT))*0.5
	var span := center-Vector2.ONE*17.0
	var axis := center.direction_to(goal)
	var scale := (axis/span).abs()
	var at := center+axis/maxf(scale.x,scale.y)
	if at.y < 38 and at.x > size.x-82: at.y = 46
	var side := axis.orthogonal()*6
	draw_circle(at,12,INK,true,-1,true)
	draw_circle(at,11,GOLD,false,1.3,true)
	draw_colored_polygon([at+axis*8,at-axis*5+side,at-axis*2,at-axis*5-side],GOLD)

# Etched ridges trace the impassable cliffs on both edges of the Trakt.
func draw_ridges():
	for side: int in [-1,1]:
		for i in 18:
			var edge := FIELD.position.x if side < 0 else FIELD.end.x
			var y := FIELD.position.y+(0.5+i)*FIELD.size.y/18.0
			var base := to_page(Vector2(edge+side*(2.5+4*sin(i*2.7+side)),y))
			if base.distance_to(Vector2(49,58)) < 60: continue
			var h := (20+8*cos(i*4.3+side))*sqrt(zoom)
			var peak := base-Vector2(6*sin(i+side),h)
			var west := base-Vector2(h,0)
			var east := base+Vector2(h,0)
			var ledge := peak.lerp(west,0.42)-Vector2(0,2)
			var ridge := base.lerp(peak,0.46)+Vector2(3,0)
			draw_colored_polygon([west,ledge,peak,east],Color("#161d22ee"))
			draw_colored_polygon([west,ledge,peak,ridge,base],Color("#414237e3"))
			draw_polyline([west,ledge,peak,east],Color("#635941"),1,true)
			draw_polyline([ledge,peak,ridge,base],Color("#786949"),0.9,true)
			for k in range(1,7):
				var start := peak.lerp(east,k*0.13)
				draw_line(start,start+Vector2(-2,3+sin(k*3.6)*2),Color("#615b4e"),0.8,true)

func draw_forest():
	var window := Rect2(Vector2(-20,-20),size+Vector2(40,40))
	var density := clampf((size.y-KEY_HEIGHT)/435,0.64,1.0)*sqrt(zoom)
	var tile := Vector2(20,19)*density
	var visible_trees := {}
	for tree in trees:
		var p := to_page(tree)
		if not window.has_point(p): continue
		# Group dense stands on the overview. Base cells on the world rather
		# than the viewport so the same trees remain visible while panning.
		var cell := Vector2i(((p-pan)/tile).floor())
		if visible_trees.has(cell): continue
		visible_trees[cell] = true
		var h := (11.0+fposmod(tree.x,8.0))*density
		var crown := p-Vector2(0,h)
		var base := p-Vector2(0,2)
		draw_line(p,base,Color("#241f1b"),2)
		for layer in 2:
			var top := crown+Vector2(0,layer*h*0.3)
			var left := base-Vector2(h*(0.23+0.12*layer),(1-layer)*h*0.31)
			var right := Vector2(2*p.x-left.x,left.y)
			draw_colored_polygon(PackedVector2Array([left,top,right]),Color("#101b1c"))
			draw_colored_polygon(PackedVector2Array([left,top,left.lerp(top,0.22).lerp(right,0.35)]),Color("#43594a"))
			draw_line(left,top,Color("#869174"),0.72,true)

func draw_flag(at: Vector2):
	var top := at-Vector2(3,8)
	var pennant := PackedVector2Array([top,top+Vector2(11,2),top+Vector2(0,6),top])
	draw_line(top,top+Vector2(0,15),INK,4,true)
	draw_polyline(pennant,INK,4,true)
	draw_colored_polygon(pennant,Color("#e5914e"))
	draw_polyline(pennant,BRASS,1,true)
	draw_line(top,top+Vector2(0,15),PAPER,1.3,true)

func draw_claws(at: Vector2):
	for i in [-1,0,1]:
		var p := at+Vector2(i*4,0)
		var d := Vector2(2.2,-4.5)*(1.3 if i == 0 else 1.0)
		draw_line(p-d,p+d,INK,3.8,true)
		draw_line(p-d,p+d,Color("#ff8464"),1.8,true)

func draw_territories():
	if not wash:
		wash = GradientTexture2D.new()
		wash.width = 128
		wash.height = 128
		wash.fill = GradientTexture2D.FILL_RADIAL
		wash.fill_from = Vector2(0.5,0.5)
		wash.fill_to = Vector2(1,0.5)
		wash.gradient = Gradient.new()
		wash.gradient.offsets = [0.0,0.47,1.0]
		wash.gradient.colors = [Color("#ad3323ac"),Color("#99322162"),Color("#78221500")]
	for zone in danger_zones:
		var corner := to_page(zone.position)
		var bounds := Rect2(corner,to_page(zone.end)-corner)
		draw_texture_rect(wash,bounds,false)

func draw_backroads():
	for id in Backroads.TRAILS:
		var route: PackedVector2Array = Backroads.TRAILS[id]
		for i in range(1,route.size()):
			var a := to_page(route[i-1])
			var b := to_page(route[i])
			draw_line(a,b,Color("#2b1d17ab"),5,true)
			draw_line(a,b,Color("#815b3b"),3.2,true)
			draw_dashed_line(a,b,Color("#f1c77f"),1.45,4.2,true,true)

func draw_route(font: Font):
	draw_landscape(true)
	var occupied: Array[Rect2] = []
	if zoom >= DETAIL_ZOOM: draw_yards(occupied)
	draw_trail()
	draw_sites(font,occupied)
	draw_target()
	draw_player(to_page(pos))

func draw_landscape(show_patrols: bool):
	draw_ridges()
	if show_patrols: draw_territories()
	draw_forest()
	var crossing := to_page(ford)
	var bank := to_page(ford+bridge_axis.orthogonal()*12)-crossing
	var deck := to_page(ford+bridge_axis*4)-crossing
	ink.stream(self,crossing,bank)
	draw_backroads()
	for road in roads:
		var a := to_page(road[0])
		var b := to_page(road[1])
		var track := PackedVector2Array()
		var normal := a.direction_to(b).orthogonal()
		var count := ceili(a.distance_to(b)/9.0)
		for i in count+1:
			var offset := 1.1*sin(i*1.72)+0.4*sin(i*4.32) if i < count else 0.0
			var p := a.lerp(b,float(i)/count)+normal*offset
			track.append(p)
			var edge := p+normal*(5.2+sin(i))*(-1 if i%2 else 1)
			draw_circle(edge,1+0.6*cos(i*3.5),Color("#be955c95"),true,-1,true)
		draw_polyline(track,Color("#342415aa"),10,true)
		draw_polyline(track,Color("#94724d"),6,true)
		draw_polyline(track,Color("#d1ac72"),2.8,true)
	ink.bridge(self,crossing,deck)

func yard_bounds(yard: Array) -> Rect2:
	var center := to_page(yard[0])
	if zoom < DETAIL_ZOOM: return Rect2(center-Vector2(7,6),Vector2(14,12))
	# Roof, including the overhang. A quarter turn swaps the axes.
	var extent := Vector2(3.75,4.43) if absi(yard[1]) == 90 else Vector2(4.43,3.75)
	var half: Vector2 = (to_page(yard[0]+extent)-center).max(Vector2(7,4))
	return Rect2(center-half,2*half)

func draw_yards(occupied: Array[Rect2]):
	var window := Rect2(Vector2.ZERO,size-Vector2(0,KEY_HEIGHT))
	var detailed := zoom >= DETAIL_ZOOM
	for yard: Array in Yards.YARDS:
		var box := yard_bounds(yard)
		var door := to_page(Yards.doorstep(yard))
		if not window.intersects(box.expand(door).grow(9)): continue
		if not detailed:
			if occupied.any(func(other): return box.intersects(other)): continue
			if on_track(box.get_center(),trail): continue
		ink.yard(self,box,yard[2],yard[1],detailed)
		occupied.append(box.grow(2))
		if detailed and yard[3] != "":
			ink.lantern(self,door)
			occupied.append(Rect2(door-Vector2(8,8),Vector2(16,16)))

# Allocate captions after all the symbols so a nearby flag, waystone, hero
# or objective can never be covered by the name of a different location.
func draw_sites(font: Font, occupied: Array[Rect2]):
	var player := to_page(pos)
	occupied.append(Rect2(16,12,66,79))
	occupied.append(Rect2(player-Vector2(12,12),Vector2(24,24)))
	if zoom > 1: occupied.append(Rect2(size.x-66,0,66,30))
	if not trail.is_empty():
		occupied.append(Rect2(to_page(trail[-1])-Vector2(17,17),Vector2(34,34)))
	var stamp := clampf((size.y-KEY_HEIGHT)/380.0,0.74,1.0)*minf(sqrt(zoom),1.6)
	var pins := {}
	occupied.append(Rect2(to_page(ford)-Vector2(12,10),Vector2(24,20)))
	for id in places:
		var at := to_page(places[id])
		# Anchor the foot of the settlement and chapel by the road, clear
		# of the player at the landing and the destination at the crypt gate.
		if id in ["Rynek/Ognisko","Kaplica"]: at.y -= 11*stamp
		pins[id] = at
		ink.landmark(self,at,stamp,id)
		occupied.append(Rect2(at-Vector2(18,21)*stamp,Vector2(36,31)*stamp))
	for id in Backroads.CAMPS:
		var at := to_page(Backroads.CAMPS[id][0])
		draw_flag(at)
		occupied.append(Rect2(at-Vector2(6,10),Vector2(15,20)))
	for id in waystones:
		var at := to_page(waystones[id])
		draw_waystone(at,id in known_waystones)
		occupied.append(Rect2(at-Vector2(6,8),Vector2(12,16)))
	if return_seconds > 0: draw_portal(get_theme_default_font(),occupied)
	for id in places:
		var left: bool = id in ["Mlyn","Nagrobek1","Rynek/Ognisko"]
		site_title(pins[id],L.t(PLACES[id]),left,font,occupied,stamp)
	if training_ground:
		var glade := to_page(Vector2(-22,10))
		draw_circle(glade,4,INK)
		draw_circle(glade,2,BRASS)
		site_title(glade,L.t("Polana treningowa"),true,font,occupied)
	# The cart sits on a separate fork of the new route. Label it even
	# before zooming. Keep distant optional sites compact on small screens.
	for id in Backroads.CAMPS:
		if id != "west" and zoom < DETAIL_ZOOM and (size.x < 750 or size.y < 380): continue
		var at := to_page(Backroads.CAMPS[id][0])
		site_title(at,camp_name(id),at.x < size.x/2,get_theme_default_font(),occupied)
	if zoom >= DETAIL_ZOOM: draw_patrol_signs(occupied)
	else: draw_yards(occupied)

func draw_patrol_signs(occupied: Array[Rect2]):
	# Only add scratch marks where there's space between names and routes.
	var tracks := roads.duplicate()
	for id in Backroads.TRAILS: tracks.append(PackedVector2Array(Backroads.TRAILS[id]))
	tracks.append(trail)
	var window := Rect2(Vector2.ZERO,size-Vector2(0,KEY_HEIGHT))
	for zone in danger_zones:
		for offset: Vector2 in [Vector2.ZERO,Vector2(-1,1),Vector2(1,-1),Vector2(-1,-1),Vector2(1,1)]:
			var at := to_page(zone.get_center()+offset*zone.size*0.18)
			var bounds := Rect2(at-Vector2(9,8),Vector2(18,16))
			if not window.encloses(bounds): continue
			if occupied.any(func(other): return bounds.intersects(other)): continue
			if tracks.any(func(points): return on_track(at,points)): continue
			draw_claws(at)
			occupied.append(bounds)
			break

func on_track(at: Vector2, points: PackedVector2Array) -> bool:
	for i in range(1,points.size()):
		var foot := Geometry2D.get_closest_point_to_segment(at,to_page(points[i-1]),to_page(points[i]))
		if at.distance_squared_to(foot) < 121: return true
	return false

func site_title(at: Vector2, title: String, left: bool, font: Font, occupied: Array[Rect2], stamp := 0.0):
	var sheet := Rect2(Vector2(5,3),size-Vector2(10,KEY_HEIGHT+6))
	if not sheet.grow(6).has_point(at): return
	var text_size := 13 if stamp == 0 else 15 if size.x >= 740 else 14
	var width := font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,text_size).x
	var offset := 19*stamp+5 if stamp > 0 else 14.0
	var side := (width*0.5+offset)*(-1 if left else 1)
	var below := 15.0+10*maxf(stamp,0.8)
	var above := -12.0-21*maxf(stamp,0.8)
	var options := [Vector2(side,-4),Vector2(0,below),Vector2(side*0.45,below),
		Vector2(side,below),Vector2(side,above),Vector2(-side,-4),Vector2(0,above),
		Vector2(-side,below),Vector2(-side,above)]
	for delta: Vector2 in options:
		var box := Rect2(at+delta-Vector2(width*0.5,10),Vector2(width,20))
		if not sheet.encloses(box): continue
		if occupied.any(func(other): return box.intersects(other)): continue
		occupied.append(box.grow(5))
		var origin := (box.position+Vector2(0,15)).round()
		draw_string_outline(font,origin,title,HORIZONTAL_ALIGNMENT_LEFT,-1,text_size,5,INK)
		draw_string(font,origin,title,HORIZONTAL_ALIGNMENT_LEFT,-1,text_size,PAPER if stamp > 0 else GOLD)
		return

func draw_waystone(at: Vector2, discovered: bool):
	var shape := PackedVector2Array([at+Vector2(-4,5),at+Vector2(-3,-4),at+Vector2(0,-7),at+Vector2(3,-4),at+Vector2(4,5),at+Vector2(-4,5)])
	draw_polyline(shape,INK,4,true)
	draw_colored_polygon(shape,Color("#318f85") if discovered else Color("#363334"))
	draw_polyline(shape,JADE if discovered else Color("#c1b29c"),1.3,true)
	if discovered: draw_line(at+Vector2(0,-3),at+Vector2(0,2),JADE,1.6)

func draw_chapel(at: Vector2):
	draw_circle(at,13,Color("#1f1b18bc"),true,-1,true)
	draw_circle(at,11,INK,true,-1,true)
	draw_circle(at,11,BRASS,false,1,true)
	draw_rect(Rect2(at+Vector2(-4,-1),Vector2(8,7)),BRASS)
	draw_polyline(PackedVector2Array([at+Vector2(-6,0),at+Vector2(0,-6),at+Vector2(6,0)]),BRASS,2,true)
	draw_line(at+Vector2(0,-5),at+Vector2(0,-10),BRASS,1,true)

func label_place(at: Vector2, title: String, left: bool, font: Font) -> Rect2:
	if not Rect2(Vector2.ZERO,size-Vector2(0,KEY_HEIGHT)).has_point(at): return Rect2()
	title = L.t(title)
	var text_size := 15 if size.x >= 740 else 14
	var width := font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,text_size).x
	var x := at.x - 16 - width if left else at.x + 16
	if x < 5: x = at.x+16
	elif x+width > size.x-5: x = at.x-16-width
	# Keep the player and objective readable even beside a landmark.
	var markers := PackedVector2Array([project(pos)])
	if not trail.is_empty(): markers.append(project(trail[-1]))
	for marker in markers:
		var bounds := Rect2(x,at.y-9,width,18)
		if not bounds.grow(17).has_point(marker): continue
		var shift_x := marker.x-width-20 if x < at.x else marker.x+20
		if shift_x >= 4 and shift_x+width < size.x-4 and absf(shift_x-x) < 24:
			x = shift_x
		elif marker.y > 38 and (at.y < marker.y or marker.y > size.y-KEY_HEIGHT-38):
			at.y = marker.y-27
		else:
			at.y = marker.y+27
	var start := Vector2(x,at.y+5).round()
	draw_string_outline(font,start,title,HORIZONTAL_ALIGNMENT_LEFT,-1,text_size,5,INK)
	draw_string(font,start,title,HORIZONTAL_ALIGNMENT_LEFT,-1,text_size,PAPER)
	return Rect2(start-Vector2(0,text_size),Vector2(width,text_size+5))

func draw_town(font: Font):
	var nw := town_page(Vector2(-14,2))
	var se := town_page(Vector2(14,30.5))
	draw_rect(Rect2(nw,se-nw),Color("#41342baf"))
	for side in [nw.x,se.x]:
		for y in [nw.y,se.y]:
			draw_rect(Rect2(side-4,y-4,8,8),INK)
			draw_rect(Rect2(side-4,y-4,8,8),BRASS,false,1)
			draw_circle(Vector2(side,y),2,FADED)
	var street := Color("#9a7957")
	draw_line(town_page(Vector2(0,2)),town_page(Vector2(0,24)),street,8,true)
	draw_polyline(PackedVector2Array([
		town_page(Vector2(-14,18.55)),town_page(Vector2(-7,17.7)),
		town_page(Vector2(0,15.38)),town_page(Vector2(7,18.55)),town_page(Vector2(14,18.55))
	]),street,5,true)
	# Leave the arch and both side paths open on the plan.
	draw_line(Vector2(nw.x,se.y),se,FADED,2)
	for side: int in [-1,1]:
		var x: float = 14.0 * side
		draw_line(town_page(Vector2(x,2)),town_page(Vector2(2.36*side,2)),FADED,2)
		draw_circle(town_page(Vector2(3.0*side,2)),3.5,BRASS)
		draw_line(town_page(Vector2(x,2)),town_page(Vector2(x,16.4)),FADED,2)
		draw_line(town_page(Vector2(x,20.7)),town_page(Vector2(x,30.5)),FADED,2)
	draw_trail()
	for shelter in shelters:
		var tent := town_page(shelter)
		var roof := tent-Vector2(0,8)
		var wall := tent+Vector2(9,5)
		draw_colored_polygon(PackedVector2Array([roof,roof+Vector2(12,0),wall+Vector2(10,0),wall]),FADED)
		draw_colored_polygon(PackedVector2Array([tent+Vector2(-9,5),roof,wall]),BRASS)
		draw_colored_polygon(PackedVector2Array([tent+Vector2(-4,5),tent+Vector2(0,-4),tent+Vector2(4,5)]),INK)
		draw_line(roof,roof+Vector2(12,0),GOLD,1.3,true)
	var hearth := town_page(market.point("Ognisko"))
	draw_circle(hearth,16,Color("#f5a65133"),true,-1,true)
	draw_circle(hearth,9,INK,true,-1,true)
	draw_circle(hearth,5,Color("#dd5629"),true,-1,true)
	draw_colored_polygon(PackedVector2Array([hearth+Vector2(-3,2),hearth+Vector2(1,-8),hearth+Vector2(3,2)]),GOLD)
	draw_chapel(town_page(market.point("Pogorzelisko")))
	var occupied: Array[Rect2] = []
	for id in services:
		var at := town_page(services[id])
		var status: String = market.job_markers.get(id,"")
		if id == "KamienOsady": draw_waystone(at,id in known_waystones)
		elif id == "Schowek":
			draw_rect(Rect2(at-Vector2(8,6),Vector2(16,12)),INK)
			draw_rect(Rect2(at-Vector2(7,5),Vector2(14,10)),BRASS,false,1.5)
			draw_line(at-Vector2(7,1),at+Vector2(7,-1),BRASS,1.2)
			draw_circle(at,2,GOLD)
		elif status.is_empty():
			draw_circle(at,6,INK)
			draw_circle(at,3.8,BRASS)
		else: draw_job(at,status,font)
		var title := L.t(SERVICES[id])
		if size.x < 480: title = title.get_slice(" ",0)
		if id == "Schowek": at.y += 10
		occupied.append(label_place(at,title,id in ["Schowek","Zielarka"],font))
	if training_ground:
		for site in Training.STATIONS:
			var stone := town_page(site.p)
			draw_circle(stone,3.8,INK)
			draw_circle(stone,2.4,site.color)
		label_place(town_page(Vector2(-23,2)),"Polana",false,font)
	draw_target()
	if return_seconds > 0:
		if not trail.is_empty(): occupied.append(Rect2(town_page(trail[-1])-Vector2(16,16),Vector2(32,32)))
		for marker in services.values():
			occupied.append(Rect2(town_page(marker)-Vector2(12,12),Vector2(24,24)))
		if on_town_plan(pos): occupied.append(Rect2(town_page(pos)-Vector2(13,13),Vector2(26,26)))
		draw_portal(font,occupied)
	if on_town_plan(pos): draw_player(town_page(pos))

# At the landing the player can cover the portal entirely on the regional
# map. Pin a compact caption to its location, keeping the arrow unobstructed.
func draw_portal(font: Font, occupied: Array[Rect2]):
	var at := project(Portal.CENTER)
	var sheet := Rect2(Vector2(3,3),size-Vector2(6,KEY_HEIGHT+6))
	if not sheet.has_point(at): return
	var text := ("Return · %d s" if L.english() else "Powrót · %d s") % return_seconds
	var width := ceilf(font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x)+29
	for dy: int in ([23,0,45,-23] if town_plan else [0,-23,23,-45]):
		for side in [1,-1]:
			var x := at.x+20 if side == 1 else at.x-20-width
			var box := Rect2(Vector2(x,at.y+dy-11).round(),Vector2(width,22))
			if not sheet.encloses(box) or occupied.any(func(other): return other.intersects(box)): continue
			portal_badge = box
			occupied.append(box.grow(3))
			var blue := Color("#6edbff")
			var pin := box.get_center()-Vector2(side*width*0.5,0)
			draw_line(at,pin,INK,4,true)
			draw_line(at,pin,blue,1.5,true)
			draw_circle(at,3.5,INK,true,-1,true)
			draw_circle(at,2.2,blue,true,-1,true)
			draw_rect(box,Color("#0d2038"))
			draw_rect(box,Color("#397dad"),false,1)
			var ring := box.position+Vector2(12,11)
			draw_circle(ring,7,Color("#2055a5"),true,-1,true)
			draw_circle(ring,6,blue,false,1.8,true)
			draw_circle(ring,2,Color.WHITE,true,-1,true)
			draw_string(font,box.position+Vector2(23,16),text,HORIZONTAL_ALIGNMENT_LEFT,-1,13,blue)
			return

func draw_job(at: Vector2, status: String, font: Font):
	var tint := Town.IN_PROGRESS if status == "active" else GOLD
	draw_circle(at,9,INK,true,-1,true)
	draw_circle(at,8,tint,false,1,true)
	draw_string(font,at+Vector2(-8,5),"!" if status == "!" else "?",HORIZONTAL_ALIGNMENT_CENTER,16,15,tint)

func draw_goal(at: Vector2, radius := 12.0):
	var north := Vector2.UP*radius
	var east := Vector2.RIGHT*radius
	var shape := PackedVector2Array([at+north,at+east,at-north,at-east,at+north])
	draw_polyline(shape,INK,4,true)
	draw_polyline(shape,GOLD,2,true)

func draw_player(at: Vector2):
	var forward := Vector2(-sin(yaw),-cos(yaw))
	# Project the heading as well as the position. The valley is taller
	# than the sheet, so a diagonal road has a different angle on paper.
	if not town_plan and not Cave.inside(pos) and not Cellar.inside(pos):
		forward = at.direction_to(to_page(pos+forward))
	var side := forward.orthogonal()
	draw_circle(at,10.5,INK,true,-1,true)
	draw_circle(at,9,Color("#19443e"),true,-1,true)
	draw_circle(at,9,JADE,false,1.3,true)
	draw_colored_polygon(PackedVector2Array([at+forward*7,at-forward*5+side*5,at-forward*3,at-forward*5-side*5]),JADE)

func draw_foe(at: Vector2):
	draw_circle(at,6.5,INK,true,-1,true)
	draw_circle(at,4.2,Color("#f86049"),true,-1,true)
	draw_circle(at,1.6,Color("#ffdeb6"),true,-1,true)

func draw_cave(font: Font):
	var tile := Vector2.ONE*Cave.TILE*cave_scale()
	for cell in cave.cells:
		var center := cave_page(Cave.ORIGIN+Vector2(cell)*Cave.TILE)
		var room := Rect2(center-tile*0.5,tile+Vector2(0.5,0.5))
		draw_rect(room,Color("#ad895d91"))
		draw_texture_rect_region(GRAIN,room,Rect2(center,tile),Color(0.75,0.66,0.52,0.16))
		for direction: Vector2i in [Vector2i.LEFT,Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN]:
			var neighbor: Vector2i = cell+direction
			if cave.paths.is_in_boundsv(neighbor) and not cave.paths.is_point_solid(neighbor): continue
			var edge := center+Vector2(direction)*tile*0.5
			var across := Vector2(direction).orthogonal()*tile*0.5
			var offset := Vector2(direction)
			draw_line(edge-across+offset,edge+across+offset,INK,4,true)
			draw_line(edge-across,edge+across,Color("#dec190"),1.25,true)
			for j in 4:
				var p := edge+across*(j*0.5-0.75)+offset*3
				draw_line(p,p+offset*(3+j%2*3)+offset.orthogonal()*2,FADED,1,true)
	draw_trail()
	for foe in cave_foes:
		draw_foe(cave_page(foe))
	var ore := cave_page(cave.point(Cave.ORE_SITE))
	draw_circle(ore,10,Color("#122932"),true,-1,true)
	draw_colored_polygon(PackedVector2Array([ore+Vector2(-4,0),ore+Vector2(0,-7),ore+Vector2(4,0),ore+Vector2(0,7)]),Color("#84e0ff"))
	label_place(ore+Vector2(tile.x*0.48,0),"Żyła rudy",false,font)
	var door := cave_page(cave.point("Powrot"))
	draw_circle(door,3.8,GOLD)
	draw_target()
	label_place(door+Vector2(tile.x*0.5,0),"Wyjście",false,font)
	draw_player(cave_page(pos))

func cellar_page(point: Vector2) -> Vector2:
	var span := size-Vector2(0,KEY_HEIGHT)
	var scale_px := minf((span.x-38)/Cellar.WIDTH,(span.y-32)/20.0)
	return pan + (span*0.5+(point-Cellar.CENTER)*scale_px)*zoom

func cellar_title(at: Vector2) -> String:
	if at.is_equal_approx(Cellar.EXIT): return L.t("Wyjście")
	if at.is_equal_approx(Cellar.ALTAR) or at.is_equal_approx(Cellar.SEALS[2]): return "Pedestal" if L.english() else "Postument"
	if at.is_equal_approx(Cellar.SEALS[0]): return "Millstones" if L.english() else "Żarna"
	if at.is_equal_approx(Cellar.SEALS[1]): return "Sluice" if L.english() else "Spust wody"
	return L.t("Najbliższy wróg")

func draw_cellar(font: Font):
	var corner := Vector2(Cellar.HALF_WIDTH,10)
	var nw := cellar_page(Cellar.CENTER-corner)
	var se := cellar_page(Cellar.CENTER+corner)
	var room := Rect2(nw,se-nw)
	draw_rect(room,Color("#796044b0"))
	draw_texture_rect_region(GRAIN,room,Rect2(nw,room.size),Color(0.75,0.66,0.52,0.18))
	draw_rect(room,INK,false,5)
	draw_rect(room,BRASS,false,2)
	draw_rect(room.grow(-6),FADED,false,1)
	var altar := cellar_page(Cellar.ALTAR)
	var stairs := cellar_page(Cellar.EXIT)
	for i in 5:
		var step := stairs+Vector2(0,i*3-6)
		draw_line(step-Vector2(11-i,0),step+Vector2(11-i,0),PAPER,1.5)
	var occupied: Array[Rect2] = [Rect2(16,12,66,79)]
	if not trail.is_empty(): occupied.append(Rect2(project(trail[-1])-Vector2(16,16),Vector2(32,32)))
	for at: Vector2 in [altar,stairs,cellar_page(pos)]:
		occupied.append(Rect2(at-Vector2(12,12),Vector2(24,24)))
	for i in 3:
		var seal := cellar_page(Cellar.SEALS[i])
		var intact := not (cellar_seals & (1 << i))
		var ink_color := Color("#ed9b66") if intact else FADED
		if intact: draw_line(altar,seal,ink_color,1.5,true)
		draw_circle(seal,7,INK)
		draw_circle(seal,6,ink_color,false,2,true)
		if intact: draw_circle(seal,2,ink_color)
		else: draw_line(seal+Vector2(-5,5),seal+Vector2(5,-5),FADED,2)
		occupied.append(Rect2(seal-Vector2(9,9),Vector2(18,18)))
	draw_circle(altar,9,INK)
	draw_rect(Rect2(altar-Vector2(5,5),Vector2(10,10)),GOLD,false,2)
	draw_trail()
	for foe in cave_foes:
		var at := cellar_page(foe)
		draw_foe(at)
		occupied.append(Rect2(at-Vector2(8,8),Vector2(16,16)))
	for point: Vector2 in [Cellar.EXIT,Cellar.ALTAR,Cellar.SEALS[0],Cellar.SEALS[1]]:
		site_title(cellar_page(point),cellar_title(point),point.x < Cellar.CENTER.x,font,occupied)
	draw_target()
	draw_player(cellar_page(pos))
