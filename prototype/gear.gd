extends RefCounted

const L := preload("res://language.gd")
# Item keys in saves have the form base, base~mark or base~mark~mark.
const TrinketArt := preload("res://trinket_art.gd")
const WeaponData := preload("res://weapon_data.gd")
const SIGNATURES := WeaponData.SIGNATURES
const LEGEND_EFFECTS := {
	"bellheart":"Wypicie mikstury zdrowia odnawia też 3 pkt many.",
	"miners_knot":"Wypicie mikstury zdrowia odnawia też 4 pkt kondycji.",
	"pyre_axe":"Zwykły cios zadaje też 40% obrażeń najbliższemu wrogowi w promieniu 2 m od celu.",
	"oath_blade":"Trafienie ripostą odnawia 1 pkt życia i 3 pkt kondycji.",
	"star_staff":"Naładowany pocisk przy trafieniu zwraca 2 pkt many.",
	"thorn_bow":"Zwykła strzała przebija cel i zadaje 60% obrażeń drugiemu wrogowi do 7 m za nim.",
	"dusk_dagger":"Cios zadaje 2 dodatkowe obrażenia, gdy cel ma najwyżej połowę życia.",
	"grave_wand":"Zabicie głównym pociskiem odnawia 1 pkt życia i 2 pkt many. Iskra nie daje tej premii."
}
const SLOTS := {
	"arcanist_robe":"armor","weave_legs":"legs",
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
	"arcanist_robe":"Szata zaklinacza","weave_legs":"Nogawice splotu",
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
	"weave_legs":Rarity.RARE,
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

static func legend_effect(item: String) -> String:
	return L.t(LEGEND_EFFECTS.get(base(item),""))

const STYLE_LABELS := {"melee":"Walka wręcz","caster":"Magia","agility":"Zręczność","universal":"Uniwersalne"}
const STYLE_COLORS := {"melee":Color("#ffb37d"),"caster":Color("#b9abff"),
	"agility":Color("#8ce1ba"),"universal":Color("#dacdb0")}
const PHYSICAL := ["power","iron_ring","seam_signet","leather_gloves"]

# Affinities guide shopping and loot. They never restrict equipping or loading old items.
static func style(item: String) -> String:
	var id := base(item)
	if WeaponData.STATS.has(id):
		match WeaponData.scaling(id):
			"spell_power": return "caster"
			"dexterity": return "agility"
			_: return "melee"
	if id in PHYSICAL or id in ["helm","iron_armor"]: return "melee"
	if id in ["leather_armor","runner_legs"]: return "agility"
	if id in ["arcanist_robe","weave_legs","seer_mask","mage_gloves","magic","well_ring","ember_ring","slag_ring"]:
		return "caster"
	return "universal"

static func fits_style(item: String, preferred: String) -> bool:
	var group := style(item)
	return preferred.is_empty() or preferred == group or group == "universal" or (preferred == "agility" and base(item) in PHYSICAL)

static func style_label(item: String) -> String:
	return L.t(STYLE_LABELS[style(item)])

static func style_color(item: String) -> Color:
	return STYLE_COLORS[style(item)]

static func slot(item: String) -> String:
	var id := base(item)
	if not id.is_empty() and WeaponData.STATS.has(id):
		return "offhand" if WeaponData.stats(id).kind == "shield" else "melee_weapon"
	return SLOTS.get(id,"")

static func rune_count(item: String) -> int:
	return mini(item.count("~"),2)

static func tier(item: String) -> int:
	if LEGEND_EFFECTS.has(base(item)): return Rarity.LEGENDARY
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
	if WeaponData.SILHOUETTES.has(icon) or icon in ["portal_scroll","arcanist_robe","weave_legs"]:
		return "res://art/shop/%s.svg" % icon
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
	"zombie":["seer_mask","magic","well_ring","arcanist_robe"],
	"orc":["helm","iron_ring","power","iron_armor"],
	"orc_archer":["runner_legs","power","iron_ring","leather_gloves"],
	"orc_mage":["seer_mask","well_ring","magic","mage_gloves","weave_legs","arcanist_robe"],
	"warden":["ember_ring","iron_ring","runner_legs","weave_legs","iron_armor"]
}

# This second roll only occurs after the enemy has dropped an item. Quests,
# training and guaranteed two-rune prizes do not use these probabilities.
const HUNTS := {
	"orc":["pyre_axe","oath_blade"], "orc_archer":["thorn_bow","dusk_dagger"],
	"orc_mage":["star_staff","grave_wand"]
}

static func encounter_roll(kind: String, chance := randf()) -> String:
	if kind == "warden" and chance < 0.12: return SIGNATURES.values().pick_random()
	if HUNTS.has(kind) and chance < 0.02: return HUNTS[kind].pick_random()
	return roll(kind)

static func roll(kind: String) -> String:
	var pool: Array = LOOT_POOLS[kind]
	var item: String = pool.pick_random()
	var marks := MARKS.keys()
	match style(item):
		"caster": marks.erase("edge")
		"melee","agility": marks.erase("cinder")
	marks.shuffle()
	var count := 1
	if kind == "warden" or (kind != "rat" and randf() < 0.25): count = 2
	var chosen := marks.slice(0,count)
	chosen.sort()
	return item + "~" + "~".join(chosen)


# The practice chest can still reproduce legacy and hybrid rolls.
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
