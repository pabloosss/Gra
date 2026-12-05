extends SceneTree

const Bag := preload("res://backpack.gd")
const Gear := preload("res://gear.gd")
const Economy := preload("res://economy.gd")
const Journey := preload("res://journey.gd")

var failures := PackedStringArray()

func check(condition: bool, message: String):
	if not condition: failures.append(message)

func _initialize():
	var hero := {
		"owned":["helm","magic","iron_ring~cinder~edge"],"head":"helm","charm":"magic",
		"ring":"","legs":"","potions":2,"strength":2,"spell_power":2,"oath":"spring",
		"hp":3,"max_hp":5,"mana":3,"max_mana":6,"xp":0
	}
	Bag.restore(hero,{"bag4":"iron_ring~cinder~edge","bag7":"potion"})
	check(hero.head == "helm" and hero.charm == "magic","Starsze przedmioty zachowują swoje sloty.")
	check(Bag.transfer(hero,"bag4","ring","iron_ring~cinder~edge",""),"Pierścień można założyć z zapisanego pola.")
	check(not Bag.transfer(hero,"bag4","ring","iron_ring~cinder~edge",""),"Ponowienie ruchu nie powiela przedmiotu.")
	Bag.restore(hero,hero.bag.duplicate())
	check(hero.ring == "iron_ring~cinder~edge" and hero.bag == {"bag7":"potion"},"Po wczytaniu ryty i mikstury zostają na swoich miejscach.")
	check(Economy.sword_damage(hero) == 5 and Economy.spell_damage(hero) == 4,"Założone ryty sumują się z efektem bazowym.")
	check(Economy.potion_heal(hero) == 5,"Przysięga Źródła wzmacnia miksturę.")

	Journey.gain_xp(hero,7)
	check(hero.max_hp == 5 and Journey.level(hero.xp) == 1,"Doświadczenie poniżej progu nie zmienia statystyk.")
	Journey.gain_xp(hero,17)
	check(hero.xp == 24 and hero.hp == 5 and hero.max_hp == 7 and hero.mana == 5 and hero.max_mana == 8,
		"Przekroczenie dwóch progów przyznaje oba poziomy i zachowuje odniesione obrażenia.")
	Journey.gain_xp(hero,56)
	check(Journey.level(hero.xp) == 5 and hero.xp == 80,"Dawny próg piątego poziomu zachowuje wartość.")
	Journey.gain_xp(hero,45)
	check(Journey.level(hero.xp) == 6 and hero.xp == 125,"Postać może rozwinąć się ponad dawny limit.")
	Journey.gain_xp(hero,1000)
	var max_hp: int = hero.max_hp
	Journey.gain_xp(hero,18)
	check(Journey.level(hero.xp) == 10 and hero.max_hp == max_hp,"Kolejne walki na ostatnim poziomie nie powielają premii.")

	for kind in Gear.LOOT_POOLS:
		for i in 60:
			var item := Gear.roll(kind)
			check(item in Economy.training_items and not Gear.slot(item).is_empty(),"Brak wariantu w skrzyni: " + item)
			if kind == "warden": check(Gear.tier(item) == 2,"Łup Dzwonnika ma dwa ryty.")
	check("bellheart" not in Economy.STORE_ITEMS and Economy.sell_price("bellheart") == 0,"Relikwia pozostaje nagrodą osobistą.")

	if failures.is_empty():
		print("OK · Plecak, starsze zapisy, ryty i progi poziomów")
	else:
		for message in failures: printerr(message)
	quit(0 if failures.is_empty() else 1)
