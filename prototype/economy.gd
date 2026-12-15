extends RefCounted

const SHOP := Vector2(9, 15)
const CHEST := Vector2(-19, 12)
const REACH := 2.0
const WeaponData := preload("res://weapon_data.gd")
const SUPPLIES := ["helm","pants","power","magic","seer_mask","runner_legs","ember_ring","iron_ring","well_ring","potion"]
const SUPPLY_PRICES := {
	"potion":3, "pants":7, "helm":10,
	"power":16, "magic":16, "runner_legs":26, "seer_mask":28,
	"well_ring":32, "iron_ring":38, "ember_ring":38,
	"seam_signet":120, "slag_ring":120, "miners_knot":190
}
const BASE_TUITION := 10
const RUNE_PREMIUM := [0,2,5]
const Bag := preload("res://backpack.gd")
const Journey := preload("res://journey.gd")
const Quests := preload("res://quests.gd")
const Gear := preload("res://gear.gd")
const CAST_COST := 2
static var PRICES := catalog_prices()
static var STORE_ITEMS: Array = stocked_items()
static var training_items: Array = STORE_ITEMS + ["bellheart","iron_sample"] + Gear.MASTERWORKS.keys() + Gear.training_variants()
const CATEGORIES := {"melee":"Broń biała","bow":"Łuki","magic":"Broń magiczna","shield":"Tarcze"}

static func catalog_prices() -> Dictionary:
	var result := SUPPLY_PRICES.duplicate()
	for id in WeaponData.STATS:
		if id != "": result[id] = WeaponData.stats(id).price
	return result

static func stocked_items() -> Array:
	var result := WeaponData.STATS.keys()
	result.erase("")
	result.append_array(SUPPLIES)
	result.sort_custom(func(a,b): return PRICES[a] < PRICES[b])
	return result

static func category(item: String) -> String:
	if "~" in item: return "Rytowane"
	if WeaponData.STATS.has(item): return CATEGORIES[WeaponData.stats(item).kind]
	return "Pozostałe"

const ATTRIBUTES := ["strength","spell_power","max_hp","max_mana"]
const NAMES := {"strength":"Siła","spell_power":"Moc zaklęć","max_hp":"Zdrowie","max_mana":"Mana","stamina":"Kondycja"}
const DETAILS := {
	"iron_sample":"Bryłka żelaznej rudy z wyrobiska. Dobromir odkupi ją za 4 złota.",
	"seam_signet":"Palec · +4 do obrażeń fizycznych, +1 do leczenia miksturą.",
	"slag_ring":"Palec · +4 do obrażeń magicznych, +1 do leczenia miksturą.",
	"miners_knot":"Amulet · +2 do obrażeń fizycznych i magicznych, +2 do leczenia miksturą.",
	"runner_legs":"Nogi · zwiększają prędkość sprintu o 15%.",
	"seer_mask":"Głowa · +1 do obrażeń magicznych.",
	"well_ring":"Palec · odnawia dodatkowy punkt many co 3 sekundy.",
	"iron_ring":"Palec · +2 do obrażeń broni białej i łuków.",
	"ember_ring":"Palec · +2 do obrażeń magicznych.",
	"strength":"Każdy punkt zwiększa obrażenia broni białej i łuków o 1.",
	"spell_power":"Każdy punkt zwiększa obrażenia kuli ognia i broni magicznej o 1.",
	"max_hp":"Ulepszenie dodaje 2 do obecnego i maksymalnego życia.",
	"max_mana":"Ulepszenie dodaje 2 many. Kula ognia zużywa 2, regenerujesz 1 co 3 s.",
	"stamina":"Sprint i zamachy zużywają kondycję. Odpoczynek ją odnawia.",
	"helm":"Głowa · zmniejsza otrzymane obrażenia o 1, do minimum 1.",
	"pants":"Nogi · sprint zużywa o 20% mniej kondycji.",
	"power":"Amulet · +1 do obrażeń broni białej i łuków.",
	"magic":"Amulet · +1 do obrażeń magicznych.",
	"bellheart":"Amulet · +2 do obrażeń fizycznych i magicznych.",
	"potion":"Bazowe leczenie wynosi 3 życia. Wypij klawiszem Q lub dwuklikiem w plecaku."
}

# Before purchase counters were saved, only level-ups and Ruta's elixir
# permanently changed maximum health or mana outside paid training.
static func legacy_training_ranks(p: Dictionary) -> Dictionary:
	var levels_gained := Journey.level(p.xp) - 1
	var bonus_mana := 0
	if Quests.progress(p.quests,"Zielarka") > Quests.goal("Zielarka"):
		bonus_mana = Quests.JOBS.Zielarka.mana
	return {
		"strength":maxi(0,p.strength - 2),
		"spell_power":maxi(0,p.spell_power - 2),
		"max_hp":maxi(0,(int(p.max_hp) - 5 - levels_gained) / 2),
		"max_mana":maxi(0,(int(p.max_mana) - 6 - levels_gained - bonus_mana) / 2)
	}

static func training_price(p: Dictionary, stat: String) -> int:
	var rank: int = p.training_ranks.get(stat,0)
	return BASE_TUITION + 6 * rank + 4 * (rank / 3)

static func buy_training(p: Dictionary, stat: String, quote: int) -> bool:
	if stat not in ATTRIBUTES or p.hp <= 0 or quote != training_price(p,stat) or p.gold < quote: return false
	p.gold -= quote
	p.training_ranks[stat] = int(p.training_ranks.get(stat,0)) + 1
	if stat == "max_hp":
		p.max_hp += 2
		p.hp += 2
	elif stat == "max_mana":
		p.max_mana += 2
		p.mana += 2
	else:
		p[stat] += 1
	return true

static func spell_damage(p: Dictionary) -> int:
	var charm := Gear.base(p.charm)
	var bonus := int(charm == "magic") + 2 * int(charm == "bellheart")
	bonus += int(Gear.base(p.head) == "seer_mask") + 2 * int(Gear.base(p.ring) == "ember_ring")
	return int(p.spell_power) + bonus + Gear.mark_bonus(p,"cinder") + int(p.oath == "ember")

static func sword_damage(p: Dictionary) -> int:
	var charm := Gear.base(p.charm)
	var bonus := int(charm == "power") + 2 * int(charm == "bellheart")
	bonus += 2 * int(Gear.base(p.ring) == "iron_ring")
	return int(p.strength) + bonus + int(WeaponData.stats(p.get("melee_weapon","")).damage) + Gear.mark_bonus(p,"edge") + int(p.oath == "iron")

static func main_damage(p: Dictionary) -> int:
	var weapon := WeaponData.stats(p.get("melee_weapon",""))
	return spell_damage(p) + int(weapon.damage) if weapon.kind == "magic" else sword_damage(p)

static func defense(p: Dictionary) -> int:
	var result := int(Gear.base(p.get("head","")) == "helm")
	var shield := WeaponData.compatible_offhand(p.get("melee_weapon",""),p.get("offhand",""))
	if not shield.is_empty(): result += int(WeaponData.stats(shield).defense)
	return result

static func potion_heal(p: Dictionary) -> int:
	return 3 + Gear.mark_bonus(p,"herb") + 2 * int(p.oath == "spring")

static func item_tip(item: String) -> String:
	var kind := Gear.base(item)
	var lines := PackedStringArray([Gear.title(item),Gear.TIERS[Gear.tier(item)]])
	if Gear.slot(item) == "offhand":
		lines.append("Lewa ręka · Obrona +%d. Zmniejsza obrażenia ciosów, do minimum 1. Pasuje do broni jednoręcznej." % WeaponData.stats(kind).defense)
	elif item.is_empty() or Gear.slot(item) == "melee_weapon":
		var weapon := WeaponData.stats(kind)
		var grip := "oburącz" if weapon.two_handed else "jedna ręka"
		lines.append("%s · %s · +%d do obrażeń" % [CATEGORIES[weapon.kind],grip,weapon.damage])
		lines.append("Zasięg %.2f m · Odstęp %.2f s" % [weapon.reach,weapon.ticks*0.05])
		if weapon.stamina > 0: lines.append("Atak zużywa %d kondycji." % weapon.stamina)
		if weapon.mana > 0: lines.append("Atak zużywa %d many." % weapon.mana)
		if weapon.kind == "bow": lines.append("Strzały są niewyczerpane.")
	else:
		lines.append(DETAILS.get(kind,"Przedmiot ze starszego zapisu."))
	if Gear.MASTERWORKS.has(item):
		lines.append("Zamówienie u Dobromira po rozliczeniu głębi %d." % Gear.MASTERWORKS[item].depth)
	for mark in item.split("~").slice(1):
		if Gear.MARKS.has(mark): lines.append(Gear.MARKS[mark][1])
	if item.is_empty(): lines.append("Broń startowa · dostępna po zdjęciu innej broni.")
	elif item == "bellheart": lines.append("Relikwia osobista · nie można sprzedać.")
	elif kind != "iron_sample" and PRICES.has(kind):
		lines.append("Sprzedaż · %d szt. złota" % sell_price(item))
	return "\n".join(lines)

static func compare_tip(p: Dictionary, item: String) -> String:
	var tooltip := item_tip(item)
	var target := Gear.slot(item)
	if not p.has_all(["strength","spell_power","oath","charm","head","ring"]): return tooltip
	if item == "potion": return tooltip + "\n\nLeczenie tej postaci · +%d HP" % potion_heal(p)
	if item.is_empty() or (not target.is_empty() and p.get(target,"") == item):
		return "%s\n\nNa postaci · %s\nObrażenia %d · Obrona %d\nKula ognia %d · Mikstura +%d HP" % [
			tooltip,WeaponData.stats(p.get("melee_weapon","")).name,main_damage(p),defense(p),spell_damage(p),potion_heal(p)]
	if target.is_empty(): return tooltip
	var after := p.duplicate()
	after[target] = item
	var equipped: String = p.get(target,"")
	var current := "wolny slot" if equipped.is_empty() else Gear.title(equipped)
	var stowed := ""
	if WeaponData.stats(after.get("melee_weapon","")).two_handed and not after.get("offhand","").is_empty():
		var other := "offhand" if target == "melee_weapon" else "melee_weapon"
		stowed = "\nDo plecaka wróci: " + Gear.title(after[other]) + "."
		after[other] = ""
	if target == "melee_weapon":
		var current_weapon := WeaponData.stats(p.get("melee_weapon",""))
		var next_weapon := WeaponData.stats(Gear.base(item))
		return "%s\n\nZałożona broń: %s\nObrażenia %d → %d · Obrona %d → %d\nKula ognia %d → %d · Mikstura %d → %d\nOdstęp między atakami %.2f → %.2f s%s" % [
			tooltip,current_weapon.name,main_damage(p),main_damage(after),defense(p),defense(after),
			spell_damage(p),spell_damage(after),potion_heal(p),potion_heal(after),
			current_weapon.ticks*0.05,next_weapon.ticks*0.05,stowed]
	return "%s\n\nNa postaci: %s\n%s %d → %d · Obrona %d → %d\nKula ognia %d → %d · Mikstura %d → %d%s" % [
		tooltip,current,WeaponData.stats(p.get("melee_weapon","")).name,main_damage(p),main_damage(after),defense(p),defense(after),
		spell_damage(p),spell_damage(after),potion_heal(p),potion_heal(after),stowed]

static func veteran_clears(p: Dictionary) -> int:
	# The first paid commission is the story cave; veteran depths follow it.
	return maxi(0,int(p.get("expedition",{}).get("clears",0)) - 1)

static func sell_price(item: String) -> int:
	if item == "iron_sample": return 4
	if item == "bellheart": return 0
	if Gear.MASTERWORKS.has(item): return int(PRICES[item]) / 4
	return maxi(1,int(PRICES[Gear.base(item)]) / 4) + int(RUNE_PREMIUM[Gear.tier(item)])

static func item_status(p: Dictionary, item: String, chest: bool) -> String:
	if chest and item in p.chest_claimed: return "Odebrano"
	if item in p.owned: return "W posiadaniu"
	if p.hp <= 0: return "Postać poległa"
	if not chest and Gear.MASTERWORKS.has(item) and veteran_clears(p) < int(Gear.MASTERWORKS[item].depth):
		return "Wymaga głębi %d" % Gear.MASTERWORKS[item].depth
	if not chest and p.gold < PRICES[item]: return "Brak złota"
	if (item != "potion" or p.potions == 0) and Bag.first_free(p.bag).is_empty():
		return "Pełny plecak"
	return ""

static func trade(p: Dictionary, request: String, training_server: bool) -> bool:
	if p.hp <= 0: return false
	var fields := request.split("/",true)
	if fields.size() < 2: return false
	match fields[0]:
		"train":
			return fields.size() == 3 and fields[2].is_valid_int() and buy_training(p,fields[1],int(fields[2]))
		"sell":
			return fields.size() == 3 and sell_from_bag(p,fields[1],fields[2])
		"take":
			return fields.size() == 2 and training_server and buy_product(p,fields[1],true)
		"buy":
			if fields.size() != 2: return false
			# The original client only ever displayed the ten-gold opening price.
			if fields[1] in ATTRIBUTES: return buy_training(p,fields[1],BASE_TUITION)
			return buy_product(p,fields[1],false)
	return false

static func sell_from_bag(p: Dictionary, key: String, item: String) -> bool:
	if not Bag.is_bag(key) or item.is_empty() or p.bag.get(key,"") != item: return false
	if SHOP.distance_to(p.p) > REACH: return false
	var price := sell_price(item)
	if price <= 0: return false
	if item == "potion": p.potions -= 1
	else: p.owned.erase(item)
	if item != "potion" or p.potions == 0: p.bag.erase(key)
	p.gold += price
	return true

static func buy_product(p: Dictionary, item: String, chest: bool) -> bool:
	if chest:
		if item not in training_items: return false
	elif item not in STORE_ITEMS and not Gear.MASTERWORKS.has(item): return false
	var station := CHEST if chest else SHOP
	if station.distance_to(p.p) > REACH or not item_status(p,item,chest).is_empty(): return false
	if item != "potion" or p.potions == 0:
		p.bag[Bag.first_free(p.bag)] = item
	if chest: p.chest_claimed.append(item)
	else: p.gold -= PRICES[item]
	if item == "potion": p.potions += 1
	else: p.owned.append(item)
	return true
