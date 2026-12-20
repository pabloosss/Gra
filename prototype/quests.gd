extends RefCounted

const L := preload("res://language.gd")

const Journey := preload("res://journey.gd")
const Bag := preload("res://backpack.gd")
const STORY := "Dzwonnica"
const STORY_TITLE := "Milczący dzwon"

# Quest keys persist independently of the town NPC who offers them.
const RAID := "CzerwonyRozkaz"
const RINGS := {"claim_steel":"iron_ring~edge~herb","claim_ember":"ember_ring~cinder~herb"}
const ORDERS := {
	"name":"Warta", "title":"Czerwony rozkaz", "location":"Brama osady",
	"meet":"Zapytaj Wartę o ostatni wpis w księdze.",
	"offer":"Czerwonego wosku używa orczy mag. Nasz goniec śledził go aż do spalonej wsi. Wrócił sam koń. Znajdź torbę gońca przy wraku wozu i dowiedz się, gdzie uderzą orkowie.",
	"steps":["Wypalona wieś · przeszukaj torbę gońca [E].","Obóz orków · pokonaj orczego maga.","Obóz orków · zabierz rozkaz spod sztandaru [E]."],
	"hints":[
		"Za młynem idź w prawo. Obejdź spaloną chatę. Przy kole wozu leży torba z czerwoną klapą.",
		"W torbie leży odcisk pieczęci z dwoma kłami. Taki sam znak wisi nad obozem na wschód od wozu. Mag pilnuje namiotów.",
		"Mag strzegł skrzyni pod czerwonym sztandarem. Miń ognisko i zabierz zwój między namiotami."
	],
	"reminders":[
		"Goniec chował listy pod czerwoną klapą torby. Sprawdź, co ocalało z pożaru.",
		"Dwa kły? Zwiadowcy widzieli taki sztandar w lesie za wsią. Jeśli wywabisz maga z obozu, uważaj na łucznika.",
		"Pieczęć mamy, ale wciąż nie znamy celu napadu. Wróć po rozkaz, zanim orkowie zwiną obóz."
	],
	"return":"Zanieś rozkaz Warcie przy bramie osady.",
	"ready":"„O świcie spalić młyn”. Mamy jeszcze noc, żeby urządzić zasadzkę. Weź jeden z tych pierścieni. Drugi zostawię temu, kto obejmie wartę przy żarnach.",
	"thanks":"Łucznicy są już na miejscu. O świcie orkowie zastaną przy młynie całą straż.",
	"gold":14, "xp":12
}

static func orders_unlocked(states: Dictionary) -> bool:
	return progress(states,"Strazniczka") > goal("Strazniczka")

static func job_for(id: String) -> Dictionary:
	return ORDERS if id == RAID else JOBS.get(id,{})

# Warta offers several quests. A reward always takes priority over a new offer.
static func marker(npc: String, states: Dictionary, contract: Dictionary, chapel: int, story_accepted: bool) -> String:
	if not JOBS.has(npc): return ""
	var stage := progress(states,npc)
	if stage == goal(npc): return "?"
	var available := stage < 0
	var active := stage >= 0 and stage < goal(npc)
	if npc == "Strazniczka":
		if orders_unlocked(states):
			var raid := progress(states,RAID)
			if raid == goal(RAID): return "?"
			available = available or raid < 0
			active = active or (raid >= 0 and raid < goal(RAID))
		var mine: String = contract.get("state","idle")
		if mine == "ready" or (story_accepted and chapel == 2): return "?"
		if not story_accepted and chapel == 0: available = true
		if mine == "idle" and (contract.get("clears",0) == 0 or chapel == 2): available = true
		active = active or story_accepted or mine == "active"
	if available: return "!"
	return "active" if active else ""

# Missing key = offered. Each finished objective advances one step.
# The step after the last objective records a paid reward.
const JOBS := {
	"Kupiec":{
		"name":"Dobromir", "title":"Ziarno na zimę", "location":"Skład broni w obozie",
		"meet":"Porozmawiaj z Dobromirem przy stojaku z bronią [E].",
		"offer":"Dwa worki żyta dzielą nas od głodnej zimy. Szczury już przegryzły pierwszy sznur. Zabij dwa przy młynie, a mój woźnica zabierze ziarno, zanim zwęszą je następne.",
		"steps":["Spalony Młyn · pokonaj dwa szczury (0/2).","Spalony Młyn · pokonaj jeszcze jednego szczura (1/2)."],
		"hints":["Wyjdź przez bramę przy Warcie i idź traktem do młyna. Pierwszego szczura wypatruj na skraju drogi.","Obejdź młyn. Kolejne szczury żerują przy rozsypanym ziarnie za budynkiem."],
		"reminders":["Woźnica czeka na mój znak. Najpierw oczyść drogę pod młynem.","Jeden mniej. Drugi dobrał się do worków za młynem. Obejdź budynek od strony pola."],
		"return":"Wróć do Dobromira do składu broni w obozie.",
		"ready":"Wóz już wrócił. Przy pierwszym worku sznur przegryziony do ostatniej nitki, ale ziarno całe. Jutro pieczemy chleb.",
		"thanks":"Słyszysz żarna? Jutro w osadzie będzie świeży chleb.",
		"gold":8, "xp":4
	},
	"Zielarka":{
		"name":"Ruta", "title":"Ziele z pogorzeliska", "location":"Szałas zielarki",
		"meet":"Porozmawiaj z Rutą przy szałasie zielarki [E].",
		"offer":"Ostatnim naparem ocuciłam chłopca spod młyna. Potrzebuję świeżego srebrnika. Zerwij jedną gałązkę przy spalonej chacie. Korzeń zostaw w ziemi, a starczy nam na całą zimę.",
		"steps":["Wypalona wieś · zerwij srebrnik przy ruinie [E]."],
		"hints":["Za młynem skręć na rozstajach w prawo. Podejdź do jasnych kwiatów przed drzwiami spalonego domu i naciśnij [E]. Gałązka zapisze się w dzienniku."],
		"reminders":["Srebrnik ma pięć łodyg i kwiaty jasne jak księżyc. Chwyć tuż pod kwiatem, żeby oszczędzić korzeń."],
		"return":"Zanieś gałązkę Rucie przy szałasie zielarki.",
		"ready":"Tak, to srebrnik. Patrz, jak niebieszczeje po zanurzeniu. Pij powoli. Nawet kiedy napar wystygnie, pomieścisz w sobie więcej magii.",
		"thanks":"Odłamałam sadzonkę dla siebie. Może za rok srebrnik zakwitnie i tutaj.",
		"gold":5, "xp":5, "mana":2
	},
	"Strazniczka":{
		"name":"Warta", "title":"Ostatni meldunek", "location":"Brama osady",
		"meet":"Porozmawiaj z Wartą przy bramie osady [E].",
		"offer":"Brat zapisywał imiona poległych, aż sam nie wrócił z warty. Na cmentarzu zostawił księgę. Pokonaj kościanego wartownika i zabierz ją z pulpitu. Nie pozwolę, żeby po tych ludziach został tylko popiół.",
		"steps":["Cmentarz · pokonaj jednego kościanego wartownika.","Cmentarz · zabierz księgę z pulpitu [E]."],
		"hints":["Na rozstajach za młynem skręć w lewo, między nagrobki. Pokonaj jednego z kościanych wartowników na cmentarzu.","Zostań na cmentarzu. Między pierwszymi rzędami nagrobków stoi drewniany pulpit. Podejdź do otwartej księgi i naciśnij [E]."],
		"reminders":["Kościany wartownik stoi między nami a księgą. Rozbij mu kości, zanim sięgniesz po meldunek.","Droga wolna? Księga powinna wciąż leżeć otwarta na drewnianym pulpicie."],
		"return":"Zanieś księgę Warcie przy bramie osady.",
		"ready":"To pismo mojego brata. Przy ostatnim nazwisku odcisnął kciuk w czerwonym wosku. Dziwne. Nasi gońcy używają czarnego.",
		"thanks":"Przepisuję imiona poległych. Przy tej bramie każdy z nich będzie miał swoją tabliczkę.",
		"gold":12, "xp":8
	}
}

static func progress(states: Dictionary, npc: String) -> int:
	return states.get(npc,-1)

static func goal(npc: String) -> int:
	return job_for(npc).steps.size()

static func objective(npc: String, stage: int) -> String:
	var job := job_for(npc)
	if stage < 0: return job.meet
	if stage == goal(npc): return job["return"]
	if stage > goal(npc): return "Nagroda odebrana."
	return job.steps[stage]

static func discovery(id: String, stage: int) -> String:
	if id == RAID:
		if stage == 1: return "W torbie jest pieczęć z dwoma kłami. Pokonaj maga w obozie na wschodzie."
		if stage == 3: return "„O świcie spalić młyn”. Ostrzeż Wartę przy bramie osady."
	if id == "Strazniczka": return "Na ostatniej stronie księgi widać czerwony wosk. Pokaż ją Warcie."
	if id == "Zielarka": return "Gałązka srebrnika lśni w dłoni. Zanieś ją Rucie w osadzie."
	return objective(id,stage)

static func reward_text(npc: String) -> String:
	var job := job_for(npc)
	var text := L.t("%d złota · %d PD") % [job.gold,job.xp]
	if job.has("mana"): text += L.t(" · +%d maks. many") % job.mana
	return text

static func speak(p: Dictionary, npc: String, action: String, duplicate_value := 0) -> bool:
	if not JOBS.has(npc): return false
	var prize: String = RINGS.get(action,"")
	if action == "accept_orders" or not prize.is_empty():
		if npc != "Strazniczka" or not orders_unlocked(p.quests): return false
		npc = RAID
		action = "accept" if prize.is_empty() else "claim"
	var stage := progress(p.quests,npc)
	if action == "accept" and stage == -1:
		p.quests[npc] = 0
		return true
	if action != "claim" or stage != goal(npc): return false
	if not prize.is_empty():
		if prize in p.owned:
			if duplicate_value <= 0: return false
			p.gold += duplicate_value
		else:
			var slot := Bag.first_free(p.bag)
			if slot.is_empty(): return false
			p.bag[slot] = prize
			p.owned.append(prize)
	var job := job_for(npc)
	p.quests[npc] = stage + 1
	p.gold += job.gold
	Journey.gain_xp(p,job.xp)
	var mana: int = job.get("mana",0)
	p.max_mana += mana
	p.mana += mana
	return true

static func record_kill(states: Dictionary, species: String, home: Vector2) -> String:
	var npc := ""
	if species == "rat" and Journey.region(home) == "Spalony Młyn":
		npc = "Kupiec"
	elif species == "skeleton" and Journey.region(home) == "Cmentarz przy rozstajach":
		npc = "Strazniczka"
	elif species == "orc_mage" and Journey.region(home) == "Wypalona wieś" and progress(states,RAID) == 1:
		states[RAID] = 2
		return RAID
	if npc.is_empty(): return ""
	var stage := progress(states,npc)
	if stage < 0 or stage >= (2 if npc == "Kupiec" else 1): return ""
	states[npc] = stage + 1
	return npc

static func target_path(npc: String, stage: int) -> NodePath:
	if job_for(npc).is_empty() or stage > goal(npc): return NodePath()
	if npc == RAID:
		match stage:
			0: return ^"Slady/Torba"
			1: return ^"PunktyStartowe/Potwory/OrczyMag"
			2: return ^"Slady/Rozkaz"
			_: return ^"Rynek/Strazniczka"
	if stage < 0 or stage == goal(npc): return NodePath("Rynek/" + npc)
	match npc:
		"Kupiec":
			return NodePath("PunktyStartowe/Potwory/SzczurPrzyMlynie") if stage == 0 else NodePath("PunktyStartowe/Potwory/SzczurZaMlynem")
		"Zielarka": return NodePath("Slady/Srebrnik")
		"Strazniczka":
			return NodePath("PunktyStartowe/Potwory/SzkieletNaCmentarzu") if stage == 0 else NodePath("Slady/Ksiega")
	return NodePath()
