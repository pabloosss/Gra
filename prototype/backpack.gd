extends RefCounted

const SIZE := 16
const SLOTS := {"seer_mask":"head","runner_legs":"legs","ember_ring":"ring","iron_ring":"ring","well_ring":"ring","helm":"head", "pants":"legs", "power":"charm", "magic":"charm"}
const NAMES := {"head":"Głowa", "legs":"Nogi", "charm":"Amulet","ring":"Pierścień"}

static func bag_key(i: int) -> String:
	return "bag" + str(i)

static func is_bag(key: String) -> bool:
	var n := key.trim_prefix("bag").to_int()
	return n >= 0 and n < SIZE and key == bag_key(n)

static func first_free(bag: Dictionary) -> String:
	for i in SIZE:
		if not bag.has(bag_key(i)): return bag_key(i)
	return ""

static func restore(p: Dictionary, saved: Dictionary):
	p.bag = {}
	var remaining: Array = p.owned.duplicate()
	for slot in NAMES:
		var item: String = p[slot]
		if item in remaining and SLOTS.get(item) == slot: remaining.erase(item)
		else: p[slot] = ""
	if p.potions > 0: remaining.append("potion")
	for key in saved:
		if is_bag(key) and saved[key] in remaining:
			p.bag[key] = saved[key]
			remaining.erase(saved[key])
	for item in remaining:
		p.bag[first_free(p.bag)] = item

static func item_at(p: Dictionary, key: String) -> String:
	if is_bag(key): return p.bag.get(key,"")
	return p.get(key,"") if NAMES.has(key) else ""

static func accepts(key: String, item: String) -> bool:
	return is_bag(key) or (NAMES.has(key) and (item == "" or SLOTS.get(item) == key))

static func put(p: Dictionary, key: String, item: String):
	if is_bag(key):
		if item.is_empty(): p.bag.erase(key)
		else: p.bag[key] = item
	else: p[key] = item

static func transfer(p: Dictionary, source: String, target: String, expected: String, displaced: String) -> bool:
	if source == target or expected.is_empty(): return false
	if item_at(p,source) != expected or item_at(p,target) != displaced: return false
	if not accepts(target,expected) or not accepts(source,displaced): return false
	put(p,source,displaced)
	put(p,target,expected)
	return true
