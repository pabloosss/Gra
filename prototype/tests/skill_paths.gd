extends SceneTree

const Enemy := preload("res://trakt_enemy.gd")
const Skills := preload("res://class_skills.gd")
const Talents := preload("res://talents.gd")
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
	game.tick += 1500
	game.equip_starter(kind,kind)
	game.add_player(1,{"class_id":kind,"model":Classes.FIRST+Classes.IDS.find(kind),"appearance":19,"id":kind,"name":"Iga"})
	p = game.players[1]
	p.p = CAMP
	p.xp = 600
	p.hp = 5
	p.max_hp = 20
	p.stamina = 10
	p.max_mana = 20
	p.mana = 10
	var build := []
	for key in Talents.trees(p)[2].slots:
		for i in 3: build.append(key)
	p.talents = Talents.restore(p,build)
	check(p.talents.size() == 30 and Talents.available(p) == 30,"Pełna trzecia gałąź · "+kind)

func foe(x: float, z: float, kind := "zombie") -> Enemy:
	var enemy := Enemy.new(kind,CAMP+Vector2(x,z),true)
	enemy.expedition_tier = 10
	enemy.hp = enemy.max_health()
	enemy.strike_at = game.tick+2
	enemy.swing_target = 1
	game.enemies.append(enemy)
	return enemy

func cast(seconds: int):
	check(game.skills.cast(1,0,0),"Rzucenie zdolności · "+p.class_id)
	var view := p.duplicate()
	game.necromancy.private_snapshot(view,game.public_players()[1])
	game.skills.snapshot(view)
	check(view.skill_cooldown == seconds*20 and Skills.cooldown(p) == seconds*20 and
		("Odnowienie %d s" % seconds) in Skills.tooltip(p),"Czas odnowienia · "+p.class_id)

func step(ticks: int):
	for i in ticks:
		game.tick += 1
		game.skills.advance()

func whirl():
	hero("barbarian")
	var a := foe(-5,0)
	var b := foe(5,0)
	var c := foe(0,-4)
	c.hp = 12
	b.wound(b.bleeds,1,game.tick,1)
	var boss := foe(1,0,"warden")
	var power := Skills.damage(p)
	cast(4)
	check(a.hp == 40-power and b.hp == a.hp-ceili(power*0.5),"Wir · zasięg i premia za rany")
	check(c.hp == 0 and p.stamina == 11 and p.hp == 8,"Wir · dobicie, kondycja i leczenie")
	check(a.bleeds[1].left == 6 and a.chill_until == game.tick+60 and a.interrupted_until == game.tick+30 and
		a.strike_at == 0 and boss.strike_at > 0,"Wir · rany, spowolnienie i przerwanie")
	p.p += Vector2(1,0)
	step(11)
	var before := b.hp
	step(1)
	check(a.hp == 40-power and b.hp == before-ceili(power*0.85) and game.skills.echoes.is_empty(),"Drugi wir w nowym miejscu")

func ward():
	hero("knight")
	var a := foe(5,0)
	var ally := p.duplicate(true)
	ally.p += Vector2.LEFT
	game.players[2] = ally
	cast(6)
	game.players.erase(2)
	check(ally.shield_until == game.tick+30 and p.shield_until == game.tick+70 and p.hp == 8,"Tarcza · ochrona sojusznika i leczenie")
	check(a.pinned_until == game.tick+60 and a.interrupted_until == game.tick+50,"Tarcza · zatrzymanie i przerwanie")
	var before := a.hp
	game.receive_enemy_hit(1,a)
	check(p.hp == 8 and p.stamina == 12 and a.hp == before-3,"Tarcza · odbicie i zwrot kondycji")
	step(69)
	check(a.hp == before-3,"Tarcza · tylko jedna fala przed wygaśnięciem")
	step(1)
	check(a.hp == before-3-ceili(Skills.damage(p)*1.2),"Tarcza · fala po upływie ochrony")

func lightning():
	hero("mage")
	var a := foe(0,-3)
	var b := foe(1,-3)
	b.hp = 1
	for i in range(2,7): foe(i,-3)
	var outside := foe(7,-3)
	var power := Skills.damage(p)
	cast(4)
	check(a.hp == 40-power-ceili(power*0.5) and b.hp == 0 and p.mana == 9,"Łańcuch · wybuch i odzyskanie many")
	check(game.enemies[6].hp < 40 and outside.hp == 40 and a.chill_until == game.tick+80 and
		a.interrupted_until == game.tick+30,"Łańcuch · siedem celów, szron i przerwanie")
	var before := a.hp
	step(10)
	check(a.hp == before-ceili(power*0.85),"Łańcuch · ponowne trafienie pierwszego celu")
	hero("mage")
	a = foe(0,-4)
	cast(4)
	check(a.hp == 40-power-ceili(power*0.75) and Skills.reach(p) == 20.0,"Łańcuch · premia za samotny cel i zasięg")
	a.hp = 0
	step(10)
	check(game.skills.echoes.is_empty(),"Łańcuch · brak drugiego trafienia martwego celu")

func rain():
	hero("ranger")
	var a := foe(0,-3)
	var b := foe(4,-3)
	var power := Skills.damage(p)
	cast(5)
	check(p.stamina == 12 and b.hp == 40-power and a.bleeds[1].left == 4 and a.interrupted_until == game.tick+30,
		"Grad · szeroka pierwsza salwa, kondycja, rany i przerwanie")
	step(4*Skills.RAIN_STEP)
	check(a.hp == 40-power*5 and a.poisons.is_empty(),"Grad · pięć salw przed dobiciem")
	a.hp = 20
	step(Skills.RAIN_STEP)
	check(game.skills.rain.is_empty() and a.hp == 20-power*2 and a.poisons[1].left == 4 and
		a.pinned_until == game.tick+40 and a.chill_until == game.tick+80,"Grad · ostatnia salwa, trucizna, przygwożdżenie i szron")

func shadow():
	hero("rogue")
	var a := foe(0,-9)
	var b := foe(1,-9)
	var power := Skills.damage(p)
	a.wound(a.poisons,1,game.tick,1)
	cast(3)
	check(a.hp == 40-power-ceili(power*0.5) and p.hp == 8 and p.shield_until == game.tick+30,"Skok · zasadzka, leczenie i ochrona")
	check(a.poisons[1].left == 7 and b.poisons[1].left == 4 and a.bleeds[1].left == 4 and
		a.interrupted_until == game.tick+40,"Skok · trucizna, chmura, rany i przerwanie")
	var before := a.hp
	step(8)
	check(a.hp == before-power,"Skok · powtórzenie cięcia")

func legion():
	hero("necromancer")
	var army = game.necromancy
	cast(9)
	var view: Dictionary = game.public_players()[1]
	check(army.units.size() == 5 and view.summons.size() == 5 and view.summons[0].max_hp == 11 and
		p.summon_until == game.tick+1200 and p.shield_until == game.tick+40,"Legion · liczebność, czas, pancerz i osłona")
	var guard: Dictionary = army.units.values()[0]
	var a := foe(0,0)
	army.mark(1,a)
	army.strike(guard,p,a)
	check(a.hp == 40-Skills.damage(p)-3 and a.chill_until == game.tick+30,"Legion · rozkaz i zimny dotyk")
	guard.hp = 3
	a.hp = 1
	army.strike(guard,p,a)
	check(guard.hp == 9 and p.mana == 10,"Legion · leczenie i mana po zabiciu")
	var b := foe(0,0)
	b.pos = guard.p
	var outside := foe(8,0)
	army.hit(guard.id,20)
	var expected := 40-Skills.Economy.spell_damage(p)
	check(b.hp == expected and outside.hp == 40 and army.units.size() == 4,"Legion · rozpad w promieniu 2,5 m")
	army.dismiss(1)
	check(b.hp == expected,"Legion · odwołanie nie wywołuje wybuchów")

func cancel_echo():
	hero("barbarian")
	var a := foe(0,-2)
	cast(4)
	var before := a.hp
	p.p = Vector2(0,10)
	step(1)
	p.p = CAMP
	step(11)
	check(a.hp == before and game.skills.echoes.is_empty(),"Wejście do azylu przerywa powtórzenie nawet po szybkim powrocie")

func run():
	game = load("res://crypt.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.show_numbers = false
	game.save_path = OS.get_temp_dir().path_join("paths-%s.cfg" % Crypto.new().generate_random_bytes(8).hex_encode())
	await physics_frame
	whirl()
	ward()
	lightning()
	rain()
	shadow()
	legion()
	cancel_echo()
	game.leave_world(1)
	DirAccess.remove_absolute(game.save_path)
	game.free()
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Gałęzie zdolności klasowych, sześć klas, salwy, osłony i Legion")
	quit(0 if failures.is_empty() else 1)
