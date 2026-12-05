extends Control

const Journey := preload("res://journey.gd")
const Cave := preload("res://cave.gd")
var cave: Cave
var cave_foes := PackedVector2Array()
const GOLD := Color("#e6bc76")
const INK := Color("#282325")
const PAPER := Color("#d6c6a9")
const PLACES := {
	"Chata":"Osada pod Dzwonnicą","Mlyn":"Spalony Młyn",
	"Jaskinia/Wejscie":"Wyrobisko","Nagrobek1":"Cmentarz","Ruina":"Wypalona wieś","Kaplica":"Kaplica Popiołu"
}
const SERVICES := {"Kupiec":"Handel","Zielarka":"Leczenie","Strazniczka":"Brama Traktu","Schowek":"Schowek","KamienOsady":"Kamień podróży"}
var services := {}
var town_plan := false
var target: Node3D
var roads: Array[PackedVector2Array] = []
var places := {}
var pos := Vector2.ZERO
var yaw := 0.0
var stage := 0

func setup(world: Node3D):
	cave = world.get_node("Jaskinia")
	custom_minimum_size = Vector2(510,287)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in world.get_children():
		if not child is MeshInstance3D or not child.name.begins_with("Droga"): continue
		var road: MeshInstance3D = child
		var half := Vector3.BACK * (road.mesh as BoxMesh).size.z * 0.5
		var a := road.to_global(-half)
		var b := road.to_global(half)
		roads.append(PackedVector2Array([Vector2(a.x,a.z),Vector2(b.x,b.z)]))
	for id in SERVICES: services[id] = world.get_node("Rynek").point(id)
	for id in PLACES:
		var point: Vector3 = world.get_node(NodePath(id)).global_position
		places[id] = Vector2(point.x,point.z)

func locate(p: Vector2, angle: float, quest: int):
	pos = p
	yaw = angle
	stage = quest
	queue_redraw()

func to_page(point: Vector2) -> Vector2:
	return Vector2(size.x*0.49 + point.x*2.15, 25.0 + (point.y+110.0)*1.82)

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),INK)
	draw_rect(Rect2(Vector2(1,1),size-Vector2(2,2)),Color("#71604c"),false,1)
	var font := get_theme_default_font()
	draw_string(font,Vector2(14,22),"N  ↑",HORIZONTAL_ALIGNMENT_LEFT,-1,13,PAPER)
	if town_plan:
		draw_town(font)
		return
	if Cave.inside(pos):
		draw_cave(font)
		return
	for path in roads:
		draw_line(to_page(path[0]),to_page(path[1]),Color("#927b59"),4,true)
	for id in places:
		var point := to_page(places[id])
		var accent := GOLD if id == "Kaplica" and stage < 2 else PAPER
		draw_circle(point,4.0,accent)
		var left: bool = id in ["Mlyn","Nagrobek1","Chata"]
		var start := point + Vector2(-11 if left else 11,4)
		var title: String = PLACES[id]
		if left: start.x -= font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
		draw_string(font,start,title,HORIZONTAL_ALIGNMENT_LEFT,-1,14,accent)
	draw_target(false)
	draw_player(to_page(pos))

func town_page(point: Vector2) -> Vector2:
	return Vector2(size.x*0.5 + point.x*10.0,13.0 + point.y*8.3)

func draw_town(font: Font):
	draw_rect(Rect2(town_page(Vector2(-14,2)),Vector2(280,241)),Color("#433b32"))
	draw_line(town_page(Vector2(0,2)),town_page(Vector2(0,21)),Color("#80705a"),9)
	draw_line(town_page(Vector2(-8,19)),town_page(Vector2(9,15)),Color("#80705a"),5)
	for key in services:
		var point := town_page(services[key])
		draw_circle(point,4,GOLD)
		var title: String = SERVICES[key]
		var offset := Vector2(8,5)
		if key in ["Schowek","Zielarka"]: offset.x = -9 - font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
		draw_string(font,point+offset,title,HORIZONTAL_ALIGNMENT_LEFT,-1,14,PAPER)
	draw_target(true)
	if preload("res://town.gd").safe(pos): draw_player(town_page(pos))

func draw_target(local: bool):
	if not is_instance_valid(target): return
	var destination := Vector2(target.global_position.x,target.global_position.z)
	if Cave.inside(destination): destination = cave.point("Wejscie")
	if local and not preload("res://town.gd").safe(destination): return
	var center := town_page(destination) if local else to_page(destination)
	draw_arc(center,8,0,TAU,24,Color("#ffc55c"),2,true)
	draw_circle(center,2,Color("#ffc55c"))

func draw_player(origin: Vector2):
	var forward := Vector2(-sin(yaw),-cos(yaw))
	var side := forward.orthogonal()
	draw_circle(origin,9,Color("#362820"))
	draw_colored_polygon(PackedVector2Array([origin+forward*8,origin-forward*5+side*5,origin-forward*5-side*5]),Color("#98dacd"))


func mark_cave_enemies(encounters: Array):
	cave_foes.clear()
	for enemy in encounters:
		if enemy.hp > 0 and Cave.inside(enemy.p): cave_foes.append(enemy.p)

func cave_page(p: Vector2) -> Vector2:
	return Vector2(size.x*0.50, size.y-37) + (p-Cave.ORIGIN)*4.5

func draw_cave(font: Font):
	draw_string(font,Vector2(45,22),Cave.TITLE,HORIZONTAL_ALIGNMENT_LEFT,-1,15,GOLD)
	var tile := Vector2.ONE*Cave.TILE*4.5
	for cell in cave.cells:
		var center := cave_page(Cave.ORIGIN + Vector2(cell)*Cave.TILE)
		draw_rect(Rect2(center-tile*0.5,tile+Vector2(0.5,0.5)),Color("#65544a"))
	for foe in cave_foes:
		draw_circle(cave_page(foe),3.0,Color("#ef896c"))
	draw_string(font,Vector2(12,size.y-12),"Przeciwnicy: %d" % cave_foes.size(),HORIZONTAL_ALIGNMENT_LEFT,-1,13,PAPER)
	var door := cave_page(cave.point("Powrot"))
	draw_circle(door,4.0,GOLD)
	draw_string(font,door+Vector2(13,5),"Wyjście na Trakt",HORIZONTAL_ALIGNMENT_LEFT,-1,14,PAPER)
	draw_player(cave_page(pos))
