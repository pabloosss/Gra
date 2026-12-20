extends SceneTree

const Economy := preload("res://economy.gd")
const Gear := preload("res://gear.gd")
const L := preload("res://language.gd")
const Bag := preload("res://backpack.gd")
var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func _initialize(): run.call_deferred()

func check_loot():
	for kind in Gear.LOOT_POOLS:
		for i in 100:
			var item := Gear.roll(kind)
			var group := Gear.style(item)
			check(not ("~edge" in item and group == "caster"),"Ryt fizyczny na sprzęcie magicznym " + item)
			check(not ("~cinder" in item and group in ["melee","agility"]),"Ryt magiczny na sprzęcie fizycznym " + item)
			check(Gear.rune_count(item) >= 1 and item in Economy.training_items,"Wariant niedostępny w skrzyni " + item)
	check(Gear.fits_style("iron_ring~edge","agility") and Gear.fits_style("power","melee"),"Wspólne premie fizyczne.")
	check(Gear.fits_style("bellheart","caster") and Gear.fits_style("bellheart","melee"),"Uniwersalna relikwia.")
	check(not Gear.fits_style("ash_staff","agility") and Gear.style("hooked_dagger~edge") == "agility","Styl zależy od skalowania.")
	for id in ["arcanist_robe","weave_legs"]:
		check(Gear.texture(id) != null and Gear.ui_texture(id+"~cinder") != null,"Ikona " + id)
		check(id in Economy.STORE_ITEMS and Gear.style(id) == "caster","Katalog " + id)
	L.apply("en")
	check(Gear.style_label("weave_legs") == "Magic" and "Weave Leggings" in Economy.item_tip("arcanist_robe"),"English pair description")
	L.apply("pl")

func check_sets(p: Dictionary):
	p.p = Economy.SHOP
	p.gold = 120
	p.melee_weapon = "ash_staff"
	var power := Economy.spell_damage(p)
	check(Economy.trade(p,"buy_equip/arcanist_robe",false),"Zakup szaty.")
	check(Economy.defense(p) == 1 and Economy.spell_damage(p) == power and Economy.active_set(p) == "","Sama szata daje obronę.")
	var before := p.duplicate(true)
	var tip := Economy.compare_tip(p,"weave_legs")
	check("Zestaw 2/2" in tip and "Mana co 3 s +1 → +2" in tip and "Kula ognia %d → %d" % [power,power+1] in tip and p == before,"Podgląd kompletu bez zakupu.")
	check(Economy.trade(p,"buy_equip/weave_legs",false) and p.gold == 76,"Zakup nogawic.")
	check(Economy.spell_damage(p) == power+1 and Economy.main_damage(p) == power+1 and Economy.mana_regen(p) == 2,"Pełny zestaw zaklinacza.")
	p.ring = "well_ring"
	check(Economy.mana_regen(p) == 3,"Pierścień i splot wzmacniają regenerację.")
	p.ring = ""
	check(Bag.transfer(p,"legs","bag0","weave_legs",""),"Zdjęcie nogawic.")
	check(Economy.spell_damage(p) == power and Economy.mana_regen(p) == 1,"Zdjęcie jednego elementu wyłącza premię.")
	p.armor = "leather_armor~herb"
	p.legs = "runner_legs~edge"
	for weapon in ["scout_dagger","hooked_dagger","hunting_bow","war_bow","march_sword"]:
		p.melee_weapon = weapon
		var strength := Gear.WeaponData.scaling(weapon) == "strength"
		var expected := int(p.strength if strength else p.dexterity+1) + 1 + int(Gear.WeaponData.stats(weapon).damage)
		check(Economy.main_damage(p) == expected,"Skóra, ryt i broń " + weapon)

func check_swing(game, p: Dictionary):
	p.head = "helm~herb"
	p.legs = ""
	p.armor = ""
	p.melee_weapon = "guard_sword"
	check("Koszt 3 → 2 kondycji" in Economy.compare_tip(p,"iron_armor"),"Podgląd kosztu zamachu.")
	p.armor = "iron_armor~edge"
	check(Economy.weapon_stats("scout_dagger",p).stamina == 2 and Economy.weapon_stats("war_bow",p).stamina == 4,"Zręczność nie korzysta z premii żelaza.")
	check(Economy.weapon_stats("brass_knuckles",p).stamina == 1 and Economy.weapon_stats("ash_staff",p).mana == 2,"Minimalny koszt i magia.")
	p.stamina = 2
	p.p = Vector2(0,-6)
	game.tick = 100
	var serial: int = p.attack_serial
	game.hud.set_weapon(0,false,true,p.melee_weapon,p.stamina,p.mana,p)
	game.attack(1,0.0)
	check(game.hud.weapon_cost == 2 and p.attack_serial == serial+1 and p.stamina == 0,"Serwer i pasek stosują koszt kompletu.")
	p.head = ""
	p.stamina = 2
	game.tick += 40
	game.attack(1,0.0)
	check(p.attack_serial == serial+1 and p.stamina == 2 and Gear.WeaponData.stats(p.melee_weapon).stamina == 3,"Po zdjęciu hełmu wraca zwykły koszt.")

func run():
	check_loot()
	var game = load("res://crypt.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.town.set_process(false)
	game.save_path = OS.get_temp_dir().path_join("sets-%s.cfg" % Crypto.new().generate_random_bytes(8).hex_encode())
	game.add_player(1,{"id":"sets","name":"Próba","model":20})
	check_sets(game.players[1])
	check_swing(game,game.players[1])
	await create_timer(0.6).timeout
	if FileAccess.file_exists(game.save_path): DirAccess.remove_absolute(game.save_path)
	game.free()
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Zestawy, ryty, premie, podgląd i koszt ataku na serwerze")
	quit(int(not failures.is_empty()))
