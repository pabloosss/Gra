extends SceneTree

const Enemy := preload("res://trakt_enemy.gd")
const Journey := preload("res://journey.gd")
const Guide := preload("res://quest_guide.gd")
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

func check_camp_paths():
	var pose := body.global_transform
	# All nine multiplayer start positions must lead straight through the arch.
	for x in [-1.4,0.0,1.4]:
		for z in [-1.4,0.0,1.4]:
			pose.origin = game.start_marker.global_position + Vector3(x,game.BODY_CENTER,z)
			if body.test_move(pose,Vector3.FORWARD*(pose.origin.z+1.0)):
				failures.append("Zablokowany trakt spod punktu startowego " + str(pose.origin))
	# Approach the side openings from the street next to the stockade.
	for side in [-1,1]:
		pose.origin = Vector3(12.0*side,body.global_position.y,18.55)
		if body.test_move(pose,Vector3(3.0*side,0,0)):
			failures.append("Zablokowane boczne wyjście z obozu " + str(side))

func run():
	game = load("res://crypt.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.town.set_process(false) # This physics test does not render NPCs.
	game.Training.add_colliders(game)
	game.add_player(1,{"id":"test-drogi","name":"Wędrowiec","model":0})
	body = game.walkers[1]
	await physics_frame
	await physics_frame

	check_camp_paths()
	for site in ["KamienOsady","Schowek","Zielarka","Kupiec","Strazniczka"]:
		approach(site,game.town.point(site),func(p: Vector2): return game.town.nearby(p) == site)
	approach("Ognisko",game.hearth_site,func(p: Vector2): return p.distance_to(game.hearth_site) <= game.Economy.REACH)
	for stone in game.Training.STATIONS:
		approach(stone.prompt,stone.p,func(p: Vector2): return game.Training.nearby(p) == stone)
	var gate := as_2d(game.get_node("PopielnyTrakt/Brama").global_position)
	approach("Brama osady",gate,func(p: Vector2): return p.distance_to(gate) < 1.0)
	approach("KamienMlyna",game.town.point("KamienMlyna"),func(p: Vector2): return game.town.nearby(p) == "KamienMlyna")
	approach("Wejście do wyrobiska",game.cave.point("Wejscie"),func(p: Vector2): return game.cave.portal(p) == "Wejscie")
	approach("Kamień rozstajów",game.town.point("KamienRozstajow"),func(p: Vector2): return game.town.nearby(p) == "KamienRozstajow")
	var sites = game.quest_sites
	for id in sites.SITES:
		for stage in sites.SITES[id]:
			var states := {id:stage}
			var key: String = sites.SITES[id][stage][0]
			var prop: Node3D = sites.get_node(NodePath(key))
			sites.display(states)
			var path := Guide.target_path(id,states,0,{},id == Guide.Quests.STORY)
			if not prop.visible or game.get_node_or_null("PopielnyTrakt/" + str(path)) != prop:
				failures.append("Rozbieżność między znacznikiem a obiektem " + key)
			approach(key,as_2d(prop.global_position),func(p: Vector2): return sites.nearby(states,p) == id)
			states[id] += 1
			sites.display(states)
			if prop.visible or sites.nearby(states,as_2d(prop.global_position)) == id:
				failures.append("Możliwość ponownej interakcji z " + key)
	for marker in game.get_node("PopielnyTrakt/PunktyStartowe/Potwory").get_children():
		if not Enemy.is_orc(marker.species): continue
		var home := as_2d(marker.global_position)
		approach(Enemy.NAMES[marker.species],home,func(p: Vector2): return p.distance_to(home) < 1.0)
	approach("Lina dzwonu",game.bell_site,func(p: Vector2): return p.distance_to(game.bell_site) <= Journey.BELL_REACH)
	approach("Kamień kaplicy",game.town.point("KamienKaplicy"),func(p: Vector2): return game.town.nearby(p) == "KamienKaplicy")
	for key in game.town.WAYSTONES:
		var landing: Vector2 = game.town.point(key) + Vector2(0,1.45)
		var shape := PhysicsShapeQueryParameters3D.new()
		shape.shape = body.get_child(0).shape
		shape.transform.origin = Vector3(landing.x,game.start_marker.global_position.y + game.BODY_CENTER,landing.y)
		if not game.get_world_3d().direct_space_state.intersect_shape(shape).is_empty():
			failures.append("Zablokowany punkt przybycia: " + key)
		for enemy in game.get_node("PopielnyTrakt/PunktyStartowe/Potwory").get_children():
			if landing.distance_to(as_2d(enemy.global_position)) <= Enemy.notice_radius(enemy.species): failures.append("Potwór w miejscu przybycia: " + key)
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Droga od odrodzenia do usług, kamieni, wyrobiska, przedmiotów zadań, obozu orków i dzwonnicy")
	quit(0 if failures.is_empty() else 1)
