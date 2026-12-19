extends SceneTree

const Enemy := preload("res://trakt_enemy.gd")
const Necromancy := preload("res://necromancy.gd")
const Cave := preload("res://cave.gd")
const START := Vector2(0,-6)
var game
var spell: Necromancy
var p: Dictionary
var failures := PackedStringArray()

func _initialize(): run.call_deferred()

func check(ok: bool, message: String):
	if not ok and not failures.has(message): failures.append(message)

func advance(count: int):
	for i in count:
		game.tick += 1
		spell.advance()

func summon(army: bool):
	spell.dismiss(1)
	game.enemies.clear()
	game.tick += Necromancy.DURATION
	p.p = START
	p.facing = PI
	p.mana = 10
	p.talents = ["army_legion","army_legion","army_legion"] if army else []
	check(spell.cast(1),"Nie udało się przyzwać straży.")
	check(spell.units.size() == (5 if army else 2),"Nieprawidłowa liczba szkieletów.")
	advance(Necromancy.RISE)

func walk(goal: Vector2, stride := 0.2, straight := false):
	var direction: Vector2 = p.p.direction_to(goal)
	p.facing = atan2(direction.x,direction.y)
	var ticks := 0
	while p.p.distance_to(goal) > 0.001:
		var before := {}
		for u in spell.units.values(): before[u.id] = u.p
		p.p = p.p.move_toward(goal,stride)
		advance(1)
		ticks += 1
		for u in spell.units.values():
			var prev: Vector2 = before[u.id]
			var delta: float = prev.distance_to(u.p)
			check(delta <= 0.376,"Nieoczekiwany skok szkieletu.")
			check(spell.nav.clear(prev,u.p),"Krok przecina przeszkodę.")
			if straight and ticks > 8:
				check(absf(delta-stride) < 0.035 and u.motion != &"idle","Szarpanie podczas marszu lub biegu.")

func settled():
	advance(45)
	check(not spell.units.is_empty(),"Straż zniknęła w trakcie marszu.")
	for u in spell.units.values():
		check(u.motion == &"idle" and u.p.distance_to(spell.formation(p,u.side)) < 0.3,"Straż nie wróciła na miejsce w szyku.")
		check(spell.spaced(u,u.p),"Strażnicy nachodzą na siebie lub gracza.")

func test_pace():
	summon(true)
	var initial := {}
	for u in spell.units.values(): initial[u.id] = u.p
	for i in 60:
		p.facing += TAU/60
		advance(1)
		for u in spell.units.values():
			check(u.motion == &"idle" and u.p == initial[u.id],"Sam obrót kamery poruszył straż.")
	walk(Vector2(0,-14),0.2,true)
	walk(Vector2(0,-21),0.34,true)
	walk(START)
	settled()

func test_mine():
	summon(true)
	p.p = Cave.ORIGIN
	advance(1)
	for u in spell.units.values():
		check(game.cave.walkable(u.p) and u.p.distance_to(p.p) < 3,"Przejście do kopalni rozdzieliło straż.")
	for offset in [Vector2(0,-16),Vector2(-12,-16),Vector2(-12,-36)]:
		walk(Cave.ORIGIN+offset)
	settled()

func wall(x: float, width: float) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(width,3,0.22)
	body.add_child(shape)
	body.position = Vector3(x,1.5,-12)
	game.add_child(body)
	return body

func test_obstacles():
	var side_wall := wall(-0.5,12)
	side_wall.position.z = START.y
	side_wall.rotation.y = PI/2
	await physics_frame
	summon(true)
	settled()
	side_wall.free()
	var doors := [wall(-2.5,3.8),wall(2.5,3.8)]
	await physics_frame
	summon(true)
	walk(Vector2(0,-12))
	advance(40)
	for u in spell.units.values():
		check(u.motion == &"idle" and spell.spaced(u,u.p),"Przepychanka przy zajętym przejściu.")
	walk(Vector2(0,-20))
	settled()
	for body in doors: body.free()
	var fence := wall(0,4)
	await physics_frame
	summon(false)
	for corner in [Vector2(0,-10),Vector2(3,-10),Vector2(3,-14),Vector2(0,-14),Vector2(0,-20)]:
		walk(corner)
	settled()
	# A guard returning from a fight may have no player footprints to follow.
	summon(false)
	for u in spell.units.values(): u.p += Vector2.UP*5
	advance(40)
	settled()
	fence.free()

func test_combat():
	summon(true)
	var foe := Enemy.new("warden",START+Vector2.UP)
	game.enemies.append(foe)
	spell.mark(1,foe)
	advance(90)
	for u in spell.units.values():
		check(u.ready > 0,"Szkielet nie zdołał zaatakować w zwarciu.")
		check(spell.spaced(u,u.p) and u.p.distance_to(foe.pos) >= 0.69,"Straż nakłada się na uczestników walki.")
	game.enemies.clear()
	settled()

func run():
	game = load("res://crypt.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	game.show_numbers = false
	var save := OS.get_temp_dir().path_join("straz-ruch-%s.cfg" % Crypto.new().generate_random_bytes(8).hex_encode())
	game.save_path = save
	await physics_frame
	game.add_player(1,{"id":"legion","class_id":"necromancer","name":"Ina","model":23})
	p = game.players[1]
	spell = game.necromancy
	test_pace()
	test_mine()
	await test_obstacles()
	test_combat()
	game.leave_world(1)
	game.free()
	DirAccess.remove_absolute(save)
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Marsz, sprint, zwroty, kopalnia, przeszkody i walka w szyku")
	quit(int(not failures.is_empty()))
