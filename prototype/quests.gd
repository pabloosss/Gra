extends RefCounted

const L := preload("res://language.gd")
const Journey := preload("res://journey.gd")
const Bag := preload("res://backpack.gd")

# IDs are also save keys. Only the first three coincide with their quest giver.
const STORY := "Dzwonnica"
const STORY_TITLE := "Milczący dzwon"
const RAID := "CzerwonyRozkaz"
const CHAIN := ["Kupiec","Zielarka","Strazniczka",RAID,STORY]
const RINGS := {"claim_steel":"iron_ring~edge~herb","claim_ember":"ember_ring~cinder~herb"}

# Each act has a meeting, four field objectives and a hand-in.
# The meeting and hand-in only advance through a conversation in town.
const JOBS := {
	"Kupiec":{
		"name":"Dobromir", "title":"Ziarno na zimę", "location":"Skład broni w obozie",
		"names":["Ostatni zapas","Ślady w mące","Pod spichlerzem","Czerwony sznur","Czarny bochen","Chleb dla umarłych"],
		"meet":"Porozmawiaj z Dobromirem przy stojaku z bronią [E].",
		"intro":"Od wczoraj z młyna nie przyjechał żaden wóz. Jeśli do rana zabraknie mąki, piec w osadzie wygaśnie.",
		"offer":"Młyn spłonął trzy noce temu. Dziś o świcie znowu pachniało chlebem. Przegoń szczury, zawiąż ostatni worek żyta i sprawdź, kto tam jeszcze piecze.",
		"steps":[
			"Spalony Młyn · pokonaj dwa szczury (0/2).",
			"Spalony Młyn · pokonaj jeszcze jednego szczura (1/2).",
			"Zawiąż worek żyta za młynem [E].",
			"Zabierz czarny bochen ze stołu przy młynie [E]."
		],
		"hints":[
			"Wyjdź przez bramę przy Warcie i idź traktem do młyna. Pierwszego szczura wypatruj na skraju drogi.",
			"Obejdź młyn. Kolejne szczury żerują przy rozsypanym ziarnie za budynkiem.",
			"Przy skrzyniach za młynem leży worek przewiązany czerwonym sznurem. Zabezpiecz go dla woźnicy Dobromira.",
			"Na stole pod skrzydłami młyna leży bochen. Trzy nacięcia w skórce wciąż żarzą się w ciemności."
		],
		"reminders":[
			"Woźnica czeka na mój znak. Najpierw oczyść drogę pod młynem.",
			"Jeden mniej. Drugi dobrał się do worków za młynem. Obejdź budynek od strony pola.",
			"Rozpoznasz nasz worek po czerwonym sznurze. Zaciągnij go mocno, bo zgubimy połowę ziarna po drodze.",
			"Piekarz miał zwyczaj zostawiać pierwszy bochen na stole pod skrzydłami młyna. Sprawdź, czy coś tam leży."
		],
		"return":"Zanieś bochen Dobromirowi przy stojaku z bronią.",
		"handoff":"Pokaż Dobromirowi trzy nacięcia. Potem zapytaj Rutę przy szałasie, kto jeszcze jadł ten chleb.",
		"ready":"Trzy cięcia. Tak moja babka znaczyła chleb dla umarłych. Wczoraj goniec zjadł kromkę i padł jak rażony. Biegnij do Ruty, może jeszcze zdąży mu pomóc.",
		"thanks":"Żyto jest bezpieczne. Tego chleba nikt więcej nie tknie. Idź do Ruty przy szałasie i zapytaj o gońca.",
		"gold":8, "xp":4
	},
	"Zielarka":{
		"name":"Ruta", "title":"Ziele z pogorzeliska", "location":"Szałas zielarki",
		"names":["Gorączka gońca","Krew na płocie","Popielnik","Srebrnik","Niebieski napar","Głos ocalonego"],
		"meet":"Porozmawiaj z Rutą przy szałasie zielarki [E].",
		"intro":"Goniec majaczy o piekarzu z młyna. Ruta czuwa przy nim w osadzie. Zabierz do niej wieści od Dobromira.",
		"offer":"Goniec zrywa opatrunki przez sen. Sprawdź, jaki kolor ma krew na bandażu, który zgubił na polu. Jeśli jest czarna, uwarz odtrutkę ze srebrnika.",
		"steps":[
			"Wypalona wieś · zbadaj bandaż na płocie [E].",
			"Pokonaj popielnika w Wypalonej wsi.",
			"Wypalona wieś · zerwij srebrnik przy ruinie [E].",
			"Uwarz odtrutkę w kotle obok spalonej chaty [E]."
		],
		"hints":[
			"Za młynem skręć na rozstajach w prawo. Na złamanym płocie przy polu wisi zakrwawiony biały bandaż.",
			"Czarna krew na bandażu zdradza truciznę. Pokonaj jednego z popielników, zanim podejdziesz do spalonej chaty.",
			"Przed drzwiami spalonego domu rosną jasne kwiaty. Zerwij gałązkę tuż pod kwiatem, żeby oszczędzić korzeń.",
			"Poszukaj parującego kotła na lewo od chaty. Wrzuć gałązkę do wrzątku. Gdy woda zabarwi się na niebiesko, odtrutka jest gotowa."
		],
		"reminders":[
			"Przekonaj się, czy krew ściemniała już na polu. Odszukaj stary opatrunek.",
			"Popielniki ciągną do krwi. Zanim zerwiesz ziele, rozpraw się z jednym z nich.",
			"Srebrnik ma pięć łodyg i kwiaty jasne jak księżyc. Chwyć tuż pod kwiatem, żeby oszczędzić korzeń.",
			"Zerwany srebrnik szybko więdnie. Uwarz napar w kotle przy chacie, zanim ruszysz w drogę powrotną."
		],
		"return":"Zanieś odtrutkę Rucie przy szałasie.",
		"handoff":"Ruta czeka przy szałasie. Gdy goniec odzyska głos, przekaż jego słowa Warcie przy bramie osady.",
		"ready":"Krew znów czerwona. Słyszysz go? „Piekarz wyszedł z grobu. Jego imię wciąż jest w księdze”. Opowiedz o tym Warcie. A tę kroplę zachowaj dla siebie, wzmocni twoją magię.",
		"thanks":"Goniec już śpi spokojnie. Warta przy bramie wie, gdzie szukać księgi z imieniem piekarza.",
		"gold":5, "xp":5, "mana":2
	},
	"Strazniczka":{
		"name":"Warta", "title":"Ostatni meldunek", "location":"Brama osady",
		"names":["Imię piekarza","Kościana warta","Księga poległych","Bezimienny grób","Wosk na kracie","Znak dwóch kłów"],
		"meet":"Porozmawiaj z Wartą przy bramie osady [E].",
		"intro":"Warta strzeże bramy osady. Powiedz jej, kogo goniec widział przy piecu i co mówił o księdze.",
		"offer":"Piekarza pochowałam sama. Brat wpisał go do księgi poległych i od tamtej nocy nie wrócił z cmentarza. Odzyskaj księgę i sprawdź, czy grób jest pusty.",
		"steps":[
			"Cmentarz · pokonaj jednego kościanego wartownika.",
			"Cmentarz · zabierz księgę z pulpitu [E].",
			"Zapal znicz przy bezimiennym grobie [E].",
			"Zdejmij czerwoną pieczęć z kraty kostnicy [E]."
		],
		"hints":[
			"Na rozstajach za młynem skręć w lewo, między nagrobki. Pokonaj jednego z kościanych wartowników na cmentarzu.",
			"Zostań na cmentarzu. Między pierwszymi rzędami nagrobków stoi drewniany pulpit. Podejdź do otwartej księgi i naciśnij [E].",
			"Ktoś wyskrobał imię piekarza, ale zostawił numer grobu. W zachodnim rzędzie odszukaj czerwony lampion i zapal w nim świecę.",
			"Światło pada na ślad wosku. Idź na zachodni skraj cmentarza. Na kracie kostnicy znajdziesz czerwoną pieczęć."
		],
		"reminders":[
			"Kościany wartownik stoi między nami a księgą. Rozbij mu kości, zanim sięgniesz po meldunek.",
			"Droga wolna? Księga powinna wciąż leżeć otwarta na drewnianym pulpicie.",
			"Brat stawiał na świeżych grobach czerwone lampiony. Zapal świecę. Może zobaczysz, kto tam był przed tobą.",
			"Zdejmij wosk z kraty kostnicy. Jeśli odcisk przetrwał, poznam właściciela pieczęci."
		],
		"return":"Zanieś księgę i pieczęć Warcie przy bramie osady.",
		"handoff":"Pokaż Warcie pieczęć, a potem zapytaj ją o czerwony wosk. Znak dwóch kłów prowadzi do obozu na wschodzie.",
		"ready":"To pismo mojego brata. Jego ostatnie słowa brzmią „Wpuściliśmy ich pod ziemię”. A tu, w wosku, odcisk dwóch kłów. Wiem, czyj to znak.",
		"thanks":"Księga jest już bezpieczna. Zapytaj mnie o czerwony wosk, zanim wyruszysz na wschód.",
		"gold":12, "xp":8
	}
}

const ORDERS := {
	"name":"Warta", "title":"Czerwony rozkaz", "location":"Brama osady",
	"names":["Czerwony wosk","Torba gońca","Przerwany alarm","Mag dwóch kłów","Rozkaz o świcie","Wybór pierścienia"],
	"meet":"Zapytaj Wartę przy bramie o czerwony wosk [E].",
	"intro":"Dwa kły odciśnięte na kracie to znak orczego maga. Warta zna drogę, którą tropił go ocalały goniec.",
	"offer":"Orczy mag pieczętuje rozkazy czerwonym woskiem. Goniec zgubił jego list przy wraku wozu. Przeszukaj torbę i dowiedz się, po co magowi nasi zmarli.",
	"steps":[
		"Wypalona wieś · przeszukaj torbę gońca [E].",
		"Ucisz róg strażników pod orczym totemem [E].",
		"Obóz orków · pokonaj orczego maga.",
		"Obóz orków · zabierz rozkaz spod sztandaru [E]."
	],
	"hints":[
		"Za młynem idź w prawo. Obejdź spaloną chatę. Przy kole wozu leży torba z czerwoną klapą.",
		"Na skrawku listu widać szkic obozu. Idź na wschód od wozu. Wyjmij ustnik z rogu na stojaku pod totemem.",
		"Miń totem i szukaj fioletowego kaptura między namiotami. Gdy kryształ kostura rozbłyśnie, zejdź z linii strzału.",
		"Mag strzegł skrzyni pod czerwonym sztandarem. Miń ognisko i zabierz zwój między namiotami."
	],
	"reminders":[
		"Goniec chował listy pod czerwoną klapą torby. Sprawdź, co ocalało z pożaru.",
		"Jedno zadęcie w róg i cały obóz usłyszy alarm. Wyjmij ustnik, zanim wejdziesz między namioty.",
		"Uważaj na łucznika. Spróbuj wywabić maga z obozu.",
		"Pieczęć mamy, ale wciąż nie znamy celu napadu. Wróć po rozkaz, zanim orkowie zwiną obóz."
	],
	"return":"Zanieś rozkaz Warcie przy bramie osady.",
	"handoff":"Pokaż Warcie zwój i wybierz pierścień. Potem zapytaj ją, jak zdjąć klątwę z dzwonnicy.",
	"ready":"„O świcie rozdać chleb. Niech umarli sami otworzą bramę”. Niżej rysunek dzwonu spętanego łańcuchem. Wybierz pierścień i posłuchaj, jak możemy ich powstrzymać.",
	"thanks":"Kazałam spalić czarne bochny. Teraz trzeba przywrócić głos dzwonnicy. Zapytaj mnie o milczący dzwon.",
	"gold":14, "xp":12
}

const BELL_OFFER := "Mag zginął, ale jego rozkaz wciąż wiąże zmarłych. Rozpal błękitny ogień na ołtarzu i skrusz nim łańcuch. Potem odbierz Dzwonnikowi serce dzwonu. Jedno uderzenie wystarczy."
const BELL := {
	"name":"Warta", "title":STORY_TITLE, "location":"Brama osady",
	"names":["Przed świtem","Błękitny ogień","Pęta dzwonu","Dzwonnik","Pierwsze uderzenie","Głos Popiołu"],
	"meet":"Zapytaj Wartę przy bramie o milczący dzwon [E].",
	"intro":"Na odwrocie orczego rozkazu wyryto znak kaplicy. Warta zna opowieść o błękitnym ogniu i sercu dzwonu.",
	"offer":BELL_OFFER,
	"steps":[
		"Rozpal błękitny ogień na ołtarzu przed kaplicą [E].",
		"Skrusz łańcuch na drodze do kaplicy [E].",
		"Pokonaj Dzwonnika przed Kaplicą Popiołu.",
		"Pociągnij za linę dzwonu [E]."
	],
	"hints":[
		"Za młynem trzymaj się głównego traktu prowadzącego do Kaplicy Popiołu. Poszukaj kamiennej misy z błękitnymi kryształami.",
		"Podejdź z ogniem do dwóch słupów na środku traktu. Rozbij czerwony klejnot, który spina ogniwa łańcucha.",
		"Dzwonnik strzeże podejścia do kaplicy. Kiedy weźmie zamach, wyjdź poza ognisty krąg. Po uderzeniu masz chwilę na kontrę.",
		"Masz już serce dzwonu. Podejdź do liny przed kaplicą i naciśnij [E]."
	],
	"reminders":[
		"Podnieś z ołtarza błękitny płomień. Możesz go nieść w gołej dłoni. Pali tylko to, co przeklęte.",
		"Podaj płomień czerwonemu kamieniowi na łańcuchu. Ogniwa same się rozpadną.",
		"Podejście jest wolne. Pokonaj Dzwonnika i odbierz mu serce dzwonu.",
		"Masz serce dzwonu. Pociągnij za linę przy kaplicy i wróć do mnie po nagrodę."
	],
	"return":"Wróć do Warty przy bramie osady po amulet i zapłatę.",
	"handoff":"Zostaw wolne miejsce w plecaku. Odbierz amulet u Warty i zapytaj ją o odgłosy spod rozstajów.",
	"ready":"Kiedy dzwon zabił, na progu stanął mój brat. Uśmiechnął się i rozsypał w popiół. Został tylko ten amulet. Weź go. Dzięki tobie umarli wreszcie śpią.",
	"thanks":"Chleb w młynie znów pachnie żytem. Ale pod rozstajami wciąż słychać kroki. Zapytaj mnie o Wyrobisko Głuchych Żył."
}

static func job_for(id: String) -> Dictionary:
	if id == RAID: return ORDERS
	if id == STORY: return BELL
	return JOBS.get(id,{})

static func progress(states: Dictionary, id: String) -> int:
	return states.get(id,-1)

static func goal(id: String) -> int:
	return job_for(id).steps.size()

# Preserve parallel quests from earlier saves. Only accepting a *new* job
# requires the reward from the preceding act, not just its last objective.
static func unlocked(id: String, states: Dictionary) -> bool:
	var act := CHAIN.find(id)
	if act < 0: return false
	if act == 0 or progress(states,id) >= 0: return true
	var previous: String = CHAIN[act-1]
	return progress(states,previous) > goal(previous)

static func orders_unlocked(states: Dictionary) -> bool:
	return unlocked(RAID,states)

# Chapel milestones predate the two ritual sites. Keep them authoritative
# for the boss, rope and reward, including saves predating the ritual.
static func bell_stage(states: Dictionary, chapel: int, accepted: bool) -> int:
	if chapel == 2: return goal(STORY) if accepted else goal(STORY)+1
	if chapel == 1: return 3
	if not accepted: return -1
	return clampi(states.get(STORY,2),0,2)

static func bell_words(states: Dictionary, chapel: int) -> String:
	if chapel == 2: return BELL.ready
	return BELL.reminders[bell_stage(states,chapel,true)]

# Reward hand-ins have priority over new offers from the same NPC.
static func marker(npc: String, states: Dictionary, contract: Dictionary, chapel: int, story_accepted: bool) -> String:
	if not JOBS.has(npc): return ""
	var available := false
	var active := false
	for id in CHAIN:
		if (id if JOBS.has(id) else "Strazniczka") != npc: continue
		var stage := bell_stage(states,chapel,story_accepted) if id == STORY else progress(states,id)
		if stage == goal(id): return "?"
		if stage < 0 and unlocked(id,states): available = true
		if stage >= 0 and stage < goal(id): active = true
	if npc == "Strazniczka":
		match contract.get("state","idle"):
			"ready": return "?"
			"active": active = true
			"idle": available = available or (chapel == 2 and not story_accepted)
	if available: return "!"
	return "active" if active else ""

static func objective(id: String, stage: int) -> String:
	var job := job_for(id)
	if stage < 0: return job.meet
	if stage == goal(id): return job["return"]
	if stage > goal(id): return "Nagroda odebrana."
	return job.steps[stage]

static func discovery(id: String, stage: int) -> String:
	if id == "Kupiec" and stage == 4: return "Bochen wciąż jest ciepły. Pokaż go Dobromirowi."
	if id == "Zielarka" and stage == 1: return "Krew jest czarna. Pokonaj popielnika na polu."
	if id == "Strazniczka" and stage == 3: return "Grób jest pusty. Ślady wosku prowadzą do kraty kostnicy."
	if id == RAID and stage == 4: return "„O świcie rozdać chleb”. Ostrzeż Wartę przy bramie osady."
	if id == STORY and stage == 2: return "Łańcuch pękł. Pokonaj Dzwonnika i odbierz mu serce dzwonu."
	return objective(id,stage)

static func reward_text(id: String) -> String:
	if id == STORY: return L.t(Journey.REWARD_TEXT)
	var job := job_for(id)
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
	if action == "accept" and stage == -1 and unlocked(npc,p.quests):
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
	var id := ""
	match species:
		"rat":
			if Journey.region(home) == "Spalony Młyn" and progress(states,"Kupiec") in [0,1]:
				id = "Kupiec"
		"zombie":
			if Journey.region(home) == "Wypalona wieś" and progress(states,"Zielarka") == 1:
				id = "Zielarka"
		"skeleton":
			if Journey.region(home) == "Cmentarz przy rozstajach" and progress(states,"Strazniczka") == 0:
				id = "Strazniczka"
		"orc_mage":
			if Journey.region(home) == "Wypalona wieś" and progress(states,RAID) == 2:
				id = RAID
	if not id.is_empty(): states[id] += 1
	return id

const TARGETS := {
	"Kupiec":[^"PunktyStartowe/Potwory/SzczurPrzyMlynie",^"PunktyStartowe/Potwory/SzczurZaMlynem",^"Slady/Worek",^"Slady/Bochen"],
	"Zielarka":[^"Slady/Bandaz",^"PunktyStartowe/Potwory/ZombieNaPolu",^"Slady/Srebrnik",^"Slady/Kociol"],
	"Strazniczka":[^"PunktyStartowe/Potwory/SzkieletNaCmentarzu",^"Slady/Ksiega",^"Slady/Znicz",^"Slady/Pieczec"],
	RAID:[^"Slady/Torba",^"Slady/Rog",^"PunktyStartowe/Potwory/OrczyMag",^"Slady/Rozkaz"],
	STORY:[^"Slady/Oltarz",^"Slady/Lancuch",^"PunktyStartowe/Potwory/DzwonnikPrzyKaplicy",^"ZabudowaniaTraktu/Dzwon"]
}

static func target_path(id: String, stage: int) -> NodePath:
	if not TARGETS.has(id) or stage > goal(id): return NodePath()
	if stage < 0 or stage == goal(id):
		return NodePath("Rynek/" + id) if JOBS.has(id) else ^"Rynek/Strazniczka"
	return TARGETS[id][stage]
