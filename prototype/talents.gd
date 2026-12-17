extends RefCounted

const Journey := preload("res://journey.gd")
const Town := preload("res://town.gd")
const Economy := preload("res://economy.gd")

# Columns are fractions of the panel width. The vertical axis uses five tiers.
# Prerequisites also define all the links drawn by the menu.
const TREES := [
	{"title":"Stal i unik","color":Color("#e79a76"),"slots":{
		"bleed":Vector2(0.25,0), "dodge":Vector2(0.75,0),
		"cleave":Vector2(0.125,1), "leech":Vector2(0.375,1),
		"counter":Vector2(0.625,1), "breath":Vector2(0.875,1),
		"frenzy":Vector2(0.18,2), "veil":Vector2(0.82,2),
		"interrupt":Vector2(0.5,3),
		"shockwave":Vector2(0.21,4), "execute":Vector2(0.79,4)
	}},
	{"title":"Żar i lód","color":Color("#edb365"),"slots":{
		"fan":Vector2(0.15,0), "twin":Vector2(0.49,0), "frost":Vector2(0.85,0),
		"blast":Vector2(0.35,1), "siphon":Vector2(0.63,1),
		"echo":Vector2(0.49,2), "frostbite":Vector2(0.85,2),
		"scatter":Vector2(0.15,2.7),
		"chain":Vector2(0.49,4), "shatter":Vector2(0.85,4)
	}},
]
const NODES := {
	"twin":{"title":"Dwie kule","level":2,"cost":1,"requires":[],
		"text":"Po 0,2 s leci druga kula ognia. Zadaje połowę obrażeń i nie zużywa dodatkowej many."},
	"blast":{"title":"Wybuch","level":3,"cost":1,"requires":["twin"],
		"text":"Pierwsza kula wybucha przy trafieniu. Inni wrogowie w promieniu 2,5\u00a0m otrzymują połowę obrażeń."},
	"siphon":{"title":"Żniwo many","level":3,"cost":1,"requires":["twin"],
		"text":"Każdy wróg zabity kulą ognia lub jej wybuchem przywraca 1 punkt many."},
	"echo":{"title":"Pełna moc","level":5,"cost":2,"requires":["blast","siphon"],
		"text":"Druga kula ognia zadaje pełne obrażenia. Koszt zaklęcia pozostaje bez zmian."},
	"bleed":{"title":"Krwawienie","level":2,"cost":1,"requires":[],
		"text":"Cios lub strzała powoduje krwawienie. Cel traci 1 pkt życia co sekundę przez 3 s. Trafienia odnawiają efekt."},
	"cleave":{"title":"Szeroki cios","level":3,"cost":1,"requires":["bleed"],
		"text":"Cios lub strzała trafia też najbliższego wroga w promieniu 2,5\u00a0m od celu za połowę obrażeń."},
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
		"text":"Po uniku przez 2 s nie otrzymujesz obrażeń od wrogów. Osłona nie uruchamia kolejnego uniku."},
	"interrupt":{"title":"Przełamanie","level":5,"cost":1,"requires":["leech","counter","frenzy","veil"],
		"text":"Traf bronią lub strzałą podczas zamachu wroga, by przerwać atak. Działa raz na 6 s. Bossowie są odporni."},
	"shockwave":{"title":"Fala uderzeniowa","level":6,"cost":2,"requires":["interrupt"],
		"text":"Po przerwaniu ataku zadajesz pełne obrażenia ciosu pozostałym wrogom w promieniu 2,5\u00a0m. Zastępuje Szeroki cios."},
	"execute":{"title":"Egzekucja","level":6,"cost":2,"requires":["interrupt"],
		"text":"Jeśli po ciosie lub strzale wróg ma do 25% życia, dobijasz go i odzyskujesz 5 pkt kondycji. Nie działa na bossów."},
	"fan":{"title":"Wachlarz","level":2,"cost":1,"requires":[],
		"text":"Po bokach kuli ognia lecą dwie dodatkowe kule. Każda zadaje połowę obrażeń bez dodatkowego kosztu many."},
	"scatter":{"title":"Rykoszet","level":3,"cost":1,"requires":["fan"],
		"text":"Każda boczna kula odbija się raz do najbliższego innego wroga w promieniu 2,5\u00a0m. Zachowuje obrażenia."},
	"chain":{"title":"Spopielenie","level":6,"cost":2,"requires":["scatter","echo"],
		"text":"Gdy główna lub druga kula zabije cel, wrogowie do 2,5\u00a0m dostają pełne obrażenia tej kuli. Jeden wybuch na trafienie."},
	"frost":{"title":"Szron","level":2,"cost":1,"requires":[],
		"text":"Główna i druga kula ognia spowalniają ruch trafionego wroga o połowę na 3 s."},
	"frostbite":{"title":"Okowy lodu","level":3,"cost":1,"requires":["frost"],
		"text":"Traf oszronionego wroga główną lub drugą kulą, by zatrzymać go na 1 s. Ten sam cel można zatrzymać co 5 s."},
	"shatter":{"title":"Roztrzaskanie","level":5,"cost":2,"requires":["frostbite"],
		"text":"Traf zamrożony cel główną lub drugą kulą. Odłamki ranią cel i wrogów w promieniu 2,5\u00a0m za połowę obrażeń kuli."}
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
