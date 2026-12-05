extends RefCounted

# Item keys in saves have the form base, base~mark or base~mark~mark.
const SLOTS := {
	"helm":"head","seer_mask":"head","pants":"legs","runner_legs":"legs",
	"power":"charm","magic":"charm","bellheart":"charm",
	"ember_ring":"ring","iron_ring":"ring","well_ring":"ring"
}
const MARKS := {
	"edge":["Ostrze","+1 do obrażeń miecza"],
	"cinder":["Iskra","+1 do obrażeń kuli ognia"],
	"herb":["Bylica","+1 do leczenia miksturą"]
}
const BASE_NAMES := {
	"helm":"Żelazny hełm","seer_mask":"Maska jasnowidza","pants":"Skórzane spodnie",
	"runner_legs":"Nogawice gońca","power":"Amulet siły","magic":"Amulet magii",
	"ember_ring":"Pierścień żaru","iron_ring":"Sygnet zbrojmistrza",
	"well_ring":"Pierścień źródła","potion":"Mikstura zdrowia","bellheart":"Głos Popiołu"
}
const TIERS := ["Zwykły","Rytowany","Dwurytowy","Relikwia"]
const COLORS := [Color("#edddc5"),Color("#95dcca"),Color("#d4acfa"),Color("#ffc96d")]

static func base(item: String) -> String:
	return item.get_slice("~",0)

static func slot(item: String) -> String:
	return SLOTS.get(base(item),"")

static func tier(item: String) -> int:
	return 3 if item == "bellheart" else mini(item.count("~"),2)

static func title(item: String) -> String:
	var parts := item.split("~")
	var result: String = BASE_NAMES.get(parts[0],parts[0])
	for mark in parts.slice(1):
		result += " · " + MARKS[mark][0]
	return result

static func texture(item: String) -> Texture2D:
	return load("res://art/shop/%s.png" % base(item))

static func mark_bonus(p: Dictionary, mark: String) -> int:
	var bonus := 0
	for key in ["head","legs","charm","ring"]:
		if mark in str(p.get(key,"")).split("~").slice(1): bonus += 1
	return bonus

const LOOT_POOLS := {
	"rat":["pants","helm","power"],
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
