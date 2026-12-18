extends SceneTree

const Enemy := preload("res://trakt_enemy.gd")
const Skills := preload("res://class_skills.gd")
const Classes := preload("res://hero_classes.gd")
const CAMP := Vector2(0,-6)
var game
var p: Dictionary
var failures := PackedStringArray()

func _initialize(): run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func hero(kind: String):
	if game.players.has(1): game.leave_world(1)
	game.enemies.clear()
	game.tick += 1000
	game.equip_starter(kind,kind)
	game.add_player(1,{"class_id":kind,"model":Classes.FIRST+Classes.IDS.find(kind),"appearance":19,"id":kind,"name":"Iga"})
	p = game.players[1]
	p.p = CAMP
	p.hp = 5
	p.stamina = 20
	p.mana = 6

func foe(x: float, z: float, kind := "zombie") -> Enemy:
	var enemy := Enemy.new(kind,CAMP+Vector2(x,z),true)
	game.enemies.append(enemy)
	return enemy

func cast(yaw := 0.0, pitch := 0.0) -> bool:
	return game.skills.cast(1,yaw,pitch)

func step(count: int):
	for i in count:
		game.tick += 1
		game.skills.advance()
		for enemy in game.enemies:
			if not enemy.bleeds.is_empty(): game.effects.advance_wounds(enemy,enemy.bleeds)
			if not enemy.poisons.is_empty(): game.effects.advance_wounds(enemy,enemy.poisons)

func check_access():
	for kind in Classes.IDS:
		hero(kind)
		var data: Dictionary = Skills.SKILLS[kind]
		foe(0,-3)
		check(data.name in Skills.tooltip(p) and data.name in Classes.description(p),"Opis klasy · "+kind)
		check(not game.skills.cast(55,0,0) and not cast(NAN) and not cast(0,INF),"Niepoprawne dane · "+kind)
		p.hp = 0
		check(not cast(),"Śmierć · "+kind)
		p.hp = 5
		p.p = Vector2(0,10)
		check(not cast(),"Azyl · "+kind)
		p.p = CAMP
		p.next = game.tick + 1
		check(not cast(),"Zajęta broń · "+kind)
		step(1)
		p[data.resource] = data.cost - 1
		check(not cast() and p[data.resource] == data.cost-1,"Brak zasobów · "+kind)
		p[data.resource] = data.cost*2
		check(cast() and p[data.resource] == data.cost,"Koszt · "+kind)
		var view := p.duplicate()
		var public: Dictionary = game.public_players()[1]
		game.necromancy.private_snapshot(view,public)
		game.skills.snapshot(view)
		check(view.skill_cooldown == data.cooldown and not public.has("skill_cooldown"),"Zegar właściciela · "+kind)
		step(12)
		check(not cast() and p[data.resource] == data.cost,"Czas odnowienia · "+kind)

func check_warriors():
	hero("barbarian")
	check(not cast() and p.stamina == 20,"Bez celu wir nie kosztuje kondycji.")
	var back := foe(0,2.1)
	var close := foe(-1,-1)
	var far := foe(0,-4.1)
	var amount := Skills.damage(p)
	check(cast() and back.hp == 10-amount and close.hp == 10-amount and far.hp == 10,"Pełny obrót 360° w promieniu 4 m.")
	step(10)
	back.wound(back.bleeds,1,game.tick,3)
	step(50)
	check(close.hp == 7-amount and back.hp == close.hp and close.bleeds.is_empty(),"Trzy tyknięcia krwawienia, odświeżanie bez opóźnienia.")
	hero("knight")
	var attacker := foe(0,-2)
	var boss := foe(2,0,"warden")
	attacker.strike_at = game.tick + 1
	boss.strike_at = attacker.strike_at
	check(cast() and attacker.strike_at == 0 and attacker.interrupted_until > game.tick and boss.strike_at > 0,"Fala przerywa atak, ale nie ogłusza bossa.")
	game.receive_enemy_hit(1,boss)
	step(39)
	game.receive_enemy_hit(1,boss)
	check(p.hp == 5,"Ochrona od pierwszego poziomu.")
	step(1)
	game.receive_enemy_hit(1,boss)
	check(p.hp < 5,"Ochrona kończy się po dwóch sekundach.")
	step(140)
	game.enemies.clear()
	check(cast(),"Rycerz może osłonić się przed nadlatującym pociskiem bez celu.")

func check_lightning():
	hero("mage")
	var behind := foe(0,2)
	check(not cast() and p.mana == 6,"Piorun nie trafi za plecy.")
	var targets := [foe(0,-4),foe(2,-4),foe(4,-4),foe(6,-4),foe(8,-4)]
	var amount := Skills.damage(p)
	check(cast(),"Trafienie wskazanego celu.")
	for i in 4:
		check(targets[i].hp == 10-maxi(1,amount-i),"Piorun trafia kolejny cel tylko raz · %d" % i)
	check(targets[4].hp == 10 and behind.hp == 10,"Łańcuch ma cztery ogniwa.")
	p.melee_weapon = "greatsword"
	p.strength = 50
	check(Skills.damage(p) == amount,"Mag nie wzmacnia pioruna Siłą ani mieczem.")
	p.spell_power += 1
	check(Skills.damage(p) == amount+2,"Skalowanie pioruna z mocą zaklęć.")

func check_rain():
	hero("ranger")
	var outside := foe(0,-16.2)
	check(not cast() and p.stamina == 20,"Zasięg gradu strzał.")
	var victim := foe(0,-6)
	var entrant := foe(4,-6)
	var amount := Skills.damage(p)
	check(cast() and victim.hp == 10-amount and victim.pinned_until > game.tick,"Pierwsza salwa przyszpila grupę.")
	entrant.pos.x = 2
	step(12)
	check(entrant.hp == 10,"Przerwa między salwami.")
	step(1)
	check(entrant.hp == 10-amount and victim.hp == 10-2*amount,"Druga salwa trafia nowe cele.")
	victim.pos.x = -4
	step(13)
	check(victim.hp == 10-2*amount and entrant.hp == victim.hp and outside.hp == 10 and game.skills.rain.is_empty(),
		"Trzecia salwa zostaje na miejscu i kończy efekt.")
	for reason in ["wyjście","śmierć","wyrobisko"]:
		hero("ranger")
		victim = foe(0,-6)
		check(cast(),"Nowy ostrzał · "+reason)
		match reason:
			"wyjście": game.leave_world(1)
			"śmierć":
				p.hp = 1
				game.receive_enemy_hit(1,victim)
			"wyrobisko": p.p = game.cave.point("Powrot")
		step(26)
		check(victim.hp == 10-amount and game.skills.rain.is_empty(),"Przerwanie ostrzału · "+reason)

func check_obstacles():
	hero("rogue")
	var victim := foe(0,-6)
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(1,3,1)
	wall.add_child(shape)
	wall.position = Vector3(0,1.5,CAMP.y-2)
	game.add_child(wall)
	await physics_frame
	check(not cast() and p.p == CAMP and p.stamina == 20,"Ściana zasłania cel.")
	wall.position.x = 0.7
	await physics_frame
	check(game.clear_path(CAMP,victim.pos) and not cast() and p.p == CAMP and p.stamina == 20,"Barki nie mieszczą się między przeszkodami.")
	wall.free()
	await physics_frame
	var amount := Skills.damage(p)
	check(cast() and is_equal_approx(p.p.distance_to(victim.pos),1.4) and victim.hp == 10-amount,"Bezpieczny doskok pod ostrze.")
	step(80)
	check(victim.hp == 6-amount and victim.poisons.is_empty(),"Trucizna zadaje cztery obrażenia.")
	step(40)
	var start: Vector2 = p.p
	check(cast() and p.p.is_equal_approx(start) and victim.hp == 0,"Cięcie w zwarciu i dobicie.")

func run():
	game = load("res://crypt.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.show_numbers = false
	game.save_path = OS.get_temp_dir().path_join("skills-%s.cfg" % Crypto.new().generate_random_bytes(8).hex_encode())
	await physics_frame
	check_access()
	check_warriors()
	check_lightning()
	check_rain()
	await check_obstacles()
	game.leave_world(1)
	DirAccess.remove_absolute(game.save_path)
	game.free()
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Zdolności sześciu klas, cele, osłony, obrażenia i czasy odnowienia")
	quit(0 if failures.is_empty() else 1)
