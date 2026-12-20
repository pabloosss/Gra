extends SceneTree

const Enemy := preload("res://trakt_enemy.gd")
const Economy := preload("res://economy.gd")
const WeaponData := preload("res://weapon_data.gd")
const Projectiles := preload("res://projectile_visual.gd")
var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func _initialize(): call_deferred("run")

# Compare burst damage with a common mid-game power budget. Heavy weapons
# still spend more on each hit, and this rate does not include rest or skills.
func burst(item: String) -> float:
	var stats := WeaponData.stats(item)
	return 20.0 * (8 + stats.damage) / stats.ticks

func check_progression():
	for dagger in ["scout_dagger","hooked_dagger","dusk_dagger"]:
		check(WeaponData.scaling(dagger) == "dexterity","Skalowanie sztyletu · "+dagger)
	for thrust in ["duelist_rapier","watch_spear"]:
		check(WeaponData.scaling(thrust) == "strength","Skalowanie broni kłującej · "+thrust)
	for pair in [["war_bow","hunting_bow"],["ember_staff","ash_staff"],
			["rune_sword","guard_sword"],["greatsword","guard_sword"],
			["war_hammer","wood_axe"],["watch_halberd","watch_spear"]]:
		var upgrade := WeaponData.stats(pair[0])
		var basic := WeaponData.stats(pair[1])
		check(upgrade.damage > basic.damage and burst(pair[0]) > burst(pair[1]),
			"Mocniejszy cios i wyższe obrażenia serii · "+pair[0])
		check(upgrade.stamina > basic.stamina or upgrade.mana > basic.mana,
			"Zachowana przewaga tańszej broni w koszcie ataku · "+pair[1])
	check(burst("brass_knuckles") < burst("claw_knuckles") and burst("brass_knuckles") < burst("guard_sword"),
		"Tani kastet oszczędza kondycję kosztem obrażeń serii.")
	for pair in [["round_shield","buckler"],["kite_shield","guard_shield"]]:
		var a := WeaponData.stats(pair[0])
		var b := WeaponData.stats(pair[1])
		check(a.defense == b.defense and a.price == b.price,"Dwa wzory tej samej klasy tarczy · "+pair[0])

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

func check_arsenal(game, p: Dictionary):
	var origin := Vector2(0,-6)
	var enemy := Enemy.new("warden",origin + Vector2.UP * 5.0)
	game.enemies.assign([enemy])
	p.p = origin
	p.spell_power = 7
	p.strength = 3
	p.dexterity = 5
	for item: String in WeaponData.STATS:
		var stats := WeaponData.stats(item)
		if stats.kind == "shield": continue
		p.melee_weapon = item
		p.mana = 12
		p.stamina = 20
		var sequence: int = p.attack_serial
		game.tick += 40
		game.shots.clear()
		enemy.respawn()
		if stats.kind == "melee":
			enemy.pos = origin + Vector2.UP * (stats.reach + 0.08)
			game.attack(1,0.0)
			check(enemy.hp == enemy.max_health(),"Zasięg ciosu " + item)
			game.tick += stats.ticks
			enemy.pos = origin + Vector2.UP * (stats.reach - 0.08)
			game.attack(1,0.0)
			var base: int = p[WeaponData.scaling(item)]
			check(Economy.main_damage(p) == base + stats.damage,"Właściwa cecha broni białej " + item)
			check(enemy.hp == enemy.max_health()-Economy.main_damage(p),"Skuteczny cios na granicy zasięgu " + item)
			check(game.public_players()[1].attack_serial == sequence+2,"Osobny zamach przy powtórzeniu ataku " + item)
			continue
		var bow: bool = stats.kind == "bow"
		if bow: p.stamina = stats.stamina-1
		else: p.mana = stats.mana-1
		game.attack(1,0.0)
		check(game.shots.is_empty(),"Odrzucenie przy braku zasobu " + item)
		p.stamina = 20
		p.mana = 12
		game.attack(1,0.0)
		if game.shots.size() != 1:
			check(false,"Brak pocisku " + item)
			continue
		var shot: Dictionary = game.shots.values()[0]
		check(shot.kind == ("arrow" if bow else "arcane") and shot.weapon == item,"Rodzaj i źródło pocisku " + item)
		var visual := Projectiles.create(shot)
		if bow:
			check(visual.get_child(0).scene_file_path == WeaponData.ARROWS[item] and (-visual.basis.z).is_equal_approx(shot.v.normalized()),"Model i kierunek strzały " + item)
		else:
			check(visual is Sprite3D and visual.texture is GradientTexture2D,"Widoczny pocisk magiczny " + item)
		visual.free()
		check(p.mana == 12-stats.mana and p.stamina == 20-stats.stamina,"Pobranie właściwego zasobu " + item)
		check(shot.damage == (p.dexterity if bow else p.spell_power) + stats.damage,"Właściwy atrybut i premia " + item)
		check(is_equal_approx(shot.remaining,stats.reach) and p.next == game.tick + stats.ticks,"Zasięg i tempo pocisku " + item)
		check(game.public_players()[1].motion == (&"shoot" if bow else &"cast") and game.public_players()[1].weapon_drawn,"Postawa zdalnego gracza " + item)
		game.attack(1,0.0)
		game.launch(1,Vector3.FORWARD)
		check(game.shots.size() == 1 and p.mana == 12-stats.mana and p.stamina == 20-stats.stamina,"Odnowienie obejmuje broń i kulę ognia " + item)
		check(game.public_players()[1].attack_serial == sequence+1,"Brak drugiej animacji podczas odnowienia " + item)
		for frame in 15: game.advance_shots()
		check(enemy.hp == enemy.max_health()-shot.damage and game.shots.is_empty(),"Pocisk trafia dokładnie raz " + item)
		enemy.respawn()
		enemy.pos = origin + Vector2.UP * (stats.reach + 2.0)
		game.tick = p.next
		game.attack(1,0.0)
		for frame in 60: game.advance_shots()
		check(enemy.hp == enemy.max_health() and game.shots.is_empty(),"Pocisk wygasa po przebyciu zasięgu " + item)
	# Exercise horizontal terrain collision using the same physics space as the server.
	var wall := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(3.0,4.0,0.32)
	collider.shape = shape
	wall.add_child(collider)
	game.add_child(wall)
	wall.position = Vector3(origin.x,1.5,origin.y-2.0)
	await physics_frame
	enemy.respawn()
	enemy.pos = origin + Vector2.UP * 5.0
	for item: String in ["hunting_bow","spark_wand"]:
		game.tick += 40
		p.melee_weapon = item
		p.stamina = 20
		p.mana = 12
		game.attack(1,0.0)
		for frame in 12: game.advance_shots()
		check(enemy.hp == enemy.max_health() and game.shots.is_empty(),"Ściana zatrzymała " + item)
	wall.free()
	game.tick += 40
	p.p = Economy.SHOP
	game.attack(1,0.0)
	game.launch(1,Vector3.FORWARD)
	p.p = origin
	p.hp = 0
	game.attack(1,0.0)
	game.launch(1,Vector3.FORWARD)
	check(game.shots.is_empty(),"Po śmierci i w azylu nie można odpalać pocisków.")
	p.hp = p.max_hp
	p.head = ""
	for shield: String in WeaponData.STATS:
		var armor := WeaponData.stats(shield)
		if armor.kind != "shield": continue
		for main: String in ["guard_sword","hunting_bow"]:
			p.melee_weapon = main
			p.offhand = shield
			p.hp = 20
			enemy.pos = origin + Vector2.UP
			enemy.swing_target = 1
			game.resolve_enemy_strike(enemy)
			var compatible: bool = main == "guard_sword"
			var expected := maxi(1,Enemy.DAMAGE.warden - (int(armor.defense) if compatible else 0))
			check(p.hp == 20-expected,"Ochrona tarczy %s z bronią %s" % [shield,main])
			check((game.public_players()[1].offhand == shield) == compatible,"Widok tarczy %s z bronią %s" % [shield,main])

func run():
	check_progression()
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
	await check_arsenal(game,game.players[1])
	game.leave_world(1)
	game.shots.clear()
	check_skeleton_aim(game)
	# Let the final spell impact and shield block finish before removing their audio players.
	await create_timer(1.6).timeout
	game.free()
	DirAccess.remove_absolute(temp_path)
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Zakup, wyposażenie, obrażenia, kondycja, odnowienie, czary i zapis broni. Zasięg całego arsenału, strzały, magia, ściany i tarcze.")
	quit(0 if failures.is_empty() else 1)
