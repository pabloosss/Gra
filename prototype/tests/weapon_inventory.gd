extends SceneTree

const Economy := preload("res://economy.gd")
const Bag := preload("res://backpack.gd")
const Gear := preload("res://gear.gd")
const WeaponData := preload("res://weapon_data.gd")
var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func _initialize(): call_deferred("run")

func run():
	var game = load("res://crypt.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.save_path = OS.get_temp_dir().path_join("weapon-shop-%s.cfg" % Crypto.new().generate_random_bytes(8).hex_encode())
	var hero := {"id":"old_equipment","name":"Mira","cloak":5}
	game.lives.set_value(hero.id,"gold",100)
	game.lives.set_value(hero.id,"owned",["helm"])
	game.lives.set_value(hero.id,"head","helm")
	game.add_player(1,hero)
	var p: Dictionary = game.players[1]
	var damage := Economy.sword_damage(p)
	check(p.melee_weapon == "" and p.head == "helm","Starszy zapis ma miecz podstawowy i dotychczasową zbroję.")
	game.apply_item(1,"buy/guard_sword")
	check(p.gold == 100,"Zakup wymaga obecności u kupca.")
	p.p = Economy.SHOP
	for weapon: String in ["guard_sword","raider_axe","iron_mace"]:
		var gold_before: int = p.gold
		game.apply_item(1,"buy/"+weapon)
		game.apply_item(1,"buy/"+weapon)
		check(gold_before-p.gold == WeaponData.stats(weapon).price and p.owned.count(weapon) == 1,"Cena i własność "+weapon)
		check(Gear.texture(weapon) != null,"Ikona dla "+weapon)
		check("kondycj" in Economy.compare_tip(p,weapon),"Porównanie uwzględnia koszt ciosu.")
		var key: String = p.bag.find_key(weapon)
		game.apply_item(1,"move/%s/head/%s/helm" % [key,weapon])
		check(p.head == "helm","Broń nie zastępuje hełmu.")
		var request := "move/%s/melee_weapon/%s/%s" % [key,weapon,p.melee_weapon]
		game.apply_item(1,request)
		game.apply_item(1,request)
		check(p.melee_weapon == weapon and not weapon in p.bag.values(),"Założona broń pozostaje w jednym miejscu.")
		check(Economy.sword_damage(p) == damage+int(WeaponData.stats(weapon).damage),"Założona broń modyfikuje prawdziwe obrażenia.")
	game.leave_world(1)
	game.lives.clear()
	game.lives.load(game.save_path)
	game.add_player(1,hero)
	p = game.players[1]
	check(p.melee_weapon == "iron_mace" and p.head == "helm" and p.gold == 34,"Postać odzyskuje zakup, założoną broń i złoto po wczytaniu pliku.")
	p.p = Economy.SHOP
	game.apply_item(1,"sell/melee_weapon/iron_mace")
	check(p.melee_weapon == "iron_mace" and p.gold == 34,"Sprzedaż wymaga zdjęcia broni.")
	var free := Bag.first_free(p.bag)
	game.apply_item(1,"move/melee_weapon/%s/iron_mace/" % free)
	check(p.melee_weapon.is_empty() and Economy.sword_damage(p) == damage,"Zdjęcie broni przywraca podstawowy miecz.")
	game.apply_item(1,"sell/%s/iron_mace" % free)
	game.apply_item(1,"sell/%s/iron_mace" % free)
	check(not "iron_mace" in p.owned and p.gold == 34+Economy.sell_price("iron_mace"),"Jedna sprzedaż zwraca jedną wypłatę.")
	p.p = Economy.CHEST
	game.apply_item(1,"take/iron_mace")
	check(not "iron_mace" in p.owned,"Zwykły serwer ignoruje wydawanie ze skrzyni.")
	game.training_server = true
	game.apply_item(1,"take/iron_mace")
	check("iron_mace" in p.owned and "iron_mace" in p.chest_claimed,"Skrzynia treningowa zawiera także broń.")
	game.apply_item(1,"take/iron_sample")
	p.p = Economy.SHOP
	var before_ore: int = p.gold
	var ore_key: String = str(p.bag.find_key("iron_sample"))
	check(Bag.is_bag(ore_key) and Gear.slot("iron_sample").is_empty(),"Próbka rudy trafia do plecaka jako towar.")
	game.apply_item(1,"sell/%s/iron_sample" % ore_key)
	game.apply_item(1,"sell/%s/iron_sample" % ore_key)
	game.apply_item(1,"buy/iron_sample")
	check(not "iron_sample" in p.owned and p.gold == before_ore+4,"Dobromir skupuje rudę za cztery złota i nie ma jej na sprzedaż.")
	game.leave_world(1)
	DirAccess.remove_absolute(game.save_path)
	for problem in failures: printerr(problem)
	if failures.is_empty(): print("OK · Trzy bronie: kupno, slot, zapis, sprzedaż i skrzynia treningowa")
	quit(0 if failures.is_empty() else 1)
