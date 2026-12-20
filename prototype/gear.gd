extends RefCounted

const L := preload("res://language.gd")
# Item keys in saves have the form base, base~mark or base~mark~mark.
const TrinketArt := preload("res://trinket_art.gd")
const WeaponData := preload("res://weapon_data.gd")
const SLOTS := {
	"leather_armor":"armor","iron_armor":"armor","leather_gloves":"gloves","mage_gloves":"gloves",
	"helm":"head","seer_mask":"head","pants":"legs","runner_legs":"legs",
	"power":"charm","magic":"charm","bellheart":"charm",
	"ember_ring":"ring","iron_ring":"ring","well_ring":"ring",
	"seam_signet":"ring","slag_ring":"ring","miners_knot":"charm"
}
const MARKS := {
	"edge":["Ostrze","+1 do obrażeń fizycznych"],
	"cinder":["Iskra","+1 do obrażeń magicznych"],
	"herb":["Bylica","+1 do leczenia miksturą"]
}
const MASTERWORKS := {
	"seam_signet":{"icon":"iron_ring","depth":1,"edge":4,"herb":1},
	"slag_ring":{"icon":"ember_ring","depth":1,"cinder":4,"herb":1},
	"miners_knot":{"icon":"power","depth":3,"edge":2,"cinder":2,"herb":2}
}
const BASE_NAMES := {
	"leather_armor":"Skórzana zbroja","iron_armor":"Żelazny napierśnik",
	"leather_gloves":"Skórzane rękawice","mage_gloves":"Rękawice maga",
	"iron_sample":"Ruda z wyrobiska","portal_scroll":"Zwój teleportacji",
	"helm":"Żelazny hełm","seer_mask":"Maska jasnowidza","pants":"Skórzane spodnie",
	"runner_legs":"Nogawice gońca","power":"Amulet siły","magic":"Amulet magii",
	"ember_ring":"Pierścień żaru","iron_ring":"Sygnet zbrojmistrza",
	"well_ring":"Pierścień źródła","potion":"Mikstura zdrowia","bellheart":"Głos Popiołu",
	"seam_signet":"Sygnet z żyły stali","slag_ring":"Pierścień żużlowy","miners_knot":"Węzeł Głębi"
}
enum Rarity { COMMON, RARE, EPIC, LEGENDARY }
const TIERS := ["Zwykły","Rzadki","Epicki","Legendarny"]
const COLORS := [Color("#f2eee7"),Color("#61b6ff"),Color("#cf8aff"),Color("#ffa445")]

# Rarity is a property of the item, independent of price and acquisition route.
# Unlisted equipment and supplies are common. Runes can raise the minimum tier.
const BASE_RARITY := {
	"iron_armor":Rarity.RARE, "mage_gloves":Rarity.RARE,
	"duelist_rapier":Rarity.RARE, "raider_axe":Rarity.RARE, "bearded_axe":Rarity.RARE,
	"iron_mace":Rarity.RARE, "claw_knuckles":Rarity.RARE, "watch_spear":Rarity.RARE,
	"march_sword":Rarity.RARE, "march_axe":Rarity.RARE, "march_mace":Rarity.RARE,
	"spark_wand":Rarity.RARE, "guard_shield":Rarity.RARE, "kite_shield":Rarity.RARE,
	"seer_mask":Rarity.RARE, "runner_legs":Rarity.RARE, "well_ring":Rarity.RARE,
	"ember_ring":Rarity.RARE, "iron_ring":Rarity.RARE,
	"rune_sword":Rarity.EPIC, "greatsword":Rarity.EPIC, "war_hammer":Rarity.EPIC,
	"war_bow":Rarity.EPIC, "watch_halberd":Rarity.EPIC, "ember_staff":Rarity.EPIC,
	"tower_shield":Rarity.EPIC, "seam_signet":Rarity.EPIC, "slag_ring":Rarity.EPIC,
	"bellheart":Rarity.LEGENDARY, "miners_knot":Rarity.LEGENDARY
}

static func base(item: String) -> String:
	return item.get_slice("~",0)

static func slot(item: String) -> String:
	var id := base(item)
	if not id.is_empty() and WeaponData.STATS.has(id):
		return "offhand" if WeaponData.stats(id).kind == "shield" else "melee_weapon"
	return SLOTS.get(id,"")

static func rune_count(item: String) -> int:
	return mini(item.count("~"),2)

static func tier(item: String) -> int:
	return maxi(BASE_RARITY.get(base(item),Rarity.COMMON),rune_count(item))

static func rune_names(item: String) -> String:
	var names := PackedStringArray()
	for mark in item.split("~").slice(1):
		if MARKS.has(mark): names.append(L.t(MARKS[mark][0]))
	return " · ".join(names)

static func title(item: String) -> String:
	var id := base(item)
	var result: String = WeaponData.stats(id).name if WeaponData.STATS.has(id) else BASE_NAMES.get(id,id)
	result = L.t(result)
	if id == item: return result
	var runes := rune_names(item)
	return result if runes.is_empty() else result + " · " + runes

static func ui_texture(item: String) -> Texture2D:
	var art := TrinketArt.texture(base(item))
	return art if art else texture(item)

static func texture_path(item: String) -> String:
	if item.is_empty(): return "res://art/shop/starter_weapon.png"
	var icon := base(item)
	if icon == "portal_scroll": return "res://art/shop/portal_scroll.svg"
	if icon == "iron_sample": return "res://art/mine/iron_sample.png"
	if MASTERWORKS.has(icon): icon = MASTERWORKS[icon].icon
	if not BASE_NAMES.has(icon) and not WeaponData.STATS.has(icon): return ""
	return "res://art/shop/%s.png" % icon

static func texture(item: String) -> Texture2D:
	var path := texture_path(item)
	return load(path) if not path.is_empty() else null

static func mark_bonus(p: Dictionary, mark: String) -> int:
	var bonus := 0
	for key in ["head","armor","gloves","legs","charm","ring","melee_weapon","offhand"]:
		var item: String = p.get(key,"")
		if MASTERWORKS.has(item): bonus += int(MASTERWORKS[item].get(mark,0))
		elif mark in item.split("~").slice(1): bonus += 1
	return bonus

const LOOT_POOLS := {
	"rat":["pants","helm"],
	"skeleton":["helm","iron_ring","power","leather_armor"],
	"zombie":["seer_mask","magic","well_ring"],
	"orc":["helm","iron_ring","power","iron_armor"],
	"orc_archer":["runner_legs","power","iron_ring","leather_gloves"],
	"orc_mage":["seer_mask","well_ring","magic","mage_gloves"],
	"warden":["ember_ring","iron_ring","runner_legs"]
}

static func roll(kind: String) -> String:
	var pool: Array = LOOT_POOLS[kind]
	var marks := MARKS.keys()
	marks.shuffle()
	var count := 1
	if kind == "warden" or (kind != "rat" and randf() < 0.25): count = 2
	var chosen := marks.slice(0,count)
	chosen.sort()
	return str(pool.pick_random()) + "~" + "~".join(chosen)


static func training_variants() -> Array:
	var variants := {}
	var marks := MARKS.keys()
	marks.sort()
	for kind in LOOT_POOLS:
		for item in LOOT_POOLS[kind]:
			for i in marks.size():
				var single := "%s~%s" % [item,marks[i]]
				if kind != "warden": variants[single] = true
				if kind != "rat":
					for j in range(i+1,marks.size()):
						variants[single+"~"+marks[j]] = true
	return variants.keys()
