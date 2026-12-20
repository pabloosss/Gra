extends RefCounted

## Each pair belongs to a *visible* journal tile (offer, objectives, hand-in).
## A reply only sees this tile. Never hand a list of future steps to the model.
const Q := preload("res://quests.gd")
const Expedition := preload("res://expedition.gd")
const L := preload("res://language.gd")
const Keys := preload("res://bindings.gd")
const Words := preload("res://skull_words.gd")
const Lore := preload("res://skull_memories.gd")

const COMMENTS := {
	"Kupiec":[
		["Dobromir sprzedaje broń, a martwi się o mąkę. Głód zajrzał tu przed nami. Zagadaj do niego.","Dobromir sells weapons, yet he worries about flour. Hunger got here first. Talk to him."],
		["Młyn spłonął trzy noce temu, a dziś pachniało chlebem. Szczury rozumiem. Kto, do diabła, rozpalił piec?","The mill burned three nights ago, yet today they smelled bread. Rats I understand. Who the hell lit the oven?"],
		["Pierwszy szczur za nami. Drugi wybrał ziarno zamiast świeżego chleba. Nawet on ma lepszy węch ode mnie.","One rat down. The other picked grain over fresh bread. Even a rat has a better nose than I do."],
		["Zawiążmy ten worek. Jeśli zabraknie żyta, ludzie zjedzą wszystko, co im podsuną. Właśnie tego się boję.","Tie the sack. Run out of rye and they’ll eat anything they’re given. That’s what scares me."],
		["Żyto bezpieczne. Teraz ten bochen… Czuję na zębach piasek, a przecież od lat nic nie jadłem.","The rye is safe. That loaf… I can feel grit between my teeth. I haven’t eaten in years."],
		["Trzy nacięcia. Pamiętam, jak ktoś liczył do trzech przy moim uchu. Wtedy jeszcze je miałem. Pokaż to Dobromirowi.","Three cuts. I remember someone counting to three in my ear. Back when I had one. Show Dobromir."]
	],
	"Zielarka":[
		["Goniec zjadł kromkę i padł. Jeśli chleb trafił też do innych domów… Idź do Ruty. Szybko.","One slice and the courier collapsed. If that bread reached other houses… Find Ruta. Hurry."],
		["Ruta pyta o kolor krwi. Musiała już coś takiego widzieć. Ciekawe, czemu nie powiedziała u kogo.","Ruta asked about the colour of the blood. She’s seen this before. Odd that she didn’t say where."],
		["Czarna krew. Jedna kromka wystarczyła. Co z tymi, którzy zjedli dwie?","Black blood. One slice was enough. What about those who ate two?"],
		["Popielnik padł. Oszczędź korzeń srebrnika. Jeśli więcej ludzi jadło ten chleb, Ruta będzie go potrzebować.","The ash walker fell. Spare the root. If others ate that bread, Ruta will need it."],
		["Trzymaj mnie z dala od kotła. Jak mi się zakręci w głowie, to cały wpadnę.","Keep me away from the cauldron. If I lose my head, all of me goes in."],
		["Nie rozlej ani kropli. Goniec może nam powiedzieć, kogo widział przy piecu. I… dobrze byłoby go ocalić.","Don’t spill a drop. The courier can tell us who was at the oven. And… it’d be good to save him."]
	],
	"Strazniczka":[
		["Goniec widział piekarza, który wyszedł z grobu. Warta zna księgę poległych. Oby miała lepszą pamięć niż ja.","The courier saw a baker rise from the grave. Warta knows the ledger. May her memory be better than mine."],
		["Warta sama go pochowała. Albo kłamie, albo ktoś kazał piekarzowi wrócić do pracy. Nawet po śmierci, cholera.","Warta buried him herself. Either she’s lying or someone sent the baker back to work. Even in death. Damn."],
		["Ten wartownik bronił pulpitu. Ilu zmarłych trzeba do pilnowania jednej księgi?","That sentry guarded the lectern. How many dead men does it take to guard one ledger?"],
		["Wyskrobali imię, zostawili numer grobu. Ktoś chciał wymazać człowieka, a zgubił się w papierach. Znam tę szkołę.","They scraped off the name but left the grave number. Someone botched the paperwork of erasing a man. Familiar."],
		["Wosk na kracie kostnicy. Ktoś zamknął ją jak list. I do kogo niby mieli wysłać te trupy?","Wax on the mortuary grate. Someone sealed it like a letter. Where were they sending the corpses?"],
		["Masz księgę i pieczęć. Pozwól Warcie samej przeczytać pismo brata. Tym razem będę cicho.","You have the ledger and the seal. Let Warta read her brother’s words herself. I’ll be quiet this time."]
	],
	Q.RAID:[
		["„Wpuściliśmy ich pod ziemię”. Warta rozpoznała dwa kły. Zapytaj, kto odcisnął ten znak.","“We let them underground.” Warta recognised the two tusks. Ask who made that mark."],
		["Ten sam goniec, którego ocaliliśmy, nosił list maga. Nagle bardzo mnie ciekawi, co było w torbie.","The courier we saved carried the mage’s letter. Suddenly I’m very interested in that bag."],
		["Szkic obozu. Ucisz róg, zanim nas usłyszą. Gdy mówię „nas”, mam na myśli twoje ciężkie buciory.","A map of the camp. Silence the horn before they hear us. By us I mean those great boots of yours."],
		["Mag ma na kosturze kryształ. Widzisz, jak błyska? Zejdź mu z linii strzału!","A crystal on his staff. See it flash? Get out of its path!"],
		["Mag nie żyje. Rozkazy mają paskudny zwyczaj przeżywać swoich autorów. Poszukaj zwoju pod sztandarem.","The mage is dead. Orders have a nasty habit of outliving their authors. Find the scroll under the banner."],
		["Ten wosk i ten na kracie kostnicy… Przyłóż je do siebie. A teraz zanieś zwój Warcie.","This wax and the seal from the mortuary… Hold them together. Now take the scroll to Warta."]
	],
	Q.STORY:[
		["„Rozdać chleb”. To dlatego ktoś potrzebował piekarza. A ten spętany dzwon… ktoś boi się, że go usłyszymy.","“Hand out the bread.” That explains the baker. That chained bell… someone fears we’ll hear it."],
		["Warta mówi, że głos dzwonu zerwie rozkaz. Spróbujmy. Chciałbym wreszcie usłyszeć własne myśli.","Warta says the bell can break the order. Let’s try it. I’d like to hear my own thoughts again."],
		["Przysuń ogień do klejnotu. Byle nie za blisko moich oczu. Podobno pali tylko przeklętych, a ja mam wątpliwości.","Bring the flame to the gem. Keep it away from my eyes. They say it only burns the cursed. I have my doubts."],
		["Dzwonnik ma serce dzwonu. Kiedy uniesie broń, uciekaj z kręgu. Proszę. Nie chcę znowu zostać sam.","The Bellkeeper has the clapper. When he lifts his weapon, get out of the ring. Please. I don’t want to be alone again."],
		["Masz serce. Pociągnij za linę. Jeśli za chwilę każę ci przestać… zrób to mimo wszystko.","You have the clapper. Pull the rope. If I tell you to stop… do it anyway."],
		["Cisza. Słyszysz jeszcze kroki na trakcie? Daj mi chwilę, zanim wrócimy do Warty.","Silence. Can you hear any footsteps on the road? Give me a moment before we go back to Warta."]
	],
	Expedition.TRACK:[
		["Brat Warty rozsypał się w popiół. A pod rozstajami wciąż słychać kroki. Oczywiście, że tam pójdziemy. Znam cię już.","Warta’s brother turned to ash. There are still footsteps below the crossroads. Of course we’ll go. I know you by now."],
		["Latarnia za młynem, tory w głąb skały… Błagam, jeśli znajdziesz tam resztę mnie, sprawdź najpierw, czy gryzie.","A lantern behind the mill, rails leading into the rock… If you find the rest of me, check if it bites first."],
		["Dwie odnogi, jedna para nóg. Sprawdź obie na mapie. Nie zostawimy mieszkańcom niczego, co może wypełznąć za nami.","Two tunnels, one pair of legs. Check both on the map. We won’t leave anything to crawl back to the villagers."],
		["Obie odnogi ciche. Zanieś wieści Warcie. Ja po drodze poćwiczę udawanie, że wcale się nie bałem.","Both tunnels are quiet. Tell Warta. I’ll practise pretending I wasn’t terrified."]
	]
}

static func _t(pl: String, en: String) -> String:
	return en if L.english() else pl

static func current(panel: Node) -> String:
	if panel.journal_entries.has(panel.tracked_npc): return panel.tracked_npc
	var first: String = panel.first_active()
	return panel.next_offer() if first.is_empty() else first

static func _tile(panel: Node, id: String) -> Dictionary:
	return panel.journal_entries[id] if panel.journal_entries.has(id) else panel.quest_entry(id)

static func comment(panel: Node) -> String:
	if panel.wearer.has("trakt_step"):
		var notes := Lore.known(panel.wearer)
		return notes.back() if not notes.is_empty() else _t("Daj mi chwilę. Nasłuchuję.","Give me a moment. I’m listening.")
	var id := current(panel)
	if not COMMENTS.has(id): return _t("Daj mi chwilę. Nasłuchuję.","Give me a moment. I’m listening.")
	var tile := _tile(panel,id)
	if tile.index >= COMMENTS[id].size(): return tile.hint
	return COMMENTS[id][tile.index][int(L.english())]

static func help(panel: Node, id := "") -> String:
	if id.is_empty(): id = current(panel)
	if panel.wearer.has("trakt_step") and id in Q.CHAIN: id = ""
	if id.is_empty(): return _t("Sprawdź dziennik [J].","Check the journal [J].")
	var tile := _tile(panel,id)
	if tile.status == "done": return tile.title + _t(" · To już za nami. Czas na kolejny trop."," · We’ve finished that one. On to the next lead.")
	if tile.status == "locked": return _t("Jeszcze tam nie dotarliśmy. ","We haven’t reached that point. ") + help(panel)
	var tip: String = tile.hint
	if tile.status == "offered":
		tip = tile.location + ". " + _t("Na mapie [M] znajdziesz drogę do zleceniodawcy.","Look on the map [M] for the quest giver.")
	elif tile.status == "ready" and id in Q.CHAIN:
		tip = _t("Nagroda za nasz trud: ","The reward for our trouble: ") + tile.reward
		if id == Q.STORY: tip = _t("Zostaw miejsce na amulet. ","Leave room for the amulet. ") + tip
	var line: String = "„%s” · %s %s" % [tile.title,tile.steps[tile.index],tip]
	if ("[" + Keys.keycap("interact") + "]") in line:
		line += Keys.format(_t(" Najpierw [Esc] i schowaj mnie [5]."," First [Esc], then put me away [5]."))
	elif panel.tracked_npc == id and tile.status == "active":
		line += Keys.format(_t(" Szlak [K]."," Trail [K]."))
	return line

# Only recap *finished* discoveries. Tracking an unrelated job does not
# transport an older character into the new Act I.
static func discoveries(panel: Node) -> Array[String]:
	var p: Dictionary = panel.wearer
	if p.has("trakt_step"): return Lore.known(p)
	var facts: Array[String] = []
	var jobs: Dictionary = panel.quest_states
	if Q.progress(jobs,"Kupiec") >= 0:
		facts.append(_t("Dobromir mówił, że młyn spłonął trzy noce temu. A o świcie pachniało chlebem.","Dobromir said the mill burned three nights ago. Yet at dawn he smelled bread."))
	if Q.progress(jobs,"Kupiec") >= 4:
		facts.append(_t("Z młyna zabraliśmy czarny bochen z trzema nacięciami.","We took a black loaf with three cuts from the mill."))
	if Q.progress(jobs,"Kupiec") >= 5:
		facts.append(_t("Dobromir rozpoznał chleb dla umarłych. Goniec zjadł kromkę i padł jak rażony.","Dobromir knew the bread of the dead. A slice felled the courier."))
	if Q.progress(jobs,"Zielarka") >= 1:
		facts.append(_t("Krew na bandażu gońca sczerniała. Ruta podejrzewała truciznę.","The courier’s blood turned black on the bandage. Ruta suspected poison."))
	if Q.progress(jobs,"Zielarka") >= 5:
		facts.append(_t("Po naparze Ruty goniec odzyskał głos. Twierdzi, że piekarz wstał z grobu.","Ruta’s brew restored the courier’s voice. He says the baker rose from the grave."))
	if Q.progress(jobs,"Strazniczka") >= 2:
		facts.append(_t("Z księgi poległych wyskrobano imię piekarza. Został numer grobu.","The baker’s name was scraped from the ledger. The grave number remained."))
	if Q.progress(jobs,"Strazniczka") >= 5:
		facts.append(_t("Brat Warty zapisał „Wpuściliśmy ich pod ziemię”. Na pieczęci z kostnicy były dwa kły.","Warta’s brother wrote “We let them underground”. Two tusks marked the mortuary seal."))
	if Q.progress(jobs,Q.RAID) >= 5:
		facts.append(_t("Orczy rozkaz kazał rozdać chleb o świcie. Warta poleciła spalić bochny.","An orc order called for bread to be handed out at dawn. Warta had the loaves burned."))
	if panel.story_stage >= 1:
		facts.append(_t("Dzwonnik padł. Odzyskaliśmy serce dzwonu.","The Bellkeeper fell. We recovered the clapper."))
	if panel.story_stage == 2:
		facts.append(_t("Dzwon przemówił. Wreszcie słychać go aż przy bramie osady.","The bell rang. You could hear it all the way to the gate."))
		if not panel.story_accepted:
			facts.append(_t("Warta widziała, jak jej brat uśmiechnął się i rozsypał w popiół.","Warta saw her brother smile and crumble to ash."))
	return facts

static func tales(panel: Node) -> Array[String]:
	var lines := discoveries(panel)
	lines.reverse()
	lines.append(_t("To Popielny Trakt. Tu nawet umarli chodzą do pracy. Odkąd ruszyłem z tobą, zaczynam ich rozumieć.","This is the Ashen Trail. Even the dead go to work here. Travelling with you, I’m beginning to understand them."))
	lines.append(_t("Na rozstajach jedna droga prowadzi na cmentarz, druga do spalonej wsi. Piękny wybór na spacer we dwoje.","At the crossroads one path leads to the cemetery, the other to the burnt village. Delightful choices for a stroll together."))
	lines.append(_t("Dobromir liczy monety, Ruta odmierza zioła, Warta pilnuje bramy. Zauważyłeś, że każde z nich woli pytać, niż odpowiadać?","Dobromir counts coins, Ruta measures herbs and Warta guards the gate. Have you noticed they all prefer asking to answering?"))
	lines.append(_t("Najgorsze w cmentarzu są te wszystkie daty. Kiedyś znałem własną. Dziś wolę obchodzić dzień, w którym mnie podniosłeś.","The worst thing about a cemetery is all those dates. I used to know my own. Now I celebrate the day you picked me up."))
	return lines

static func question(panel: Node, q: String) -> String:
	if Words.contains_any(q,["co o tym","co myslisz o zad","co myslisz o mis","co sadzisz o zad","co tu sie wydarzylo","co sie tutaj wydarzylo","what do you think about","what happened here"]):
		return comment(panel)
	var explicit := ""
	for id in ([] if panel.wearer.has("trakt_step") else Q.CHAIN):
		var name: String = Q.job_for(id).title
		if Words.normalize(name) in q or Words.normalize(L.t(name)) in q:
			explicit = id
			break
	if Words.contains_any(q,["nagrod","reward","ile dostane za zad","ile zaplaca za zad"]):
		var id := explicit if not explicit.is_empty() else current(panel)
		if id.is_empty(): return ""
		var entry := _tile(panel,id)
		if entry.status == "locked": return _t("Nie obiecuję nagrody, której nikt nam jeszcze nie zaproponował.","I won’t promise a reward nobody’s offered us yet.")
		if entry.status == "done": return entry.title + _t(" · Zapłatę już masz."," · Already paid.")
		return entry.title + " · " + entry.reward
	if not explicit.is_empty(): return help(panel,explicit)
	if Words.contains_any(q,["fabul","o co chodzi","wyjasnij","o czym jest","po co to","dlaczego mam","what is the point","why should","why do i"]) and Words.contains_any(q,["zadan","misj","quest","story"]):
		return comment(panel)
	if Words.contains_any(q,["zadani","zadnie","zadan","zadnaie","quest","misj","co dalej","dalej robic","gdzie isc","co mam robic","co robic","co teraz","co mam zrobic","od czego zaczac","utkn","czego szukac","wskazowk","nastepny krok","gdzie mam","what next","where do i go","what do i do","what should i do","stuck","help me"]):
		return help(panel)
	if Words.contains_any(q,["fabul","histori","opowiedz o swiecie","opowiedz mi o swiecie","o co chodzi","co wiesz o swiecie","co sie stalo","co sie wydarzylo","lore","tell me about the world","story so far","summar","the story","przypomnij"]):
		var known := discoveries(panel)
		return " ".join(known.slice(-2)) if not known.is_empty() else tales(panel).front()
	if Words.contains_any(q,["kim jest","kto to","co wiesz o","co wiesz na temat","powiedz mi o","co sadzisz o","co myslisz o","who is","who s","what about","tell me about"]):
		if "dobromir" in q or "kupiec" in q or "kupcu" in q or "kupca" in q:
			return _t("Dobromir handluje przy stojaku z bronią. Ma dobry wzrok. Zauważy brak jednej monety, zanim ty zauważysz brak ręki.","Dobromir trades by the weapon rack. Keen eyes. He’ll notice a missing coin before you notice a missing hand.")
		if " rut" in q or "zielar" in q:
			return _t("Ruta to zielarka z szałasu w osadzie. Jak ci każe odpocząć, to odpocznij. Mnie już nie przyjmuje.","Ruta is the herbalist by the village hut. If she tells you to rest, do it. She won’t take my case anymore.")
		if (" wart" in q and not "wartowni" in q) or "straznicz" in q:
			return _t("Warta dowodzi strażą przy bramie osady. Popatrz na nią, zanim wyjdziesz. Ona jedna liczy też tych, którzy wracają.","Warta commands the village gate. Look at her as you leave. She’s the one who counts those who make it back.")
	if Words.contains_any(q,["chleb","bochen","goniec","gonca","piekarz","maka ","maki","mace","srebrnik","skad ten pozar","bread","loaf","the courier","baker","flour"]) and not Words.contains_any(q,["gdzie","where","znalezc","szuka","jak zdobyc","zerwa","jak zebrac"]):
		var facts := discoveries(panel)
		var groups := [
			["srebrnik","napar","silverleaf","brew"],
			["piekarz","baker"],["goni","gonc","courier"],["chleb","bochen","bread","loaf"],
			["maki","mace","maka","flour"],["pozar","splonal","burned"]]
		facts.reverse()
		for group in groups:
			if not Words.contains_any(q,group): continue
			for fact in facts:
				if Words.contains_any(Words.normalize(fact),group): return fact
		return comment(panel)
	if Words.contains_any(q,["gdzie","szuka","znalezc","jak zdobyc","jak zapal","jak zawi","jak zerw","where","how to get"]) and Words.contains_any(q,["szczur","worek","worka","bochen","bandaz","srebrnik","napar","odtrut","popielnik","znicz","ksieg","pieczec","torb","rogu","rog ","rozkaz","oltarz","lancuch","line","sack","loaf","bandage","ledger","chain","altar","rope","seal "]):
		return help(panel)
	return ""
