extends SceneTree

const Roads := preload("res://backroads.gd")
const Enemy := preload("res://trakt_enemy.gd")
const Journey := preload("res://journey.gd")
const Yards := preload("res://valley_yards.gd")
const PEER := 42

class PatrolProbe extends "res://guard_navigation.gd":
	var surface_sweeps := 0
	func clear(start: Vector2, dest: Vector2) -> bool:
		if not Cave.inside(start): surface_sweeps += 1
		return super.clear(start,dest)

class Arena extends "res://crypt.gd":
	func _ready():
		server_only = true
		load_world()
		set_physics_process(false)
	func save_gear(_id: int) -> Error: return OK

var game := Arena.new()
var failures := PackedStringArray()

func _initialize(): run.call_deferred()

func check(ok: bool, message: String):
	if not ok and not failures.has(message): failures.append(message)

func check_road(path: PackedVector2Array, label: String):
	var probe := PhysicsShapeQueryParameters3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = game.BODY_RADIUS
	shape.height = 1.8
	probe.shape = shape
	var space := game.get_world_3d().direct_space_state
	for i in range(1,path.size()):
		var start := path[i-1]
		var end := path[i]
		probe.transform.origin = Vector3(start.x,0.94,start.y)
		probe.motion = Vector3(end.x-start.x,0,end.y-start.y)
		check(space.cast_motion(probe)[0] == 1.0,"Przeszkoda na trasie %s · odcinek %d" % [label,i])

func check_routes():
	var safe := [game.cave.point("Wejscie"),game.cave.point("Powrot")]
	for id in game.town.WAYSTONES:
		safe.append(game.town.point(id))
		safe.append(game.town.point(id) + Vector2(0,1.45))
	# Follow the exact center of every road, including the hidden guides
	# that feed the terrain shader, with a full-width player capsule.
	for child in game.get_node("PopielnyTrakt").get_children():
		if not child.name.begins_with("Droga"): continue
		var span: Vector3 = Vector3.BACK*child.mesh.size.z*0.5
		var a: Vector3 = child.to_global(-span)
		var b: Vector3 = child.to_global(span)
		check_road(PackedVector2Array([Vector2(a.x,a.z),Vector2(b.x,b.z)]),child.name)
	for key in Roads.TRAILS: check_road(PackedVector2Array(Roads.TRAILS[key]),key)
	# Leave the player room to read clues without drawing fresh patrols.
	for key in [1,2,3,51,52]:
		safe.append(game.Chapter.Sites.SITES[key])
	safe.append_array(game.Chapter.Sites.HERBS)
	var buildings := game.get_node("PopielnyTrakt/Zagrody")
	check(buildings.get_child_count() == Yards.YARDS.size(),"Brak zabudowań przy szlaku")
	for yard: Array in Yards.YARDS:
		if yard[3] == "": continue
		var door := Yards.doorstep(yard)
		var center: Vector2 = yard[0]
		var facing := (door-center).normalized()
		safe.append(door)
		check_road(PackedVector2Array([door+facing*2.6,door]),"Pulpit "+str(yard[3]))
		check(game.Records.nearby(door) == yard[3],"Brak wpisu przy latarni "+str(yard[3]))
		check(game.Records.nearby(door+facing*2.6).is_empty(),"Zbyt daleki odczyt "+str(yard[3]))
	var packs := {}
	var roaming := {}
	var surface := 0
	var mine := 0
	for foe in game.enemies:
		var name := str(foe.home)
		check(foe.patrol != null,"Brak patrolu "+name)
		if not foe.patrol: continue
		var route := foe.patrol.points
		check(route.size() >= 3 and route[0] == foe.home,"Początek patrolu "+name)
		check_road(route,name)
		if foe.cave_id.is_empty():
			surface += 1
			var pack := foe.patrol.pack
			packs[pack] = packs.get(pack,0)+1
			check(not pack.is_empty() and packs[pack] <= 3,"Nieprawidłowa grupa "+name)
		else:
			mine += 1
		var distance := 0.0
		for i in range(1,route.size()):
			var a := route[i-1]
			var b := route[i]
			distance += a.distance_to(b)
			check(foe.patrol.in_bounds(b) and Journey.region(b) == Journey.region(foe.home),"Wyjście poza rejon "+name)
			for landing: Vector2 in safe:
				var p := Geometry2D.get_closest_point_to_segment(landing,a,b)
				check(p.distance_to(landing) > Enemy.notice_radius(foe.kind)+0.4,"Zasadzka przy przejściu "+name)
			if Enemy.is_orc(foe.kind):
				# Orkowie pilnują obiektów aktu IV. Do wcześniejszych zadań można podejść osobno.
				for id in game.quest_sites.SITES:
					if id == game.Quests.RAID: continue
					for item in game.quest_sites.SITES[id].values():
						var relic: Vector3 = game.quest_sites.get_node(NodePath(item[0])).global_position
						var site := Vector2(relic.x,relic.z)
						var p := Geometry2D.get_closest_point_to_segment(site,a,b)
						check(p.distance_to(site) > Enemy.notice_radius(foe.kind)+game.QuestSites.REACH,"Ork za blisko relikwii "+name)
		if foe.cave_id.is_empty() and route.size() >= 4 and distance >= 9.0:
			roaming[foe.patrol.pack] = true
	# Count independent routes only after every member of each pack is known.
	var solitary := 0
	for pack in roaming:
		if packs[pack] == 1: solitary += 1
	check(solitary >= 18,"Za mało samotnych patroli na trasach liczących co najmniej 9 metrów")
	check(surface >= 59 and packs.size() >= 45 and mine == game.cave.get_node("Potwory").get_child_count(),"Obsada świata")
	print("Na powierzchni · %d, grupy · %d, długie samotne patrole · %d, wyrobisko · %d" % [surface,packs.size(),solitary,mine])

func check_march():
	var probe := PatrolProbe.new(game)
	game.enemy_navigation = probe
	var footsteps := 0
	var departed := {}
	var paused := {}
	var returned := {}
	var moving := {}
	for frame in 720:
		game.tick += 1
		for i in game.enemies.size():
			var foe := game.enemies[i]
			var here := foe.pos
			game.advance_enemy(foe)
			if foe.pos != here:
				if foe.cave_id.is_empty(): footsteps += 1
				moving[foe] = true
				check(foe.motion == "walk" and foe.patrol.walking,"Brak animacji "+str(foe.home))
				check(here.distance_to(foe.pos) <= game.STEP * Enemy.SPEED[foe.kind] + 0.001,"Skok pozycji "+str(foe.home))
			elif departed.has(foe) and foe.motion == "idle":
				paused[foe] = true
			if foe.patrol.direction == -1: departed[foe] = true
			if departed.has(foe) and foe.pos == foe.home: returned[foe] = true
			for j in i:
				var other := game.enemies[j]
				if foe.pos.distance_squared_to(other.pos) < 1:
					check(false,"Przecinające się patrole %s i %s" % [foe.home,other.home])
		if frame == 45:
			var packet: Array = bytes_to_var(var_to_bytes(game.enemy_snapshot()))
			for state: Dictionary in packet:
				check(state.get("patrolling",false) == (state.motion == "walk") and not state.has("points"),"Nieprawidłowa animacja w pakiecie")
	for foe in game.enemies:
		check(moving.has(foe) and paused.has(foe) and returned.has(foe),"Brak pełnego obchodu "+str(foe.home))
	check(probe.surface_sweeps > 0 and probe.surface_sweeps*5 < footsteps,"Zbędne testy kolizji na sprawdzonym odcinku")
	print("Kroki na powierzchni · %d, sprawdzenia drogi · %d" % [footsteps,probe.surface_sweeps])

func check_cart(p: Dictionary):
	# The first cart is now a peaceful clue. Exercise obstacle avoidance
	# with a temporary patrol at the same offset from its collision box.
	var cart: Vector2 = Roads.CAMPS.west[0]
	var origin := cart + Vector2(3.1,2.9)
	var marker := Enemy.Patrol.Spawn.new()
	marker.position = Vector3(origin.x,0,origin.y)
	marker.patrol = PackedVector2Array([origin+Vector2.DOWN,origin+Vector2.DOWN*2])
	game.add_child(marker)
	var rat := Enemy.new("rat",origin)
	rat.patrol = Enemy.Patrol.new(marker)
	marker.free()
	p.p = cart + Vector2(2.1,1.8)
	game.advance_enemy(rat)
	check(rat.target == PEER,"Szczur nie zauważył gracza przed wozem")
	p.p = cart + Vector2(-2.2,-1.7)
	check(not game.enemy_navigation.clear(origin,p.p),"Próba obejścia wymaga przeszkody")
	var before := origin
	for i in 90:
		game.tick += 1
		game.advance_enemy(rat)
		check(game.enemy_navigation.clear(before,rat.pos),"Przejście przez wóz w pogoni")
		before = rat.pos
		if rat.strike_at: break
	check(rat.strike_at > 0 and rat.patrol.trail.size() >= 2,"Obejście wozu podczas pościgu")
	p.p = Vector2(0,5)
	for i in 145:
		game.tick += 1
		game.advance_enemy(rat)
		check(game.enemy_navigation.clear(before,rat.pos),"Przejście przez wóz podczas powrotu")
		before = rat.pos
		if rat.pos == origin: break
	check(rat.pos == origin and rat.patrol.trail.is_empty(),"Powrót wokół wozu")

func check_pursuit():
	for foe in game.enemies: foe.respawn()
	game.add_player(PEER,{"name":"Iga","id":"patrol","model":0})
	var p: Dictionary = game.players[PEER]
	var scout := game.enemies[0]
	var origin := scout.home
	p.p = origin + Vector2(0,4)
	game.tick += 1
	game.advance_enemy(scout)
	check(scout.target == PEER and scout.motion == "run","Wykrycie na drodze")
	for i in 45:
		game.tick += 1
		p.p += Vector2.DOWN*0.18
		game.advance_enemy(scout)
	check(scout.target == 0 and scout.patrol.returning,"Przerwanie pościgu na granicy rejonu")
	p.p = Vector2(0,5)
	var reached := false
	for i in 100:
		game.tick += 1
		game.advance_enemy(scout)
		if scout.pos == origin: reached = true
	check(reached and scout.patrol.walking and not scout.patrol.returning,"Powrót na drogę")
	scout.freeze_until = game.tick + 20
	var before := scout.pos
	for i in 19:
		game.tick += 1
		game.advance_enemy(scout)
	check(scout.pos == before and not scout.patrol.walking,"Zamrożenie patrolu")
	scout.hit(99,game.tick)
	p.p = scout.home
	game.tick = scout.respawn_at
	game.advance_enemy(scout)
	check(scout.hp == 0,"Odrodzenie przy graczu")
	p.p = Vector2(0,5)
	game.advance_enemy(scout)
	check(scout.pos == scout.home and scout.patrol.waypoint == 1 and scout.patrol.trail.is_empty(),"Odrodzenie poza trasą")
	for i in 24:
		game.tick += 1
		game.advance_enemy(scout)
	check(scout.patrol.walking,"Brak marszu po odrodzeniu")
	# Pull just one grain rat from outside the partner's ordinary sight radius.
	var grain := game.enemies.filter(func(e: Enemy): return e.patrol.pack == "ziarno")
	var first: Enemy = grain[0]
	var second: Enemy = grain[1]
	p.p = first.home + Vector2(4,0)
	check(second.pos.distance_to(p.p) > Enemy.NOTICE_RADIUS,"Punkt testowy wewnątrz zasięgu drugiego szczura")
	game.advance_enemy(first)
	check(first.target == PEER and second.target == PEER,"Sąsiad nie zareagował na alarm")
	for foe in game.enemies:
		if foe.patrol.pack != first.patrol.pack: check(foe.target == 0,"Alarm wyszedł poza grupę")
	for foe in game.enemies: foe.respawn()
	check_cart(p)
	game.leave_world(PEER)

func run():
	root.add_child(game)
	game.town.set_process(false) # This server simulation does not need the merchant models.
	await physics_frame
	await physics_frame
	check_routes()
	check_march()
	check_pursuit()
	game.queue_free()
	await process_frame
	await process_frame
	for failure in failures: printerr(failure)
	if failures.is_empty(): print("OK · Trasy piesze, pełne obchody, straże, pościg i powrót z walki")
	quit(0 if failures.is_empty() else 1)
