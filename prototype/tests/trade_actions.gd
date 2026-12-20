extends SceneTree

const Economy := preload("res://economy.gd")
const Bag := preload("res://backpack.gd")
var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func _initialize(): run.call_deferred()

func reject(p: Dictionary, request: String):
	var before := p.duplicate(true)
	check(not Economy.trade(p,request,false) and p == before,"Odrzucenie bez zmian · "+request)

func check_purchase():
	var p := {"p":Economy.SHOP,"gold":500,"hp":5,"bag":{},"owned":[],"potions":0,"expedition":{"clears":0}}
	for key in ["","potion","portal_scroll","bellheart","helm~edge","strength","unknown","helm/0","miners_knot"]:
		reject(p,"buy_equip/"+key)
	p.p += Vector2.RIGHT*(Economy.REACH+0.1)
	reject(p,"buy_equip/helm")
	p.p = Economy.SHOP
	p.gold = 9
	reject(p,"buy_equip/helm")
	p.gold = 500
	p.hp = 0
	reject(p,"buy_equip/helm")
	p.hp = 5
	p.expedition.clears = 4
	check(Economy.trade(p,"buy_equip/miners_knot",false) and p.charm == "miners_knot"
		and p.gold == 500-Economy.PRICES.miners_knot,"Odblokowane zamówienie mistrzowskie trafia na postać.")
	reject(p,"buy_equip/miners_knot")

	# Only the displaced items take up space, including both hands.
	p.melee_weapon = "guard_sword"
	p.offhand = "guard_shield~cinder"
	p.owned.append_array([p.melee_weapon,p.offhand])
	for id in Economy.STORE_ITEMS:
		if id in Bag.STACKS or id in ["helm","war_bow","buckler"] or id in p.owned: continue
		p.bag[Bag.first_free(p.bag)] = id
		p.owned.append(id)
		if p.bag.size() == Bag.SIZE: break
	var before := p.duplicate(true)
	check(Economy.equip_status(p,"helm").is_empty() and p == before,"Podgląd zakupu nie zmienia postaci.")
	reject(p,"buy/helm")
	check(Economy.trade(p,"buy_equip/helm",false) and p.head == "helm" and p.bag == before.bag,
		"Pełny plecak nie blokuje zakupu na wolne miejsce na postaci.")
	check(Economy.trade(p,"sell/bag3/"+p.bag.bag3,false),"Zwolnienie pierwszego miejsca.")
	check(not Economy.equip_status(p,"war_bow").is_empty(),"Brak miejsca na miecz i tarczę w podglądzie.")
	reject(p,"buy_equip/war_bow")
	check(Economy.trade(p,"sell/bag6/"+p.bag.bag6,false),"Zwolnienie drugiego miejsca.")
	var gold: int = p.gold
	check(Economy.trade(p,"buy_equip/war_bow",false) and p.melee_weapon == "war_bow" and p.offhand == ""
		and p.bag.bag3 == "guard_sword" and p.bag.bag6 == "guard_shield~cinder"
		and p.gold == gold-Economy.PRICES.war_bow and p.owned.count("war_bow") == 1,
		"Jedna płatność, łuk na postaci i cały dotychczasowy sprzęt w plecaku.")
	reject(p,"buy_equip/war_bow")
	reject(p,"buy_equip/buckler")
	check(Economy.trade(p,"sell/bag3/guard_sword",false) and Economy.trade(p,"buy_equip/buckler",false)
		and p.bag.bag3 == "war_bow" and p.melee_weapon == "" and p.offhand == "buckler",
		"Zakup tarczy do łuku przywraca broń podstawową.")

func check_scrolls():
	var p := {"p":Economy.SHOP,"gold":80,"hp":5,"bag":{"bag15":"potion"},"owned":[],"potions":2,"vault":[]}
	for item in Economy.STORE_ITEMS:
		if p.bag.size() == Bag.SIZE: break
		if item in Bag.STACKS: continue
		p.bag[Bag.first_free(p.bag)] = item
		p.owned.append(item)
	var old: Dictionary = p.bag.duplicate()
	Bag.restore(p,old)
	check(p.bag == old and p.vault.is_empty(),"Pełny plecak ze starego zapisu nie traci przedmiotów.")
	reject(p,"buy/portal_scroll")
	var spare: String = p.bag.bag1
	p.bag.erase("bag1")
	p.owned.erase(spare)
	for count in [1,2]:
		check(Economy.trade(p,"buy/portal_scroll",false) and p.scrolls == count and p.potions == 2
			and p.bag.size() == Bag.SIZE and p.bag.bag1 == "portal_scroll" and p.gold == 80-count*5,
			"Zwoje tworzą osobny stos, także przy pełnym plecaku.")
	check(not Bag.store_or_take(p,"bag1","portal_scroll"),"Kufra nie można użyć do rozdzielenia zwojów.")
	p.owned.append(spare)
	Bag.restore(p,old)
	check(p.bag.bag15 == "potion" and p.bag.values().count("portal_scroll") == 1 and p.vault.size() == 1
		and p.vault[0] not in Bag.STACKS,"Odzyskanie obu stosów po niezgodnym zapisie.")
	var key: String = p.bag.find_key("portal_scroll")
	check(Economy.trade(p,"sell/"+key+"/portal_scroll",false) and p.scrolls == 1 and p.bag.has(key),
		"Sprzedaż jednego zwoju pozostawia drugi w tym samym polu.")
	check(Bag.consume(p,"portal_scroll") and not Bag.consume(p,"portal_scroll") and not p.bag.has(key)
		and p.scrolls == 0 and p.potions == 2,"Zużycie ostatniego zwoju zwalnia tylko jego pole.")
	reject(p,"sell/"+key+"/portal_scroll")

func check_save():
	var game = load("res://crypt.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var path := OS.get_temp_dir().path_join("trade-%s.cfg" % Crypto.new().generate_random_bytes(8).hex_encode())
	game.save_path = path
	var entry := {"id":"trade","name":"Próba","model":18}
	game.add_player(1,entry)
	var p: Dictionary = game.players[1]
	p.p = Economy.SHOP
	p.hp = 1
	p.gold = 200
	p.owned = ["power","guard_sword","ember_ring~edge~herb","bellheart"]
	p.bag = {"bag5":"potion","bag6":"power","bag8":"guard_sword","bag0":"ember_ring~edge~herb","bag12":"bellheart"}
	p.potions = 1
	reject(p,"sort/invalid")
	reject(p,"sort/type/extra")
	var before := p.duplicate(true)
	game.save_path = path.path_join("unavailable.cfg")
	for command in ["potion","sort/type","buy_equip/helm","sell/bag6/power"]:
		game.apply_item(1,command)
		check(p == before and game.players[1] == before,"Wycofanie zmiany po błędzie zapisu · "+command)
		for key in ["bag","owned","gold","hp","potions","head"]:
			check(game.lives.get_value(entry.id,key) == before[key],"Wycofanie w pamięci zapisu · "+key)
	game.save_path = path
	game.apply_item(1,"sort/type")
	check(p.bag == {"bag0":"bellheart","bag1":"power","bag2":"guard_sword","bag3":"potion","bag4":"ember_ring~edge~herb"},
		"Typy sąsiadują ze sobą, a puste pola trafiają na koniec.")
	game.apply_item(1,"sort/rarity")
	var sorted := {"bag0":"bellheart","bag1":"ember_ring~edge~herb","bag2":"power","bag3":"potion","bag4":"guard_sword"}
	check(p.bag == sorted and p.owned == before.owned and p.potions == 1,"Najpierw największa rzadkość, potem nazwa.")
	game.apply_item(1,"sort/rarity")
	game.apply_item(1,"sell/bag6/power")
	check(p.bag == sorted and p.gold == 200,"Nieaktualna oferta sprzedaży po sortowaniu niczego nie zabiera.")
	game.apply_item(1,"buy_equip/helm")
	game.leave_world(1)
	game.lives.clear()
	check(game.lives.load(path) == OK,"Odczyt zapisu po handlu.")
	game.add_player(1,entry)
	p = game.players[1]
	check(p.bag == sorted and p.head == "helm" and p.gold == 190 and p.owned.count("helm") == 1,
		"Po powrocie postać zachowuje kolejność przedmiotów, zakup i złoto.")
	game.apply_item(1,"potion")
	check(p.hp > 1 and p.potions == 0 and not p.bag.has("bag3"),"Mikstura działa po sortowaniu i wczytaniu.")
	game.leave_world(1)
	game.free()
	DirAccess.remove_absolute(path)

func run():
	check_purchase()
	check_scrolls()
	check_save()
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Zakup z założeniem, sortowanie i wycofywanie zmian")
	quit(0 if failures.is_empty() else 1)
