extends SceneTree

const Economy := preload("res://economy.gd")
const Gear := preload("res://gear.gd")
const Enemy := preload("res://trakt_enemy.gd")
const Quests := preload("res://quests.gd")
var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func _initialize(): call_deferred("run")

func run():
	var game = load("res://crypt.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.save_path = OS.get_temp_dir().path_join("economy-test-%s.cfg" % Crypto.new().generate_random_bytes(8).hex_encode())
	var entry := {"id":"legacy","name":"Próba","model":0}
	var old := {"gold":50,"xp":24,"strength":4,"max_hp":11,"max_mana":14,"quests":{"Zielarka":2}}
	for key in old: game.lives.set_value(entry.id,key,old[key])
	game.add_player(1,entry)
	var p: Dictionary = game.players[1]
	check(p.training_ranks == {"strength":2,"dexterity":2,"spell_power":0,"max_hp":2,"max_mana":2},
		"Cennik starej postaci wyłącza awanse i nagrodę Ruty.")
	check(p.max_stamina == 20 and p.stamina == 20 and Economy.training_price(p,"max_stamina") == 10,
		"Stare postacie zaczynają z pełną kondycją i podstawową ceną treningu.")
	game.apply_item(1,"train/strength/22")
	game.apply_item(1,"train/strength/22")
	game.apply_item(1,"buy/strength")
	check(p.strength == 5 and p.gold == 28 and Economy.training_price(p,"strength") == 32,
		"Powtórne polecenie ze starą ceną niczego nie kupuje.")
	game.apply_item(1,"train/strength/32")
	check(p.gold == 28,"Nie można kupować szkolenia na kredyt.")
	game.apply_item(1,"train/spell_power/10")
	check(p.spell_power == 3 and p.gold == 18,"Koszty różnych statystyk rosną osobno.")
	p.stamina = 7.5
	p.gold += 10
	game.apply_item(1,"train/max_stamina/10")
	game.apply_item(1,"train/max_stamina/10")
	check(p.stamina == 9.5 and p.max_stamina == 22 and p.gold == 18 and Economy.training_price(p,"max_stamina") == 16,
		"Trening podnosi aktualną i maksymalną kondycję raz, bez darmowego odpoczynku.")
	p.stamina = 20.0
	Economy.restore_stamina(p,0.22)
	check(is_equal_approx(p.stamina,20.22),"Odnowa przekracza dawny limit.")
	Economy.restore_stamina(p,5)
	check(p.stamina == 22,"Zwrot kondycji nie przekracza wytrenowanego limitu.")
	p.stamina = 0.0
	game.leave_world(1)
	game.lives.clear()
	check(game.lives.load(game.save_path) == OK,"Odczyt zapisu ekonomii.")
	game.add_player(1,entry)
	p = game.players[1]
	check(p.training_ranks.strength == 3 and p.training_ranks.spell_power == 1 and p.gold == 18,
		"Zakupione rangi i złoto są trwałe.")
	check(p.max_stamina == 22 and p.stamina == 22 and p.training_ranks.max_stamina == 1,
		"Po wczytaniu postać ma pełną kondycję wraz z premią z treningu.")
	game.panel.in_session = true
	game.send_view(1,game.public_players(),[])
	check(game.hud.vitals.amounts[2] == "22 / 22","Do klienta trafia faktyczny limit kondycji.")
	p.hp = 0
	p.stamina = 0.0
	game.new_life(1)
	check(p.stamina == 22,"Odrodzenie przywraca pełną wytrenowaną kondycję.")
	p.p = Economy.SHOP
	for request in ["buy/potion","buy/potion","buy/helm"]:
		game.apply_item(1,request)
	check(p.gold == 2 and p.potions == 2 and p.owned.has("helm"),"Mikstury tworzą stos; sklep pobiera ceny z oferty.")
	var key: String = p.bag.find_key("helm")
	game.apply_item(1,"sell/%s/helm" % key)
	game.apply_item(1,"sell/%s/helm" % key)
	check(p.gold == 2 + Economy.sell_price("helm"),"Zużyta oferta sprzedaży nie wypłaca dwa razy.")
	for item in Economy.STORE_ITEMS:
		check(Economy.sell_price(item) < Economy.PRICES[item],"Odkup poniżej ceny sklepowej: "+item)
	check(Economy.sell_price("helm~edge~herb") > Economy.sell_price("helm~edge"),"Dwa ryty zwiększają skup.")
	var reward: int = Quests.JOBS.Kupiec.gold
	for a in Enemy.COINS.rat:
		for b in Enemy.COINS.rat:
			var budget: int = reward + a + b
			check(budget >= Economy.PRICES.helm and budget >= Economy.PRICES.pants + Economy.PRICES.potion,
				"Pierwszy obchód młyna pokrywa koszt wyposażenia.")
	p.gold = 500
	p.expedition.clears = 1
	game.panel.inventory(true,false,false,false,true)
	game.panel.update_inventory(p)
	check(game.panel.offers.size() == 3 and game.panel.offers.seam_signet.disabled
		and "Wymaga głębi 1" == game.panel.offers.seam_signet.text
		and "Miecz" in game.panel.offers.seam_signet.tooltip_text,"Kupiec pokazuje wymagania i porównanie obrażeń.")
	game.apply_item(1,"buy/seam_signet")
	check(p.gold == 500 and not p.owned.has("seam_signet"),"Zlecenie fabularne nie odblokowuje mistrzowskiego towaru.")
	p.expedition.clears = 2
	game.panel.update_inventory(p)
	check(not game.panel.offers.slag_ring.disabled and game.panel.offers.miners_knot.disabled,
		"Wypłata odblokowuje wyłącznie towary zdobytej głębi.")
	p.p = Economy.SHOP + Vector2(4,0)
	game.apply_item(1,"buy/seam_signet")
	check(p.gold == 500,"Zamówienie wymaga podejścia do kupca.")
	p.p = Economy.SHOP
	game.apply_item(1,"buy/seam_signet")
	game.apply_item(1,"buy/seam_signet")
	check(p.gold == 380 and p.owned.count("seam_signet") == 1,"Cena i blokada ponownego zakupu.")
	var plain_sword := Economy.sword_damage(p)
	var plain_spell := Economy.spell_damage(p)
	var plain_heal := Economy.potion_heal(p)
	var source: String = p.bag.find_key("seam_signet")
	game.apply_item(1,"move/%s/ring/seam_signet/" % source)
	check(Economy.sword_damage(p) == plain_sword+4 and Economy.potion_heal(p) == plain_heal+1,
		"Mistrzowski sygnet działa w założonym slocie.")
	game.apply_item(1,"buy/slag_ring")
	source = p.bag.find_key("slag_ring")
	game.apply_item(1,"move/%s/ring/slag_ring/seam_signet" % source)
	check(Economy.spell_damage(p) == plain_spell+4 and Economy.sword_damage(p) == plain_sword,
		"Zamiana pierścienia przenosi premię z miecza na ogień.")
	game.apply_item(1,"buy/miners_knot")
	check(not p.owned.has("miners_knot"),"Trzecia głębia ma oddzielny próg.")
	p.expedition.clears = 4
	game.apply_item(1,"buy/miners_knot")
	source = p.bag.find_key("miners_knot")
	game.apply_item(1,"move/%s/charm/miners_knot/" % source)
	check(p.gold == 70 and Economy.spell_damage(p) == plain_spell+6 and Economy.sword_damage(p) == plain_sword+2
		and Economy.potion_heal(p) == plain_heal+3,"Cena i premie Węzła Głębi.")
	for product in Gear.MASTERWORKS:
		check(product in Economy.training_items and Gear.texture(product) != null,"Ikona i skrzynia: "+product)
	game.leave_world(1)
	game.lives.clear()
	check(game.lives.load(game.save_path) == OK,"Odczyt zapisu po zakupie zamówień.")
	game.add_player(1,entry)
	p = game.players[1]
	check(p.charm == "miners_knot" and p.ring == "slag_ring" and p.gold == 70
		and Economy.veteran_clears(p) == 3,"Ponowne wejście zachowuje zakupy i odblokowane zamówienia.")
	p.expedition.clears = 0
	p.p = Economy.CHEST
	p.bag.clear()
	p.owned.clear()
	check(not Economy.trade(p,"take/slag_ring",false) and Economy.trade(p,"take/slag_ring",true),
		"Wolny dostęp do zamówień w oddzielnym treningu.")
	DirAccess.remove_absolute(game.save_path)
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Ceny, szkolenie, pierwszy obchód młyna, mistrzowskie zamówienia i zapisy")
	quit(0 if failures.is_empty() else 1)
