extends SceneTree

const Enemy := preload("res://trakt_enemy.gd")
const Journey := preload("res://journey.gd")
var failures := PackedStringArray()

func check(condition: bool, message: String):
	if not condition: failures.append(message)

func _initialize(): call_deferred("run")

func run():
	var g = load("res://crypt.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await physics_frame
	await physics_frame
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.8
	capsule.radius = 0.35
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	var space: PhysicsDirectSpaceState3D = g.get_world_3d().direct_space_state
	var regions := {"rat":"Spalony Młyn","skeleton":"Cmentarz przy rozstajach","zombie":"Wypalona wieś",
		"warden":"Kaplica Popiołu","orc":"Wypalona wieś","orc_archer":"Wypalona wieś","orc_mage":"Wypalona wieś"}
	var homes: Array[Vector2] = []
	var outpost := []
	var rats := 0
	for marker in g.get_node("PopielnyTrakt/PunktyStartowe/Potwory").get_children():
		var origin: Vector3 = marker.global_position
		var point := Vector2(origin.x,origin.z)
		var expected: String = regions[marker.species]
		if marker.pack in ["rozstaje","gosciniec","wloczega","rozwidlenie","goscina","straznica","nasyp"]: expected = "Rozstaje przy wyrobisku"
		if marker.pack in ["urwisko","opactwo","pokuta"]: expected = "Kaplica Popiołu"
		if marker.pack in ["tartak","brod","szopa"]: expected = "Spalony Młyn"
		if marker.pack == "zakole": expected = "Rozbity wóz"
		check(Journey.region(point) == expected,"Gatunek poza rejonem: "+str(marker.name))
		query.transform = Transform3D(Basis.IDENTITY,origin+Vector3.UP*0.95)
		check(space.intersect_shape(query,1).is_empty(),"Nieprzechodnie miejsce odrodzenia: "+str(marker.name))
		for p in homes: check(point.distance_to(p) >= 3.0,"Nachodzące na siebie miejsca odrodzenia.")
		homes.append(point)
		if marker.species == "rat":
			check(g.Chapter.hunt_target(11,Enemy.new("rat",point)),"Szczur poza obszarem zadania przy młynie.")
			rats += 1
		if Enemy.is_orc(marker.species):
			if marker.pack in ["totem","namioty"]: outpost.append(marker.species)
			# Orkowie pilnują obiektów aktu IV. Do wcześniejszych zadań można podejść osobno.
			for id in g.quest_sites.SITES:
				if id == g.Quests.RAID: continue
				for site in g.quest_sites.SITES[id].values():
					var relic: Vector3 = g.quest_sites.get_node(NodePath(site[0])).global_position
					check(point.distance_to(Vector2(relic.x,relic.z)) > Enemy.notice_radius(marker.species) + g.QuestSites.REACH,"Zasadzka orków przy przedmiocie zadania.")
	check(rats >= 5,"Brak pięciu szczurów do zbadania młyna bez czekania na odrodzenie.")
	for species in ["orc","orc_archer","orc_mage"]:
		check(species in outpost, "Brak przeciwnika w obozie orków — " + species)
	var foe := Enemy.new("rat",homes.front())
	g.enemies.append(foe)
	foe.hit(99,0)
	g.tick = foe.respawn_at
	g.players[1] = {"p":foe.home+Vector2(1,0),"hp":5}
	g.advance_enemy(foe)
	check(foe.hp == 0,"Potwór odrodził się obok żywej postaci.")
	g.players[1].p = foe.home + Vector2(8,0)
	g.advance_enemy(foe)
	check(foe.hp == foe.max_health() and foe.pos == foe.home,"Opuszczone obozowisko nie odrodziło potwora.")
	g.players.clear()
	for error in failures: printerr(error)
	if failures.is_empty(): print("OK · Rejony przeciwników, kolizje i odradzanie po odejściu gracza")
	quit(0 if failures.is_empty() else 1)
