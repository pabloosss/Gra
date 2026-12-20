extends Control

const L := preload("res://language.gd")

signal route_changed(description: String)

const Cave := preload("res://cave.gd")
const Town := preload("res://town.gd")
const Training := preload("res://training_stone.gd")
const CryptTheme := preload("res://crypt_theme.gd")
const GRAIN := preload("res://art/trakt/grain.png")
const INK := Color("#121419")
const FADED := Color("#846d51")
const GOLD := Color("#ffcf66")
const PAPER := Color("#f6e8cc")
const JADE := Color("#9ffff1")
const BRASS := Color("#dcb878")
const KEY_HEIGHT := 30
const PLACES := {
	"Rynek/Ognisko":"Osada pod Dzwonnicą", "Mlyn":"Spalony Młyn",
	"Jaskinia/Wejscie":"Wyrobisko", "Nagrobek1":"Cmentarz", "Ruina":"Wypalona wieś", "Kaplica":"Kaplica Popiołu",
	"ObozOrkow":"Obóz orków"
}
const SERVICES := {"Kupiec":"Dobromir · handel","Zielarka":"Ruta · leczenie","Strazniczka":"Warta · brama","Schowek":"Kufer","KamienOsady":"Kamień podróży"}
const FIELD := Rect2i(-55,-127,110,160)

var training_ground := false
var cave: Cave
var cave_foes := PackedVector2Array()
var services := {}
var market: Town
var town_plan := false:
	set(value):
		if town_plan == value: return
		town_plan = value
		reset_view()
		rebuild_route()
var target: Node3D:
	set(value):
		if target == value: return
		target = value
		rebuild_route()
var roads: Array[PackedVector2Array] = []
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
static var hills: NoiseTexture2D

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
	for child in world.get_children():
		if not child is MeshInstance3D or not child.name.begins_with("Droga"): continue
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

func locate(p: Vector2, angle: float, chapter: int, discovered := []):
	if pos == p and is_equal_approx(yaw,angle) and stage == chapter and discovered == known_waystones: return
	if Cave.inside(pos) != Cave.inside(p):
		cave_foes.clear()
		reset_view()
	var moved := not pos.is_equal_approx(p)
	known_waystones = discovered.duplicate()
	pos = p
	yaw = angle
	stage = chapter
	if moved: rebuild_route()
	queue_redraw()

func mark_cave_enemies(encounters: Array):
	var live := PackedVector2Array()
	for enemy in encounters:
		if enemy.hp > 0 and Cave.inside(enemy.p): live.append(enemy.p)
	if cave_foes != live:
		cave_foes = live
		rebuild_route()

# Prefer roads but allow a detour to an objective in the woods. Only build
# this one-metre grid for a tracked surface quest. The mine has its own grid.
func build_paths():
	paths.region = FIELD
	paths.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	paths.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	paths.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	paths.update()
	paths.fill_weight_scale_region(FIELD,1.65)
	for road in roads:
		var steps := ceili(road[0].distance_to(road[1])*2)
		for i in steps+1:
			var tile := Vector2i(road[0].lerp(road[1],float(i)/steps).round())
			paths.fill_weight_scale_region(Rect2i(tile-Vector2i.ONE,Vector2i(3,3)),1.0)
	for tree in trees:
		if FIELD.has_point(Vector2i(tree.round())): paths.set_point_solid(Vector2i(tree.round()))
	for shape: CollisionShape3D in market.get_parent().find_children("*","CollisionShape3D",true,false):
		if shape.disabled or not shape.get_parent() is StaticBody3D or not shape.shape is BoxShape3D: continue
		var extent: Vector3 = shape.shape.size
		var bounds := shape.global_transform * AABB(-extent*0.5,extent)
		if bounds.end.y < 0.25 or bounds.position.y > 1.7: continue
		var corner := Vector2i(ceili(bounds.position.x-0.35),ceili(bounds.position.z-0.35))
		var end := Vector2i(floori(bounds.end.x+0.35),floori(bounds.end.z+0.35))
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
	var path := paths.get_point_path(from,to)
	if path.is_empty(): return ""
	trail.append(pos)
	for i in range(1,path.size()-1):
		# Omit straight stretches and soften one-cell steps on diagonal paths.
		if path[i]-path[i-1] != path[i+1]-path[i]:
			trail.append((path[i-1]+path[i]*2+path[i+1])*0.25)
	trail.append(goal)
	if target.get_parent() == market and SERVICES.has(str(target.name)):
		return SERVICES[target.name].get_slice(" · ",0)
	var nearest := ""
	var best := INF
	for id in places:
		var d := goal.distance_squared_to(places[id])
		if d < best:
			best = d
			nearest = PLACES[id]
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
		var goal := Vector2(target.global_position.x,target.global_position.z)
		if town_plan:
			if on_town_plan(pos):
				if on_town_plan(goal): destination = surface_route(goal)
				else:
					surface_route(Vector2(0,2))
					destination = "Brama osady"
		elif Cave.inside(pos): destination = mine_route(goal)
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
			var anchor: Vector2 = (event.position-pan)/zoom
			zoom = clampf(zoom*(1.25 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.8),1.0,4.0)
			move_view(event.position-anchor*zoom)
		accept_event()
	elif event is InputEventMouseMotion and dragging:
		move_view(pan+event.relative)
		accept_event()

func to_page(point: Vector2) -> Vector2:
	var x := 0.5 + point.x/135.0
	var y := 10 + (point.y+127.0)*(size.y-KEY_HEIGHT-20.0)/160.0
	return pan + Vector2(size.x*x,y)*zoom

func town_page(point: Vector2) -> Vector2:
	var x := (point.x+32.0)/57.0 if training_ground else (point.x+25.0)/50.0
	return pan + Vector2(size.x*x,12 + point.y*(size.y-KEY_HEIGHT-24.0)/31.0)*zoom

func cave_scale() -> float:
	return zoom*minf((size.y-KEY_HEIGHT-40)/48.0,(size.x-88)/48.0)

func cave_page(point: Vector2) -> Vector2:
	return pan + Vector2(size.x*0.5,(size.y-KEY_HEIGHT)*0.5)*zoom + (point-Cave.ORIGIN-Vector2(4,-22))*cave_scale()

func project(point: Vector2) -> Vector2:
	if town_plan: return town_page(point)
	return cave_page(point) if Cave.inside(pos) else to_page(point)

func _draw():
	if not is_instance_valid(cave) or size.x < 120 or size.y < 90: return
	var sheet := Rect2(Vector2.ZERO,size)
	var below := Cave.inside(pos) and not town_plan
	draw_terrain(below)
	var font := get_theme_default_font()
	if town_plan: draw_town(font)
	elif below: draw_cave(font)
	else: draw_route(CryptTheme.heading_font())
	draw_compass()
	if zoom > 1.0:
		draw_string_outline(font,Vector2(size.x-66,23),"%d%%" % roundi(zoom*100),HORIZONTAL_ALIGNMENT_RIGHT,52,13,4,INK)
		draw_string(font,Vector2(size.x-66,23),"%d%%" % roundi(zoom*100),HORIZONTAL_ALIGNMENT_RIGHT,52,13,GOLD)
	draw_key(font,below)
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
	draw_texture_rect(hills,Rect2(pan,area.size*zoom),false,Color("#536887") if below else Color.WHITE)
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
		var wide := size.x >= 665
		draw_waystone(key,true)
		key_text(font,key,"Kamień aktywny" if wide else "Aktywny")
		key.x += 130 if wide else 85
		if key.x+85 < size.x:
			draw_waystone(key,false)
			key_text(font,key,"Uśpiony")
			key.x += 85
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
	if not town_plan and not Cave.inside(pos):
		draw_circle(at,10,Color("#302118"),true,-1,true)
		draw_circle(at,3.8,GOLD,true,-1,true)
	draw_goal(at,13 if size.y < 300 else 15)

# Etched ridges trace the impassable cliffs on both edges of the Trakt.
func draw_ridges():
	for side: int in [-1,1]:
		for i in 14:
			var base := to_page(Vector2(side*(55.5+3*sin(i*2.7+side)),-111+i*10.4))
			if base.distance_to(Vector2(49,58)) < 60: continue
			var h := (19+8*cos(i*4.3+side))*sqrt(zoom)
			var peak := base-Vector2(6*sin(i+side),h)
			var l := base-Vector2(h*0.88,0)
			var r := base+Vector2(h*0.92,0)
			draw_colored_polygon(PackedVector2Array([l,peak,r]),Color("#1a2224"))
			draw_colored_polygon(PackedVector2Array([l,peak,base]),Color("#444339"))
			draw_polyline(PackedVector2Array([l,peak,r]),Color("#726953"),1.0,true)
			for k in range(1,5):
				var start := peak.lerp(r,k*0.17)
				draw_line(start,start+Vector2(-3,6),Color("#494942"),0.8,true)

func draw_forest():
	for tree in trees:
		var p := to_page(tree)
		if not Rect2(Vector2(-20,-20),size+Vector2(40,40)).has_point(p): continue
		var h := (11.0+fposmod(tree.x,8.0))*sqrt(zoom)
		var crown := p-Vector2(0,h)
		var base := p-Vector2(0,2)
		draw_line(p,base,Color("#241f1b"),2)
		for layer in 2:
			var top := crown+Vector2(0,layer*h*0.3)
			var left := base-Vector2(h*(0.23+0.12*layer),(1-layer)*h*0.31)
			var right := Vector2(2*p.x-left.x,left.y)
			draw_colored_polygon(PackedVector2Array([left,top,right]),Color("#172824"))
			draw_colored_polygon(PackedVector2Array([left,top,Vector2(p.x-0.65,left.y-2)]),Color("#687e5f"))
			draw_line(left,top,Color("#a1a177"),0.72,true)

func draw_route(font: Font):
	draw_ridges()
	draw_forest()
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
	draw_trail()
	var player := to_page(pos)
	var objective := to_page(trail[-1]) if not trail.is_empty() else Vector2.INF
	for id in places:
		var at := to_page(places[id])
		var left: bool = id in ["Mlyn","Nagrobek1","Rynek/Ognisko"]
		if at.distance_to(player) >= 17 and at.distance_to(objective) >= 25:
			mark_place(at,id)
		if id == "ObozOrkow": at.y -= 9
		elif id == "Ruina": at.y += 6
		label_place(at,PLACES[id],left,font)
	for id in waystones:
		draw_waystone(to_page(waystones[id]),id in known_waystones)
	if training_ground:
		var glade := to_page(Vector2(-22,10))
		draw_circle(glade,4,INK)
		draw_circle(glade,2,BRASS)
		label_place(glade+Vector2(0,-20),"Polana treningowa",true,font)
	draw_target()
	draw_player(player)

func draw_waystone(at: Vector2, discovered: bool):
	var shape := PackedVector2Array([at+Vector2(-4,5),at+Vector2(-3,-4),at+Vector2(0,-7),at+Vector2(3,-4),at+Vector2(4,5),at+Vector2(-4,5)])
	draw_polyline(shape,INK,4,true)
	draw_colored_polygon(shape,Color("#318f85") if discovered else Color("#363334"))
	draw_polyline(shape,JADE if discovered else Color("#c1b29c"),1.3,true)
	if discovered: draw_line(at+Vector2(0,-3),at+Vector2(0,2),JADE,1.6)

func mark_place(at: Vector2, id: String):
	draw_circle(at,13,Color("#1f1b18bc"),true,-1,true)
	draw_circle(at,11,INK,true,-1,true)
	draw_circle(at,11,BRASS,false,1,true)
	if id == "Jaskinia/Wejscie":
		draw_colored_polygon(PackedVector2Array([at+Vector2(-8,4),at+Vector2(-2,-6),at+Vector2(3,-7),at+Vector2(8,4)]),BRASS)
		draw_arc(at+Vector2(0,4),3,PI,TAU,8,INK,3,true)
	elif id == "ObozOrkow":
		draw_colored_polygon(PackedVector2Array([at+Vector2(-8,5),at+Vector2(0,-6),at+Vector2(8,5)]),Color("#e4715b"))
		draw_colored_polygon(PackedVector2Array([at+Vector2(-3,5),at+Vector2(0,-1),at+Vector2(3,5)]),INK)
		for side in [-1,1]:
			draw_line(at+Vector2(-2*side,-8),at+Vector2(8*side,5),BRASS,1.5,true)
	elif id == "Nagrobek1":
		draw_line(at+Vector2(0,-7),at+Vector2(0,6),BRASS,2,true)
		draw_line(at+Vector2(-4,-3),at+Vector2(4,-3),BRASS,2,true)
	elif id == "Ruina":
		for x in [-5,0,5]:
			draw_line(at+Vector2(x,5),at+Vector2(x,-2 if x == 0 else -6),Color("#ea9061"),3)
		draw_line(at+Vector2(-6,5),at+Vector2(6,5),BRASS,1.5)
	elif id == "Mlyn":
		draw_line(at+Vector2(-5,5),at+Vector2(5,-5),BRASS,2,true)
		draw_line(at+Vector2(-5,-5),at+Vector2(5,5),BRASS,2,true)
		draw_circle(at,2.4,BRASS)
	else:
		draw_rect(Rect2(at+Vector2(-4,-1),Vector2(8,7)),BRASS)
		draw_polyline(PackedVector2Array([at+Vector2(-6,0),at+Vector2(0,-6),at+Vector2(6,0)]),BRASS,2,true)
		if id == "Kaplica": draw_line(at+Vector2(0,-5),at+Vector2(0,-10),BRASS,1,true)

func label_place(at: Vector2, title: String, left: bool, font: Font):
	if not Rect2(Vector2.ZERO,size-Vector2(0,KEY_HEIGHT)).has_point(at): return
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
	mark_place(town_page(market.point("Pogorzelisko")),"Kaplica")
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
		label_place(at,title,id in ["Schowek","Zielarka"],font)
	if training_ground:
		for site in Training.STATIONS:
			var stone := town_page(site.p)
			draw_circle(stone,3.8,INK)
			draw_circle(stone,2.4,site.color)
		label_place(town_page(Vector2(-23,2)),"Polana",false,font)
	draw_target()
	if on_town_plan(pos): draw_player(town_page(pos))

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
