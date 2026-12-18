extends RefCounted

const Journey := preload("res://journey.gd")
const Town := preload("res://town.gd")
const Economy := preload("res://economy.gd")

const Classes := preload("res://hero_classes.gd")

# Each track lists four tiers. Two neighboring nodes lead to either choice
# beneath a fork, or to the closest node if both rows have two alternatives.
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

const NODES := {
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

# Geometry, prerequisites, level and price come from one class-specific layout.
static var layouts := build_layouts()

static func build_layouts() -> Dictionary:
	var all := {}
	for profession in TRACKS:
		var branches := []
		var nodes := {}
		for track in TRACKS[profession]:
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
					data.level = [2,3,5,7][tier]
					data.cost = 2 if tier >= 2 else 1
					nodes[key] = data
				previous = row
			branches.append({"title":track[0],"color":Color(track[1]),"slots":slots})
		all[profession] = {"trees":branches,"nodes":nodes}
	return all

static func trees(p: Dictionary) -> Array:
	return layouts[Classes.id(p)].trees

static func node(p: Dictionary, key: String) -> Dictionary:
	if p.has("class_id") and not TRACKS.has(p.class_id): return {}
	return layouts[Classes.id(p)].nodes.get(key,{})

static func level(p: Dictionary) -> int:
	return Journey.level(p.get("xp",0))

static func budget(p: Dictionary) -> int:
	return Journey.THRESHOLDS.size()-1 if p.get("talent_training",false) else level(p)-1

static func available(p: Dictionary) -> int:
	var points := budget(p)
	for key in p.get("talents",[]):
		points -= int(node(p,key).get("cost",0))
	return maxi(0,points)

static func blocked(p: Dictionary, key: String) -> String:
	var node := node(p,key)
	if node.is_empty(): return "Talent niedostępny dla tej klasy."
	var learned: Array = p.get("talents",[])
	if key in learned: return "Talent aktywny."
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
	if p.has("class_id") and not TRACKS.has(p.class_id): return learned
	if saved is Array:
		var profile := {"class_id":Classes.id(p),"xp":p.xp,"talent_training":p.talent_training,"talents":learned}
		for key in saved:
			if key is String and blocked(profile,key).is_empty(): learned.append(key)
	return learned
