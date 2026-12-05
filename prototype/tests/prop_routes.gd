extends SceneTree

const Journey := preload("res://journey.gd")
const STEP := 0.75

var game
var body: CharacterBody3D
var failures := PackedStringArray()

func _initialize(): call_deferred("run")

func as_2d(point: Vector3) -> Vector2:
	return Vector2(point.x,point.z)

# Find a route by sweeping the game's own capsule along each edge. Then walk
# that route from the previous stop; no marker in the tour teleports the player.
func approach(label: String, goal: Vector2, usable: Callable):
	var origin := body.global_position
	var direct := (goal-as_2d(origin))/STEP
	var bounds := Rect2i(Vector2i.ZERO,Vector2i.ONE).expand(Vector2i(direct.round())).grow(12)
	var frontier: Array[Vector2i] = [Vector2i.ZERO]
	var previous := {Vector2i.ZERO: Vector2i.ZERO}
	var index := 0
	while index < frontier.size():
		var here := frontier[index]
		index += 1
		var point := origin + Vector3(here.x,0,here.y)*STEP
		if goal.distance_squared_to(as_2d(point)) < 9 and usable.call(as_2d(point)):
			var route: Array[Vector2i] = []
			while here != Vector2i.ZERO:
				route.append(here-Vector2i(previous[here]))
				here = previous[here]
			route.reverse()
			for edge in route:
				if body.move_and_collide(Vector3(edge.x,0,edge.y)*STEP):
					failures.append("Zablokowany krok do punktu: " + label)
					return
			if not usable.call(as_2d(body.global_position)):
				failures.append("Cel poza zasięgiem interakcji: " + label)
			return
		var pose := Transform3D(body.global_basis,point)
		for direction: Vector2i in [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]:
			var next := here+direction
			if previous.has(next) or not bounds.has_point(next): continue
			if body.test_move(pose,Vector3(direction.x,0,direction.y)*STEP): continue
			previous[next] = here
			frontier.append(next)
	failures.append("Brak przechodniej trasy do punktu: " + label)

func run():
	game = load("res://crypt.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.town.set_process(false) # This physics test does not render NPCs.
	game.add_player(1,{"id":"test-drogi","name":"Wędrowiec","model":0})
	body = game.walkers[1]
	await physics_frame
	await physics_frame

	for site in ["KamienOsady","Schowek","Zielarka","Kupiec","Strazniczka"]:
		approach(site,game.town.point(site),func(p: Vector2): return game.town.nearby(p) == site)
	var gate := as_2d(game.get_node("PopielnyTrakt/Brama").global_position)
	approach("Brama osady",gate,func(p: Vector2): return p.distance_to(gate) < 1.0)
	approach("KamienMlyna",game.town.point("KamienMlyna"),func(p: Vector2): return game.town.nearby(p) == "KamienMlyna")
	approach("Wejście do wyrobiska",game.cave.point("Wejscie"),func(p: Vector2): return game.cave.portal(p) == "Wejscie")
	var quest_stages := {"Zielarka":0,"Strazniczka":1}
	for npc in quest_stages:
		var relic_name: String = game.quest_sites.SITES[npc][0]
		var point: Vector3 = game.quest_sites.get_node(NodePath(relic_name)).global_position
		approach(relic_name,as_2d(point),func(p: Vector2): return game.quest_sites.nearby(quest_stages,p) == npc)
	approach("Lina dzwonu",game.bell_site,func(p: Vector2): return p.distance_to(game.bell_site) <= Journey.BELL_REACH)
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Droga od odrodzenia do usług, kamieni, wyrobiska, przedmiotów zadań i dzwonnicy")
	quit(0 if failures.is_empty() else 1)
