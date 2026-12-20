extends SceneTree

const Classes := preload("res://hero_classes.gd")
const Talents := preload("res://talents.gd")
const Enemy := preload("res://trakt_enemy.gd")
const Economy := preload("res://economy.gd")
const Origin := Vector2(0,-6)
var game
var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func _initialize(): run.call_deferred()

func hero(profession: String, build: Array) -> Dictionary:
	if game.players.has(1): game.leave_world(1)
	game.enemies.clear()
	game.tick += 500
	var model := Classes.FIRST + Classes.IDS.find(profession)
	var entry := {"id":profession,"model":model,"class_id":profession,"name":"Iga"}
	var fresh: bool = not game.lives.has_section(profession)
	if fresh: game.equip_starter(profession,profession)
	game.add_player(1,entry)
	var p: Dictionary = game.players[1]
	var item: String = Classes.INFO[profession][2]
	if fresh:
		for slot in game.Bag.NAMES:
			check(p[slot].is_empty(),"Pusty slot %s · %s" % [slot,profession])
		check(p.bag.get("bag0") == item and p.owned == [item],"Sprzęt startowy w plecaku · "+profession)
		game.apply_item(1,"move/bag0/%s/%s/" % [game.Gear.slot(item),item])
		check(not p.bag.values().has(item),"Po założeniu przedmiot znika z plecaka · "+profession)
	p.p = Origin
	p.xp = 600
	p.hp = 10
	p.max_hp = 10
	p.mana = 12
	p.max_mana = 12
	p.talents = Talents.restore(p,build)
	check(p.talents == build,"Drzewko nie pozwala na zestaw " + str(build))
	check((p.melee_weapon == item or p.offhand == item) and item in p.owned,"Startowy sprzęt · "+profession)
	return p

func foe(kind: String, distance := 1.0, x := 0.0) -> Enemy:
	var enemy := Enemy.new(kind,Origin + Vector2(x,-distance),true)
	game.enemies.append(enemy)
	return enemy

func check_archer():
	var p := hero("ranger",["volley","ricochet","pin","barrage","bleed","hunt"])
	var target := foe("orc",6)
	var neighbor := foe("zombie",6,2)
	p.dexterity = 4
	p.strength = 10
	game.attack(1,0)
	check(game.shots.size() == 3 and p.stamina == 17,"Salwa kosztuje tyle co pojedynczy strzał.")
	var shot: Dictionary = game.shots.values()[0]
	game.shots.clear()
	p.melee_weapon = "scout_dagger"
	game.effects.arrow_impact(shot,target)
	check(target.hp == 10 and neighbor.hp == 8 and target.snapshot(game.tick).get("pinned",false),
		"Strzała zachowuje Zręczność mimo zmiany broni, trafia sąsiada i zatrzymuje cel.")
	var until := target.pinned_until
	game.tick += 10
	game.effects.arrow_impact(shot,target)
	check(target.pinned_until == until and p.stamina == 20,"Odstęp przygwożdżenia i kondycja z Pościgu.")
	p.melee_weapon = "hunting_bow"
	for i in 2:
		game.tick += 20
		game.shots.clear()
		game.attack(1,0)
	game.tick += 4
	game.effects.release_echoes()
	check(game.shots.size() == 6 and p.stamina == 14 and p.barrage_count == 0,"Trzecia salwa powtarza się bez kosztu.")
	var boss := foe("warden")
	game.effects.arrow_impact(shot,boss)
	check(boss.pinned_until == 0,"Bossa nie można przygwoździć.")

func check_daggers():
	var p := hero("rogue",["ambush","venom","bleed","dodge","counter","veil","flicker"])
	p.dexterity = 3
	var enemy := foe("warden")
	enemy.next_attack = game.tick + 500
	game.attack(1,0)
	check(enemy.hp == enemy.max_health()-6 and enemy.snapshot().has_all(["poisoned","bleeding"]),"Sztylet podwaja pierwszy cios i nakłada dwie rany.")
	for i in 4:
		game.tick += 20
		game.advance_enemy(enemy)
	check(enemy.hp == enemy.max_health()-13 and enemy.bleeds.is_empty() and enemy.poisons.is_empty(),"Trucizna i krwawienie wygasają niezależnie.")
	p.flicker_until = 0
	p.dodge_ready = 0
	p.veil_until = 0
	game.receive_enemy_hit(1,enemy)
	var hp := enemy.hp
	game.attack(1,0)
	check(hp-enemy.hp == 6 and p.flicker_until == 0,"Unik pozwala podwoić dokładnie jeden cios.")
	enemy.respawn()
	p.melee_weapon = "duelist_rapier"
	game.tick += 20
	game.attack(1,0)
	check(enemy.hp == enemy.max_health()-3 and enemy.poisons.is_empty(),"Rapier nie korzysta z talentów sztyletu.")

func check_warriors():
	var p := hero("barbarian",["bleed","leech","frenzy","rage","reap"])
	p.hp = 3
	p.stamina = 10
	var rat := foe("rat")
	game.attack(1,0)
	check(rat.hp == 0 and p.hp == 5 and p.stamina == 13,"Szał zwraca koszt, Żniwa leczą po zabiciu.")
	p = hero("knight",["block","aegis"])
	var enemy := foe("orc")
	p.stamina = 5
	game.receive_enemy_hit(1,enemy)
	game.receive_enemy_hit(1,enemy)
	check(enemy.hp == 12 and p.hp == 10 and p.stamina == 10,"Blok odbija cios, Bastion chroni przed kolejnym.")
	game.tick += 41
	game.receive_enemy_hit(1,enemy)
	check(p.hp == 8,"Po Bastionie działa zwykła obrona tarczy.")
	p.offhand = ""
	game.tick += 160
	game.receive_enemy_hit(1,enemy)
	check(p.hp == 5 and enemy.hp == 12,"Brak tarczy wyłącza parowanie.")

func check_mage():
	var p := hero("mage",["twin","blast","echo","nova"])
	var enemy := foe("orc")
	var far := foe("orc",3.0)
	game.launch(1,Vector3.FORWARD)
	check(enemy.freeze_until == game.tick+20 and far.freeze_until == 0,"Krąg mrozu ma 2,5 m zasięgu.")
	game.tick += 20
	game.launch(1,Vector3.FORWARD)
	check(enemy.freeze_until == game.tick,"Drugi czar nie odnawia Kręgu mrozu przed czasem.")
	p = hero("mage",["frost","fan","scatter","prism"])
	game.attack(1,0)
	check(game.shots.size() == 3 and p.mana == 10,"Pryzmat rozszczepia pocisk kostura za jeden koszt.")

func check_necromancy():
	var p := hero("necromancer",["curse","drain","corpse","souls","ghost","gorge"])
	var victim := foe("orc",4)
	var near := foe("zombie",4,1.8)
	var far := foe("zombie",4,5)
	p.hp = 4
	p.mana = 0
	var cast := {"owner":1,"damage":4}
	game.effects.fire_impact(cast,victim)
	check(victim.hp == 10 and victim.snapshot(game.tick).get("cursed",false) and p.hp == 4,"Pierwsza kula nakłada klątwę.")
	game.effects.magic_hit(cast,victim)
	check(victim.hp == 4 and p.hp == 5,"Broń magiczna korzysta z klątwy i leczy.")
	game.effects.magic_hit(cast,victim)
	check(victim.hp == 0 and p.hp == 7 and p.mana == 2 and near.hp == 7 and far.hp == 10,"Uczta, dusze i eksplozja zwłok działają raz.")
	check(game.shots.size() == 1 and game.shots.values()[0].kind == "ghost","Z ciała wylatuje jedno widmo.")
	if not game.shots.is_empty():
		var visual := preload("res://projectile_visual.gd").create(game.shots.values()[0])
		check(visual is Sprite3D and visual.texture != null and visual.get_child_count() == 3,"Widoczne widmo z ogonem.")
		visual.free()
	for i in 6: game.advance_shots()
	check(near.hp == 5 and game.shots.is_empty() and p.kills == 1,"Widmo trafia sąsiada bez ponownej eksplozji.")
	p = hero("necromancer",["bone","thorns","grave","lich","revenant"])
	var rat := foe("rat")
	var attacker := foe("orc")
	game.effects.fire_impact(cast,rat)
	check(p.get("bone_shield",false),"Kościany pancerz działa również bez klątwy.")
	game.receive_enemy_hit(1,attacker)
	game.receive_enemy_hit(1,attacker)
	check(not p.bone_shield and p.hp == 10 and attacker.hp == 11,"Pancerz zostawia Całun i oddaje obrażenia.")
	game.tick += 41
	p.hp = 2
	p.mana = 4
	game.receive_enemy_hit(1,attacker)
	check(p.hp == 1 and p.mana == 0,"Filakterium ratuje za dokładnie 4 many.")
	p.mana = 4
	game.receive_enemy_hit(1,attacker)
	check(p.hp == 0 and p.mana == 4,"Drugie śmiertelne trafienie przed odnowieniem zabija.")

func check_migration():
	var original := {"id":"legacy","name":"Ina","model":23}
	Classes.upgrade(original)
	check(Classes.id(original) == "rogue" and original.model == 22,"Łotrzyk w kapturze zachowuje klasę.")
	var disguised := {"model":20,"appearance":23}
	Classes.upgrade(disguised)
	check(disguised.appearance == 22 and disguised.class_id == "mage","Stary kaptur jest tylko wyglądem.")
	var necro := {"model":23,"class_id":"necromancer","appearance":22}
	Classes.upgrade(necro)
	check(necro.model == 23 and Classes.id(necro) == "necromancer","Nowy Nekromanta nie traci klasy przy zmianie wyglądu.")
	game.lives.set_value("legacy","strength",6)
	game.lives.set_value("legacy","gold",100)
	game.lives.set_value("legacy","training_ranks",{"strength":4})
	game.lives.set_value("legacy","owned",["hunting_bow~edge"])
	game.lives.set_value("legacy","melee_weapon","hunting_bow~edge")
	game.add_player(1,original)
	var p: Dictionary = game.players[1]
	check(p.dexterity == 6 and Economy.main_damage(p) == 7 and Economy.training_price(p,"dexterity") == 38,
		"Starszy łuk zachowuje obrażenia, ryt i cenę treningu.")
	game.apply_item(1,"train/dexterity/38")
	game.apply_item(1,"train/dexterity/38")
	check(p.gold == 62 and p.dexterity == 7 and p.strength == 6 and Economy.main_damage(p) == 8,
		"Szkolenie Zręczności nie zmienia Siły. Drugi zakup ze starą ceną odrzucony.")
	game.leave_world(1)
	game.lives.clear()
	check(game.lives.load(game.save_path) == OK,"Ponowne wczytanie starej postaci.")
	game.add_player(1,original)
	p = game.players[1]
	check(p.dexterity == 7 and p.strength == 6 and p.training_ranks.dexterity == 5,
		"Powtórne wczytanie zachowuje samodzielny rozwój obu statystyk.")

func run():
	game = load("res://crypt.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.show_numbers = false
	game.save_path = OS.get_temp_dir().path_join("classes-%s.cfg" % Crypto.new().generate_random_bytes(8).hex_encode())
	await physics_frame
	check_migration()
	check_archer()
	check_daggers()
	check_warriors()
	check_mage()
	check_necromancy()
	game.leave_world(1)
	DirAccess.remove_absolute(game.save_path)
	game.free()
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Sprzęt startowy i efekty walki sześciu klas")
	quit(0 if failures.is_empty() else 1)
