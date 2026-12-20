extends RefCounted

const L := preload("res://language.gd")
const Story := preload("res://skull_story.gd")
const Lore := preload("res://skull_lore.gd")
const Trade := preload("res://skull_trade.gd")
const Field := preload("res://skull_field.gd")
const Places := preload("res://skull_places.gd")
const Words := preload("res://skull_words.gd")
const Talents := preload("res://talents.gd")
const LABELS := {
	"help":["Pomóż mi z zadaniem","Help with my quest"],
	"detail":["Powiedz mi dokładniej","Tell me more about the task"],
	"gear":["Co sądzisz o moim sprzęcie?","What about my gear?"],
	"comment":["Co o tym wszystkim myślisz?","What do you make of this?"],
	"lore":["Opowiedz mi o świecie","Tell me about this world"],
	"danger":["Jak to pokonać?","How do I beat it?"],
	"heal":["Jak mogę się wyleczyć?","How do I heal?"],
	"death":["Co zrobiłem źle?","What did I do wrong?"],
	"buy":["Co warto kupić?","What should I buy?"],
	"bell":["Co wiesz o tej dzwonnicy?","What about this bell tower?"],
	"talents":["W co zainwestować punkty?","Where to spend points?"],
	"here":["Co widzisz w pobliżu?","What do you see nearby?"],
	"trust":["Dlaczego mam ci ufać?","Why should I trust you?"],
	"memory":["Co sobie przypominasz?","What do you remember?"]
}
const Memory := preload("res://skull_memory.gd")
const Keys := preload("res://bindings.gd")
var recall := preload("res://skull_recall.gd").new()
var banter := preload("res://skull_banter.gd").new()
var mood := "neutral"
var topic := ""
const ThreadState := preload("res://skull_thread.gd")
const Opinion := preload("res://skull_opinion.gd")
const Expedition := preload("res://expedition.gd")
const Cave := preload("res://cave.gd")
var thread := ThreadState.new()
var _detail := -1
var _welcome := ""
var _last_topic := ""
var _last_answer := ""

static func _t(pl: String, en: String) -> String:
	return en if L.english() else pl

static func label(id: String) -> String:
	return LABELS[id][int(L.english())]

func situation(game: Node) -> String:
	var p: Dictionary = game.panel.wearer
	if p.is_empty(): return "here"
	if p.hp * 3 <= p.max_hp: return "heal"
	if not Field.threat(game).is_empty(): return "danger"
	if game.skull_events and game.skull_events.recent_death() and _last_topic != "death": return "death"
	if game.nearby_site == "Kupiec": return "buy"
	if game.nearby_site == "Zielarka" and p.hp < p.max_hp: return "heal"
	if Places.near_bell(game): return "bell"
	if not game.nearby_site.is_empty() or p.p.distance_to(game.hearth_site) < 3: return "here"
	if topic == "help" and _detail != 1: return "detail"
	if game.skull_memory.recent("trade") >= 2 and _last_topic != "gear": return "gear"
	if Talents.available(p) > 0 and _last_topic not in ["talents","trust"]: return "talents"
	return "memory" if _last_topic in ["trust","comment"] else "trust"

func _say(line: String, feeling: String) -> String:
	mood = feeling
	return line

func greeting(game: Node) -> String:
	thread.begin(game.skull_memory,game.panel.wearer.trakt_step)
	var hello := Lore.greeting(game.panel.wearer,L.english())
	if _welcome == hello: return ""
	_welcome = hello
	match situation(game):
		"heal": return _say(Field.healing(game),"danger")
		"danger": return _say(Field.battle_advice(game),"danger")
		"buy": return _say(_t("Pytaj o ceny, zanim on zapyta, ile masz przy sobie.","Ask the prices before he asks how much you’re carrying."),"amused")
		"bell": return _say(_t("Słyszysz to? Przyłóż mnie bliżej. Tylko nie do samego dzwonu.","Hear that? Hold me closer. Just not against the bell."),"curious")
	var memory: Memory = game.skull_memory
	if memory.returning:
		memory.returning = false
		var nickname := memory.nickname()
		if not nickname.is_empty():
			return _say(_t("%s! Dobrze znów słyszeć twój głos.","There you are, %s. Good to hear your voice again.") % nickname,"warm")
		if memory.recent("help",game.panel.wearer.trakt_step) > 0:
			return _say(_t("Wciąż na tym samym tropie? Przypomnieć ci drogę?","Still on the same trail? Want me to remind you of the way?"),"curious")
	if thread.seen(hello): return ""
	return _say(hello,"curious")

func _world(panel: Node) -> String:
	topic = "world"
	return _say(thread.pick(Story.tales(panel)),"curious")

func _comment(p: Dictionary, explain := false) -> String:
	topic = "comment"
	var choices := Opinion.views(p,L.english())
	if explain: choices.push_front(Opinion.why(p,L.english()))
	choices.append(Lore.recap(p,L.english()))
	return _say(thread.pick(choices),"thinking" if explain else "sad")

func _hint(game: Node, specific := false) -> String:
	var p: Dictionary = game.panel.wearer
	var memory: Memory = game.skull_memory
	var mode := 2 if memory.style() == "short" else 1 if memory.style() == "detail" or not memory.likes_jokes() else 0
	if specific: mode = 1
	var lines := [Story.help(game.panel,mode)]
	# A second request deserves a route or a tactic, not a second recital.
	if mode == 0: lines.append(Story.help(game.panel,1))
	if thread.seen(lines.front()) or specific:
		var direction := Places.goal_direction(game)
		if not direction.is_empty(): lines.append(direction)
	if specific and p.trakt_step == 50 and _main_story(game):
		lines.append(_t("Wypatruj tarczy wśród grobów, niedaleko kraty kostnicy. Tam stoi wartownik.",
			"Look for the sentry’s shield among the graves near the mortuary grate."))
		lines.append(Places.answer(game,"gdzie jest kostnica"))
	if mode != 2: lines.append(Story.help(game.panel,2))
	if mode == 2: lines.append(Story.help(game.panel,1))
	if mode == 1 and memory.likes_jokes(): lines.append(Story.help(game.panel,0))
	if not specific and p.trakt_step == 50 and _main_story(game):
		lines.append(_t("Ten z tarczą przy kostnicy. Daj mu się zamachnąć, zejdź z linii ciosu i dopiero wtedy uderz.",
			"The one with the shield by the mortuary. Let him swing, step aside, then strike."))
	var line := thread.pick(lines)
	_detail = 1 if line == Story.help(game.panel,1) else mode
	topic = "help"
	var feeling := "whisper" if p.trakt_step in [50,51,52] else "lookout" if p.trakt_step in [61,62,71,72] else "thinking" if mode == 1 else "curious"
	return _say(line,feeling)

func _main_story(game: Node) -> bool:
	var p: Dictionary = game.panel.wearer
	return not p.get("practice_skull",false) and not Cave.inside(p.p) and p.trakt_step < 80 and game.panel.tracked_npc != Expedition.TRACK

func _trust(p: Dictionary, explain := false) -> String:
	topic = "trust"
	var lines := [Lore.answer(p,"ufac",L.english())]
	if not p.get("practice_skull",false):
		if Lore.knows(p,"confession"):
			lines.append(_t("Łatwiej byłoby mi przemilczeć, czyje to pismo. Teraz znasz je tak dobrze jak ja.",
				"It would have been easier to keep quiet about that handwriting. Now you know it as well as I do."))
		elif p.trakt_step >= 40:
			lines.append(_t("Bo jeśli się mylę, wszyscy, którzy jedli chleb, mają jeszcze szansę. O to mi chodziło.",
				"Because if I’m wrong, everyone who ate that bread still has a chance. That’s what I meant."))
		else:
			lines.append(_t("Na kwicie są kreski. Możesz je policzyć bez mojej pomocy. Wolałbym, żebyś sprawdzał też resztę moich słów.",
				"You can count the marks on the receipt yourself. Check the rest of what I say just as carefully."))
	lines.append(_t("Ty możesz odejść. Ja zostanę tam, gdzie mnie położysz. Chyba wiesz, komu bardziej zależy na twoim powrocie.",
		"You can walk away. I stay wherever you put me. Guess which of us needs you to come back."))
	lines.append(_t("Kiedy czegoś nie pamiętam, pytaj, co widziałem na własne oczy. Tak będzie uczciwiej.",
		"When I’m unsure, ask what I saw with my own eyes. That’s fairer."))
	return _say(thread.pick(lines),"thinking" if explain else "warm" if Lore.knows(p,"crown") else "sad" if Lore.knows(p,"confession") else "curious")

func _hello(mem: Memory) -> String:
	topic = "hello"
	var lines := [
		_t("Słucham. Tylko przesuń kciuk, bo widzę pół świata.","I’m listening. Move your thumb, I can only see half the world."),
		_t("No, jesteś. Co ci chodzi po głowie?","There you are. What’s on your mind?"),
		_t("Miło usłyszeć znajomy głos.","Good to hear a familiar voice."),
		_t("Cześć. Masz chwilę dla mnie?","Hello. Got a moment for me?")]
	if not mem.likes_jokes(): lines.pop_front()
	if not mem.nickname().is_empty(): lines.push_front(_t("Witaj, %s. Co słychać?","Hello, %s. How are you?") % mem.nickname())
	return _say(thread.pick(lines),"warm")

func _clarify() -> String:
	topic = "clarify"
	return _say(thread.pick([
		_t("Źle cię zrozumiałem. O co dokładnie chodziło?","I misunderstood. What were you asking about?"),
		_t("Zaczekaj. Na którym słowie zgubiłem wątek?","Wait. Where did I lose you?"),
		_t("Zacznijmy od nowa. Słucham.","Let’s start over. I’m listening.")]),"skeptical")

func _follow(game: Node, q: String, previous: String) -> String:
	var p: Dictionary = game.panel.wearer
	var prior := thread.last
	var key := thread.subject
	if q in ThreadState.WRONG:
		if prior == "help":
			topic = "clarify"
			return _say(_t("Chodziło ci o drogę, o sam cel czy o to, po co tam idziemy?",
				"Did you mean the route, the next task or why we’re going there?"),"thinking")
		return _clarify()
	if prior == "clarify":
		if q in ThreadState.MORE or q in ThreadState.WHY:
			topic = "clarify"
			return _say(thread.pick([_t("Wolę dopytać, niż zgadywać. Chodzi o drogę, kogoś z osady czy twój sprzęt?",
				"I’d rather ask than guess. The route, a villager or your gear?"),
				_t("Podaj mi choć nazwę, a będę wiedział, od czego zacząć.","Give me a name so I know where to start.")]),"thinking")
		match q:
			"o droge","droge","o cel","cel","the way","the route": return _hint(game,true)
			"po co tam idziemy","o powod","o co chodzi": return _comment(p,true)
			"o sprzet","sprzet","my gear":
				topic = "trade"
				return _say(Trade.answer(game,"co mam na sobie"),"thinking")
			"o kogos z osady","kogos z osady","a villager":
				return _say(_t("Kogo masz na myśli? Dobromira, Rutę czy Wartę?","Who do you mean? Dobromir, Ruta or Warta?"),"curious")
	if prior == "trade" and Trade._follow_up(q):
		var quote := Trade.answer(game,q,thread.shop_request if not thread.shop_request.is_empty() else previous)
		if not quote.is_empty():
			topic = "trade"
			return _say(quote,"thinking")
	var where := q in ThreadState.FOLLOW_LOCATION
	var more := q in ThreadState.MORE or q in ThreadState.AGAIN
	var why := q in ThreadState.WHY
	if where and not key.is_empty():
		var route := Places.answer(game,"gdzie jest " + key)
		if not route.is_empty():
			topic = "place"
			return _say(thread.pick([Places.to_person(game,key),route,Places.landmark(key)]),"lookout")
	if q in ["jak go zabic","jak go pokonac","jak ich pokonac","jak z nim walczyc","jak go ubic","kiedy atakowac","jak z nim wygrac","jak go rozwalic","how do i beat him","how do i kill him"]:
		if key in ["ruta","dobromir","warta"]: return _say(_t("Zostawmy mieszkańców w spokoju.","Leave the villagers in peace."),"warning")
		if prior in ["help","combat","comment"] or key == "wartownik":
			var foe: String = {50:"królewskiego wartownika",62:"chorążego",71:"królewskich strażników",72:"króla"}.get(p.trakt_step,"")
			if not foe.is_empty() and _main_story(game):
				topic = "combat"
				return _say(Field.answer(game,"jak pokonać " + foe),"lookout")
	if q in ["co jak juz go zabilem","juz go zabilem","juz go zabilam","juz to zrobilem","juz to zrobilam","zrobione","i already did that","i killed him"]:
		if _main_story(game) and p.trakt_step == 50:
			topic = "help"
			return _say(_t("Wciąż brakuje nam królewskiego wartownika z cmentarza. Zwykły szkielet się nie liczy.",
				"We still need a royal sentry from the cemetery. An ordinary skeleton won’t count."),"thinking")
		return _hint(game)
	if not (where or more or why): return ""
	if where and prior in ["help","comment","combat","clarify"]: return _hint(game,true)
	if more and prior == "world": return _world(game.panel)
	if (more or why) and prior == "trust": return _trust(p,true)
	if (more or why) and prior == "comment": return _comment(p,why)
	if (more or why) and prior in ["help","combat"]:
		if why and _main_story(game):
			topic = "help"
			return _say(thread.pick([Opinion.why(p,L.english()),Lore.recap(p,L.english())]),"thinking")
		return _hint(game,true)
	if (more or why) and key in ["ruta","dobromir","warta"]:
		var detail := Lore.answer(p,"co z " + key,L.english())
		if not detail.is_empty():
			topic = "person"
			return _say(thread.pick([detail,Places.landmark(key)]),"thinking")
	if prior == "place" and (more or why) and not key.is_empty():
		if key in ["kostnica","wartownik","cmentarz"] and p.trakt_step in [50,51,52] and _main_story(game):
			topic = "place"
			return _say(thread.pick([Opinion.why(p,L.english()),Story.help(game.panel,1),Places.landmark(key)]),"thinking")
		var clue := Places.landmark(key)
		if not clue.is_empty() and not thread.seen(clue):
			topic = "place"
			return _say(clue,"lookout")
	if q in ThreadState.AGAIN:
		if prior == "trade":
			topic = "trade"
			return _say(thread.pick([_t("Chcesz wiedzieć, ile ci brakuje, czy co daje ten przedmiot?","Do you want to know how much more gold you need or what the item does?"),
				_t("Co mam sprawdzić u kupca?","What should I check at the stall?")]),"thinking")
		if prior == "joke": return _answer(game,"opowiedz dowcip","","")
		if prior == "hello": return _hello(game.skull_memory)
		if prior == "social": return _social_more(game,previous)
		return _clarify()
	if where: return _say(_t("Kogo albo czego szukasz?","Who or what are you looking for?"),"curious")
	if prior == "social" and not previous.is_empty(): return _social_more(game,previous)
	if prior == "free": return ""
	return _clarify()

func _social_more(game: Node, previous: String) -> String:
	var text := banter.answer(game.panel.wearer,Words.normalize(previous),L.english(),game.skull_memory.likes_jokes())
	if text.is_empty(): return _clarify()
	topic = "social"
	return _say(text,banter.mood)

func _buy(game: Node) -> String:
	topic = "trade"
	var memory: Memory = game.skull_memory
	var preference := memory.weapon()
	var p: Dictionary = game.panel.wearer
	if not preference.is_empty() and p.potions > 0:
		var goods := Trade.favorite(game,preference)
		if not goods.is_empty():
			return _say(goods,"wink" if memory.likes_jokes() else "nod")
	return _say(Trade.shop_advice(game),"curious")

func fallback(_game: Node) -> String:
	topic = "unknown"
	var lines := [
		_t("Zgubiłem wątek. Powiedz mi to inaczej, dobrze?","I lost the thread. Could you put that another way?"),
		_t("Nie wiem. Skąd o tym słyszałeś?","I don’t know. Where did you hear about it?"),
		_t("Z czym to łączysz? Brakuje mi kawałka tej historii.","How does that fit in? I’m missing part of the story.")]
	return _say(thread.pick(lines),"skeptical")

func answer(game: Node, question: String, intent := "", previous := "") -> String:
	thread.begin(game.skull_memory,game.panel.wearer.trakt_step)
	banter.avoid(thread.recent)
	var q := ThreadState.clean(question)
	topic = "chat"
	var follow := intent.is_empty() and (q in ThreadState.WHY or q in ThreadState.MORE or q in ThreadState.FOLLOW_LOCATION or q in ThreadState.AGAIN or (thread.last == "trade" and Trade._follow_up(q)))
	var line := _respond(game,question,intent,previous,q)
	if line.is_empty(): topic = "free"
	elif thread.seen(line):
		var key := ThreadState.subject_of(q)
		if topic == "place":
			# The shortest route still comes from the current snapshot.
			if key in ["ruta","dobromir","warta"] or (key in ["kostnica","wartownik","cmentarz"] and game.panel.wearer.trakt_step >= 50):
				line = thread.pick([line,Places.to_person(game,key),Places.landmark(key)])
		elif topic == "person" and q.begins_with("kim jest "):
			line = thread.pick([line,Lore.answer(game.panel.wearer,"co z " + key,L.english()),Places.landmark(key)])
		elif topic == "lore" and q in ["kim jestes","kim ty jestes","who are you"]:
			line = thread.pick([line,_t("Kostek. Gadająca czaszka, którą trzymasz w dłoni.","Kostek. The talking skull in your hand."),
				_t("Kostek, do usług. Co jeszcze chcesz o mnie wiedzieć?","Kostek, at your service. What else do you want to know?")])
	thread.commit(topic,q,question,follow)
	return line

func _respond(game: Node, question: String, intent: String, previous: String, q: String) -> String:
	var memory: Memory = game.skull_memory
	if intent.is_empty():
		if q in ["powtorz","powtorz prosze","powtorz to","powtorz jeszcze raz","jeszcze raz","co powiedziales","repeat that","what did you say"]:
			topic = "repeat"
			if not _last_answer.is_empty(): return _say(_last_answer,"nod")
			if game.skull_events and not game.skull_events.last_line.is_empty(): return _say(game.skull_events.last_line,"curious")
		var result := _follow(game,q,previous)
		if not result.is_empty(): return result
	var social := banter.answer(game.panel.wearer,Words.normalize(question),L.english(),memory.likes_jokes())
	if not social.is_empty():
		topic = "social"
		return _say(social,banter.mood)
	var personal := recall.answer(memory,question)
	if not personal.is_empty():
		topic = "preference" if recall.setting else "recall"
		return _say(personal,recall.mood)
	if q in ["jak wlaczyc szlak","pokaz klawisze","jakie klawisze","jak pokazac droge","how do i see the trail","show keys","jak pokazac szlak"]:
		return _say(Keys.format(_t("Szlak wywołasz [K]. Gdy dotrzesz, schowaj mnie [5]. Porozmawiasz z ludźmi przez [E].","Show the trail with [K]. Put me away with [5] and talk to people using [E].")),"nod")
	if q in ["pusc oko","mrugnij","mrugnij do mnie","puc oko","wink","wink at me"]:
		return _say(thread.pick([_t("Tylko nikomu ani słowa.","Our little secret."),_t("Widzisz? Jeszcze potrafię.","See? I still can."),
			_t("Teraz twoja kolej.","Your turn.")]),"wink")
	if q in ["smiej sie","zasmiej sie","laugh"]:
		return _say(thread.pick([_t("Ha! Czekaj, bo zgubię żuchwę.","Ha! Wait, my jaw’s coming loose."),
			_t("Ha, ha! Słyszysz, jak mi dzwonią zęby?","Ha! Hear my teeth rattle?")]),"laugh")
	if q in ["rozejrzyj sie","co widzisz","look around"]:
		topic = "here"
		return _say(Places.here(game),"lookout")
	if q in ["zaspiewaj","zaspiewaj cos","zaspiewaj mi cos","zaspiewaj mi piosenke","zaspiewaj piosenke","sing a song","sing for me"]:
		return _say(thread.pick([_t("„Po trakcie szły nogi dwie, niosły głowę… zgadnij czyją”. Dalej mi się rytm gubi.",
			"“Two feet went marching down the track, a head in hand…” I always lose the beat there."),
			_t("„Dzwon bije raz, dzwon bije dwa, kto mnie dziś niesie, ten śpiewać ma”. Twoja kolej.",
			"“One bell, two bells, let them ring. Whoever carries me must sing.” Your turn.")]),"amused")
	if q in ["uklon sie","uklon","bow to me","take a bow"]: return _say(_t("Do usług. Ukłon był kiedyś głębszy.","At your service. I used to bow lower."),"bow")
	if q in ["szepnij cos","powiedz cos szeptem","whisper","whisper something"]: return _say(_t("Bliżej… Słyszysz? Tak brzmi mój własny głos.","Closer… Hear that? This is my own voice."),"whisper")
	return _answer(game,question,intent,previous)

func _answer(game: Node, question: String, intent: String, previous: String) -> String:
	var panel: Node = game.panel
	var p: Dictionary = panel.wearer
	var q := Words.normalize(question)
	if intent.is_empty():
		for id in LABELS:
			if Words.normalize(label(id)) == q:
				intent = id
				break
	_last_topic = intent
	match intent:
		"help","detail": return _hint(game,intent == "detail")
		"gear":
			topic = "trade"
			return _say(Trade.answer(game,"co mam na sobie"),"thinking")
		"comment": return _comment(p)
		"lore": return _world(panel)
		"buy": return _buy(game)
		"danger": return _say(Field.battle_advice(game),"danger")
		"heal": return _say(Field.healing(game),"danger" if p.hp < p.max_hp else "relief")
		"death": return _say(game.skull_events.after_death(),"relief")
		"here": return _say(Places.here(game),"lookout")
		"bell": return _say(Places.bell(game),"curious")
		"talents": return _say(Field.answer(game,"talenty"),"curious")
		"memory": return _say(Lore.answer(p,"kim jestes",L.english()),"sad")
		"trust": return _trust(p)
	q = ThreadState.clean(question)
	if q in ["co o tym myslisz","co sadzisz","co o tym sadzisz","jak ty to widzisz","co o tym wszystkim sadzisz","co myslisz","what do you think"]: return _comment(p)
	if q in ["jaki masz plan","co robic","co robimy","co mamy zrobic","co mam robic","co teraz robimy","co mam dalej robic","co musze zrobic","gdzie isc","jaki jest plan","pomocy z questem","pomoz mi","pomozesz mi","daj podpowiedz","what s the plan","what should i do"]: return _hint(game)
	if q in ["czesc","siema","siemka","siemanko","hej","hejka","hejo","witaj","elo","hello","hi","hej kostek","siema kostek","kostek","kostku","witam","dzien dobry","dobry wieczor","czesc kostku","czesc kostek","czesc kolego","yo","hey"]: return _hello(game.skull_memory)
	if Words.contains_any(q,["moge ci zaufac","ci ufac","ufac ci","ufam ci","ci ufam","trust you","ci wierzyc"]): return _trust(p)
	if Words.contains_any(q,["zginalem","zginelam","zabilem sie","kto mnie zabil","czemu padlem","dlaczego padlem","why did i die","killed me"]):
		return _say(game.skull_events.after_death(),"sad")
	if Words.contains_any(q,["opowiedz mi cos o swiecie","opowiedz wiecej o swiecie","opowiedz o swiecie","tell me more","another tale","tell me about the world"]) or (q == "co jeszcze" and previous == label("lore")):
		return _world(panel)
	if Words.contains_any(q,["nagrod","reward","ile zaplaca","ile dostane za zad"]):
		return _say(Story.reward(panel),"curious")
	if Words.contains_any(q,["daj wskazowke","wskazowka","co teraz","co dalej","co mam zrobic","gdzie mam isc","nastepny trop","jakie mam zadanie","moj cel","pomoz mi z zadaniem","what next","where do i go","my quest","next clue"]):
		return _hint(game)
	if Words.contains_any(q,["kiwnij","przytaknij","nod your head","give me a nod"]):
		return _say(_t("Tak. Widzisz? Nie potrzebuję do tego karku.","See? I can do that without a neck."),"nod")
	if Words.contains_any(q,["pokrec glowa","zaprzecz","shake your head"]):
		return _say(_t("Nie. I nie kręć mną za mnie, proszę.","No. And please don’t do the shaking for me."),"shake")
	if Words.contains_any(q,["rozsmiesz","opowiedz dowcip","opowiedz zart","opowiedz kawal","tell me a joke","make me laugh"]):
		if p.hp*3 <= p.max_hp: return _say(Field.healing(game),"danger")
		var jokes := [
			_t("Ruta pytała, gdzie mnie boli. Powiedziałem, że wszędzie. Popatrzyła na mnie i dała mi pół dawki.","Ruta asked where it hurt. I said everywhere. She looked at me and gave me half a dose."),
			_t("Chciałem kupić buty. Dobromir spytał, czy na prezent. Miał czas się zastanowić, a jednak spytał.","I wanted boots. Dobromir asked if they were a gift. He had time to think, yet still he asked."),
			_t("Jak mi kiedyś postawisz nagrobek, napisz na nim «Wyszedł. Proszę nie zasypywać».","If I ever get a headstone, have it say ‘Out for a walk. Please leave open.’")]
		topic = "joke"
		return _say(thread.pick(jokes),"laugh")
	if q in ["co kupic","co mam kupic","co polecasz kupic","co warto kupic","what should i buy"]: return _buy(game)
	if Words.contains_any(q,["w jakiej grze jestesmy","w co wlasnie gram","gra sie nazywa","jak sie nazywa gra","nazwa gry","co to za gra","w co gram","game called","what game"]):
		return _say(_t("Popielny Trakt. Pył w butach, popiół w zębach. Nazwa uczciwa.","Popielny Trakt. Dust in your boots, ash in your teeth. An honest name."),"amused")
	if q in ["dzieki","dziekuje","dziekuje ci","dobra dzieki","thanks","thank you"]:
		topic = "thanks"
		return _say(thread.pick([_t("Tylko nikomu nie mów, że się o ciebie martwię.","Don’t tell anyone I worry about you."),
			_t("Dobrze się czasem na coś przydać.","Feels good to be useful."),
			_t("I ja dziękuję. Za to, że słuchasz.","Thank you too. For listening.")]),"relief")
	if q in ["po co ci zeby","po co ci te zeby","po co ci sa zeby","why do you have teeth"]:
		return _say(thread.pick([_t("Do szczękania ze strachu. Całkiem dobrze mi to wychodzi.","For chattering when I’m scared. I’m rather good at it."),
			_t("Spróbuj bez nich powiedzieć „szczęście”. No właśnie.","Try saying ‘teeth’ without them. Exactly.")]),"amused")
	if q in ["jak ci sie tu podoba","i jak ci sie tu podoba","podoba ci sie tu","jak ci sie tu zyje","how do you like it here"]:
		if p.p.distance_to(game.hearth_site) < 4:
			return _say(thread.pick([_t("Przy ogniu jest dobrze. Tylko trzymaj mnie z dala od iskier.","I like the fire. Just keep me clear of the sparks."),
				_t("Słyszysz, jak trzaska drewno? Mógłbym tu zostać do rana.","Hear that wood crackle? I could stay here till morning.")]),"warm")
		return _comment(p)
	if q in ["dobra","okej","ok","no dobra","rozumiem","jasne","juz rozumiem","aha","spoko","okay","got it"]:
		return _say(thread.pick([_t("To chodźmy.","Let’s go, then."),_t("Jestem z tobą.","I’m with you."),_t("Daj znać, gdy będę potrzebny.","Call if you need me.")]),"nod")
	if Words.contains_any(q,["boisz","tchorz","afraid","coward"]):
		return _say(_t("Oczywiście, że nie. Za to twoje nogi wyglądają, jakby chciały stąd bardzo szybko odejść. Posłuchajmy ich.","Of course not. Your legs, on the other hand, look ready to run. Let’s listen to them."),"danger")
	if Words.contains_any(q,["co widzisz","gdzie jestem","co tu jest","co jest w poblizu","co tu moge","what do you see","where am i","what s around"]):
		return _say(Places.here(game),"curious")
	var shopping := Words.contains_any(q,["koszt","cena","cene","ceny","sklep","kupic","sprzed","za ile","stac mnie","towar","kram","zakup","kupie ","ile za ","sprzeda","cost","price","shop","sell","buy","afford"])
	var looking := Places.asking_where(q)
	var reply := Field.status(game,question)
	if not reply.is_empty():
		topic = "stats"
		return _say(reply,"thinking")
	if not shopping or Words.contains_any(q,["kula ogn","kule ogn","kuli ogn","fireball","many koszt","kosztuje trening"]):
		if Words.contains_any(q,["lecze","leczy","wypi","pic ","uzyc mikstur","jak dziala tarcza","jak dziala swieta","umiejet","zdolnosc","talent","skill","heal","drink","use ","ability","pokon","zabic","defeat","how to fight","ile hp ma","ile ma hp","ile zycia ma","ile ma zycia","ile bije","ile obrazen zadaje","kula ogn","kule ogn","kuli ogn","fireball","trening"]):
			reply = Field.answer(game,question)
			if not reply.is_empty():
				topic = "combat"
				return _say(reply,"danger" if p.hp*3 <= p.max_hp else "curious")
	if looking and not Words.contains_any(q,["gdzie kup","where can i buy","where to buy"]):
		reply = Places.answer(game,question)
		if not reply.is_empty():
			topic = "place"
			return _say(reply,"lookout")
	reply = Lore.answer(p,q,L.english())
	if not reply.is_empty():
		topic = "person" if ThreadState.subject_of(q) in ["ruta","dobromir","warta"] else "lore"
		if Words.contains_any(q,["nie zostawie","obiecuj","przyjaciel","won t leave","friend"]): return _say(reply,"warm")
		if Words.contains_any(q,["rozbije cie","roztrzask","zmiazdze","smash you","crush you"]): return _say(reply,"afraid")
		if Lore.knows(p,"confession") and not Lore.knows(p,"crown") and Words.contains_any(q,["rozkaz","krol","koron","king","crown","order"]):
			return _say(reply,"royal")
		return _say(reply,"sad" if Lore.knows(p,"confession") else "curious")
	if not shopping:
		if Words.contains_any(q,["zadani","quest","misj","cel zadania","objective"]): return _hint(game)
		reply = Places.answer(game,question)
		if not reply.is_empty():
			topic = "place"
			return _say(reply,"curious")
	reply = Trade.answer(game,question,previous if thread.last == "trade" else "")
	if not reply.is_empty():
		topic = "trade"
		return _say(reply,"thinking")
	reply = Field.answer(game,question)
	if not reply.is_empty():
		topic = "combat"
		return _say(reply,"curious")
	if Words.contains_any(q,["smok","dragon","goblin","wampir","vampire","troll","jednoroz","unicorn"]) and (looking or Words.contains_any(q,["walcz","znajd","jak pokon","how to beat"])):
		topic = "unknown"
		return _say(thread.pick([_t("Nie znam takiego stwora na Trakcie. Co udało ci się zobaczyć?","I don’t know of any such creature on the trail. What did you see?"),
			_t("Takiego przeciwnika tu nie widziałem. Co cię zaatakowało?","I haven’t seen that enemy here. What attacked you?")]),"skeptical")
	if looking or Words.contains_any(q,["jak wejsc","jak wyjsc","droga do","gdize","gzie","jak dostac sie","how to enter"]):
		topic = "unknown"
		return _say(thread.pick([
			_t("Nie znam tego miejsca. Jaki punkt widzisz najbliżej na mapie?","I don’t know that place. What’s the nearest landmark on your map?"),
			_t("Nie potrafię wskazać tego na mapie. Pytasz o nasz obecny cel?","I can’t place that on the map. Do you mean our current destination?"),
			_t("Nie wiem, gdzie tego szukać. Skąd o tym wiesz?","I don’t know where to find that. Where did you hear about it?")]),"thinking")
	if shopping or Words.contains_any(q,["fabul","misja","zadani","quest","co wiesz o","ile koszt","w sklepie","jaka jest cena","ile mam ","ile ma ","ile daje","jak zdobyc","jak odblokowac","jaki mam ","kim jest ","kto to ","kto jest ","co daje ","where is","who is ","how much","how do i unlock"]):
		return fallback(game)
	mood = "curious"
	return ""

func heard(text: String):
	thread.heard(text)
	_last_answer = text

func review(game: Node, line: String, question := "") -> String:
	# Open conversation is for personality. Redirect generated claims about
	# sensitive lore and mutable values to the same sources as direct questions.
	var q := Words.normalize(line)
	var p: Dictionary = game.panel.wearer
	# Reject a repeated sentence even when surrounded by new punctuation.
	if thread.reject_model(line,question): return _clarify()
	if line.count(". ") > 0:
		var clauses := line.split(". ",false)
		if clauses.size() >= 2 and Words.normalize(clauses[0]) == Words.normalize(clauses[1]): return _clarify()
	var words := " " + q + " "
	# Recalling the player's words belongs to skull_recall, which reads actual notes.
	if Words.contains_any(words,[" twoich opowiesci o "," twoje opowiesci o "," opowiadales mi "," opowiadalas mi "," mowiles mi "," mowilas mi "," jak kiedys mowiles "," jak kiedys mowilas "," pamietam jak razem "," your stories about "," you told me "," you once said "," remember when we "]):
		return _clarify()
	for c in line:
		if c in "0123456789[]{}": return _clarify()
	if Words.contains_any(words,[" kosztuj"," zlot"," gold "," costs "," level "," poziom "," nagrod"," dmg "," exp "," hp "," press "," nacisnij "," wcisnij "," kliknij "," przyznalem "," dodalem "," ekwipun"," obrazen"," mikstur"," magiczn"," teleport"]):
		return _clarify()
	if Words.contains_any(words,[" krol"," koron"," krysztal"," doradc"," lazaret"," zatrul"," skazon"," zepsuc"," dworze"," scieto"," king "," crown"," crystal"," adviser"," advisor"," infirmary"," corrupt"," tainted"," warta "," dobromir"," ruta "," kazal"," otrul"," zatruc"," rozka"," execution"," poison"," afflicted"," gornik"," zamurow"," dolny chodnik"," lower tunnel"," miner "," sack "," chorazy"," dzwonnik"," bellkeeper"]):
		# A hallucinated character name is not a request for their biography.
		var known := Lore.answer(p,Words.normalize(question),L.english())
		if known.is_empty() or thread.seen(known): return _clarify()
		return _say(known,"sad")
	if Words.contains_any(words,[" moje zebra "," moimi zebrami "," moje rece "," w moich dloniach "," moje nogi "," mnie samej "," my ribs "," my legs "," in my hands "]):
		return _clarify()
	if Words.contains_any(words,[" gram na "," trzymam w rece "," w mojej dloni "," mam na sobie "," ide do "," biegne "," podnosze miecz"," ucinaj "," i play the "," i walk "," i hold "," jako model"," jako sztuczna"," as an ai"," language model"," jako asystent"," jako ai "," moja matka "," moj ojciec "," moja siostra "," moj brat "," kiedy bylem dzieckiem "," urodzilem "," urodzilam "," my mother "," my father "," i was born "," jestem czlowiekiem "," bylam "," zrobilam "," chcialam "]):
		return _clarify()
	if line.ends_with("…") or line.ends_with("...") or line.ends_with(","): return _clarify()
	return line
