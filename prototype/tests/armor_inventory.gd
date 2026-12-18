extends SceneTree

const Bag := preload("res://backpack.gd")
const Gear := preload("res://gear.gd")
const Economy := preload("res://economy.gd")
const Held := preload("res://held_sword.gd")
var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func _initialize(): run.call_deferred()

func run():
	var p := {"owned":["helm","buckler","guard_sword","war_bow"],"hp":5,"gold":100,"p":Economy.SHOP,"potions":0,
		"head":"helm","offhand":"buckler","melee_weapon":"guard_sword","strength":3,"dexterity":5,
		"oath":"spring","charm":"","ring":"","spell_power":4,"chest_claimed":[]}
	var defense := Economy.defense(p)
	var attack := Economy.main_damage(p)
	var magic := Economy.spell_damage(p)
	Bag.restore(p,{"bag8":"war_bow"})
	check(p.armor == "" and p.gloves == "" and p.bag == {"bag8":"war_bow"},"Stary zapis zachowuje ułożenie plecaka.")
	for item in ["leather_armor","leather_gloves","iron_armor","mage_gloves"]:
		check(Gear.ui_texture(item) != null and Gear.texture(item) != null,"Ikona i łup " + item)
		check(Economy.training_items.has(item+"~cinder~herb") and Economy.training_items.has(item+"~edge"),"Warianty z rytami " + item)
		check(Economy.trade(p,"buy_equip/"+item,false),"Zakup z założeniem " + item)
		if item == "leather_gloves":
			check(Economy.defense(p) == defense+1 and Economy.main_damage(p) == attack+1 and Economy.spell_damage(p) == magic,
				"Skóra wzmacnia obronę i ataki fizyczne.")
			check("Obrona %d → %d" % [defense+1,defense+2] in Economy.compare_tip(p,"iron_armor"),"Podgląd uwzględnia tarczę i hełm.")
	check(p.gold == 11 and p.armor == "iron_armor" and p.gloves == "mage_gloves","Cena obu kompletów i wymiana sprzętu.")
	check(Economy.defense(p) == defense+2 and Economy.spell_damage(p) == magic+1 and Economy.main_damage(p) == attack,
		"Żelazny napierśnik i rękawice maga działają niezależnie.")
	check(not Bag.transfer(p,"bag0","gloves","leather_armor","mage_gloves"),"Nie można założyć zbroi na dłonie.")
	check(Bag.transfer(p,"bag8","melee_weapon","war_bow","guard_sword") and p.offhand == "" and Economy.defense(p) == 3,
		"Łuk odkłada tarczę i zachowuje pancerz.")
	attack = Economy.main_damage(p)
	p.p = Economy.CHEST
	var gloves := "leather_gloves~edge"
	var armor := "iron_armor~cinder~herb"
	for item in [gloves,armor]:
		check(Economy.trade(p,"take/"+item,true),"Wydanie ze skrzyni " + item)
		var slot := Gear.slot(item)
		check(Bag.transfer(p,p.bag.find_key(item),slot,item,p[slot]),"Założenie " + item)
	Bag.restore(p,p.bag)
	check(p.gloves == gloves and p.armor == armor and p.bag.size() + 4 == p.owned.size(),"Zapis nie tworzy duplikatów.")
	check(Economy.main_damage(p) == attack+2 and Economy.spell_damage(p) == magic+1 and Economy.potion_heal(p) == 6,
		"Rękawice wzmacniają łuk, a trzy różne ryty działają po wczytaniu.")
	p.melee_weapon = "ash_staff"
	var staff := Economy.main_damage(p)
	p.gloves = "mage_gloves"
	check(Economy.main_damage(p) == staff+1,"Rękawice maga wzmacniają kostur.")
	check_view()
	for message in failures: push_error(message)
	if failures.is_empty(): print("OK · Zbroje i rękawice, premie, wymiany, zapis i pierwsza osoba.")
	quit(int(not failures.is_empty()))

func check_view():
	var sword := Held.new()
	var spell := Node3D.new()
	root.add_child(spell)
	root.add_child(sword)
	sword.add_casting_hand(spell)
	sword.set_weapon("hunting_bow")
	sword.pose(0.27)
	var bow := sword.equipped_mesh
	var grip := sword.right.transform
	var fist: MeshInstance3D = sword.right.get_node("Hand")
	var cast: MeshInstance3D = spell.get_node("Hand")
	var bare := [fist.mesh,cast.mesh]
	sword.set_gloves("leather_gloves")
	var leather := [fist.mesh,cast.mesh]
	sword.set_gloves("mage_gloves")
	check(leather[0] != bare[0] and leather[1] != bare[1] and fist.mesh != leather[0] and cast.mesh != leather[1],
		"Oba fasony zmieniają dłoń z bronią i otwartą dłoń z ogniem.")
	check(sword.left.get_node("Hand").mesh == fist.mesh and fist.mesh != cast.mesh,"Obie dłonie i osobny chwyt kuli ognia.")
	sword.set_gloves("leather_gloves")
	check([fist.mesh,cast.mesh] == leather and sword.equipped_mesh == bow and sword.right.transform == grip,
		"Wymiana rękawic nie przerywa naciągania cięciwy i używa gotowych modeli.")
	sword.set_gloves("")
	check([fist.mesh,cast.mesh] == bare,"Po zdjęciu rękawic obie pozy wracają do wyglądu początkowego.")
	sword.free()
	spell.free()
