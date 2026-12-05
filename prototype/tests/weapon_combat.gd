extends SceneTree

const Enemy := preload("res://trakt_enemy.gd")
const Economy := preload("res://economy.gd")
const WeaponData := preload("res://weapon_data.gd")
var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func _initialize(): call_deferred("run")

func check_skeleton_aim(game):
	for kind: String in ["skeleton","warden"]:
		var foe := Enemy.new(kind,Vector2(0,-8))
		game.enemies.assign([foe])
		var height: float = game.SkeletonFoe.body_height(kind == "warden")
		for aim_y: float in [1.25,height-0.12,height+0.12]:
			var hp := foe.hp
			game.shots[1] = {"p":Vector3(0,aim_y,-7.6),"v":Vector3.FORWARD*13.0,"damage":1,"owner":1}
			game.advance_shots()
			check(foe.hp == hp - int(aim_y < height),"Kula na wysokości %.2f m a sylwetka %s." % [aim_y,kind])

func run():
	var game = load("res://crypt.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.town.set_process(false)
	await physics_frame
	var temp_path := OS.get_temp_dir().path_join("bron-%s.cfg" % Crypto.new().generate_random_bytes(8).hex_encode())
	game.save_path = temp_path
	var hero := {"id":"bron","name":"Próba","model":18}
	game.add_player(1,hero)
	var p: Dictionary = game.players[1]
	var origin := Vector2(0,-6)
	var enemy := Enemy.new("warden",origin+Vector2.UP)
	game.enemies.append(enemy)
	p.gold = 80
	game.tick = 100
	for item: String in ["","guard_sword","raider_axe","iron_mace"]:
		var stats := WeaponData.stats(item)
		if not item.is_empty():
			p.p = Economy.SHOP
			game.apply_item(1,"buy/"+item)
			var slot: Variant = p.bag.find_key(item)
			check(slot != null,"Zakup broni "+item)
			if slot == null: continue
			game.apply_item(1,"move/%s/melee_weapon/%s/%s" % [slot,item,p.melee_weapon])
		var previous_hp := enemy.hp
		p.p = origin
		p.stamina = stats.stamina-1
		game.attack(1,0)
		check(enemy.hp == previous_hp,"Zbyt mało kondycji na "+item)
		p.stamina = 20
		game.attack(1,0)
		check(previous_hp - enemy.hp == 2 + stats.damage,"Rzeczywiste obrażenia "+item)
		check(p.stamina == 20 - stats.stamina and p.next == game.tick + stats.ticks,"Koszt i tempo ataku "+item)
		game.tick = p.next-1
		game.attack(1,0)
		check(p.stamina == 20 - stats.stamina,"Kolejny cios przed końcem odnowienia "+item)
		game.tick += 1
		check(game.public_players()[1].melee_weapon == item and game.public_players()[1].weapon_drawn,"Wyposażenie przekazane innym graczom "+item)
	check(p.gold == 14,"Pełny koszt trzech zakupów")
	p.p = Economy.SHOP
	check(not game.public_players()[1].weapon_drawn,"Broń schowana u kupca")
	p.p = origin
	var mana_before: int = p.mana
	game.launch(1,Vector3.FORWARD)
	check(game.shots.size() == 1 and p.mana == mana_before - Economy.CAST_COST,"Czar zużywa manę przy wyposażonej broni")
	check(game.shots.values()[0].damage == Economy.spell_damage(p),"Obrażenia zaklęcia nie zależą od buzdyganu")
	check(not game.public_players()[1].weapon_drawn,"Rzucenie czaru chowa broń")
	game.leave_world(1)
	game.lives.clear()
	game.lives.load(temp_path)
	game.add_player(1,hero)
	check(game.players[1].melee_weapon == "iron_mace","Ostatnia wyposażona broń zapisana na postaci")
	game.leave_world(1)
	game.shots.clear()
	check_skeleton_aim(game)
	game.free()
	DirAccess.remove_absolute(temp_path)
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Zakup, wyposażenie, obrażenia, kondycja, odnowienie, czary i zapis broni")
	quit(0 if failures.is_empty() else 1)
