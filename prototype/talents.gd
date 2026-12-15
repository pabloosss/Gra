extends RefCounted

const Journey := preload("res://journey.gd")
const Town := preload("res://town.gd")
const Economy := preload("res://economy.gd")

# Roots open two paths. Either middle node unlocks the final talent.
const TREES := [
	{"title":"Ogień","color":Color("#ffb05c"),"ids":["twin","blast","siphon","echo"]},
	{"title":"Oręż","color":Color("#ff8c80"),"ids":["bleed","cleave","leech","frenzy"]},
	{"title":"Przetrwanie","color":Color("#71d7c3"),"ids":["dodge","counter","breath","veil"]},
]
const NODES := {
	"twin":{"title":"Dwie kule","level":2,"cost":1,"requires":[],
		"text":"Po 0,2 s leci druga kula ognia. Zadaje połowę obrażeń i nie zużywa dodatkowej many."},
	"blast":{"title":"Wybuch","level":3,"cost":1,"requires":["twin"],
		"text":"Pierwsza kula wybucha przy trafieniu. Inni wrogowie w promieniu 2,5 m otrzymują połowę obrażeń."},
	"siphon":{"title":"Żniwo many","level":3,"cost":1,"requires":["twin"],
		"text":"Każdy wróg zabity kulą ognia lub jej wybuchem przywraca 1 punkt many."},
	"echo":{"title":"Pełna moc","level":5,"cost":2,"requires":["blast","siphon"],
		"text":"Druga kula ognia zadaje pełne obrażenia. Koszt zaklęcia pozostaje bez zmian."},
	"bleed":{"title":"Krwawienie","level":2,"cost":1,"requires":[],
		"text":"Trafienie bronią białą lub łukiem zadaje dodatkowo 1 obrażenie co sekundę przez 3 s. Kolejne trafienia odświeżają krwawienie."},
	"cleave":{"title":"Szeroki cios","level":3,"cost":1,"requires":["bleed"],
		"text":"Cios lub strzała trafia też najbliższego wroga w promieniu 2,5 m od celu za połowę obrażeń."},
	"leech":{"title":"Wampiryzm","level":3,"cost":1,"requires":["bleed"],
		"text":"Trafienie krwawiącego wroga bronią białą lub łukiem przywraca 1 punkt życia. Działa raz na 4 s."},
	"frenzy":{"title":"Trzeci cios","level":5,"cost":2,"requires":["cleave","leech"],
		"text":"Co trzecie bezpośrednie trafienie bronią białą lub łukiem zadaje podwójne obrażenia."},
	"dodge":{"title":"Unik","level":2,"cost":1,"requires":[],
		"text":"Automatycznie unikasz pierwszego trafienia wroga. Unik odnawia się co 12 s."},
	"counter":{"title":"Odwet","level":3,"cost":1,"requires":["dodge"],
		"text":"Udany unik zadaje napastnikowi 2 obrażenia."},
	"breath":{"title":"Drugi oddech","level":3,"cost":1,"requires":["dodge"],
		"text":"Udany unik przywraca 2 punkty many i 5 punktów kondycji."},
	"veil":{"title":"Zasłona","level":5,"cost":2,"requires":["counter","breath"],
		"text":"Po uniku przez 2 s nie otrzymujesz obrażeń od wrogów. Osłona nie uruchamia kolejnego uniku."}
}

static func level(p: Dictionary) -> int:
	return Journey.level(p.get("xp",0))

static func budget(p: Dictionary) -> int:
	return Journey.THRESHOLDS.size()-1 if p.get("talent_training",false) else level(p)-1

static func available(p: Dictionary) -> int:
	var points := budget(p)
	for key in p.get("talents",[]):
		points -= NODES[key].cost
	return maxi(0,points)

static func blocked(p: Dictionary, key: String) -> String:
	if not NODES.has(key): return "Nieznany talent."
	var learned: Array = p.get("talents",[])
	if key in learned: return "Talent aktywny."
	var node: Dictionary = NODES[key]
	if not p.get("talent_training",false) and level(p) < node.level:
		return "Wymagany poziom %d." % node.level
	var parents: Array = node.requires
	if not parents.is_empty() and not parents.any(func(id): return id in learned):
		var names := PackedStringArray()
		for id in parents: names.append(NODES[id].title)
		return "Wymaga talentu %s." % " lub ".join(names)
	if available(p) < node.cost: return "Brakuje punktów talentów."
	if p.get("hp",1) <= 0: return "Najpierw odrodź postać."
	return ""

static func reset_blocked(p: Dictionary) -> String:
	if p.get("talents",[]).is_empty(): return "Brak wydanych punktów."
	if p.get("hp",0) <= 0: return "Najpierw odrodź postać."
	if p.get("talent_training",false):
		if p.p.distance_to(Economy.CHEST) <= Economy.REACH: return ""
		return "Podejdź do skrzyni treningowej."
	if Town.safe(p.p): return ""
	return "Wróć do azylu w osadzie."

# Replay the server's purchase order. Saves predating talents keep all earned points.
static func restore(p: Dictionary, saved: Variant) -> Array:
	var learned := []
	if saved is Array:
		var profile := {"xp":p.xp,"talent_training":p.talent_training,"talents":learned}
		for key in saved:
			if key is String and blocked(profile,key).is_empty(): learned.append(key)
	return learned
