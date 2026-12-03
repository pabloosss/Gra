extends RefCounted

const SHOP := Vector2(-5, 3)
const CHEST := Vector2(4, 0)
const REACH := 2.0
const STORE_ITEMS := ["helm","pants","power","magic","potion"]
const PRICES := {"spell_power":10,"helm":12,"pants":8,"strength":10, "max_hp":10, "max_mana":10, "power":15, "magic":15, "potion":5}
const LABELS := {"spell_power":"Moc zaklęć +1","helm":"Żelazny hełm","pants":"Skórzane spodnie","strength":"Siła +1", "max_hp":"Zdrowie +2", "max_mana":"Mana +2", "power":"Amulet siły", "magic":"Amulet magii", "potion":"Mikstura zdrowia"}
const REWARD := 5
const CAST_COST := 2

static func available(p: Dictionary, item: String) -> bool:
	return PRICES.has(item) and p.hp > 0 and p.gold >= PRICES[item] and item not in p.owned

const ATTRIBUTES := ["strength","spell_power","max_hp","max_mana"]
const NAMES := {"strength":"Siła","spell_power":"Moc zaklęć","max_hp":"Zdrowie","max_mana":"Mana","stamina":"Kondycja"}
const DETAILS := {
	"strength":"Każdy punkt zwiększa obrażenia miecza o 1.",
	"spell_power":"Każdy punkt zwiększa obrażenia kuli ognia o 1.",
	"max_hp":"Ulepszenie dodaje 2 do obecnego i maksymalnego życia.",
	"max_mana":"Ulepszenie dodaje 2 many. Kula ognia zużywa 2, regenerujesz 1 co 3 s.",
	"stamina":"Sprint i zamachy zużywają kondycję. Odpoczynek ją odnawia.",
	"helm":"Głowa · zmniejsza otrzymane obrażenia o 1, do minimum 1.",
	"pants":"Nogi · sprint zużywa o 20% mniej kondycji.",
	"power":"Amulet · +1 do obrażeń miecza.",
	"magic":"Amulet · +1 do obrażeń kuli ognia.",
	"potion":"Przywraca 2 HP. W plecaku kliknij dwukrotnie, aby wypić."
}

static func spell_damage(p: Dictionary) -> int:
	return int(p.spell_power) + int(p.charm == "magic")

static func item_tip(item: String) -> String:
	return "%s\n%s" % [LABELS[item], DETAILS[item]]

static func item_status(p: Dictionary, item: String, chest: bool) -> String:
	if chest and item in p.chest_claimed: return "Odebrano"
	if item in p.owned: return "W posiadaniu"
	if p.hp <= 0: return "Postać poległa"
	if not chest and p.gold < PRICES[item]: return "Brak złota"
	if (item != "potion" or p.potions == 0) and preload("res://backpack.gd").first_free(p.bag).is_empty():
		return "Pełny plecak"
	return ""
