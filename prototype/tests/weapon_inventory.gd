extends SceneTree

const Economy := preload("res://economy.gd")
const Bag := preload("res://backpack.gd")
const Gear := preload("res://gear.gd")
const WeaponData := preload("res://weapon_data.gd")
var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func _initialize(): call_deferred("run")

func check_offhand(game):
	var hero := {"id":"march_equipment","name":"Ina","cloak":2}
	game.lives.set_value(hero.id,"gold",500)
	game.lives.set_value(hero.id,"owned",["helm","guard_sword","guard_shield~cinder","greatsword","spark_wand"])
	game.lives.set_value(hero.id,"head","helm")
	game.lives.set_value(hero.id,"melee_weapon","guard_sword")
	game.add_player(1,hero)
	var p: Dictionary = game.players[1]
	p.p = Economy.SHOP
	var shield_key: String = p.bag.find_key("guard_shield~cinder")
	game.apply_item(1,"move/%s/offhand/guard_shield~cinder/" % shield_key)
	check(p.melee_weapon == "guard_sword" and p.offhand == "guard_shield~cinder" and Economy.defense(p) == 3,"Nowa tarcza współpracuje ze starym mieczem i hełmem.")
	var old_bag: Dictionary = p.bag.duplicate()
	for i in Bag.SIZE:
		if not p.bag.has(Bag.bag_key(i)): p.bag[Bag.bag_key(i)] = "helm"
	var heavy_key: String = p.bag.find_key("greatsword")
	var request := "move/%s/melee_weapon/greatsword/guard_sword" % heavy_key
	game.apply_item(1,request)
	check(p.offhand == "guard_shield~cinder" and p.melee_weapon == "guard_sword" and p.bag[heavy_key] == "greatsword","Pełny plecak odrzuca całą zamianę bez naruszania wyposażenia.")
	p.bag = old_bag
	game.apply_item(1,request)
	game.apply_item(1,request)
	check(p.melee_weapon == "greatsword" and p.offhand == "" and p.bag.values().count("guard_shield~cinder") == 1 and p.bag[heavy_key] == "guard_sword","Broń oburęczna odkłada dokładnie jedną tarczę i poprzedni miecz.")
	check(Economy.defense(p) == 1 and Economy.spell_damage(p) == p.spell_power,"Premie tarczy znikają po jej zdjęciu.")
	shield_key = p.bag.find_key("guard_shield~cinder")
	game.apply_item(1,"move/%s/offhand/guard_shield~cinder/" % shield_key)
	check(p.melee_weapon == "" and "greatsword" in p.bag.values(),"Założenie tarczy odkłada broń dwuręczną i przywraca startowy miecz.")
	var wand_key: String = p.bag.find_key("spark_wand")
	game.apply_item(1,"move/%s/melee_weapon/spark_wand/" % wand_key)
	check(Economy.main_damage(p) == p.spell_power + 1 + WeaponData.stats("spark_wand").damage,"Różdżka korzysta z magii i rytu na tarczy.")
	game.leave_world(1)
	game.lives.clear()
	game.lives.load(game.save_path)
	game.add_player(1,hero)
	p = game.players[1]
	check(p.melee_weapon == "spark_wand" and p.offhand == "guard_shield~cinder" and p.head == "helm","Prawa i lewa dłoń, hełm i ryt przeżywają ponowne logowanie.")
	var saved: Dictionary = p.duplicate(true)
	saved.melee_weapon = "greatsword"
	for i in Bag.SIZE:
		var unique := "old_%d" % i
		saved.owned.append(unique)
		saved.bag[Bag.bag_key(i)] = unique
	Bag.restore(saved,saved.bag)
	check(saved.offhand == "" and "guard_shield~cinder" in saved.vault and not saved.bag.has(""),"Przy wczytywaniu niezgodnego zapisu pełny plecak oddaje tarczę do schowka.")
	game.leave_world(1)

func check_catalog():
	var basket := {"p":Economy.SHOP,"gold":500,"hp":5,"bag":{},"owned":[],"chest_claimed":[],"potions":0}
	for id: String in WeaponData.STATS:
		check(Gear.texture(id) != null,"Ikona modelu "+id)
		if id == "":
			check(not Economy.STORE_ITEMS.has("") and not Economy.training_items.has(""),"Startowy miecz można odzyskać bez kupowania duplikatu.")
			continue
		var data := WeaponData.stats(id)
		if id in Gear.SIGNATURES.values():
			check(Economy.item_status(basket,id,false) == "Brak w ofercie","Brak wyceny sklepowej · "+id)
			check(id not in Economy.STORE_ITEMS and Economy.training_items.count(id) == 1,"Legenda tylko w skrzyni treningowej · "+id)
			check(not Economy.trade(basket,"buy/"+id,false) and not Economy.trade(basket,"buy_equip/"+id,false),"Kupiec nie sprzedaje legend · "+id)
			basket.p = Economy.CHEST
			check(not Economy.trade(basket,"take/"+id,false) and Economy.trade(basket,"take/"+id,true),"Trening odizolowany od świata · "+id)
			basket.p = Economy.SHOP
			check(Economy.trade(basket,"sell/bag0/"+id,false) and basket.gold == 525,"Sprzedaż legendy · "+id)
			basket.gold = 500
			continue
		check(Economy.STORE_ITEMS.count(id) == 1 and Economy.training_items.count(id) == 1,"Jeden egzemplarz w każdym katalogu: "+id)
		check(Gear.title(id) == data.name and Gear.slot(id) == ("offhand" if data.kind == "shield" else "melee_weapon"),"Nazwa i slot "+id)
		basket.p = Economy.SHOP
		var gold_before: int = basket.gold
		check(Economy.trade(basket,"buy/"+id,false) and basket.gold == gold_before - data.price,"Cena zakupu "+id)
		check(Economy.trade(basket,"sell/bag0/"+id,false),"Odkup sprzętu "+id)
		basket.p = Economy.CHEST
		check(Economy.trade(basket,"take/"+id,true) and not Economy.trade(basket,"take/"+id,true),"Tylko jeden egzemplarz w skrzyni "+id)
		basket.p = Economy.SHOP
		Economy.trade(basket,"sell/bag0/"+id,false)
		basket.gold = 500
	check("niewyczerpane" in Economy.item_tip("hunting_bow") and "many" in Economy.item_tip("ash_staff"),"Łuk i kostur opisują odpowiednie zasoby.")

func check_shop_filters(panel, p: Dictionary):
	panel.inventory(true)
	panel.update_inventory(p)
	var bow: Button = panel.offers.hunting_bow
	var description := bow.get_tooltip()
	check("Zasięg 18.00 m" in description and "Obrażenia" in description
		and bow.get_meta("price_label").get_tooltip() == description
		and bow.get_meta("offer_row").get_tooltip() == description,
		"Ikona, cena i przycisk sklepu pokazują to samo porównanie.")
	var picker: OptionButton = panel.page.find_children("*","OptionButton",true,false).front()
	for i in picker.item_count:
		if picker.get_item_text(i) != "Łuki": continue
		picker.select(i)
		picker.item_selected.emit(i)
		break
	check(panel.offers.hunting_bow.visible and panel.offers.war_bow.visible and not panel.offers.greatsword.visible,"Filtr pokazuje wyłącznie odpowiedni rodzaj uzbrojenia.")
	check(not panel.offers.buckler.get_meta("price_label").visible and panel.offers.hunting_bow.get_meta("offer_row").visible,"Cena, ikona i przycisk pozostają w jednym wierszu po filtrowaniu.")

func check_inspection(game, p: Dictionary):
	var panel = game.panel
	panel.inventory()
	panel.update_inventory(p)
	check("Odstęp 0.45 s" in panel.cells.melee_weapon.get_tooltip()
		and "Obrona 1" in panel.cells.head.get_tooltip(),"Miecz początkowy i założony hełm pokazują statystyki.")
	var camera: Camera3D = game.camera
	camera.position = Vector3(0,20,0)
	var inspector = game.loot_inspector
	inspector.wearer = p
	var loot := Sprite3D.new()
	loot.texture = Gear.texture("helm")
	loot.set_meta("loot_item","helm~edge")
	loot.position = Vector3(0,20,-4)
	game.add_child(loot)
	var drops := {1:loot}
	await physics_frame
	inspector.inspect_world(camera,drops)
	await process_frame
	await process_frame
	check(inspector.visible and inspector.size.y < root.get_visible_rect().size.y,
		"Podpowiedź wskazanego łupu mieści się na ekranie.")
	var wall := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	collider.shape = BoxShape3D.new()
	wall.add_child(collider)
	wall.position = Vector3(0,20,-2)
	game.add_child(wall)
	await physics_frame
	inspector.inspect_world(camera,drops)
	check(not inspector.visible,"Nie można oglądać łupu przez ściany.")
	wall.queue_free()
	loot.queue_free()
	panel.home()

func check_weapon_swaps(hand):
	hand.set_weapon("guard_sword","guard_shield")
	var sword: Node3D = hand.equipped_mesh
	var shield: Node3D = hand.shield_mesh
	hand.prepare_weapon("war_bow~edge")
	hand.prepare_weapon("war_bow")
	var bow: Node3D = hand.prepared.war_bow
	check(hand.equipped_mesh == sword and not bow.is_visible_in_tree() and not bow.can_process(),
		"Przygotowany łuk pozostaje nieaktywny i nie zastępuje miecza.")
	hand.set_weapon("war_bow")
	hand.pose(0.5)
	var arrow: Node3D = bow.get_meta("bow_arrow")
	check(not arrow.visible and not shield.can_process(),"Po strzale strzała znika, a tarcza pozostaje odłożona.")
	hand.set_weapon("guard_sword~edge","guard_shield~cinder")
	check(hand.right.get_node("HeldWeapon") == sword and hand.left.get_node("Offhand") == shield,
		"Ponowne założenie broni z rytem przywraca te same modele w obu rękach.")
	hand.set_weapon("war_bow")
	check(hand.left.get_node("HeldWeapon") == bow and arrow.visible,
		"Ponownie założony łuk ma gotową strzałę.")

func check_weapon_colors(hand):
	for id: String in WeaponData.STATS:
		var model: Node3D
		if WeaponData.stats(id).kind == "shield":
			hand.set_weapon("",id)
			model = hand.shield_mesh
		else:
			hand.set_weapon(id)
			model = hand.starter if id.is_empty() else hand.equipped_mesh
		for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
			for surface in mesh.mesh.get_surface_count():
				var finish := mesh.get_active_material(surface) as StandardMaterial3D
				check(finish != null and finish.albedo_texture != null,"Brak palety na modelu: "+model.scene_file_path)
				if finish != null and finish.emission_enabled and finish.emission_operator == BaseMaterial3D.EMISSION_OP_ADD:
					check(finish.emission.get_luminance() < 0.01,"Biała emisja rozjaśnia wzór materiału: "+model.scene_file_path)

func run():
	check_catalog()
	var game = load("res://crypt.tscn").instantiate()
	root.add_child(game)
	check_weapon_swaps(game.sword)
	check_weapon_colors(game.sword)
	game.set_physics_process(false)
	game.save_path = OS.get_temp_dir().path_join("weapon-shop-%s.cfg" % Crypto.new().generate_random_bytes(8).hex_encode())
	var hero := {"id":"old_equipment","name":"Mira","cloak":5}
	game.lives.set_value(hero.id,"gold",100)
	game.lives.set_value(hero.id,"owned",["helm"])
	game.lives.set_value(hero.id,"head","helm")
	game.add_player(1,hero)
	var p: Dictionary = game.players[1]
	check_shop_filters(game.panel,p)
	await check_inspection(game,p)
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
	check_offhand(game)
	DirAccess.remove_absolute(game.save_path)
	for problem in failures: printerr(problem)
	if failures.is_empty(): print("OK · Katalog broni i tarcz, obie dłonie, zamiany, stary zapis i skrzynia treningowa")
	quit(0 if failures.is_empty() else 1)
