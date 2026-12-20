extends RefCounted

const SIZE := 16
const STACKS := {"potion":"potions","portal_scroll":"scrolls"}
const Gear := preload("res://gear.gd")
const NAMES := {"melee_weapon":"Broń", "offhand":"Tarcza", "head":"Głowa", "armor":"Zbroja", "gloves":"Rękawice", "legs":"Nogi", "charm":"Amulet","ring":"Pierścień"}

static func bag_key(i: int) -> String:
	return "bag" + str(i)

static func is_bag(key: String) -> bool:
	var n := key.trim_prefix("bag").to_int()
	return n >= 0 and n < SIZE and key == bag_key(n)

static func first_free(bag: Dictionary) -> String:
	for i in SIZE:
		if not bag.has(bag_key(i)): return bag_key(i)
	return ""

static func quantity(p: Dictionary, item: String) -> int:
	return int(p.get(STACKS[item],0)) if item in STACKS else 1

static func consume(p: Dictionary, item: String) -> bool:
	if item not in STACKS or quantity(p,item) <= 0: return false
	var key = p.bag.find_key(item)
	if key == null: return false
	var left := quantity(p,item) - 1
	p[STACKS[item]] = left
	if left == 0: p.bag.erase(key)
	return true

static func restore(p: Dictionary, saved: Dictionary):
	p.bag = {}
	var remaining: Array = p.owned.duplicate()
	for slot in NAMES:
		var item: String = p.get(slot,"")
		if slot == "offhand" and not Gear.WeaponData.can_use_shield(p.melee_weapon):
			p.offhand = ""
			continue
		if item in remaining and Gear.slot(item) == slot: remaining.erase(item)
		else: p[slot] = ""
	for stored in p.get("vault",[]): remaining.erase(stored)
	for item in STACKS:
		if quantity(p,item) > 0: remaining.append(item)
	for key in saved:
		if is_bag(key) and saved[key] in remaining:
			p.bag[key] = saved[key]
			remaining.erase(saved[key])
	for item in remaining:
		var free := first_free(p.bag)
		if not free.is_empty():
			p.bag[free] = item
		else:
			# Recover an incompatible saved loadout even when the backpack was already full.
			if not p.has("vault"): p.vault = []
			if item in STACKS:
				for i in range(SIZE-1,-1,-1):
					var last := bag_key(i)
					if p.bag[last] in STACKS: continue
					p.vault.append(p.bag[last])
					p.bag[last] = item
					break
			else: p.vault.append(item)

static func item_at(p: Dictionary, key: String) -> String:
	if is_bag(key): return p.bag.get(key,"")
	return p.get(key,"") if NAMES.has(key) else ""

static func accepts(key: String, item: String) -> bool:
	return is_bag(key) or (NAMES.has(key) and (item == "" or Gear.slot(item) == key))

static func put(p: Dictionary, key: String, item: String):
	if is_bag(key):
		if item.is_empty(): p.bag.erase(key)
		else: p.bag[key] = item
	else: p[key] = item

static func transfer(p: Dictionary, source: String, target: String, expected: String, displaced: String, preview := false) -> bool:
	if source == target or expected.is_empty(): return false
	if item_at(p,source) != expected or item_at(p,target) != displaced: return false
	if not accepts(target,expected) or not accepts(source,displaced): return false
	var next := p.duplicate()
	next.bag = p.bag.duplicate()
	put(next,source,displaced)
	put(next,target,expected)
	return _finish_change(p,next,preview)

# A new purchase has no source slot. Only the displaced items need bag space.
static func equip_new(p: Dictionary, item: String, preview := false) -> bool:
	var target := Gear.slot(item)
	if target.is_empty(): return false
	var next := p.duplicate()
	next.bag = p.bag.duplicate()
	var previous := item_at(p,target)
	if not previous.is_empty():
		var free := first_free(next.bag)
		if free.is_empty(): return false
		next.bag[free] = previous
	next[target] = item
	return _finish_change(p,next,preview)

static func _finish_change(p: Dictionary, next: Dictionary, preview: bool) -> bool:
	if not next.get("offhand","").is_empty() and not Gear.WeaponData.can_use_shield(next.get("melee_weapon","")):
		var stow := "offhand" if next.melee_weapon != p.get("melee_weapon","") else "melee_weapon"
		var free := first_free(next.bag)
		if free.is_empty(): return false
		next.bag[free] = next[stow]
		next[stow] = ""
	if not preview:
		p.bag = next.bag
		for slot in NAMES: p[slot] = next.get(slot,"")
	return true

# Equipment stays owned while a character keeps it in the town vault.
static func store_or_take(p: Dictionary, source: String, item: String) -> bool:
	if item.is_empty() or item in STACKS or item not in p.owned: return false
	if source == "take":
		var free := first_free(p.bag)
		if item not in p.vault or free.is_empty(): return false
		p.vault.erase(item)
		p.bag[free] = item
	else:
		if not is_bag(source) or p.bag.get(source,"") != item or item in p.vault or p.vault.size() >= SIZE: return false
		p.bag.erase(source)
		p.vault.append(item)
	return true
