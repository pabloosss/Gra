extends SceneTree

const Enemy := preload("res://trakt_enemy.gd")
const Necromancy := preload("res://necromancy.gd")
const ORIGIN := Vector2(0,-6)
const HERO := {"id":"morwen","name":"Morwen","model":23,"appearance":19,"class_id":"necromancer"}
var game
var spell: Necromancy
var p: Dictionary
var failures := PackedStringArray()

func _initialize(): run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func advance(count: int):
	for i in count:
		game.tick += 1
		spell.advance()
		for enemy in game.enemies: game.advance_enemy(enemy)
		game.advance_shots()

func prepare():
	spell.dismiss(1)
	game.enemies.clear()
	game.shots.clear()
	game.drops.clear()
	game.tick += Necromancy.DURATION
	p.p = ORIGIN
	p.facing = PI
	p.hp = 5
	p.mana = 6
	p.spell_power = 2
	p.talents = []

func test_cast():
	prepare()
	game.add_player(2,{"id":"mage","model":20,"class_id":"mage","appearance":23,"name":"Iga"})
	game.players[2].p = ORIGIN + Vector2.RIGHT * 3
	check(not spell.cast(99) and not spell.cast(2),"Brak postaci lub sam wygląd Nekromanty nie wystarczy.")
	p.p = Vector2(0,10)
	check(not spell.cast(1),"Azyl blokuje przyzwanie.")
	p.p = ORIGIN
	p.mana = 2
	check(not spell.cast(1) and p.mana == 2,"Przyzwanie bez many.")
	p.mana = 6
	p.hp = 0
	check(not spell.cast(1),"Martwy Nekromanta nie rzuca czaru.")
	p.hp = 5
	p.next = game.tick + 1
	check(not spell.cast(1),"Przyzwanie czeka na zakończenie ataku.")
	advance(1)
	check(spell.cast(1) and p.mana == 3 and spell.units.size() == 2,"Dwa szkielety za 3 many.")
	check(not game.may_attack(1) and game.enemies.is_empty(),"Przywołanie nie tworzy wrogiego potwora.")
	var public: Dictionary = game.public_players()
	var guard: Dictionary = public[1].summons[0]
	check(guard.p.distance_to(public[1].summons[1].p) > 1.5 and guard.hp == guard.max_hp,"Rozstawienie straży.")
	check(not guard.has("target") and not public[1].has("summon_cooldown") and not public[2].has("summons"),"Osobny widok sojuszników.")
	var view := p.duplicate()
	spell.private_snapshot(view,public[1])
	check(view.summons.size() == 2 and view.summon_time == 600 and view.summon_cooldown == 300,"Zegary przyzwania na pasku.")
	game.tick += 299
	check(not spell.cast(1) and p.mana == 3,"Przedwczesna próba nie zużywa many.")
	advance(1)
	check(spell.cast(1) and p.mana == 0 and spell.units.size() == 2 and not spell.units.has(guard.id),"Nowy czar zastępuje starą parę.")
	game.tick += 599
	spell.advance()
	check(spell.units.size() == 2,"Szkielety pozostają do końca czaru.")
	advance(1)
	check(spell.units.is_empty() and not p.has("summon_until"),"Wygaśnięcie po 30 sekundach.")
	game.leave_world(2)

func test_two_owners():
	prepare()
	game.add_player(2,{"id":"second","name":"Nora","model":23,"class_id":"necromancer"})
	game.players[2].p = ORIGIN+Vector2.RIGHT*4
	check(spell.cast(1) and spell.cast(2),"Dwaj Nekromanci mogą przyzwać straże jednocześnie.")
	var state: Dictionary = game.public_players()
	var second: int = state[2].summons[0].id
	check(spell.units.size() == 4 and spell.owns(2,second) and not spell.owns(1,second),"Każda para ma własnego właściciela.")
	game.leave_world(2)
	check(spell.units.size() == 2 and not spell.units.has(second),"Wylogowanie usuwa tylko własne szkielety.")

func test_credit():
	prepare()
	p.quests = {"Kupiec":0}
	p.talents = ["bone","souls","ghost","corpse"]
	p.xp = 0
	p.kills = 0
	var spawn: Vector3 = game.get_node("PopielnyTrakt/PunktyStartowe/Potwory/SzczurPrzyMlynie").global_position
	var rat := Enemy.new("rat",Vector2(spawn.x,spawn.z))
	rat.pos = p.p + Vector2.UP*4
	game.enemies.append(rat)
	spell.cast(1)
	advance(8)
	check(rat.hp == 3 and spell.units.size() == 2,"Przed końcem zamachu nie ma obrażeń.")
	advance(80)
	check(rat.hp == 0 and p.xp == 4 and p.kills == 1 and p.quests.Kupiec == 1,"Zabicie przez straż zwiększa PD, zabójstwa i cel zadania.")
	check(game.drops.size() == 2 and rat.contributors.keys() == [1],"Jeden łup za pierwsze zabicie i tylko właściciel wśród uczestników.")
	check(p.mana == 3 and not p.get("bone_shield",false) and p.hits == 0,"Szkielety nie wyzwalają talentów za zabicie magią ani trafień gracza.")

func test_focus():
	prepare()
	p.spell_power = 5
	var near := Enemy.new("zombie",ORIGIN+Vector2(-2,-3))
	var far := Enemy.new("zombie",ORIGIN+Vector2(0,-7))
	game.enemies.assign([near,far])
	spell.cast(1)
	game.deal_damage(1,far,1)
	near.freeze_until = game.tick+99
	far.freeze_until = game.tick+99
	advance(32)
	check(near.hp == 10 and far.hp == 3,"Straż skupia się na trafionym wrogu. Każdy zadaje 3 obrażenia przy mocy 5.")
	check(spell.units.has(far.target),"Trafiony przeciwnik odpowiada szkieletowi.")
	game.enemies.clear()
	advance(45)
	check(far.hp == 3,"Usunięty przeciwnik z polany nie może już otrzymać obrażeń.")

func test_damage():
	prepare()
	spell.cast(1)
	var guard: Dictionary = spell.units.values()[0]
	var other: Dictionary = spell.units.values()[1]
	var rat := Enemy.new("rat",guard.p + Vector2.UP*0.65)
	game.enemies.append(rat)
	advance(1)
	check(rat.swing_target == guard.id,"Szczur wybiera bliższego strażnika.")
	advance(Enemy.WINDUP.rat)
	check(guard.hp == 4 and p.hp == 5,"Strażnik przyjmuje cios bez utraty życia gracza.")
	var archer := Enemy.new("orc_archer",guard.p + Vector2.UP*2)
	game.enemies.assign([archer])
	archer.swing_target = guard.id
	archer.face(guard.p-archer.pos)
	game.fire_enemy_projectile(archer)
	for i in 12:
		game.advance_shots()
		game.tick += 1
	check(guard.hp == 2 and game.shots.is_empty() and p.hp == 5,"Straż przechwytuje pociski orków.")
	var boss := Enemy.new("warden",ORIGIN+Vector2.UP*2)
	game.enemies.assign([boss])
	game.resolve_enemy_strike(boss)
	check(spell.units.size() == 1 and spell.units.has(other.id) and other.hp == 1 and p.hp == 1,"Atak obszarowy trafia gracza i oba szkielety.")
	check(game.drops.is_empty(),"Poległy sojusznik nie zostawia łupu.")
	game.receive_enemy_hit(1,boss)
	check(p.hp == 0 and spell.units.is_empty(),"Śmierć właściciela odwołuje straż.")

func test_movement():
	prepare()
	spell.cast(1)
	var guard: Dictionary = spell.units.values()[0]
	p.p += Vector2.UP * 4
	advance(32)
	check(guard.p.distance_to(spell.formation(p,guard.side)) < 0.3,"Szkielet podąża za graczem.")
	p.p = game.cave.point("Powrot") + Vector2.UP*3
	advance(1)
	check(guard.p.distance_to(p.p) < 3 and game.cave.walkable(guard.p),"Przejście do kopalni nie zostawia straży na powierzchni.")
	p.p = Vector2(0,14)
	advance(1)
	check(spell.units.is_empty(),"Azyl odwołuje straż.")

func test_wall():
	prepare()
	var enemy := Enemy.new("zombie",ORIGIN+Vector2.UP*4)
	game.enemies.append(enemy)
	spell.cast(1)
	advance(11)
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(8,3,0.12)
	wall.add_child(shape)
	wall.position = Vector3(0,1.5,ORIGIN.y-3.5)
	game.add_child(wall)
	await physics_frame
	advance(60)
	check(enemy.hp == enemy.max_health(),"Ściana wstawiona podczas zamachu zatrzymuje uderzenie.")
	wall.free()

func run():
	game = load("res://crypt.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.show_numbers = false
	var save := OS.get_temp_dir().path_join("straz-%s.cfg" % Crypto.new().generate_random_bytes(8).hex_encode())
	game.save_path = save
	await physics_frame
	game.add_player(1,HERO)
	p = game.players[1]
	spell = game.necromancy
	test_cast()
	test_two_owners()
	test_credit()
	test_focus()
	test_damage()
	test_movement()
	await test_wall()
	game.leave_world(1)
	check(spell.units.is_empty() and spell.focus.is_empty(),"Straż nie pozostaje po wylogowaniu.")
	game.add_player(1,HERO)
	check(not game.public_players()[1].has("summons"),"Straż nie wraca po ponownym zalogowaniu.")
	game.free()
	DirAccess.remove_absolute(save)
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Straż umarłych, walka, osłony, nagrody i czas działania")
	quit(int(not failures.is_empty()))
