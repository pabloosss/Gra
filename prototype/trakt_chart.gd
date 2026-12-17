extends Control

const Cave := preload("res://cave.gd")
const Town := preload("res://town.gd")
const GRAIN := preload("res://art/trakt/grain.png")
const GROUND := Color("#272626")
const INK := Color("#18171a")
const FADED := Color("#82684a")
const TIMBER := Color("#637d67")
const GOLD := Color("#ffd978")
const CHARCOAL := Color("#201f24")
const PAPER := Color("#f0e2c9")
const JADE := Color("#a3ecd3")
const BRASS := Color("#dcb878")
const KEY_HEIGHT := 27
const PLACES := {
	"Rynek/Ognisko":"Osada pod Dzwonnicą", "Mlyn":"Spalony Młyn",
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
var shelters := PackedVector2Array()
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
	known_waystones = discovered.duplicate()
	pos = p
	yaw = angle
	stage = chapter
	queue_redraw()

func to_page(point: Vector2) -> Vector2:
	# The ground spans z = -127..33. Leave space below the whole playable
	# area for the legend, and on either side for the settlement names.
	return Vector2(size.x*0.49 + point.x*(size.x/150.0),12 + (point.y+127.0)*(size.y-KEY_HEIGHT-24.0)/160.0)

func town_page(point: Vector2) -> Vector2:
	var x := (point.x+32.0)/57.0 if training_ground else (point.x+25.0)/50.0
	return Vector2(size.x*x,10 + point.y*(size.y-48)/31.0)

func cave_scale() -> float:
	return minf((size.y-76)/50.0,(size.x-88)/48.0)

func cave_page(point: Vector2) -> Vector2:
	return Vector2(size.x*0.48,size.y-46) + (point-Cave.ORIGIN)*cave_scale()

func _draw():
	if not is_instance_valid(cave) or size.x < 120 or size.y < 90: return
	var sheet := Rect2(Vector2.ZERO,size)
	var below := Cave.inside(pos) and not town_plan
	draw_rect(sheet,CHARCOAL if below else GROUND)
	draw_texture_rect(GRAIN,sheet,true,Color(0.7,0.64,0.50,0.08))
	# A faint survey grid gives distant landmarks a common scale.
	for i in range(1,10):
		var x := roundf(size.x*i/10.0)
		draw_line(Vector2(x,2),Vector2(x,size.y-KEY_HEIGHT),Color("#cdb69012"))
	for i in range(1,5):
		var y := roundf((size.y-KEY_HEIGHT)*i/5.0)
		draw_line(Vector2(2,y),Vector2(size.x-2,y),Color("#cdb69012"))
	var font := get_theme_default_font()
	if town_plan: draw_town(font)
	elif below: draw_cave(font)
	else: draw_route(font)
	draw_compass()
	draw_key(font,below)
	draw_rect(sheet.grow(-1),Color("#82684a"),false,1)

func draw_key(font: Font, below: bool):
	draw_rect(Rect2(0,size.y-KEY_HEIGHT,size.x,KEY_HEIGHT),INK)
	draw_line(Vector2(1,size.y-KEY_HEIGHT),Vector2(size.x-1,size.y-KEY_HEIGHT),FADED)
	var key := Vector2(17,size.y-14)
	if below:
		draw_foe(key)
		key_text(font,key,"Wrogowie · %d" % cave_foes.size())
	elif town_plan:
		if size.x >= 320:
			draw_job(key,"!",font)
			key_text(font,key,"Zadanie")
			key.x += 82
			draw_job(key,"?",font)
			key_text(font,key,"Odbiór")
			if size.x >= 408:
				key.x += 80
				draw_job(key,"active",font)
				key_text(font,key,"W toku")
	else:
		draw_waystone(key,true)
		var wide := size.x >= 385
		key_text(font,key,"Odkryty kamień" if wide else "Odkryty")
		if size.x >= 300:
			key.x += 125 if wide else 86
			draw_waystone(key,false)
			key_text(font,key,"Uśpiony kamień" if wide else "Uśpiony")
	var has_goal := is_instance_valid(target)
	if has_goal and town_plan:
		has_goal = Town.safe(Vector2(target.global_position.x,target.global_position.z))
	if has_goal and below: has_goal = target != cave.get_node("Wejscie")
	key.x = size.x - (101 if has_goal else 42)
	draw_circle(key,7,Color("#193c3b"))
	draw_colored_polygon(PackedVector2Array([key+Vector2(0,-5),key+Vector2(3.5,4),key+Vector2(-3.5,4)]),JADE)
	key_text(font,key,"Ty")
	if has_goal:
		key.x += 48
		draw_goal(key,6.0)
		key_text(font,key,"Cel")

func key_text(font: Font, at: Vector2, text: String):
	draw_string(font,at+Vector2(12,4),text,HORIZONTAL_ALIGNMENT_LEFT,-1,12,PAPER)

func draw_compass():
	var center := Vector2(33,41)
	draw_string(get_theme_default_font(),center-Vector2(10,22),"N",HORIZONTAL_ALIGNMENT_CENTER,20,12,BRASS)
	draw_arc(center,15.5,0,TAU,36,FADED,1,true)
	draw_arc(center,11,0,TAU,36,FADED,1,true)
	for axis: Vector2 in [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]:
		var arm := center+axis*20
		draw_colored_polygon(PackedVector2Array([arm,center+axis.orthogonal()*4,center]),GOLD if axis == Vector2.UP else BRASS)
		draw_colored_polygon(PackedVector2Array([arm,center-axis.orthogonal()*4,center]),FADED)
	draw_circle(center,2,INK)
	draw_circle(center,1,GOLD)

func draw_route(font: Font):
	for tree in trees:
		var point := to_page(tree)
		if not Rect2(Vector2(6,7),size-Vector2(12,KEY_HEIGHT+12)).has_point(point): continue
		draw_polyline(PackedVector2Array([point+Vector2(-3,2),point+Vector2(0,-4),point+Vector2(3,2)]),TIMBER,1.35,true)
		draw_line(point,point+Vector2(0,4),TIMBER,1,true)
	for road in roads:
		var a := to_page(road[0])
		var b := to_page(road[1])
		draw_line(a,b,INK,7,true)
		draw_line(a,b,FADED,4,true)
		draw_line(a,b,BRASS,1.5,true)
	for id in places:
		var at := to_page(places[id])
		var left: bool = id in ["Mlyn","Nagrobek1","Rynek/Ognisko"]
		mark_place(at,id)
		var label_at := at + Vector2(0,-4) if id == "ObozOrkow" else at
		label_place(label_at,PLACES[id],left,font)
	for id in waystones:
		draw_waystone(to_page(waystones[id]),id in known_waystones)
	if training_ground:
		var glade := to_page(Vector2(-22,10))
		draw_circle(glade,4,INK)
		draw_circle(glade,2,BRASS)
		label_place(glade + Vector2(0,-22),"Polana treningowa",true,font)
	draw_target(false)
	draw_player(to_page(pos))

func draw_waystone(at: Vector2, discovered: bool):
	var tablet := Rect2(at-Vector2(3.2,4.2),Vector2(6.4,8.4))
	draw_rect(tablet.grow(2),INK)
	draw_rect(tablet,Color("#65dcc2") if discovered else Color("#2f2c2f"))
	draw_rect(tablet,JADE if discovered else Color("#bdab8f"),false,1.3)
	if discovered: draw_line(at+Vector2(0,-2),at+Vector2(0,2),INK,1.5)

func mark_place(at: Vector2, id: String):
	draw_circle(at,10,INK)
	draw_circle(at,10,FADED,false,1,true)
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
	elif id == "Mlyn":
		draw_line(at+Vector2(-5,5),at+Vector2(5,-5),BRASS,2,true)
		draw_line(at+Vector2(-5,-5),at+Vector2(5,5),BRASS,2,true)
		draw_circle(at,2.4,BRASS)
	else:
		draw_rect(Rect2(at+Vector2(-4,-1),Vector2(8,7)),BRASS)
		draw_polyline(PackedVector2Array([at+Vector2(-6,0),at+Vector2(0,-6),at+Vector2(6,0)]),BRASS,2,true)
		if id == "Kaplica": draw_line(at+Vector2(0,-5),at+Vector2(0,-10),BRASS,1,true)

func label_place(at: Vector2, title: String, left: bool, font: Font):
	var width := font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
	var x := at.x - 14 - width if left else at.x + 14
	var start := Vector2(clampf(x,6,size.x-width-6),at.y+5).round()
	draw_string_outline(font,start,title,HORIZONTAL_ALIGNMENT_LEFT,-1,14,4,INK)
	draw_string(font,start,title,HORIZONTAL_ALIGNMENT_LEFT,-1,14,PAPER)

func draw_town(font: Font):
	var nw := town_page(Vector2(-14,2))
	var se := town_page(Vector2(14,30.5))
	draw_rect(Rect2(nw,se-nw),Color("#41342baf"))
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
	for shelter in shelters:
		var tent := town_page(shelter)
		draw_colored_polygon(PackedVector2Array([tent+Vector2(-7,4),tent+Vector2(0,-6),tent+Vector2(7,4)]),BRASS)
		draw_line(tent,tent+Vector2(0,4),INK,2)
	var hearth := town_page(market.point("Ognisko"))
	draw_circle(hearth,6,INK)
	draw_circle(hearth,4,Color("#bf4823"))
	draw_circle(hearth,2,GOLD)
	mark_place(town_page(market.point("Pogorzelisko")),"Kaplica")
	for id in services:
		var at := town_page(services[id])
		var status: String = market.job_markers.get(id,"")
		if id == "KamienOsady": draw_waystone(at,id in known_waystones)
		elif status.is_empty():
			draw_circle(at,6,INK)
			draw_circle(at,3.8,BRASS)
		else: draw_job(at,status,font)
		var title: String = SERVICES[id]
		if size.x < 480: title = title.get_slice(" ",0)
		if id == "Schowek": at.y += 8
		label_place(at,title,id in ["Schowek","Zielarka"],font)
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

func draw_goal(at: Vector2, radius := 12.0):
	var north := Vector2.UP*radius
	var east := Vector2.RIGHT*radius
	var shape := PackedVector2Array([at+north,at+east,at-north,at-east,at+north])
	draw_polyline(shape,INK,4,true)
	draw_polyline(shape,GOLD,2,true)

func draw_player(at: Vector2):
	var forward := Vector2(-sin(yaw),-cos(yaw))
	var side := forward.orthogonal()
	draw_circle(at,9,INK)
	draw_circle(at,8,Color("#19443e"))
	draw_circle(at,8,JADE,false,1,true)
	draw_colored_polygon(PackedVector2Array([at+forward*7,at-forward*4+side*4,at-forward*4-side*4]),JADE)

func mark_cave_enemies(encounters: Array):
	var live := PackedVector2Array()
	for enemy in encounters:
		if enemy.hp > 0 and Cave.inside(enemy.p): live.append(enemy.p)
	if cave_foes != live:
		cave_foes = live
		queue_redraw()

func draw_foe(at: Vector2):
	draw_circle(at,5.5,INK)
	draw_circle(at,3.5,Color("#ec7f69"))
	draw_circle(at,1.5,Color("#ffceab"))

func draw_cave(font: Font):
	var tile := Vector2.ONE*Cave.TILE*cave_scale()
	for cell in cave.cells:
		var center := cave_page(Cave.ORIGIN+Vector2(cell)*Cave.TILE)
		var room := Rect2(center-tile*0.5,tile+Vector2(0.5,0.5))
		draw_rect(room,Color("#625342"))
		for direction: Vector2i in [Vector2i.LEFT,Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN]:
			var neighbor: Vector2i = cell+direction
			if cave.paths.is_in_boundsv(neighbor) and not cave.paths.is_point_solid(neighbor): continue
			var edge := center+Vector2(direction)*tile*0.5
			var across := Vector2(direction).orthogonal()*tile*0.5
			draw_line(edge-across,edge+across,Color("#c1a17f"),1,true)
	for foe in cave_foes:
		draw_foe(cave_page(foe))
	var ore := cave_page(cave.point(Cave.ORE_SITE))
	draw_colored_polygon(PackedVector2Array([ore+Vector2(-4,3),ore+Vector2(-2,-4),ore+Vector2(3,-2),ore+Vector2(4,3)]),Color("#c5dbe2"))
	draw_string(font,ore+Vector2(-43,-6),"Żyła",HORIZONTAL_ALIGNMENT_RIGHT,40,12,PAPER)
	var door := cave_page(cave.point("Powrot"))
	draw_circle(door,3.8,GOLD)
	if is_instance_valid(target) and target != cave.get_node("Wejscie"): draw_goal(door)
	draw_string(font,door+Vector2(16,5),"Wyjście",HORIZONTAL_ALIGNMENT_LEFT,-1,13,PAPER)
	draw_player(cave_page(pos))
