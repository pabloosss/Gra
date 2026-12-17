extends RefCounted

const Journey := preload("res://journey.gd")
const STORY := "Dzwonnica"
const STORY_TITLE := "Milczący dzwon"

# Warta offers several quests. A reward always takes priority over a new offer.
static func marker(npc: String, states: Dictionary, contract: Dictionary, chapel: int, story_accepted: bool) -> String:
	if not JOBS.has(npc): return ""
	var stage := progress(states,npc)
	if stage == goal(npc): return "?"
	var available := stage < 0
	var active := stage >= 0 and stage < goal(npc)
	if npc == "Strazniczka":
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
		"offer":"Woźnica boi się ruszyć po ostatnie worki. Na drodze pod młynem siedzi szczur, a przy rozsypanym ziarnie widziałem następne. Ubij dwa i wróć do mnie. Wtedy puszczę wóz.",
		"steps":["Spalony Młyn · pokonaj dwa szczury (0/2).","Spalony Młyn · pokonaj jeszcze jednego szczura (1/2)."],
		"hints":["Wyjdź przez bramę przy Warcie i idź traktem do młyna. Pierwszego szczura wypatruj na skraju drogi.","Obejdź młyn. Kolejne szczury żerują przy rozsypanym ziarnie za budynkiem."],
		"reminder":"Dwa szczury wystarczą. Poznasz miejsce po ziarnie rozsypanym za młynem.",
		"return":"Wróć do Dobromira do składu broni w obozie.",
		"ready":"Woźnica wrócił z oboma wozami. Rozwiązałem pierwszy worek. Ziarno całe, ani jednego zęba w płótnie. Oto twoja zapłata.",
		"thanks":"Słyszysz żarna? Jutro w osadzie będzie świeży chleb.",
		"gold":8, "xp":4
	},
	"Zielarka":{
		"name":"Ruta", "title":"Ziele z pogorzeliska", "location":"Szałas zielarki",
		"meet":"Porozmawiaj z Rutą przy szałasie zielarki [E].",
		"offer":"Na progu spalonego domu zakwitł srebrnik. Jasne kwiaty widać nawet na popiele. Za młynem weź prawą odnogę do wypalonej wsi. Przynieś mi gałązkę, a odłożę dla ciebie łyk naparu.",
		"steps":["Wypalona wieś · zerwij srebrnik przy ruinie [E]."],
		"hints":["Za młynem skręć na rozstajach w prawo. Podejdź do jasnych kwiatów przed drzwiami spalonego domu i naciśnij E. Gałązka zapisze się w dzienniku."],
		"reminder":"Szukaj jasnych kwiatów tuż przed drzwiami spalonego domu. Wystarczy jedna gałązka.",
		"return":"Zanieś gałązkę Rucie przy szałasie zielarki.",
		"ready":"Tak, to srebrnik. Patrz, jak niebieszczeje po zanurzeniu. Pij powoli. Nawet kiedy napar wystygnie, pomieścisz w sobie więcej magii.",
		"thanks":"Odłamałam sadzonkę dla siebie. Może za rok srebrnik zakwitnie i tutaj.",
		"gold":5, "xp":5, "mana":2
	},
	"Strazniczka":{
		"name":"Warta", "title":"Ostatni meldunek", "location":"Brama osady",
		"meet":"Porozmawiaj z Wartą przy bramie osady [E].",
		"offer":"Brat zapisywał nazwiska poległych. Jego księga została na pulpicie między nagrobkami. Za młynem idź lewą odnogą na cmentarz. Pokonaj kościanego wartownika i przynieś mi księgę.",
		"steps":["Cmentarz · pokonaj jednego kościanego wartownika.","Cmentarz · zabierz księgę z pulpitu [E]."],
		"hints":["Na rozstajach za młynem skręć w lewo, między nagrobki. Pokonaj jednego z kościanych wartowników na cmentarzu.","Zostań na cmentarzu. Między pierwszymi rzędami nagrobków stoi drewniany pulpit. Podejdź do otwartej księgi i naciśnij E."],
		"reminder":"Wśród pierwszych nagrobków stoi pulpit. Brat zawsze kładł na nim otwartą księgę. Będę tu, przy bramie.",
		"return":"Zanieś księgę Warcie przy bramie osady.",
		"ready":"Poznaję to pismo. Na ostatniej stronie są nazwiska tych, którzy zostali przy bramie. Dobrze, że po nich poszliśmy.",
		"thanks":"Przepisuję ich imiona. Przy tej bramie każdy z nich będzie miał swoją tabliczkę.",
		"gold":12, "xp":8
	}
}

static func progress(states: Dictionary, npc: String) -> int:
	return states.get(npc,-1)

static func goal(npc: String) -> int:
	return JOBS[npc].steps.size()

static func objective(npc: String, stage: int) -> String:
	if stage < 0: return JOBS[npc].meet
	if stage == goal(npc): return JOBS[npc]["return"]
	if stage > goal(npc): return "Nagroda odebrana."
	return JOBS[npc].steps[stage]

static func reward_text(npc: String) -> String:
	var job: Dictionary = JOBS[npc]
	var text := "%d złota · %d PD" % [job.gold,job.xp]
	if job.has("mana"): text += " · +%d maks. many" % job.mana
	return text

static func speak(p: Dictionary, npc: String, action: String) -> bool:
	if not JOBS.has(npc): return false
	var stage := progress(p.quests,npc)
	if action == "accept" and stage == -1:
		p.quests[npc] = 0
		return true
	if action != "claim" or stage != goal(npc): return false
	var job: Dictionary = JOBS[npc]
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
	if npc.is_empty(): return ""
	var stage := progress(states,npc)
	if stage < 0 or stage >= (2 if npc == "Kupiec" else 1): return ""
	states[npc] = stage + 1
	return npc

static func target_path(npc: String, stage: int) -> NodePath:
	if not JOBS.has(npc) or stage > goal(npc): return NodePath()
	if stage < 0 or stage == goal(npc): return NodePath("Rynek/" + npc)
	match npc:
		"Kupiec":
			return NodePath("PunktyStartowe/Potwory/SzczurPrzyMlynie") if stage == 0 else NodePath("PunktyStartowe/Potwory/SzczurZaMlynem")
		"Zielarka": return NodePath("Slady/Srebrnik")
		"Strazniczka":
			return NodePath("PunktyStartowe/Potwory/SzkieletNaCmentarzu") if stage == 0 else NodePath("Slady/Ksiega")
	return NodePath()
