extends RefCounted

const L := preload("res://language.gd")
const SHOP := Vector2(9, 15)
const CHEST := Vector2(-19, 12)
const REACH := 2.0
const WeaponData := preload("res://weapon_data.gd")
const SUPPLIES := ["helm","pants","power","magic","seer_mask","runner_legs","ember_ring","iron_ring","well_ring",
	"leather_armor","iron_armor","arcanist_robe","weave_legs","leather_gloves","mage_gloves","potion","portal_scroll"]
const SUPPLY_PRICES := {
	"arcanist_robe":14, "weave_legs":30,
	"leather_armor":14, "iron_armor":36, "leather_gloves":15, "mage_gloves":24,
	"potion":3, "portal_scroll":5, "pants":7, "helm":10,
	"power":16, "magic":16, "runner_legs":26, "seer_mask":28,
	"well_ring":32, "iron_ring":38, "ember_ring":38,
	"seam_signet":120, "slag_ring":120, "miners_knot":190
}
const BASE_TUITION := 10
const BASE_STAMINA := 20
const RUNE_PREMIUM := [0,2,5]
const Bag := preload("res://backpack.gd")
const Journey := preload("res://journey.gd")
const Quests := preload("res://quests.gd")
const Gear := preload("res://gear.gd")
const CAST_COST := 2
static var PRICES := catalog_prices()
static var STORE_ITEMS: Array = stocked_items()
static var training_items: Array = STORE_ITEMS + ["bellheart","iron_sample"] + Gear.MASTERWORKS.keys() + Gear.SIGNATURES.values() + Gear.training_variants()
const CATEGORIES := {"melee":"Broń biała","bow":"Łuki","magic":"Broń magiczna","shield":"Tarcze"}
const TYPES := {"head":"Hełmy i maski","armor":"Zbroje","gloves":"Rękawice","legs":"Nogawice","charm":"Amulety","ring":"Pierścienie"}

static func catalog_prices() -> Dictionary:
	var result := SUPPLY_PRICES.duplicate()
	for id in WeaponData.STATS:
		if id != "" and not Gear.LEGEND_EFFECTS.has(id): result[id] = WeaponData.stats(id).price
	return result

static func stocked_items() -> Array:
	var result := WeaponData.STATS.keys()
	result.erase("")
	for id in Gear.SIGNATURES.values(): result.erase(id)
	result.append_array(SUPPLIES)
	result.sort_custom(func(a,b): return PRICES[a] < PRICES[b])
	return result

static func category(item: String) -> String:
	var id := Gear.base(item)
	if WeaponData.STATS.has(id): return CATEGORIES[WeaponData.stats(id).kind]
	if id == "portal_scroll": return "Zwoje"
	if id == "potion": return "Mikstury"
	return TYPES.get(Gear.slot(id),"Materiały")

const ATTRIBUTES := ["strength","dexterity","spell_power","max_hp","max_mana","max_stamina"]
const STARTING_POINTS := 4
const BASE_STATS := {"strength":2,"dexterity":2,"spell_power":2,"max_hp":5,"max_mana":6,"max_stamina":BASE_STAMINA}
const NAMES := {"strength":"Siła","dexterity":"Zręczność","spell_power":"Moc zaklęć","max_hp":"Zdrowie","max_mana":"Mana","max_stamina":"Kondycja","stamina":"Kondycja"}
const DETAILS := {
	"strength":"Każdy punkt zwiększa obrażenia broni białej oprócz sztyletów o 1.",
	"dexterity":"Każdy punkt zwiększa obrażenia łuków, sztyletu i kordzika o 1.",
	"spell_power":"Każdy punkt zwiększa obrażenia kuli ognia i broni magicznej o 1.",
	"max_hp":"Ulepszenie dodaje 2 do obecnego i maksymalnego życia.",
	"max_mana":"Ulepszenie dodaje 2 many. Kula ognia zużywa 2, regenerujesz 1 co 3 s.",
	"max_stamina":"Trening dodaje 2 pkt kondycji i zwiększa jej limit o 2.",
	"stamina":"Sprint i zamachy zużywają kondycję. Odpoczynek ją odnawia."
}

const EFFECTS := {
	"arcanist_robe":"Obrona +1",
	"weave_legs":"+1 do regeneracji many co 3 s",
	"leather_armor":"Obrona +1",
	"iron_armor":"Obrona +2",
	"leather_gloves":"+1 do obrażeń fizycznych",
	"mage_gloves":"+1 do obrażeń magicznych",
	"helm":"Obrona +1",
	"seer_mask":"+1 do obrażeń magicznych",
	"pants":"−20% do kosztu sprintu",
	"runner_legs":"+15% do prędkości sprintu",
	"magic":"+1 do obrażeń magicznych",
	"power":"+1 do obrażeń fizycznych",
	"well_ring":"+1 do regeneracji many co 3 s",
	"iron_ring":"+2 do obrażeń fizycznych",
	"ember_ring":"+2 do obrażeń magicznych",
	"bellheart":"+2 do obrażeń fizycznych i magicznych"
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

static func training_gain(stat: String) -> int:
	return 2 if stat in ["max_hp","max_mana","max_stamina"] else 1

# Accept ranks, never final totals from the client. A malformed request
# (including an old client's oath) cannot assign gold or extra attributes.
static func starting_stats(points: Variant) -> Dictionary:
	if not points is Dictionary or points.size() > ATTRIBUTES.size(): return {}
	var left := STARTING_POINTS
	var stats := BASE_STATS.duplicate()
	for key in points:
		if typeof(key) != TYPE_STRING or key not in ATTRIBUTES: return {}
		var rank: Variant = points[key]
		if typeof(rank) != TYPE_INT or rank < 0 or rank > left: return {}
		left -= rank
		stats[key] += rank * training_gain(key)
	return stats if left == 0 else {}

static func buy_training(p: Dictionary, stat: String, quote: int) -> bool:
	if stat not in ATTRIBUTES or p.hp <= 0 or quote != training_price(p,stat) or p.gold < quote: return false
	p.gold -= quote
	p.training_ranks[stat] = int(p.training_ranks.get(stat,0)) + 1
	var gain := training_gain(stat)
	p[stat] += gain
	match stat:
		"max_hp": p.hp += gain
		"max_mana": p.mana += gain
		"max_stamina": restore_stamina(p,gain)
	return true

# The chest piece selects a set. Read the actual slots, including engraved items,
# so a comparison, a save reload and the next attack all see the same bonuses.
const SETS := {
	"iron_armor":["helm","Broń na Siłę zużywa o 1 pkt kondycji mniej (min. 1)."],
	"leather_armor":["runner_legs","+1 do obrażeń łuków i sztyletów."],
	"arcanist_robe":["weave_legs","+1 do obrażeń magicznych"]
}

static func active_set(p: Dictionary) -> String:
	var armor := Gear.base(p.get("armor",""))
	if not SETS.has(armor): return ""
	var other: String = SETS[armor][0]
	return armor if Gear.base(p.get(Gear.SLOTS[other],"")) == other else ""

static func set_line(id: String, preview: Dictionary) -> Dictionary:
	for armor in SETS:
		var pair: Array = SETS[armor]
		if id != armor and id != pair[0]: continue
		var other := Gear.title(pair[0] if id == armor else armor)
		var complete: bool = active_set(preview) == armor
		var label := L.t("Zestaw 2/2") if complete else L.t("Do pary")
		return _line("bonus" if complete else "note","%s · %s\n%s" % [label,other,L.t(pair[1])])
	return {}

static func weapon_stats(item: String, p: Dictionary) -> Dictionary:
	var weapon := WeaponData.stats(item)
	if weapon.stamina > 1 and WeaponData.scaling(item) == "strength" and active_set(p) == "iron_armor":
		weapon = weapon.duplicate()
		weapon.stamina -= 1
	return weapon

static func spell_damage(p: Dictionary) -> int:
	var charm := Gear.base(p.charm)
	var bonus := int(charm == "magic") + 2 * int(charm == "bellheart")
	bonus += int(Gear.base(p.head) == "seer_mask") + 2 * int(Gear.base(p.ring) == "ember_ring")
	bonus += int(Gear.base(p.get("gloves","")) == "mage_gloves")
	bonus += int(active_set(p) == "arcanist_robe")
	return int(p.spell_power) + bonus + Gear.mark_bonus(p,"cinder") + int(p.oath == "ember")

static func physical_power(p: Dictionary, attr: String) -> int:
	var charm := Gear.base(p.charm)
	var bonus := int(charm == "power") + 2 * int(charm == "bellheart")
	bonus += 2 * int(Gear.base(p.ring) == "iron_ring")
	bonus += int(Gear.base(p.get("gloves","")) == "leather_gloves")
	return int(p.get(attr,2)) + bonus + Gear.mark_bonus(p,"edge") + int(p.oath == "iron")

static func sword_damage(p: Dictionary) -> int:
	var item: String = p.get("melee_weapon","")
	var attr := WeaponData.scaling(item)
	var bonus := int(attr == "dexterity" and active_set(p) == "leather_armor")
	return physical_power(p,attr) + int(WeaponData.stats(item).damage) + bonus

static func main_damage(p: Dictionary) -> int:
	var weapon := WeaponData.stats(p.get("melee_weapon",""))
	return spell_damage(p) + int(weapon.damage) if weapon.kind == "magic" else sword_damage(p)

static func armor_defense(p: Dictionary) -> int:
	var result := int(Gear.base(p.get("head","")) == "helm")
	match Gear.base(p.get("armor","")):
		"leather_armor","arcanist_robe": result += 1
		"iron_armor": result += 2
	return result

static func defense(p: Dictionary) -> int:
	var result := armor_defense(p)
	var shield := WeaponData.compatible_offhand(p.get("melee_weapon",""),p.get("offhand",""))
	if not shield.is_empty(): result += int(WeaponData.stats(shield).defense)
	return result

static func potion_heal(p: Dictionary) -> int:
	return 3 + Gear.mark_bonus(p,"herb") + 2 * int(p.oath == "spring")

static func drink_potion(p: Dictionary) -> bool:
	if p.hp <= 0 or p.hp >= p.max_hp or not Bag.consume(p,"potion"): return false
	p.hp = mini(p.hp + potion_heal(p),p.max_hp)
	match Gear.base(p.get("charm","")):
		"bellheart": p.mana = mini(p.mana+3,p.max_mana)
		"miners_knot": restore_stamina(p,4)
	return true

static func restore_stamina(p: Dictionary, amount: float):
	p.stamina = minf(p.max_stamina,p.stamina + amount)

static func sprint_speed(p: Dictionary) -> float:
	return 6.9 if Gear.base(p.get("legs","")) == "runner_legs" else 6.0

static func sprint_cost(p: Dictionary) -> float:
	return 0.20 if Gear.base(p.get("legs","")) == "pants" else 0.25

static func mana_regen(p: Dictionary) -> int:
	return 1 + int(Gear.base(p.ring) == "well_ring") + int(Gear.base(p.get("legs","")) == "weave_legs")

# One description for the HUD, menu tooltips and their plain-text fallback.
static func _line(kind: String, text: String) -> Dictionary:
	return {"kind":kind,"text":text}

static func _item_type(id: String) -> String:
	if WeaponData.STATS.has(id):
		var weapon := WeaponData.stats(id)
		if weapon.kind == "shield": return L.t("Tarcza  ·  Lewa ręka")
		var kind: String = {"melee":"Broń biała","bow":"Łuk","magic":"Broń magiczna"}[weapon.kind]
		return L.t(kind) + (L.t("  ·  Oburącz") if weapon.two_handed else L.t("  ·  Jedna ręka"))
	if id == "iron_sample": return L.t("Towar")
	if id in Bag.STACKS: return L.t("Do użycia")
	return L.t(Bag.NAMES.get(Gear.slot(id),"Przedmiot"))

static func _attack_cost(weapon: Dictionary) -> String:
	if weapon.mana > 0: return L.t("%d many") % weapon.mana
	return L.t("%d kondycji") % weapon.stamina

static func _weapon_lines(lines: Array, id: String, preview: Dictionary):
	var weapon := weapon_stats(id,preview)
	if weapon.kind == "shield":
		lines.append(_line("stat",L.t("Obrona +%d") % weapon.defense))
		lines.append(_line("note",L.t("Wymaga broni jednoręcznej.")))
		return
	var attribute := WeaponData.scaling(id)
	lines.append(_line("scaling",L.t("Skalowanie · ") + L.t(NAMES[attribute])))
	if preview.is_empty():
		var source: String = L.t(NAMES[attribute])
		if weapon.damage > 0: source += " + %d" % weapon.damage
		lines.append(_line("stat",L.t("Obrażenia  ·  ") + source))
	else:
		var value := L.t("Obrażenia %d") % main_damage(preview)
		if weapon.damage > 0: value += L.t("  ·  Z broni +%d") % weapon.damage
		lines.append(_line("stat",value))
	lines.append(_line("stat",L.t("Zasięg %.2f m  ·  Odstęp %.2f s") % [weapon.reach,weapon.ticks*0.05]))
	lines.append(_line("stat",L.t("Koszt ataku  ·  ") + _attack_cost(weapon)))
	if weapon.kind == "bow": lines.append(_line("note",L.t("Strzały są niewyczerpane.")))
	if id.is_empty(): lines.append(_line("note",L.t("Wraca po zdjęciu innej broni.")))

static func item_lines(item: String, p: Dictionary = {}) -> Array[Dictionary]:
	var id := Gear.base(item)
	var slot := "melee_weapon" if item.is_empty() else Gear.slot(item)
	var preview := {}
	var stowed := ""
	if not slot.is_empty() and p.has_all(["strength","spell_power","oath","charm","head","ring"]):
		preview = p.duplicate()
		preview[slot] = item
		# Mirror the other slot cleared by Bag.transfer when both hands are needed.
		if not preview.get("offhand","").is_empty() and not WeaponData.can_use_shield(preview.get("melee_weapon","")):
			var other := "offhand" if slot == "melee_weapon" else "melee_weapon"
			stowed = preview[other]
			preview[other] = ""
	var lines: Array[Dictionary] = [
		_line("title",Gear.title(id)),
		_line("type",L.t(Gear.TIERS[Gear.tier(item)]) + "  ·  " + _item_type(id))
	]
	if Gear.LEGEND_EFFECTS.has(id): lines.append(_line("legend",Gear.legend_effect(id)))
	if WeaponData.STATS.has(id):
		_weapon_lines(lines,id,preview)
	elif Gear.MASTERWORKS.has(item):
		var spec: Dictionary = Gear.MASTERWORKS[item]
		if spec.has("edge"): lines.append(_line("bonus",L.t("+%d do obrażeń fizycznych") % spec.edge))
		if spec.has("cinder"): lines.append(_line("bonus",L.t("+%d do obrażeń magicznych") % spec.cinder))
		if spec.has("herb"): lines.append(_line("bonus",L.t("+%d do leczenia miksturą") % spec.herb))
		lines.append(_line("requirement",L.t("Zakup po rozliczeniu głębi %d.") % spec.depth))
	elif id == "portal_scroll":
		lines.append(_line("bonus",L.t("Przenosi cię do osady.")))
		lines.append(_line("note",L.t("Poza osadą użyj PPM lub dwukliku. Masz 90 s, by wrócić przez swój portal [E].")))
		lines.append(_line("note",L.t("Kolejny zwój zadziała po zamknięciu portalu.")))
	elif id == "potion":
		var heal := potion_heal(p) if p.has("oath") else 3
		lines.append(_line("bonus",L.t("Przywraca %d pkt życia.") % heal))
		var effect := Gear.legend_effect(p.get("charm",""))
		if not effect.is_empty(): lines.append(_line("bonus",effect))
		lines.append(_line("note",L.t("Użyj [Q] lub kliknij dwukrotnie.")))
	elif id == "iron_sample":
		lines.append(_line("note",L.t("Dobromir skupuje rudę z wyrobiska.")))
	elif EFFECTS.has(id):
		lines.append(_line("bonus",L.t(EFFECTS[id])))
		var pair := set_line(id,preview)
		if not pair.is_empty(): lines.append(pair)
		if id == "bellheart": lines.append(_line("note",L.t("Relikwia osobista  ·  Bez sprzedaży")))
	else:
		lines.append(_line("note",L.t("Przedmiot ze starszego zapisu.")))
	for mark in item.split("~").slice(1):
		if Gear.MARKS.has(mark):
			var engraving: Array = Gear.MARKS[mark]
			lines.append(_line("bonus","%s  ·  %s" % [L.t(engraving[0]),L.t(engraving[1])]))
	if not stowed.is_empty(): lines.append(_line("note",L.t("Do plecaka  ·  ") + Gear.title(Gear.base(stowed))))
	if not preview.is_empty(): _compare(lines,p,preview,slot)
	var price := sell_price(item)
	if price > 0: lines.append(_line("price",L.t("Sprzedaż  ·  %d szt. złota") % price))
	return lines

static func _change(lines: Array, label: String, old: float, next: float, format := "%d", unit := "", lower_better := false):
	if is_equal_approx(old,next): return
	var better := next < old if lower_better else next > old
	_delta(lines,"gain" if better else "loss",label,format % old,format % next + unit)

# Preserve the plain-text tooltip and supply the same values to the comparison table.
static func _delta(lines: Array, kind: String, label: String, before: String, after: String):
	lines.append({"kind":kind,"text":"%s %s → %s" % [label,before,after],
		"label":label,"before":before,"after":after})

static func _compare(lines: Array, p: Dictionary, after: Dictionary, slot: String):
	var old: String = p.get(slot,"")
	if old == after[slot]:
		lines.append(_line("compare",L.t("Na postaci")))
		lines.append(_line("neutral",L.t("Obrażenia %d  ·  Obrona %d") % [main_damage(p),defense(p)]))
		lines.append(_line("neutral",L.t("Kula ognia %d  ·  Mikstura +%d HP") % [spell_damage(p),potion_heal(p)]))
		return
	var empty := old.is_empty() and slot != "melee_weapon"
	lines.append(_line("compare",L.t("Po założeniu") if empty else L.t("Zamiast  ·  ") + Gear.title(old)))
	var start := lines.size()
	var current := weapon_stats(p.get("melee_weapon",""),p)
	var next := weapon_stats(after.get("melee_weapon",""),after)
	if WeaponData.id_for(p.get("melee_weapon","")) == WeaponData.id_for(after.get("melee_weapon","")):
		_change(lines,L.t(current.name),main_damage(p),main_damage(after),"%d",L.t(" obr."))
	else:
		_change(lines,L.t("Obrażenia"),main_damage(p),main_damage(after))
	_change(lines,L.t("Obrona"),defense(p),defense(after))
	_change(lines,L.t("Kula ognia"),spell_damage(p),spell_damage(after))
	_change(lines,L.t("Mikstura"),potion_heal(p),potion_heal(after),"+%d"," HP")
	_change(lines,L.t("Mana co 3 s"),mana_regen(p),mana_regen(after),"+%d")
	_change(lines,"Sprint",sprint_speed(p),sprint_speed(after),"%.1f"," m/s")
	_change(lines,L.t("Koszt sprintu"),sprint_cost(p)*20,sprint_cost(after)*20,"%d",L.t(" kondycji/s"),true)
	if current != next:
		_change(lines,L.t("Zasięg"),current.reach,next.reach,"%.2f"," m")
		_change(lines,L.t("Odstęp"),current.ticks*0.05,next.ticks*0.05,"%.2f"," s",true)
		if (current.mana > 0) != (next.mana > 0):
			_delta(lines,"neutral",L.t("Koszt"),_attack_cost(current),_attack_cost(next))
		else:
			_change(lines,L.t("Koszt"),current.mana,next.mana,"%d",L.t(" many"),true)
			_change(lines,L.t("Koszt"),current.stamina,next.stamina,"%d",L.t(" kondycji"),true)
	if lines.size() == start: lines.append(_line("neutral",L.t("Bez zmian w obecnym zestawie.")))

static func item_tip(item: String) -> String:
	return compare_tip({},item)

static func compare_tip(p: Dictionary, item: String) -> String:
	var text := PackedStringArray()
	for line in item_lines(item,p): text.append(line.text)
	return "\n".join(text)

static func veteran_clears(p: Dictionary) -> int:
	# The first paid commission is the story cave; veteran depths follow it.
	return maxi(0,int(p.get("expedition",{}).get("clears",0)) - 1)

static func sell_price(item: String) -> int:
	if item == "iron_sample": return 4
	if item in Gear.SIGNATURES.values(): return int(WeaponData.stats(item).price) / 4
	if not PRICES.has(Gear.base(item)): return 0
	if Gear.MASTERWORKS.has(item): return int(PRICES[item]) / 4
	return maxi(1,int(PRICES[Gear.base(item)]) / 4) + int(RUNE_PREMIUM[Gear.rune_count(item)])

static func _stock_status(p: Dictionary, item: String, chest: bool) -> String:
	if not chest and not _for_sale(item): return "Brak w ofercie"
	if chest and item in p.chest_claimed: return "Odebrano"
	if item in p.owned: return "W posiadaniu"
	if p.hp <= 0: return "Postać poległa"
	if not chest and Gear.MASTERWORKS.has(item) and veteran_clears(p) < int(Gear.MASTERWORKS[item].depth):
		return L.t("Wymaga głębi %d") % Gear.MASTERWORKS[item].depth
	if not chest and p.gold < PRICES[item]: return "Brak złota"
	return ""

static func item_status(p: Dictionary, item: String, chest: bool) -> String:
	var reason := _stock_status(p,item,chest)
	if not reason.is_empty(): return reason
	if (item not in Bag.STACKS or Bag.quantity(p,item) == 0) and Bag.first_free(p.bag).is_empty():
		return "Pełny plecak"
	return ""

static func _for_sale(item: String) -> bool:
	return item in STORE_ITEMS or Gear.MASTERWORKS.has(item)

static func equip_status(p: Dictionary, item: String) -> String:
	if not _for_sale(item) or Gear.slot(item).is_empty(): return "Brak w ofercie"
	if SHOP.distance_to(p.p) > REACH: return "Podejdź do kupca"
	var reason := _stock_status(p,item,false)
	if not reason.is_empty(): return reason
	if not Bag.equip_new(p,item,true): return "Brak miejsca na zdjęty sprzęt"
	return ""

static func sort_bag(p: Dictionary, order: String) -> bool:
	if order not in ["type","rarity"]: return false
	var items: Array = p.bag.values()
	items.sort_custom(func(a: String, b: String):
		if order == "type":
			var group := category(a).naturalnocasecmp_to(category(b))
			if group != 0: return group < 0
		if Gear.tier(a) != Gear.tier(b): return Gear.tier(a) > Gear.tier(b)
		var title := Gear.title(a).naturalnocasecmp_to(Gear.title(b))
		return title < 0 if title != 0 else a < b)
	var sorted := {}
	for i in items.size(): sorted[Bag.bag_key(i)] = items[i]
	if p.bag == sorted: return false
	p.bag = sorted
	return true

static func trade(p: Dictionary, request: String, training_server: bool) -> bool:
	if p.hp <= 0: return false
	var fields := request.split("/",true)
	if fields.size() < 2: return false
	match fields[0]:
		"sort":
			return fields.size() == 2 and sort_bag(p,fields[1])
		"buy_equip":
			if fields.size() != 2 or not equip_status(p,fields[1]).is_empty(): return false
			if not Bag.equip_new(p,fields[1]): return false
			p.gold -= PRICES[fields[1]]
			p.owned.append(fields[1])
			return true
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
	if item in Bag.STACKS:
		if not Bag.consume(p,item): return false
	else:
		p.owned.erase(item)
		p.bag.erase(key)
	p.gold += price
	return true

static func buy_product(p: Dictionary, item: String, chest: bool) -> bool:
	if chest:
		if item not in training_items: return false
	elif not _for_sale(item): return false
	var station := CHEST if chest else SHOP
	if station.distance_to(p.p) > REACH or not item_status(p,item,chest).is_empty(): return false
	if item not in Bag.STACKS or Bag.quantity(p,item) == 0:
		p.bag[Bag.first_free(p.bag)] = item
	if chest: p.chest_claimed.append(item)
	else: p.gold -= PRICES[item]
	if item in Bag.STACKS: p[Bag.STACKS[item]] = Bag.quantity(p,item) + 1
	else: p.owned.append(item)
	return true
