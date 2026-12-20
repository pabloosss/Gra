extends RefCounted

const L := preload("res://language.gd")
const Journey := preload("res://journey.gd")
const Town := preload("res://town.gd")
const Economy := preload("res://economy.gd")

const Classes := preload("res://hero_classes.gd")

const Physical := preload("res://physical_paths.gd")
const Magic := preload("res://magic_paths.gd")
const Active := preload("res://skill_paths.gd")
const SCHEMA := 2
const MAX_POINTS := 60
const MAX_RANK := 3
const BUDGET := [0,4,10,16,22,29,36,44,52,MAX_POINTS]
const LEVELS := [2,2,3,4,5,6,7]
const REQUIRED_POINTS := [0,1,2,3,6,10,14]

# Keep original paths intact, including the two parallel frost forks.
const TRACKS := {
	"barbarian":[
		["Szał berserkera","#ff9662",[["bleed"],["cleave","leech"],["frenzy"],["rage","reap"]]],
		["Łamacz szyków","#e7c48a",[["dodge"],["counter","breath"],["interrupt"],["shockwave","execute"]]]],
	"knight":[
		["Mur tarcz","#ffc26c",[["block"],["aegis","cleave"],["interrupt"],["shockwave","execute"]]],
		["Straż przysięgi","#8acffa",[["dodge"],["breath","counter"],["veil"],["frenzy","reap"]]]],
	"mage":[
		["Splot płomieni","#ffa463",[["twin"],["blast","siphon"],["echo"],["chain","nova"]]],
		["Lód i rozproszenie","#80dcff",[["frost"],["frostbite","fan"],["shatter","scatter"],["prism"]]]],
	"ranger":[
		["Sokole oko","#8fdfa9",[["volley"],["ricochet","pin"],["barrage"],["frenzy","execute"]]],
		["Trop krwi","#e5c27e",[["bleed"],["hunt","leech"],["interrupt"],["shockwave","dodge"]]]],
	"rogue":[
		["Ostrza z zaułka","#e98893",[["ambush"],["venom","bleed"],["frenzy"],["execute","reap"]]],
		["Taniec cieni","#ce9dff",[["dodge"],["counter","breath"],["veil"],["flicker","interrupt"]]]],
	"necromancer":[
		["Klątwy i rozkład","#cc96ff",[["curse"],["drain","corpse"],["souls"],["ghost","gorge"]]],
		["Straż grobowca","#71eac7",[["bone"],["thorns","siphon"],["grave"],["lich","revenant"]]]],
}

const ORIGINAL := {
	"twin":{"title":"Dwie kule","text":"Po 0,2 s leci druga kula ognia. Zadaje połowę obrażeń i nie zużywa dodatkowej many."},
	"blast":{"title":"Wybuch","text":"Pierwsza kula wybucha przy trafieniu. Inni wrogowie w promieniu 2,5\u00a0m otrzymują połowę obrażeń."},
	"siphon":{"title":"Żniwo many","text":"Każdy wróg zabity kulą ognia lub jej wybuchem przywraca 1 punkt many."},
	"echo":{"title":"Pełna moc","text":"Druga kula ognia zadaje pełne obrażenia. Koszt zaklęcia pozostaje bez zmian."},
	"bleed":{"title":"Krwawienie","text":"Cios lub strzała powoduje krwawienie. Cel traci 1 pkt życia co sekundę przez 3 s. Trafienia odnawiają efekt."},
	"cleave":{"title":"Szeroki cios","text":"Cios lub strzała trafia też najbliższego wroga w promieniu 2,5\u00a0m od celu za połowę obrażeń."},
	"leech":{"title":"Wampiryzm","text":"Trafienie krwawiącego wroga bronią białą lub łukiem przywraca 1 punkt życia. Działa raz na 4 s."},
	"frenzy":{"title":"Trzeci cios","text":"Co trzecie bezpośrednie trafienie bronią białą lub łukiem zadaje podwójne obrażenia."},
	"dodge":{"title":"Unik","text":"Automatycznie unikasz pierwszego trafienia wroga. Unik odnawia się co 12 s."},
	"counter":{"title":"Odwet","text":"Udany unik zadaje napastnikowi 2 obrażenia."},
	"breath":{"title":"Drugi oddech","text":"Udany unik przywraca 2 punkty many i 5 punktów kondycji."},
	"veil":{"title":"Zasłona","text":"Po uniku przez 2 s nie otrzymujesz obrażeń od wrogów. Osłona nie uruchamia kolejnego uniku."},
	"interrupt":{"title":"Przełamanie","text":"Traf bronią lub strzałą podczas zamachu wroga, by przerwać atak. Działa raz na 6 s. Bossowie są odporni."},
	"shockwave":{"title":"Fala uderzeniowa","text":"Po przerwaniu ataku zadajesz pełne obrażenia ciosu pozostałym wrogom w promieniu 2,5\u00a0m. Zastępuje Szeroki cios."},
	"execute":{"title":"Egzekucja","text":"Jeśli po ciosie lub strzale wróg ma do 25% życia, dobijasz go i odzyskujesz 5 pkt kondycji. Nie działa na bossów."},
	"fan":{"title":"Wachlarz","text":"Po bokach kuli ognia lecą dwie dodatkowe kule. Każda zadaje połowę obrażeń bez dodatkowego kosztu many."},
	"scatter":{"title":"Rykoszet","text":"Każda boczna kula odbija się raz do najbliższego innego wroga w promieniu 2,5\u00a0m. Zachowuje obrażenia."},
	"chain":{"title":"Spopielenie","text":"Gdy główna lub druga kula zabije cel, wrogowie do 2,5\u00a0m dostają pełne obrażenia tej kuli. Jeden wybuch na trafienie."},
	"frost":{"title":"Szron","text":"Główna i druga kula ognia spowalniają ruch trafionego wroga o połowę na 3 s."},
	"frostbite":{"title":"Okowy lodu","text":"Traf oszronionego wroga główną lub drugą kulą, by zatrzymać go na 1 s. Ten sam cel można zatrzymać co 5 s."},
	"shatter":{"title":"Roztrzaskanie","text":"Traf zamrożony cel główną lub drugą kulą. Odłamki ranią cel i wrogów w promieniu 2,5\u00a0m za połowę obrażeń kuli."},
	"hunt":{"title":"Pościg","text":"Trafienie krwawiącego wroga główną strzałą odnawia 3 pkt kondycji."},
	"thorns":{"title":"Odłamki kości","text":"Gdy wróg rozbije kościany pancerz, odłamki ranią wrogów do 2,5 m za połowę obrażeń kuli ognia."},
	"grave":{"title":"Całun","text":"Rozbicie kościanego pancerza chroni cię przed kolejnymi trafieniami przez 2 s."},
	"lich":{"title":"Filakterium","text":"Śmiertelny cios zużywa 4 pkt many i zostawia ci 1 pkt życia. Działa raz na 60 s."},
	"revenant":{"title":"Zemsta","text":"Po rozbiciu kościanego pancerza widmo uderza napastnika za pełne obrażenia kuli ognia."},
	"rage":{"title":"Szał","text":"Gdy masz najwyżej połowę życia, trafienie bronią białą zwraca cały koszt zamachu."},
	"reap":{"title":"Żniwa","text":"Zabicie bezpośrednio bronią białą przywraca 2 pkt życia i 3 pkt kondycji."},
	"block":{"title":"Parowanie","text":"Z tarczą blokujesz cios wroga co 8 s. Blok odbija 2 obrażenia w napastnika."},
	"aegis":{"title":"Bastion","text":"Po parowaniu tarczą zyskujesz 2 s niewrażliwości i odzyskujesz 5 pkt kondycji."},
	"volley":{"title":"Salwa","text":"Z łuku wystrzeliwujesz dwie dodatkowe strzały na boki. Każda zadaje połowę obrażeń."},
	"pin":{"title":"Przygwożdżenie","text":"Główna strzała zatrzymuje cel na 2 s. Działa co 5 s na ten sam cel, poza bossami."},
	"ricochet":{"title":"Odbicie","text":"Główna strzała trafia też najbliższego innego wroga do 2,5 m za połowę obrażeń."},
	"barrage":{"title":"Deszcz strzał","text":"Co trzeci strzał z łuku po 0,2 s powtarza całą salwę w tym samym kierunku za darmo."},
	"ambush":{"title":"Zasadzka","text":"Trafienie sztyletem lub kordzikiem w cel z pełnym życiem zadaje podwójne obrażenia."},
	"venom":{"title":"Zatrucie","text":"Sztylet i kordzik zatruwają cel na 4 s. Trucizna odbiera 1 pkt życia co sekundę."},
	"flicker":{"title":"Krok cienia","text":"Przez 5 s po uniku pierwszy cios sztyletem lub kordzikiem zadaje podwójne obrażenia."},
	"nova":{"title":"Krąg mrozu","text":"Rzucenie kuli ognia zatrzymuje wrogów do 2,5 m od ciebie na 1 s. Działa co 6 s."},
	"prism":{"title":"Pryzmat","text":"Kostury i różdżki wysyłają dwa dodatkowe pociski na boki za połowę obrażeń."},
	"curse":{"title":"Klątwa","text":"Zaklęcia i broń magiczna przeklinają cel na 4 s. Twoje kolejne trafienia magią zadają mu o połowę więcej obrażeń."},
	"drain":{"title":"Wyssanie","text":"Trafienie własnego przeklętego celu magią przywraca 1 pkt życia. Działa co 3 s."},
	"corpse":{"title":"Wybuch zwłok","text":"Gdy zabijasz magią, zwłoki eksplodują. Wrogowie do 2,5 m tracą połowę obrażeń trafienia."},
	"souls":{"title":"Zbiór dusz","text":"Po zabiciu magią odzyskujesz 2 pkt many. Wybuch zwłok i widma nie wyzwalają tego efektu."},
	"ghost":{"title":"Widmo","text":"Wróg zabity magią posyła widmo w najbliższego wroga do 6 m. Widmo zadaje obrażenia kuli ognia."},
	"bone":{"title":"Kościany pancerz","text":"Zabicie magią daje kościaną osłonę. Blokuje następne trafienie wroga. Osłony się nie kumulują."},
	"gorge":{"title":"Uczta","text":"Zabicie magią przywraca 2 pkt życia. Nadmiar leczenia zamienia się w manę."},
}

static var NODES := catalogue()
static var layouts := build_layouts()

static func catalogue() -> Dictionary:
	var all := ORIGINAL.duplicate(true)
	all.merge(Physical.NODES)
	all.merge(Magic.NODES)
	for key in Active.NODES:
		all[key] = {"title":Active.NODES[key][0],"text":Active.describe(key,1,false)}
	return all

static func build_layouts() -> Dictionary:
	var all := {}
	for profession in TRACKS:
		var branches := []
		var nodes := {}
		var tracks: Array = TRACKS[profession].duplicate(true)
		var extras: Array = Magic.EXTRAS[profession] if Magic.EXTRAS.has(profession) else Physical.EXTRAS[profession]
		for i in 2:
			var end: Array = extras[i]
			tracks[i][2].append_array([[end[0]],[end[1],end[2]],[end[3]]])
		var spec: Array = Active.BRANCHES[profession]
		var keys: Array = spec[3].map(func(key): return spec[2]+"_"+key)
		tracks.append([spec[0],spec[1],[[keys[0]],[keys[1],keys[2]],[keys[3]],[keys[4],keys[5]],
			[keys[6]],[keys[7],keys[8]],[keys[9]]]])
		for track in tracks:
			var slots := {}
			var previous := []
			for tier in track[2].size():
				var row: Array = track[2][tier]
				for i in row.size():
					var key: String = row[i]
					var data: Dictionary = NODES[key].duplicate()
					var fork := row.size() == 2
					slots[key] = Vector2(0.25 + 0.5*i if fork else 0.5,tier)
					data.requires = [previous[i]] if fork and previous.size() == 2 else previous
					data.level = LEVELS[tier]
					data.cost = 1
					data.tier = tier
					data.branch = branches.size()
					data.max_rank = MAX_RANK
					nodes[key] = data
				previous = row
			branches.append({"title":track[0],"color":Color(track[1]),"slots":slots})
		all[profession] = {"trees":branches,"nodes":nodes}
	return all

static func trees(p: Dictionary) -> Array:
	return layouts[Classes.id(p)].trees

static func info(p: Dictionary, key: String) -> Dictionary:
	if p.has("class_id") and not TRACKS.has(p.class_id): return {}
	return layouts[Classes.id(p)].nodes.get(key,{})

static func rank(p: Dictionary, key: String) -> int:
	return p.get("talents",[]).count(key)

static func describe(p: Dictionary, key: String, at: int) -> String:
	if info(p,key).is_empty() or at < 1 or at > MAX_RANK: return ""
	if Active.NODES.has(key): return Active.describe(key,at)
	var options: Array = Magic.UPGRADES.get(key,Physical.UPGRADES.get(key,[]))
	if at <= options.size() and not options[at-1].is_empty(): return L.t(options[at-1])
	return L.t(NODES[key].text)

static func node(p: Dictionary, key: String) -> Dictionary:
	var data := info(p,key).duplicate()
	if not data.is_empty():
		data.title = L.t(data.title)
		data.rank = rank(p,key)
		data.text = describe(p,key,mini(data.rank+1,MAX_RANK))
	return data

static func level(p: Dictionary) -> int:
	return Journey.level(p.get("xp",0))

static func budget(p: Dictionary) -> int:
	return MAX_POINTS if p.get("talent_training",false) else BUDGET[level(p)-1]

static func available(p: Dictionary) -> int:
	return maxi(0,budget(p)-p.get("talents",[]).size())

static func spent(p: Dictionary, branch: int, before_tier := 7) -> int:
	var total := 0
	var nodes: Dictionary = layouts[Classes.id(p)].nodes
	for key in p.get("talents",[]):
		var data: Dictionary = nodes.get(key,{})
		if not data.is_empty() and data.branch == branch and data.tier < before_tier: total += 1
	return total

static func blocked(p: Dictionary, key: String) -> String:
	var data := info(p,key)
	if data.is_empty(): return L.t("Talent niedostępny dla tej klasy.")
	if rank(p,key) >= MAX_RANK: return L.t("Osiągnięto maksymalną rangę.")
	if not p.get("talent_training",false) and level(p) < data.level:
		return L.t("Wymagany poziom %d.") % data.level
	var parents: Array = data.requires
	var learned: Array = p.get("talents",[])
	if not parents.is_empty() and not parents.any(func(id): return id in learned):
		var names := PackedStringArray()
		for id in parents: names.append(L.t(NODES[id].title))
		return L.t("Wymaga talentu %s.") % L.t(" lub ").join(names)
	var required: int = REQUIRED_POINTS[data.tier]
	if required and spent(p,data.branch,data.tier) < required:
		return L.t("Wydaj łącznie %d pkt wyżej w tej gałęzi.") % required
	if available(p) < data.cost: return L.t("Brakuje punktów talentów.")
	if p.get("hp",1) <= 0: return L.t("Najpierw odrodź postać.")
	return ""

static func reset_blocked(p: Dictionary) -> String:
	if p.get("talents",[]).is_empty(): return L.t("Brak wydanych punktów.")
	if p.get("hp",0) <= 0: return L.t("Najpierw odrodź postać.")
	if p.get("talent_training",false):
		if p.p.distance_to(Economy.CHEST) <= Economy.REACH: return ""
		return L.t("Podejdź do skrzyni treningowej.")
	if Town.safe(p.p): return ""
	return L.t("Wróć do azylu w osadzie.")

# Replay each purchase in order, ignoring invalid entries. Old saves had
# at most one copy of each talent, independent of the old one/two-point cost.
static func restore(p: Dictionary, saved: Variant, legacy := false) -> Array:
	var learned := []
	if p.has("class_id") and not TRACKS.has(p.class_id): return learned
	if saved is Array:
		var profile := {"class_id":Classes.id(p),"xp":p.xp,"talent_training":p.get("talent_training",false),"talents":learned}
		for key in saved:
			if learned.size() >= budget(profile): break
			if key is String and not (legacy and key in learned) and blocked(profile,key).is_empty(): learned.append(key)
	return learned

# A second route through a fork may have been purchased after a child.
# Replay by tier so removing the original parent keeps that child valid.
static func refunded(p: Dictionary, key: String) -> Array:
	var learned: Array = p.talents.duplicate()
	learned.erase(key)
	var nodes: Dictionary = layouts[Classes.id(p)].nodes
	learned.sort_custom(func(a,b): return nodes[a].tier < nodes[b].tier)
	return learned

static func refund_blocked(p: Dictionary, key: String) -> String:
	if rank(p,key) == 0: return L.t("Nie wydano tu punktów.")
	var reason := reset_blocked(p)
	if not reason.is_empty(): return reason
	var updated := refunded(p,key)
	if restore(p,updated).size() != updated.size(): return L.t("Najpierw cofnij zależny talent.")
	return ""
