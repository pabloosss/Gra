extends RefCounted

const Journey := preload("res://journey.gd")

# Missing key = offered. Each finished objective advances one step.
# The step after the last objective records a paid reward.
const JOBS := {
	"Kupiec":{
		"name":"Dobromir", "title":"Ziarno na zimę",
		"offer":"Rozwiązałem dziś worek mąki. Na dnie siedział szczur, tłusty jak kuropatwa. Mam jeszcze dwa wozy przy młynie. Przepędź szkodniki, zanim dobiorą się do ziarna.",
		"steps":["Pokonaj szczury przy Spalonym Młynie (0/2).","Pokonaj szczury przy Spalonym Młynie (1/2)."],
		"reminder":"Dwa szczury mniej i wyprawię woźnicę po worki. Szukaj ich pod młynem.",
		"return":"Wróć do Dobromira pod wiatę na rynku.",
		"ready":"Woźnica właśnie wrócił. Przywiózł oba wozy, ani jednego worka mniej. Umowa to umowa.",
		"thanks":"Słyszysz żarna? Jutro w osadzie będzie świeży chleb.",
		"gold":8, "xp":4
	},
	"Zielarka":{
		"name":"Ruta", "title":"Ziele z pogorzeliska",
		"offer":"Za młynem skręć w prawo. Przed drzwiami spalonego domu rośnie srebrnik. Poznasz go po bladych kwiatach. Przynieś mi jedną gałązkę, póki trzyma się na niej rosa.",
		"steps":["Zerwij srebrnik przed drzwiami ruiny w wypalonej wsi [E]."],
		"reminder":"Srebrnik lubi popiół. Zajrzyj pod próg spalonego domu przy prawej odnodze traktu.",
		"return":"Zanieś gałązkę Rucie przy ogniu.",
		"ready":"Daj, zanim zwiędnie. Rozetrzyj listek na języku. Poczujesz chłód. Dzięki niemu pomieścisz w sobie więcej magii.",
		"thanks":"Odłamałam sadzonkę dla siebie. Może za rok srebrnik zakwitnie i tutaj.",
		"gold":5, "xp":5, "mana":2
	},
	"Strazniczka":{
		"name":"Warta", "title":"Ostatni meldunek",
		"offer":"Mój brat prowadził księgę warty. Widziano ją przy nagrobkach na cmentarzu. Kościany wartownik wciąż trzyma tam straż. Pokonaj go i przynieś mi księgę.",
		"steps":["Pokonaj kościanego wartownika na cmentarzu.","Zabierz księgę warty z pulpitu przy nagrobkach [E]."],
		"reminder":"Pulpit stoi między nagrobkami. Kiedy wartownik padnie, sprawdź, czy księga nadal tam leży.",
		"return":"Oddaj księgę Warcie przy bramie osady.",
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
	if stage < 0: return JOBS[npc].steps[0]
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
	if npc.is_empty() or stage < 0: return NodePath()
	if stage == goal(npc): return NodePath("Rynek/" + npc)
	match npc:
		"Kupiec": return NodePath("PunktyStartowe/Potwory/SzczurPrzyMlynie")
		"Zielarka": return NodePath("Slady/Srebrnik")
		"Strazniczka":
			return NodePath("PunktyStartowe/Potwory/SzkieletNaCmentarzu") if stage == 0 else NodePath("Slady/Ksiega")
	return NodePath()
