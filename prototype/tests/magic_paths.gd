extends SceneTree

const Enemy := preload("res://trakt_enemy.gd")
const Magic := preload("res://magic_paths.gd")
const ORIGIN := Vector2(0,-6)
var game
var p: Dictionary
var failures := PackedStringArray()
var rank := 1

func _initialize(): run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append("Ranga %d · %s" % [rank,message])

func setup(profession: String, build: Array):
	game.tick += 2000
	game.effects.clear_actor(1)
	game.enemies.clear()
	game.shots.clear()
	p.class_id = profession
	p.talents = []
	for i in rank: p.talents.append_array(build)
	p.hp = 5
	p.max_hp = 20
	p.mana = 0
	p.max_mana = 20
	p.stamina = 0.0
	p.spell_power = 4

func foe(x: float, y: float, kind := "zombie") -> Enemy:
	var enemy := Enemy.new(kind,ORIGIN+Vector2(x,y),true)
	game.enemies.append(enemy)
	return enemy

func fireball() -> Dictionary:
	var shot := {"owner":1,"damage":4,"kind":"fireball","v":Vector3.FORWARD}
	game.effects.cast_fireball(shot,p.talents)
	return shot

func check_fire():
	setup("mage",["twin","echo","blast","flashfire","flareback","nova","siphon","chain","cauterize"])
	var near := foe(0,-1)
	var main := foe(0,-5)
	var adjacent := foe(2,-5)
	main.strike_at = game.tick+2
	p.skill_ready = game.tick+100
	var shot := fireball()
	var echo: Dictionary = game.effects.echoes[1]
	check(echo.at == game.tick+5-rank and echo.shot.damage == 3+rank,"Opóźnienie i moc drugiej kuli")
	check(near.freeze_until == game.tick+(1+rank)*10 and main.freeze_until == 0,"Krąg mrozu")
	game.effects.fire_impact(shot,main)
	check(adjacent.hp == 10-(1+rank) and main.hp == 6,"Wybuch głównej kuli")
	check(main.strike_at == 0 and p.flareback_ready == game.tick+(8-2*rank)*20,"Przerwanie zamachu")
	check(p.skill_ready == game.tick+100-10*rank,"Przyspieszenie błyskawicy")
	main.hp = 4
	adjacent.hp = 20
	game.effects.fire_impact(echo.shot,main)
	check(main.hp == 0 and adjacent.hp == 20-ceili((3+rank)*(0.75+rank*0.25)),"Spopielenie drugą kulą")
	check(p.hp == 5+rank and p.mana == rank and p.skill_ready == game.tick+100-10*rank,
		"Leczenie i mana po zabiciu bez podwójnego przyspieszenia błyskawicy")

func check_sparks():
	setup("mage",["pyre","cauterize","siphon"])
	var victim := foe(0,-4,"rat")
	var left := foe(-2,-4)
	var right := foe(3,-4)
	var ahead := foe(0,-8)
	var outside := foe(0,-11)
	left.hp = 2
	var shot := fireball()
	game.effects.fire_impact(shot,victim)
	check(game.shots.size() == rank,"Jedna iskra na rangę")
	for i in 12: game.advance_shots()
	check(left.hp == 0 and right.hp == (8 if rank >= 2 else 10) and ahead.hp == (8 if rank == 3 else 10),
		"Iskry trafiają najbliższych różnych wrogów")
	check(outside.hp == 10 and game.shots.is_empty() and p.hp == 5+rank and p.mana == rank,
		"Iskry nie odnawiają zasobów ani nie wyzwalają następnych iskier")

func check_ice():
	setup("mage",["prism","hoarfrost","icebind","deepwinter","glacier"])
	var main := foe(0,-4,"warden")
	var adjacent := foe(2,-4)
	var cast := {"owner":1,"kind":"arcane","damage":4,"v":Vector3.FORWARD}
	game.effects.launch_weapon(cast,p)
	check(game.shots.size() == 2 and game.shots.values()[0].damage == 1+rank,"Pryzmat")
	game.effects.magic_hit(cast,main)
	check(main.chill_until == game.tick+(1+rank)*20 and p.mana == 0,"Pierwszy pocisk oszrania cel")
	game.effects.magic_hit(cast,main)
	game.effects.magic_hit(cast,main)
	check(main.freeze_until == game.tick+(1+rank)*10 and p.mana == rank and p.deepwinter_ready == game.tick+60,
		"Więzy lodu i odnowienie Wiecznej zimy")
	main.hp = 1
	game.effects.magic_hit(cast,main)
	check(adjacent.freeze_until == game.tick+(1+rank)*10,"Lawina po zabiciu kosturem")

	setup("mage",["frost","frostbite","shatter","fan","scatter"])
	main = foe(0,-4,"warden")
	adjacent = foe(1.5+rank,-4)
	var shot := fireball()
	game.effects.fire_impact(shot,main)
	check(main.chill_until == game.tick+(2+rank)*20,"Szron z kuli ognia")
	game.effects.fire_impact(shot,main)
	check(main.freeze_until == game.tick+(1+rank)*10,"Okowy lodu")
	game.effects.fire_impact(shot,main)
	check(main.freeze_until == 0 and main.hp == main.max_health()-12-(1+rank),"Roztrzaskanie")
	adjacent.respawn()
	game.effects.fire_impact(game.shots.values()[0],main)
	check(adjacent.hp == 10-(1+rank),"Zasięg Rykoszetu i siła Wachlarza")

func check_curses():
	setup("necromancer",["curse","drain","soul_rend","soulwell","requiem"])
	var target := foe(0,-4)
	var linked := foe(4,-4)
	var other := foe(2,-4)
	var outside := foe(-6,-4)
	linked.curses[1] = game.tick+80
	other.curses[2] = game.tick+80
	outside.curses[1] = game.tick+80
	target.strike_at = game.tick+4
	var shot := fireball()
	game.effects.fire_impact(shot,target)
	check(target.strike_at > 0 and linked.hp == 10 and p.mana == 0,"Pierwszy cios tylko nakłada klątwę")
	target.hp = 20
	game.effects.fire_impact(shot,target)
	check(target.hp == 20-(5+rank) and linked.hp == 10-ceili((5+rank)*rank*0.25),"Wspólne obrażenia klątwy")
	check(other.hp == 10 and outside.hp == 10,"Requiem pomija cudze klątwy i dalekich wrogów")
	check(p.hp == 6 and p.drain_ready == game.tick+(4-rank)*20 and p.mana == rank and p.soulwell_ready == game.tick+60,
		"Wyssanie i Studnia dusz")
	check(target.strike_at == 0 and p.soul_rend_ready == game.tick+(8-2*rank)*20,"Rozdarcie duszy")

	setup("necromancer",["pestilence","corpse","gorge","ghost","souls","siphon"])
	target = foe(0,-4,"rat")
	linked = foe(2,-4)
	other = foe(3,-4)
	p.hp = p.max_hp-1
	game.effects.fire_impact(fireball(),target)
	check(linked.curses.get(1,0) == game.tick+(1+2*rank)*20 and other.curses.is_empty(),"Zaraza")
	check(linked.hp == 10-(1+rank) and game.shots.values()[0].damage == 3+rank,"Wybuch zwłok i Widmo")
	check(p.hp == p.max_hp and p.mana == 1+3*rank,"Żniwo, Zbiór dusz i nadmiar Uczty")

func check_bones():
	setup("necromancer",["bone","grave","thorns","revenant","ossuary","entomb","bargain","ferryman","lich"])
	var attacker := foe(0,-1,"orc")
	var boss := foe(1,-1,"warden")
	var far := foe(0,-3)
	game.effects.fire_impact(fireball(),foe(0,-6,"rat"))
	check(p.bone_shield and game.effects.guarded(1,p,attacker),"Zabicie daje blok")
	check(attacker.hp == attacker.max_health()-(1+rank)-(3+rank) and boss.hp == boss.max_health()-(1+rank),
		"Odłamki i Zemsta")
	check(attacker.pinned_until == game.tick+rank*20 and far.pinned_until == 0 and boss.pinned_until == 0,
		"Pogrzebanie omija bossów i dalekich wrogów")
	check(p.hp == 5+rank and p.mana == rank and p.stamina == 4*(rank-1),"Zwrot zasobów za pancerz")
	check(p.grave_until == game.tick+(1+rank)*20 and p.get("ferryman_ready",0) < game.tick,
		"Całun i zachowanie dodatkowego bloku")
	game.tick = p.grave_until
	check(game.effects.guarded(1,p,boss) and p.ferryman_ready == game.tick+(55-10*rank)*20,"Awaryjny blok")
	game.tick = p.grave_until
	check(not game.effects.guarded(1,p,boss),"Przewoźnik nie blokuje ponownie przed odnowieniem")
	p.mana = 4-rank
	check(not game.effects.survive(1,p,20),"Filakterium wymaga many")
	p.mana += 1
	check(game.effects.survive(1,p,20) and p.mana == 0 and p.hp == 1 and p.lich_ready == game.tick+(70-10*rank)*20,
		"Koszt i czas odnowienia Filakterium")

func run():
	game = load("res://crypt.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.show_numbers = false
	await physics_frame
	var save := OS.get_temp_dir().path_join("magic-%s.cfg" % Crypto.new().generate_random_bytes(8).hex_encode())
	game.save_path = save
	game.add_player(1,{"id":"test","name":"Ina","model":20,"class_id":"mage"})
	p = game.players[1]
	p.p = ORIGIN
	game.tick = 100
	for key in Magic.UPGRADES:
		check(Magic.UPGRADES[key].size() == 3 and Magic.UPGRADES[key][1] != Magic.UPGRADES[key][2],key)
	for step in range(1,4):
		rank = step
		check_fire()
		check_sparks()
		check_ice()
		check_curses()
		check_bones()
	game.leave_world(1)
	game.free()
	DirAccess.remove_absolute(save)
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Trzy rangi talentów maga i nekromanty")
	quit(0 if failures.is_empty() else 1)
