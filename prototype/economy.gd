extends RefCounted

const SHOP := Vector2(9, 15)
const CHEST := Vector2(-19, 12)
const REACH := 2.0
const STORE_ITEMS := ["helm","pants","power","magic","seer_mask","runner_legs","ember_ring","iron_ring","well_ring","potion"]
const PRICES := {"runner_legs":16,"seer_mask":18,"well_ring":20,"iron_ring":22,"ember_ring":24,"spell_power":10,"helm":12,"pants":8,"strength":10, "max_hp":10, "max_mana":10, "power":15, "magic":15, "potion":5}
const Gear := preload("res://gear.gd")
const CAST_COST := 2
static var training_items: Array = STORE_ITEMS + ["bellheart"] + Gear.training_variants()

static func available(p: Dictionary, item: String) -> bool:
	return PRICES.has(item) and p.hp > 0 and p.gold >= PRICES[item] and item not in p.owned

const ATTRIBUTES := ["strength","spell_power","max_hp","max_mana"]
const NAMES := {"strength":"Siła","spell_power":"Moc zaklęć","max_hp":"Zdrowie","max_mana":"Mana","stamina":"Kondycja"}
const DETAILS := {
	"runner_legs":"Nogi · zwiększają prędkość sprintu o 15%.",
	"seer_mask":"Głowa · +1 do obrażeń kuli ognia.",
	"well_ring":"Palec · odnawia dodatkowy punkt many co 3 sekundy.",
	"iron_ring":"Palec · +2 do obrażeń miecza.",
	"ember_ring":"Palec · +2 do obrażeń kuli ognia.",
	"strength":"Każdy punkt zwiększa obrażenia miecza o 1.",
	"spell_power":"Każdy punkt zwiększa obrażenia kuli ognia o 1.",
	"max_hp":"Ulepszenie dodaje 2 do obecnego i maksymalnego życia.",
	"max_mana":"Ulepszenie dodaje 2 many. Kula ognia zużywa 2, regenerujesz 1 co 3 s.",
	"stamina":"Sprint i zamachy zużywają kondycję. Odpoczynek ją odnawia.",
	"helm":"Głowa · zmniejsza otrzymane obrażenia o 1, do minimum 1.",
	"pants":"Nogi · sprint zużywa o 20% mniej kondycji.",
	"power":"Amulet · +1 do obrażeń miecza.",
	"magic":"Amulet · +1 do obrażeń kuli ognia.",
	"bellheart":"Amulet · +2 do obrażeń miecza i +2 do obrażeń kuli ognia.",
	"potion":"Bazowe leczenie wynosi 3 życia. Wypij klawiszem Q lub dwuklikiem w plecaku."
}

static func spell_damage(p: Dictionary) -> int:
	var charm := Gear.base(p.charm)
	var bonus := int(charm == "magic") + 2 * int(charm == "bellheart")
	bonus += int(Gear.base(p.head) == "seer_mask") + 2 * int(Gear.base(p.ring) == "ember_ring")
	return int(p.spell_power) + bonus + Gear.mark_bonus(p,"cinder") + int(p.oath == "ember")

static func sword_damage(p: Dictionary) -> int:
	var charm := Gear.base(p.charm)
	var bonus := int(charm == "power") + 2 * int(charm == "bellheart")
	bonus += 2 * int(Gear.base(p.ring) == "iron_ring")
	return int(p.strength) + bonus + Gear.mark_bonus(p,"edge") + int(p.oath == "iron")

static func potion_heal(p: Dictionary) -> int:
	return 3 + Gear.mark_bonus(p,"herb") + 2 * int(p.oath == "spring")

static func item_tip(item: String) -> String:
	var lines := PackedStringArray([Gear.title(item),Gear.TIERS[Gear.tier(item)],DETAILS[Gear.base(item)]])
	for mark in item.split("~").slice(1): lines.append(Gear.MARKS[mark][1])
	return "\n".join(lines)

static func sell_price(item: String) -> int:
	if item == "bellheart": return 0
	return maxi(1,int(PRICES[Gear.base(item)]) / 4) + 2 * Gear.tier(item)

static func item_status(p: Dictionary, item: String, chest: bool) -> String:
	if chest and item in p.chest_claimed: return "Odebrano"
	if item in p.owned: return "W posiadaniu"
	if p.hp <= 0: return "Postać poległa"
	if not chest and p.gold < PRICES[item]: return "Brak złota"
	if (item != "potion" or p.potions == 0) and preload("res://backpack.gd").first_free(p.bag).is_empty():
		return "Pełny plecak"
	return ""
