extends RefCounted

## A private counter per character. Only the server grants progress and pays out.
const Classes := preload("res://hero_classes.gd")
const Gear := preload("res://gear.gd")
const Bag := preload("res://backpack.gd")
const Economy := preload("res://economy.gd")
const COSTS := [3,6,10]
const GOLD := {3:4,6:8,10:14}
const LIMIT := 10
const SAVE_ERROR := "Nie udało się zapisać nagrody. Trofea zostały zachowane."
const OUTFITS := {
	"strength":["iron_armor","leather_gloves","helm","pants"],
	"dexterity":["runner_legs","leather_gloves","leather_armor","pants"],
	"spell_power":["arcanist_robe","mage_gloves","weave_legs","seer_mask"]
}

static func restore(saved: Variant) -> Dictionary:
	var record: Dictionary = saved if saved is Dictionary else {}
	return {"count":clampi(int(record.get("count",0)),0,LIMIT),
		"round":maxi(int(record.get("round",0)),0),"last":str(record.get("last",""))}

static func count(p: Dictionary) -> int:
	return p.get("trophies",{}).get("count",0)

static func unlocked(amount: int) -> int:
	for i in range(COSTS.size()-1,-1,-1):
		if amount >= COSTS[i]: return COSTS[i]
	return 0

# Swap records instead of mutating the old save or a previous local snapshot.
static func earn(p: Dictionary, kind := ""):
	if not p.has("trophies") or p.get("talent_training",false) or count(p) >= LIMIT: return
	var next: Dictionary = p.trophies.duplicate()
	var bonus: bool = not kind.is_empty() and not next.last.is_empty() and next.last != kind
	next.count = mini(LIMIT,next.count + (2 if bonus else 1))
	if not kind.is_empty(): next.last = kind
	p.trophies = next

# The same gear preview survives closing the menu and reconnecting. Prefer a
# missing slot before offering an alternative for one the hero already wears.
static func pick(p: Dictionary, pool: Array, suffix: String) -> String:
	var fallback := ""
	var vacant := ""
	for i in pool.size():
		var item: String = pool[(p.trophies.round+i)%pool.size()] + suffix
		if item in p.owned or item in p.get("vault",[]): continue
		var next := p.duplicate()
		next[Gear.slot(item)] = item
		if Economy.active_set(p).is_empty() and not Economy.active_set(next).is_empty(): return item
		if vacant.is_empty() and p.get(Gear.slot(item),"").is_empty(): vacant = item
		if fallback.is_empty(): fallback = item
	return fallback if vacant.is_empty() else vacant

static func offers(p: Dictionary, cost: int) -> Dictionary:
	if cost not in COSTS: return {}
	if cost == 3: return {"potion":2,"portal_scroll":1,"gold":GOLD[cost]}
	var stat := Classes.stat(p)
	var caster := stat == "spell_power"
	var damage := "~cinder" if caster else "~edge"
	var jewelry := ["magic","well_ring","ember_ring"] if caster else ["power","iron_ring"]
	var armor := pick(p,OUTFITS[stat],damage+"~herb" if cost == LIMIT else "~herb")
	var jewel := pick(p,jewelry,damage+"~herb" if cost == LIMIT else damage)
	var result := {}
	if not armor.is_empty(): result[armor] = 1
	if not jewel.is_empty(): result[jewel] = 1
	result.gold = GOLD[cost]
	return result

static func fits(p: Dictionary, item: String) -> bool:
	return item == "gold" or (item in Bag.STACKS and Bag.quantity(p,item) > 0) or p.bag.size() < Bag.SIZE

static func request(p: Dictionary, cost: int, item: String) -> String:
	return "trophy/%s/%d/%d/%s" % [p.character_id,p.trophies.round,cost,item]

# Reconstruct the offer from live server state. Neither a client-provided price
# nor the same click delivered twice can change the inventory.
static func prepare(p: Dictionary, action: String) -> Dictionary:
	var fields := action.split("/")
	if fields.size() != 5: return {}
	if not fields[3].is_valid_int(): return {}
	var cost := int(fields[3])
	var item := fields[4]
	if cost not in COSTS or count(p) < cost or action != request(p,cost,item): return {}
	var choices := offers(p,cost)
	if not choices.has(item) or not fits(p,item): return {}
	var amount: int = choices[item]
	var result := {"trophies":{"count":count(p)-cost,"round":p.trophies.round+1,"last":p.trophies.last}}
	if item == "gold":
		result.gold = p.gold + amount
	else:
		result.bag = p.bag.duplicate()
		if item in Bag.STACKS:
			if Bag.quantity(p,item) == 0: result.bag[Bag.first_free(result.bag)] = item
			result[Bag.STACKS[item]] = Bag.quantity(p,item) + amount
		else:
			result.bag[Bag.first_free(result.bag)] = item
			result.owned = p.owned.duplicate()
			result.owned.append(item)
	return result
