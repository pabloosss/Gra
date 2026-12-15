extends RefCounted

# Item keys in saves have the form base, base~mark or base~mark~mark.
const WeaponData := preload("res://weapon_data.gd")
const SLOTS := {
	"helm":"head","seer_mask":"head","pants":"legs","runner_legs":"legs",
	"power":"charm","magic":"charm","bellheart":"charm",
	"ember_ring":"ring","iron_ring":"ring","well_ring":"ring",
	"seam_signet":"ring","slag_ring":"ring","miners_knot":"charm"
}
const MARKS := {
	"edge":["Ostrze","+1 do obrażeń broni białej i łuków"],
	"cinder":["Iskra","+1 do obrażeń kuli ognia i broni magicznej"],
	"herb":["Bylica","+1 do leczenia miksturą"]
}
const MASTERWORKS := {
	"seam_signet":{"icon":"iron_ring","depth":1,"edge":4,"herb":1},
	"slag_ring":{"icon":"ember_ring","depth":1,"cinder":4,"herb":1},
	"miners_knot":{"icon":"power","depth":3,"edge":2,"cinder":2,"herb":2}
}
const BASE_NAMES := {
	"iron_sample":"Ruda z wyrobiska",
	"helm":"Żelazny hełm","seer_mask":"Maska jasnowidza","pants":"Skórzane spodnie",
	"runner_legs":"Nogawice gońca","power":"Amulet siły","magic":"Amulet magii",
	"ember_ring":"Pierścień żaru","iron_ring":"Sygnet zbrojmistrza",
	"well_ring":"Pierścień źródła","potion":"Mikstura zdrowia","bellheart":"Głos Popiołu",
	"seam_signet":"Sygnet z żyły stali","slag_ring":"Pierścień żużlowy","miners_knot":"Węzeł Głębi"
}
const TIERS := ["Zwykły","Rytowany","Dwurytowy","Relikwia","Mistrzowski"]
const COLORS := [Color("#edddc5"),Color("#95dcca"),Color("#d4acfa"),Color("#ffc96d"),Color("#7fcbe9")]

static func base(item: String) -> String:
	return item.get_slice("~",0)

static func slot(item: String) -> String:
	var id := base(item)
	if not id.is_empty() and WeaponData.STATS.has(id):
		return "offhand" if WeaponData.stats(id).kind == "shield" else "melee_weapon"
	return SLOTS.get(id,"")

static func tier(item: String) -> int:
	if MASTERWORKS.has(item): return 4
	return 3 if item == "bellheart" else mini(item.count("~"),2)

static func title(item: String) -> String:
	var parts := item.split("~")
	var result: String = WeaponData.stats(parts[0]).name if WeaponData.STATS.has(parts[0]) else BASE_NAMES.get(parts[0],parts[0])
	for mark in parts.slice(1):
		if MARKS.has(mark): result += " · " + MARKS[mark][0]
	return result

static func texture(item: String) -> Texture2D:
	if item.is_empty(): return load("res://art/shop/starter_weapon.png")
	if item == "iron_sample": return load("res://art/mine/iron_sample.png")
	var icon: String = MASTERWORKS[item].icon if MASTERWORKS.has(item) else base(item)
	return load("res://art/shop/%s.png" % icon)

static func mark_bonus(p: Dictionary, mark: String) -> int:
	var bonus := 0
	for key in ["head","legs","charm","ring","melee_weapon","offhand"]:
		var item: String = p.get(key,"")
		if MASTERWORKS.has(item): bonus += int(MASTERWORKS[item].get(mark,0))
		elif mark in item.split("~").slice(1): bonus += 1
	return bonus

const LOOT_POOLS := {
	"rat":["pants","helm"],
	"skeleton":["helm","iron_ring","power"],
	"zombie":["seer_mask","magic","well_ring"],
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
