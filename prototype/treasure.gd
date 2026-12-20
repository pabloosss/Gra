extends RefCounted

const Bag := preload("res://backpack.gd")
const Classes := preload("res://hero_classes.gd")
const Economy := preload("res://economy.gd")
const Quests := preload("res://quests.gd")
const REACH := 2.25
# Keys are permanent save IDs. Yaw is in degrees, with the lock facing +Z at zero.
const SITES := {
	"mill":{"p":Vector2(-30.3,-154.1),"yaw":70,"style":0,"title":"Kufer młynarza","gold":3,"potions":2},
	"cart":{"p":Vector2(-88.55,-89.18),"yaw":50,"style":0,"title":"Zapasy karawany","gold":4,"pool":["leather_gloves","leather_armor","helm"]},
	"graves":{"p":Vector2(-88.8,-352.6),"yaw":62,"style":1,"title":"Skarb grabarza","gold":6,"pool":["seer_mask~herb","runner_legs~herb","well_ring~herb"]},
	"hamlet":{"p":Vector2(75.55,-350.8),"yaw":86,"style":0,"title":"Kufer ocalałych","gold":5,"potions":2,"pool":["pants~herb","leather_gloves~herb","leather_armor~herb"]},
	"orcs":{"p":Vector2(105.25,-412.85),"yaw":20,"style":1,"title":"Łup wodza","gold":7},
	"drift":{"p":Vector2(144.7,-39.8),"yaw":32,"style":2,"title":"Skrytka sztygara","gold":5,"potions":1,"pool":["iron_armor","mage_gloves","runner_legs"]},
	"vein":{"p":Vector2(182.9,-44.3),"yaw":-43,"style":2,"title":"Skarb Głuchych Żył","gold":10},
	"chapel":{"p":Vector2(4.55,-552.05),"yaw":18,"style":3,"title":"Relikwiarz Popiołu","gold":10},
}

const WEAPONS := {
	"barbarian":["bearded_axe~edge","march_axe~edge~herb"],
	"knight":["march_sword~edge","rune_sword~edge~herb"],
	"mage":["ash_staff~cinder","ember_staff~cinder~herb"],
	"ranger":["hunting_bow~edge","war_bow~edge~herb"],
	"rogue":["hooked_dagger~edge","hooked_dagger~edge~herb"],
	"necromancer":["spark_wand~cinder","spark_wand~cinder~herb"]
}

static func seal(key: String, p: Dictionary) -> String:
	if key == "chapel" and p.has("trakt_step") and not p.get("practice_skull",false):
		return "Pieczęć kaplicy" if p.trakt_step < 74 and p.chapel < 2 else ""
	if key == "chapel" and p.chapel == 0:
		var states: Dictionary = p.get("quests",{})
		if not p.story_accepted:
			return "Przyjmij zadanie u Warty" if Quests.unlocked(Quests.STORY,states) else "Ukończ „Czerwony rozkaz”"
		match Quests.bell_stage(states,0,true):
			0: return "Rozpal błękitny ogień"
			1: return "Zerwij łańcuch rytualny"
		return "Pokonaj Dzwonnika"
	if key == "vein" and (p.get("cave_run_id","").is_empty() or p.cave_remaining > 0):
		return "Oczyść wyrobisko"
	return ""

static func prize(key: String, p: Dictionary) -> String:
	match key:
		"mill": return ""
		"orcs": return WEAPONS[Classes.id(p)][0]
		"vein": return WEAPONS[Classes.id(p)][1]
		"chapel": return "ember_ring~cinder~herb" if Classes.stat(p) == "spell_power" else "iron_ring~edge~herb"
	# The roll stays the same if the bag is full, even after reconnecting.
	var pool: Array = SITES[key].pool
	return pool[(p.character_id + "/" + key).hash() % pool.size()]

# Prepare the entire transfer on copies so the server can commit loot and claim together.
static func prepare(key: String, p: Dictionary) -> Dictionary:
	if not SITES.has(key) or key in p.treasures: return {}
	var locked := seal(key,p)
	if not locked.is_empty(): return {"error":locked}
	var site: Dictionary = SITES[key]
	var item := prize(key,p)
	var converted: bool = not item.is_empty() and item in p.owned
	var gold: int = site.gold + (Economy.sell_price(item) if converted else 0)
	var potions: int = site.get("potions",0)
	var new_gear: bool = not item.is_empty() and not converted
	var new_stack: bool = potions > 0 and p.potions == 0
	var needed: int = int(new_gear) + int(new_stack) - (Bag.SIZE - p.bag.size())
	if needed > 0:
		return {"error":"Zwolnij dwa miejsca w plecaku na łup." if needed == 2 else "Zwolnij jedno miejsce w plecaku na łup."}
	var next := {"owned":p.owned.duplicate(),"bag":p.bag.duplicate(),"treasures":p.treasures.duplicate(),
		"gold":p.gold+gold,"potions":p.potions+potions}
	if new_gear:
		next.bag[Bag.first_free(next.bag)] = item
		next.owned.append(item)
	if new_stack: next.bag[Bag.first_free(next.bag)] = "potion"
	next.treasures.append(key)
	return {"progress":next,"item":item,"gold":gold,"potions":potions,"converted":converted}
