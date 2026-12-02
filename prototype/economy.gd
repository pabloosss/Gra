extends RefCounted

const PRICES := {"strength":10, "max_hp":10, "max_mana":10, "power":15, "magic":15, "potion":5}
const LABELS := {"strength":"Siła +1", "max_hp":"Zdrowie +2", "max_mana":"Mana +2", "power":"Amulet siły", "magic":"Amulet magii", "potion":"Mikstura zdrowia"}
const REWARD := 5
const CAST_COST := 2

static func available(p: Dictionary, item: String) -> bool:
	return PRICES.has(item) and p.hp > 0 and p.gold >= PRICES[item] and item not in p.owned
