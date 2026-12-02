extends RefCounted

const SHOP := Vector2(-5, 3)
const STORE_ITEMS := ["helm","pants","power","magic","potion"]
const PRICES := {"helm":12,"pants":8,"strength":10, "max_hp":10, "max_mana":10, "power":15, "magic":15, "potion":5}
const LABELS := {"helm":"Żelazny hełm","pants":"Skórzane spodnie","strength":"Siła +1", "max_hp":"Zdrowie +2", "max_mana":"Mana +2", "power":"Amulet siły", "magic":"Amulet magii", "potion":"Mikstura zdrowia"}
const REWARD := 5
const CAST_COST := 2

static func available(p: Dictionary, item: String) -> bool:
	return PRICES.has(item) and p.hp > 0 and p.gold >= PRICES[item] and item not in p.owned
