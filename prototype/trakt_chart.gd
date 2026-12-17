extends Control

const Cave := preload("res://cave.gd")
const Town := preload("res://town.gd")
const GRAIN := preload("res://art/trakt/grain.png")
const VELLUM := Color("#bca782")
const INK := Color("#33291f")
const FADED := Color("#6a5a43")
const TIMBER := Color("#6e7153")
const GOLD := Color("#ffd978")
const CHARCOAL := Color("#322d31")
const PAPER := Color("#ebdec4")
const PLACES := {
	"Chata":"Osada pod Dzwonnicą", "Mlyn":"Spalony Młyn",
	"Jaskinia/Wejscie":"Wyrobisko", "Nagrobek1":"Cmentarz", "Ruina":"Wypalona wieś", "Kaplica":"Kaplica Popiołu",
	"ObozOrkow":"Obóz orków"
}
const SERVICES := {"Kupiec":"Dobromir · handel","Zielarka":"Ruta · leczenie","Strazniczka":"Warta · brama","Schowek":"Kufer","KamienOsady":"Kamień podróży"}

const Training := preload("res://training_stone.gd")

var training_ground := false
var cave: Cave
var cave_foes := PackedVector2Array()
var services := {}
var market: Town
var town_plan := false:
	set(value):
		if town_plan != value:
			town_plan = value
			queue_redraw()
var target: Node3D:
	set(value):
		if target != value:
			target = value
			queue_redraw()
var roads: Array[PackedVector2Array] = []
var houses := PackedVector2Array()
var trees := PackedVector2Array()
var places := {}
var waystones := {}
var known_waystones := []
var pos := Vector2.ZERO
var yaw := 0.0
var stage := 0

func setup(world: Node3D, training := false):
	training_ground = training
	cave = world.get_node("Jaskinia")
	size_flags_horizontal = SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	clip_contents = true
	for patch in world.get_node("Zagajniki").get_children():
		if not patch.is_in_group("map_trees"): continue
		for tree: Vector4 in patch.placements:
			var point: Vector3 = patch.to_global(Vector3(tree.x,0,tree.y))
			trees.append(Vector2(point.x,point.z))
	for child in world.get_children():
		if not child is MeshInstance3D or not child.name.begins_with("Droga"): continue
		var half := Vector3.BACK * (child.mesh as BoxMesh).size.z * 0.5
		var a: Vector3 = child.to_global(-half)
		var b: Vector3 = child.to_global(half)
		roads.append(PackedVector2Array([Vector2(a.x,a.z),Vector2(b.x,b.z)]))
	market = world.get_node("Rynek")
	market.jobs_changed.connect(queue_redraw)
	for house: Node3D in world.get_tree().get_nodes_in_group("town_house"):
		if world.is_ancestor_of(house):
			houses.append(Vector2(house.global_position.x,house.global_position.z))
	for id in SERVICES: services[id] = market.point(id)
	for id in Town.WAYSTONES: waystones[id] = market.point(id)
	for id in PLACES:
		var point: Vector3 = world.get_node(NodePath(id)).global_position
		places[id] = Vector2(point.x,point.z)

func locate(p: Vector2, angle: float, chapter: int, discovered := []):
	if pos == p and is_equal_approx(yaw,angle) and stage == chapter and discovered == known_waystones: return
	known_waystones = discovered.duplicate()
	pos = p
	yaw = angle
	stage = chapter
	queue_redraw()

func to_page(point: Vector2) -> Vector2:
	return Vector2(size.x*0.49 + point.x*(size.x/195.0),24 + (point.y+110.0)*(size.y-46.0)/138.0)

func town_page(point: Vector2) -> Vector2:
	var x := (point.x+32.0)/57.0 if training_ground else (point.x+25.0)/50.0
	return Vector2(size.x*x,12 + point.y*(size.y-44)/30.0)

func cave_scale() -> float:
	return minf((size.y-59)/50.0,(size.x-88)/48.0)

func cave_page(point: Vector2) -> Vector2:
	return Vector2(size.x*0.48,size.y-29) + (point-Cave.ORIGIN)*cave_scale()

func _draw():
	if not is_instance_valid(cave) or size.x < 120 or size.y < 90: return
	var sheet := Rect2(Vector2.ZERO,size)
	var below := Cave.inside(pos) and not town_plan
	draw_rect(sheet,CHARCOAL if below else VELLUM)
	draw_texture_rect(GRAIN,sheet,true,Color(1,1,1,0.07 if below else 0.12))
	draw_rect(sheet.grow(-3),Color("#77664f"),false,1)
	var font := get_theme_default_font()
	if town_plan: draw_town(font)
	elif below: draw_cave(font)
	else: draw_route(font)
	draw_compass(PAPER if below else INK)
	var key := Vector2(size.x-(106 if is_instance_valid(target) else 38),size.y-13)
	var key_color := PAPER if below else INK
	draw_circle(key,5,Color("#193c3b"))
	draw_colored_polygon(PackedVector2Array([key+Vector2(0,-4),key+Vector2(3,3),key+Vector2(-3,3)]),Color("#a8e8d1"))
	draw_string(font,key+Vector2(9,4),"Ty",HORIZONTAL_ALIGNMENT_LEFT,-1,12,key_color)
	if not is_instance_valid(target): return
	var seal := key+Vector2(40,0)
	var diamond := PackedVector2Array([seal+Vector2(0,-5),seal+Vector2(5,0),seal+Vector2(0,5),seal+Vector2(-5,0),seal+Vector2(0,-5)])
	draw_polyline(diamond,INK,3,true)
	draw_polyline(diamond,GOLD,1,true)
	draw_string(font,seal+Vector2(10,4),"Cel",HORIZONTAL_ALIGNMENT_LEFT,-1,12,key_color)

func draw_compass(color: Color):
	var center := Vector2(22,34)
	draw_string(get_theme_default_font(),Vector2(12,17),"N",HORIZONTAL_ALIGNMENT_CENTER,20,11,color)
	draw_line(center+Vector2(-7,0),center+Vector2(7,0),color,1,true)
	draw_colored_polygon(PackedVector2Array([center+Vector2(0,-12),center+Vector2(4,4),center,center+Vector2(-4,4)]),color)
	draw_line(center,center+Vector2(0,10),color,1,true)

func draw_route(font: Font):
	for tree in trees:
		var point := to_page(tree)
		if not Rect2(Vector2(6,7),size-Vector2(12,14)).has_point(point): continue
		draw_polyline(PackedVector2Array([point+Vector2(-3,2),point+Vector2(0,-3),point+Vector2(3,2)]),TIMBER,1,true)
		draw_line(point,point+Vector2(0,4),TIMBER,1,true)
	for road in roads:
		var a := to_page(road[0])
		var b := to_page(road[1])
		draw_line(a,b,FADED,4,true)
		draw_line(a,b,Color("#deca9e"),2,true)
	for id in places:
		var at := to_page(places[id])
		var left: bool = id in ["Mlyn","Nagrobek1","Chata"]
		mark_place(at,id)
		label_place(at,PLACES[id],left,font)
	for id in waystones:
		draw_waystone(to_page(waystones[id]),id in known_waystones)
	var legend := Vector2(12,size.y-13)
	draw_waystone(legend,true)
	draw_string(font,legend+Vector2(7,4),"Odkryty",HORIZONTAL_ALIGNMENT_LEFT,-1,12,INK)
	draw_waystone(legend+Vector2(60,0),false)
	draw_string(font,legend+Vector2(67,4),"Uśpiony",HORIZONTAL_ALIGNMENT_LEFT,-1,12,INK)
	if training_ground:
		var glade := to_page(Vector2(-22,10))
		draw_circle(glade,4,INK)
		draw_circle(glade,2,Color("#a46b45"))
		label_place(glade + Vector2(0,-22),"Polana treningowa",true,font)
	draw_target(false)
	draw_player(to_page(pos))

func draw_waystone(at: Vector2, discovered: bool):
	var tablet := Rect2(at-Vector2(3.2,4.2),Vector2(6.4,8.4))
	draw_rect(tablet,Color("#67ceba") if discovered else VELLUM)
	draw_rect(tablet,INK,false,1.3)
	if discovered: draw_line(at+Vector2(0,-2),at+Vector2(0,2),INK,1)

func mark_place(at: Vector2, id: String):
	draw_circle(at,8,VELLUM)
	if id == "Jaskinia/Wejscie":
		draw_colored_polygon(PackedVector2Array([at+Vector2(-8,4),at+Vector2(-2,-6),at+Vector2(3,-7),at+Vector2(8,4)]),INK)
		draw_arc(at+Vector2(0,4),3,PI,TAU,8,VELLUM,3,true)
	elif id == "ObozOrkow":
		draw_colored_polygon(PackedVector2Array([at+Vector2(-8,5),at+Vector2(0,-6),at+Vector2(8,5)]),Color("#873825"))
		draw_colored_polygon(PackedVector2Array([at+Vector2(-3,5),at+Vector2(0,-1),at+Vector2(3,5)]),VELLUM)
		for side in [-1,1]:
			draw_line(at+Vector2(-2*side,-8),at+Vector2(8*side,5),INK,1.5,true)
	elif id == "Nagrobek1":
		draw_line(at+Vector2(0,-7),at+Vector2(0,6),INK,2,true)
		draw_line(at+Vector2(-4,-3),at+Vector2(4,-3),INK,2,true)
	elif id == "Mlyn":
		draw_line(at+Vector2(-5,5),at+Vector2(5,-5),INK,2,true)
		draw_line(at+Vector2(-5,-5),at+Vector2(5,5),INK,2,true)
		draw_circle(at,2.4,INK)
	else:
		draw_rect(Rect2(at+Vector2(-4,-1),Vector2(8,7)),INK)
		draw_polyline(PackedVector2Array([at+Vector2(-6,0),at+Vector2(0,-6),at+Vector2(6,0)]),INK,2,true)
		if id == "Kaplica": draw_line(at+Vector2(0,-5),at+Vector2(0,-10),INK,1,true)

func label_place(at: Vector2, title: String, left: bool, font: Font):
	var width := font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
	var x := at.x - 12 - width if left else at.x + 12
	var start := Vector2(clampf(x,6,size.x-width-6),at.y+5).round()
	draw_string_outline(font,start,title,HORIZONTAL_ALIGNMENT_LEFT,-1,14,3,VELLUM)
	draw_string(font,start,title,HORIZONTAL_ALIGNMENT_LEFT,-1,14,INK)

func draw_town(font: Font):
	var nw := town_page(Vector2(-14,2))
	var se := town_page(Vector2(14,30.5))
	draw_rect(Rect2(nw,se-nw),Color("#ac9875"))
	var street := Color("#d4bd94")
	draw_line(town_page(Vector2(0,2)),town_page(Vector2(0,24)),street,8,true)
	draw_polyline(PackedVector2Array([
		town_page(Vector2(-14,18.55)),town_page(Vector2(-7,17.7)),
		town_page(Vector2(0,15.38)),town_page(Vector2(7,18.55)),town_page(Vector2(14,18.55))
	]),street,5,true)
	var center := town_page(Vector2(0.28,15.38))
	var radius := minf(town_page(Vector2(5.24,15.38)).x-center.x,town_page(Vector2(0,20.34)).y-center.y)
	draw_circle(center,radius,street)
	draw_arc(center,radius*0.85,0,TAU,48,Color("#b19567"),1.5,true)
	var rose := PackedVector2Array()
	for i in 16:
		var ray := Vector2.UP.rotated(i*TAU/16.0)
		rose.append(center + ray * radius * (0.18 if i%2 else 0.53))
	draw_colored_polygon(rose,Color("#947345"))
	# Leave the arch and both side paths open on the plan.
	draw_line(Vector2(nw.x,se.y),se,FADED,2)
	for side: int in [-1,1]:
		var x: float = 14.0 * side
		draw_line(town_page(Vector2(x,2)),town_page(Vector2(2.36*side,2)),FADED,2)
		draw_circle(town_page(Vector2(3.0*side,2)),3.5,INK)
		draw_line(town_page(Vector2(x,2)),town_page(Vector2(x,16.4)),FADED,2)
		draw_line(town_page(Vector2(x,20.7)),town_page(Vector2(x,30.5)),FADED,2)
	for house in houses:
		mark_place(town_page(house),"Chata")
	var well := town_page(market.point("StudniaRynkowa"))
	draw_circle(well,4,INK)
	draw_circle(well,2,Color("#6eafad"))
	for id in services:
		var at := town_page(services[id])
		var status: String = market.job_markers.get(id,"")
		if status.is_empty(): draw_circle(at,4.0,INK)
		else: draw_job(at,status,font)
		var title: String = SERVICES[id]
		if size.x < 480: title = title.get_slice(" ",0)
		if id == "Schowek": at.y += 8
		label_place(at,title,id in ["Schowek","Zielarka"],font)
	if size.x >= 320:
		var legend := Vector2(16,size.y-14)
		draw_job(legend,"!",font)
		draw_string(font,legend+Vector2(11,4),"Zadanie",HORIZONTAL_ALIGNMENT_LEFT,-1,12,INK)
		draw_job(legend+Vector2(79,0),"?",font)
		draw_string(font,legend+Vector2(90,4),"Odbiór",HORIZONTAL_ALIGNMENT_LEFT,-1,12,INK)
	if training_ground:
		for site in Training.STATIONS:
			var stone := town_page(site.p)
			draw_circle(stone,3.8,INK)
			draw_circle(stone,2.4,site.color)
		label_place(town_page(Vector2(-23,2)),"Polana",false,font)
	draw_target(true)
	if Town.safe(pos) or (training_ground and Rect2(-32,0,57,27).has_point(pos)): draw_player(town_page(pos))

func draw_job(at: Vector2, status: String, font: Font):
	var tint := Town.IN_PROGRESS if status == "active" else GOLD
	draw_circle(at,8,INK,true,-1,true)
	draw_circle(at,7,tint,false,1,true)
	draw_string(font,at+Vector2(-7,5),"!" if status == "!" else "?",HORIZONTAL_ALIGNMENT_CENTER,14,14,tint)

func draw_target(local: bool):
	if not is_instance_valid(target): return
	var destination := Vector2(target.global_position.x,target.global_position.z)
	if Cave.inside(destination): destination = cave.point("Wejscie")
	if local and not Town.safe(destination): return
	draw_goal(town_page(destination) if local else to_page(destination))

func draw_goal(at: Vector2):
	var shape := PackedVector2Array([at+Vector2(0,-10),at+Vector2(9,0),at+Vector2(0,10),at+Vector2(-9,0),at+Vector2(0,-10)])
	draw_polyline(shape,INK,4,true)
	draw_polyline(shape,GOLD,2,true)

func draw_player(at: Vector2):
	var forward := Vector2(-sin(yaw),-cos(yaw))
	var side := forward.orthogonal()
	draw_circle(at,8.5,Color("#193c3b"))
	draw_colored_polygon(PackedVector2Array([at+forward*7,at-forward*4+side*4,at-forward*4-side*4]),Color("#a8e8d1"))

func mark_cave_enemies(encounters: Array):
	var live := PackedVector2Array()
	for enemy in encounters:
		if enemy.hp > 0 and Cave.inside(enemy.p): live.append(enemy.p)
	if cave_foes != live:
		cave_foes = live
		queue_redraw()

func draw_cave(font: Font):
	var tile := Vector2.ONE*Cave.TILE*cave_scale()
	for cell in cave.cells:
		var center := cave_page(Cave.ORIGIN+Vector2(cell)*Cave.TILE)
		var room := Rect2(center-tile*0.5,tile+Vector2(0.5,0.5))
		draw_rect(room,Color("#756656"))
		for direction: Vector2i in [Vector2i.LEFT,Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN]:
			var neighbor: Vector2i = cell+direction
			if cave.paths.is_in_boundsv(neighbor) and not cave.paths.is_point_solid(neighbor): continue
			var edge := center+Vector2(direction)*tile*0.5
			var across := Vector2(direction).orthogonal()*tile*0.5
			draw_line(edge-across,edge+across,Color("#c1a17f"),1,true)
	for foe in cave_foes:
		var at := cave_page(foe)
		draw_circle(at,4.0,INK)
		draw_circle(at,2.5,Color("#ff9d80"))
	var ore := cave_page(cave.point(Cave.ORE_SITE))
	draw_colored_polygon(PackedVector2Array([ore+Vector2(-4,3),ore+Vector2(-2,-4),ore+Vector2(3,-2),ore+Vector2(4,3)]),Color("#c5dbe2"))
	draw_string(font,ore+Vector2(-43,-6),"Żyła",HORIZONTAL_ALIGNMENT_RIGHT,40,12,PAPER)
	var door := cave_page(cave.point("Powrot"))
	draw_circle(door,3.8,GOLD)
	if is_instance_valid(target) and target != cave.get_node("Wejscie"): draw_goal(door)
	draw_string(font,door+Vector2(12,5),"Wyjście",HORIZONTAL_ALIGNMENT_LEFT,-1,13,PAPER)
	draw_string(font,Vector2(11,size.y-10),"Wrogowie · %d" % cave_foes.size(),HORIZONTAL_ALIGNMENT_LEFT,-1,13,PAPER)
	draw_player(cave_page(pos))
