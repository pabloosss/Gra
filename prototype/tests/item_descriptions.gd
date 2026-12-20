extends SceneTree

const Economy := preload("res://economy.gd")
const Gear := preload("res://gear.gd")
const Bag := preload("res://backpack.gd")

var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func contains(lines: Array, kind: String, text: String) -> bool:
	return lines.any(func(row): return row.kind == kind and text in row.text)

func check_catalog():
	for item in Economy.training_items + [""]:
		var lines := Economy.item_lines(item)
		check(lines.front().text == Gear.title(Gear.base(item)) and contains(lines,"type",Gear.TIERS[Gear.tier(item)]),"Nazwa i rzadkość " + item)
		for mark in item.split("~").slice(1):
			check(contains(lines,"bonus",Gear.MARKS[mark][0]),"Ryt " + item)
		var price := Economy.sell_price(item)
		if price > 0:
			check(contains(lines,"price",str(price)),"Cena sprzedaży " + item)
		else:
			check(not contains(lines,"price",""),"Brak ceny sprzedaży " + item)
		check("starszego zapisu" not in Economy.item_tip(item),"Opis przedmiotu " + item)

func _initialize():
	check_catalog()
	var p := {"strength":3,"spell_power":4,"oath":"spring","head":"helm","charm":"power",
		"ring":"well_ring~edge","legs":"runner_legs","melee_weapon":"duelist_rapier",
		"offhand":"guard_shield~cinder~herb","bag":{"bag0":"ember_staff"}}
	var original := p.duplicate(true)
	var ring := Economy.item_lines("seam_signet",p)
	check(contains(ring,"requirement","głębi 1") and contains(ring,"loss","Mana co 3 s +2 → +1"),"Głębia i utrata regeneracji many po wymianie pierścienia.")
	var pants := Economy.item_lines("pants",p)
	check(contains(pants,"gain","Koszt sprintu 5 → 4") and contains(pants,"loss","Sprint 6.9 → 6.0"),"Taniej, lecz wolniej po zmianie nogawic.")
	check(contains(Economy.item_lines("potion",p),"bonus","6 pkt życia"),"Leczenie uwzględnia przysięgę i ryt.")
	var staff := Economy.item_lines("ember_staff",p)
	check(contains(staff,"stat","Obrażenia 7"),"Karta podaje faktyczne obrażenia na trafienie po zmianie broni.")
	check(contains(staff,"note","Tarcza herbowa") and contains(staff,"neutral","3 kondycji → 4 many"),"Zmiana zasobu i zdjęcie tarczy.")
	check(contains(staff,"gain","Obrażenia 6 → 7") and contains(staff,"loss","Obrona 3 → 1")
		and contains(staff,"loss","Kula ognia 5 → 4") and contains(staff,"loss","Mikstura +6 → +5"),"Zmiana obrażeń, obrony i obu rytów tarczy.")
	check(contains(staff,"loss","Odstęp") and contains(staff,"gain","Zasięg"),"Dłuższa przerwa pogarsza tempo ataków.")
	check(p == original,"Podgląd nie zmienia wyposażenia.")
	check(Bag.transfer(p,"bag0","melee_weapon","ember_staff","duelist_rapier"),"Założenie kostura.")
	check(Economy.main_damage(p) == 7 and Economy.defense(p) == 1 and Economy.spell_damage(p) == 4 and Economy.potion_heal(p) == 5,"Statystyki po założeniu są zgodne z podglądem.")
	var shield := Economy.item_lines("guard_shield~cinder~herb",p)
	check(contains(shield,"note","Kostur żaru") and contains(shield,"gain","Obrona 1 → 3") and contains(shield,"loss","Obrażenia 7 → 5"),"Tarcza wymusza powrót do miecza początkowego.")
	check("→" not in Economy.compare_tip(p,"ember_staff"),"Założony przedmiot nie porównuje się sam ze sobą.")
	if failures.is_empty(): print("OK · Opisy przedmiotów, ceny i porównania wyposażenia")
	for message in failures: printerr(message)
	quit(0 if failures.is_empty() else 1)
