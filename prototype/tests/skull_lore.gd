extends SceneTree

const Lore := preload("res://skull_lore.gd")
const Words := preload("res://skull_words.gd")
var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func ask(step: int, q: String, english := false) -> String:
	return Lore.answer({"trakt_step":step},Words.normalize(q),english)

func expect(step: int, q: String, piece: String, english := false):
	var line := ask(step,q,english)
	check(piece in line, "%d · %s → %s (missing %s)" % [step,q,line,piece])

func check_topics():
	# A name or profession is stable even when the most recent discovery changes.
	for step in [30,43,50,53,74,80]:
		expect(step,"Jak masz na imię?","Kostek")
		expect(step,"Jak się nazywasz?","Kostek")
		expect(step,"What's your name?","Kostek",true)
		expect(step,"Kto ty jesteś?","Kostek")
		expect(step,"Kim jest Ruta?","zielark")
		expect(step,"Kto to Dobromir?","handluje")
		expect(step,"Czym zajmuje się Warta?","strażą")
		expect(step,"Who is Ruta?","herbalist",true)
		expect(step,"Kto cię uwolnił?","pieczęcie")
		expect(step,"Skąd się znamy?","młyn")
		expect(step,"Jak tu trafiliśmy?","młyn")
		expect(step,"Dlaczego jesteś czaszką?","ściąć" if step >= 53 else "urywki")
		expect(step,"Jak umarłeś?","ściąć" if step >= 53 else "urywki")
		expect(step,"Why are you a skull?","beheaded" if step >= 53 else "scraps",true)
		expect(step,"Czy jesteś martwy?","Nie żyję")
		expect(step,"Kto jest twoim ojcem?","Nie pamiętam")
		check(not ask(step,"Po co tu jesteśmy?").is_empty(), "Missing motivation at %d" % step)
	expect(31,"Czemu nie masz ciała?","urywki")
	expect(31,"Dlaczego w ogóle potrafisz mówić?","skroni")
	expect(31,"Co się stało w młynie?","mąk")
	expect(43,"Co się tu stało?","Gorączka")
	for private_question in ["Masz rodzeństwo?", "Kto był twoją matką?", "Ile masz lat?", "Kiedy się urodziłeś?",
			"Gdzie się urodziłeś?", "Czy miałeś żonę?", "Jak się nazywa twoja siostra?", "Czy masz brata?",
			"Gdzie jest twoja matka?", "Pamiętasz rodziców?", "Czy miałeś jakieś rodzeństwo?", "Ile miałeś dzieci?", "Czy masz siostry?"]:
		expect(80,private_question,"Nie pamiętam")
	expect(80,"Do you have any siblings?","don’t remember",true)
	expect(80,"When were you born?","can’t remember",true)
	expect(50,"Jak możesz mówić, skoro jesteś czaszką?","skroni")
	expect(50,"Czemu idziemy do kostnicy?","rozkaz")
	expect(50,"Czym jest srebrnik?","gorączkę")
	expect(50,"Kto broni osady?","Warta")
	expect(73,"Po co tu jesteśmy?","Rozbij")
	expect(53,"Czemu król kazał cię ściąć?","chłopiec")
	expect(53,"Jak trafiłeś pod młyn?","obręczy")
	expect(53,"Kto cię zabił?","Król")
	expect(53,"Czemu król cię zabił?","chłopiec")
	expect(53,"Czy to ty kazałeś zatruć mąkę?","Król")
	expect(53,"Gdzie jest reszta twojego ciała?","Nie wiem")
	expect(53,"Jak poznaliśmy się z Rutą?","mąk")
	expect(75,"Kto zjadł zatruty chleb?","kromkę")
	expect(80,"Co się stało z mąką?","mąki")
	expect(80,"Czy znasz Dobromira?","handluje")
	expect(80,"Czy znasz mnie?","młyn")
	expect(80,"Czy dalej słyszysz rozkazy?","ucichły")

func _initialize():
	check_topics()
	for english in [false,true]:
		for step in [0,10,20,23,24,29]:
			var p := {"trakt_step":step,"quests":{"Strazniczka":5},"chapel":2}
			check(Lore.facts(p,english).is_empty() and Lore.recap(p,english).is_empty()
				and Lore.greeting(p,english).is_empty() and Lore.answer(p,"kim jestes",english).is_empty(),"Before rescue %d" % step)
		for step in range(30,81):
			check_boundaries(step,english)
	for unrelated in ["Ile kosztuje miecz u Dobromira?", "Co sprzedaje kupiec?", "W co warto inwestować?",
			"Jak się leczyć?", "Gdzie jest Warta?", "Czy ta broń jest warta swojej ceny?",
			"Czy warta jest ta zbroja?", "Jak dostać wierzchowca?", "Czy wierzysz w duchy?",
			"Zepsuł mi się łuk", "Mam pięć mikstur", "Mam pięć strzał", "W dłoni mam miecz",
			"Jakie mam statystyki przy bramie?", "Czy mam lepszą broń od króla?", "Czy ta broń jest coś warta?",
			"Jak dojść do Dobromira?", "Ile kosztowałby łuk u Dobromira?", "Czy Kupiec ma łuk?",
			"Co kupię u Ruty?", "Gdzie jest ciało woźnicy?", "Masz jakieś rady na królewskiego wartownika?",
			"Jak działa zwój powrotu do osady?", "Czy mogę otworzyć bramę?", "Jak otworzyć bramę?",
			"Jak mocno bije Martwy Król?", "Ile mam złota?", "What weapon does the king use?",
			"Czy to twoja wina, że nie mam złota?", "Czy to dobra broń?", "Jak się nazywa mój kot?", "Co widzisz w pobliżu?", "Pomóż mi z zadaniem",
			"Jak wejść do wyrobiska?", "Gdzie Warta?", "Zlecenie Warty", "Ile za rudę z wyrobiska?",
			"How do I make gold?", "Where is Ruta?", "Jak pokonać wartownika?", "Jak włączyć ścieżkę?", "Jaki talent wybrać?"]:
		for en in [false,true]:
			check(ask(80,unrelated,en).is_empty(),"Different reader should handle " + unrelated)
	var practice := {"trakt_step":30,"practice_skull":true}
	check("trenera" in Lore.answer(practice,"kim jestes",false) and "training arena" in Lore.facts(practice,true),"Training persona")
	check(Lore.answer(practice,"co z ruta",false) == Lore.recap(practice,false) and Lore.answer(practice,"co moge kupic",false).is_empty(),"Training leaves the campaign alone")
	expect(30,"Kim jesteś?","but")
	expect(30,"Dlaczego mam ci ufać?","kwitem")
	expect(33,"Co tu się wydarzyło?","Jedenaście")
	expect(34,"Where's the missing sack?","empty sack",true)
	expect(40,"Czy Warta jest zepsuta?","Nie wiem")
	expect(41,"Co stało się z Dobromirem?","Palce są martwe")
	expect(42,"Czy Ruta jest chora?","Nie znam")
	expect(43,"Co z Rutą?","gorączka")
	expect(43,"Is Warta corrupted?","don't know",true)
	expect(44,"Czy Warta jest zepsuta?","klucz")
	expect(44,"Is Warta corrupted?","key",true)
	expect(45,"Czy wszyscy są skażeni?","Każdy mieszkaniec jadł")
	expect(50,"Czy wszyscy są skażeni?","Wszyscy ocalali")
	expect(52,"Co mówi notatka w kostnicy?","chłopiec")
	expect(52,"Wiem, że byłeś doradcą, przyznaj się!","urywki")
	expect(52,"You were an adviser! Confess.","scraps",true)
	expect(52,"Czy to twoja pieczęć?","notatce")
	expect(53,"Czy to twoja pieczęć?","Moja pieczęć")
	expect(53,"Nie zostawię cię","Dziękuję")
	expect(53,"Zostawię cię","Bałem się")
	expect(53,"Kim byłeś?","doradcą")
	expect(53,"Why should I trust you?","notes",true)
	expect(53,"Czy to twoja wina?","W lazarecie mogłem")
	expect(63,"Co ze sztandarem?","głośniej")
	expect(64,"Co z chorągwią?","pękło")
	expect(73,"Co z królem?","Rozbij")
	expect(74,"What about the king?","gone for good",true)
	expect(74,"Czemu nadal mówisz?","drobinę")
	expect(74,"Co o mnie myślisz?","po imieniu")
	expect(74,"Kto wydawał rozkaz?","króla")
	expect(74,"Czy Warta jest zepsuta?","ucichł")
	expect(76,"Co się stało z Dobromirem?","krew")
	expect(76,"Czy kazałeś zamurować dolny chodnik?","urywki")
	expect(75,"What happened to the king?","gone for good",true)
	expect(76,"Co z ucztą?","cebulę")
	expect(80,"Co wiesz o wyrobisku?","góry")
	expect(80,"Co mówił górnik?","pieczęcią")
	expect(80,"What did the miner say?","my seal",true)
	expect(80,"Chcesz zostać moim towarzyszem?","góry")
	expect(30,"Who were you?","boot",true)
	check(not Lore.knows({"trakt_step":52},"confession") and Lore.knows({"trakt_step":53},"confession"),"Confession")
	check(not Lore.knows({"trakt_step":73},"crown") and Lore.knows({"trakt_step":74},"crown"),"Crown")
	for failure in failures: printerr(failure)
	if failures.is_empty(): print("OK · Kostek remembers only discoveries confirmed for this character, PL + EN")
	quit(0 if failures.is_empty() else 1)

func check_boundaries(step: int, en: bool):
	var p := {"trakt_step":step,"name":"SECRET","character_id":"SECRET","tracked_npc":"Górnik","hp":3}
	var before := p.duplicate(true)
	var info := Lore.facts(p,en)
	check(not info.is_empty() and info.length() < 1150,"Budget for local model at %d" % step)
	var lines := [info,Lore.greeting(p,en),Lore.recap(p,en)]
	for question in ["Kto zatruł mąkę?", "Co z workami?", "Kto dostał chleb?", "Co z kupcem?", "Co z Rutą?", "Co słychać u Warty?",
			"Kto jest skażony?", "Dlaczego nie masz ciała?", "How did you die?", "Jak masz na imię?", "Skąd się znamy?",
			"Jak trafiłeś pod młyn?", "Czemu idziemy do kostnicy?", "Po co tutaj jesteśmy?", "Dlaczego cię ścięto?", "Jesteś doradcą!", "Kto cię ściął?", "Pamiętasz Martwego Króla?", "Czy to twoja wina?",
			"Co z koroną?", "Kiedy będzie uczta?", "Górnik ma twoją pieczęć!", "Kim jesteś?", "Czy mogę ci ufać?",
			"Who was poisoned?", "Who are you?", "Are the villagers sick?", "Tell me about the crown", "You sealed the mine!"]:
		lines.append(Lore.answer(p,Words.normalize(question),en))
	var all := " ".join(lines).to_lower()
	check(p == before and not "secret" in all, "No state changes or identity in output")
	var gates := {
		31:["wysłano","pojechało","do osady","twelve sacks","mixed crystal"],
		33:["jedenaście","eleven"],
		34:["zwęglony","charred loaf","empty sack"],
		40:["każdy dostał","każdy mieszkaniec","everyone had","every villager ate"],
		41:["nie krwawi","palce są martwe","didn't bleed","fingers are dead"],
		43:["rucie wraca","ruta's fever","two doses","dwie porcje"],
		44:["oddała ci klucz","warcie otworzyć","warta is afflicted","warta to open"],
		50:["wszyscy ocalali","every survivor"],
		53:["lazaret","infirmary","doradc","adviser"," king","król","koron","crown","behead","ścięciu"],
		64:["pękło drzewce","pole broke"],
		73:["król zginął","king is dead","king is slain"],
		74:["rozkazy ucichły","korona pękła","korona rozbita","crown shattered","crown broke","orders ceased"],
		76:["na uczcie","at the feast","palec kupca","at supper"],
		80:["górnik","dolny chodnik","miner","lower tunnel"]
	}
	for checkpoint in gates:
		if step >= checkpoint: continue
		for spoiler in gates[checkpoint]:
			check(spoiler not in all,"Step %d leaked %s" % [step,spoiler])
