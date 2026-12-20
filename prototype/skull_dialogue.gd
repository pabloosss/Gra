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
var _lost := 0
var _help_step := -1
var _detail := -1
var _welcome := ""
var _tale := 0
var _joke := 0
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
	return _say(hello,"curious")

func _world(panel: Node) -> String:
	var tales := Story.tales(panel)
	var line := tales[_tale % tales.size()]
	_tale += 1
	return _say(line,"curious")

func _hint(game: Node, specific := false) -> String:
	var p: Dictionary = game.panel.wearer
	var memory: Memory = game.skull_memory
	var mode := 2 if memory.style() == "short" else 1 if memory.style() == "detail" or not memory.likes_jokes() else 0
	if specific: mode = 1
	elif _help_step == p.trakt_step and mode == _detail and mode == 0:
		mode = 1
	elif _help_step < 0 and mode == 0 and memory.recent("help",p.trakt_step) > 0: mode = 1
	_detail = mode
	_help_step = p.trakt_step
	topic = "help"
	var feeling := "whisper" if p.trakt_step in [50,51,52] else "lookout" if p.trakt_step in [61,62,71,72] else "thinking" if mode == 1 else "curious"
	return _say(Story.help(game.panel,mode),feeling)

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
		_t("Nie wiem. A teraz ty mi powiedz, skąd to pytanie.","I don’t know. What made you ask?"),
		_t("Tu kończy się moja wiedza. Zostawmy to na chwilę.","That’s as far as my knowledge goes. Let’s leave it for a moment.")]
	var line: String = lines[_lost % lines.size()]
	_lost += 1
	return _say(line,"skeptical" if _lost % 2 else "sigh")

func answer(game: Node, question: String, intent := "", previous := "") -> String:
	var memory: Memory = game.skull_memory
	var q := Words.normalize(question)
	var prior_topic := topic
	topic = "chat"
	var social := banter.answer(game.panel.wearer,q,L.english(),memory.likes_jokes())
	if not social.is_empty(): return _say(social,banter.mood)
	var personal := recall.answer(memory,question)
	if not personal.is_empty():
		topic = "preference" if recall.setting else "recall"
		return _say(personal,recall.mood)
	if q in ["dokladniej","gdzie dokladnie","a gdzie dokladnie","co konkretnie","jak tam dojsc","i co potem","cos wiecej","where exactly","be more specific"] and (prior_topic == "help" or memory.recent("help",game.panel.wearer.trakt_step) > 0):
		return _hint(game,true)
	if q in ["jak wlaczyc szlak","pokaz klawisze","jakie klawisze","jak pokazac droge","how do i see the trail","show keys","jak pokazac szlak"]:
		return _say(Keys.format(_t("Szlak wywołasz [K]. Gdy dotrzesz, schowaj mnie [5]. Porozmawiasz z ludźmi przez [E].","Show the trail with [K]. Put me away with [5] and talk to people using [E].")),"nod")
	if q in ["pusc oko","mrugnij","mrugnij do mnie","puc oko","wink","wink at me"]: return _say(_t("Tylko nikomu ani słowa.","Our little secret."),"wink")
	if q in ["smiej sie","zasmiej sie","laugh"]: return _say(_t("Ha! Czekaj, bo zgubię żuchwę.","Ha! Wait, my jaw’s coming loose."),"laugh")
	if q in ["rozejrzyj sie","co widzisz","look around"]:
		topic = "here"
		return _say(Places.here(game),"lookout")
	if q in ["uklon sie","uklon","bow to me","take a bow"]: return _say(_t("Do usług. Ukłon był kiedyś głębszy.","At your service. I used to bow lower."),"bow")
	if q in ["szepnij cos","powiedz cos szeptem","whisper","whisper something"]: return _say(_t("Bliżej… Słyszysz? Tak brzmi mój własny głos.","Closer… Hear that? This is my own voice."),"whisper")
	if q in ["czemu tak mowisz","dlaczego","czemu","why"] and prior_topic == "help": return _say(Lore.recap(game.panel.wearer,L.english()),"thinking")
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
		"comment": return _say(Lore.recap(p,L.english()),"sad")
		"lore": return _world(panel)
		"buy": return _buy(game)
		"danger": return _say(Field.battle_advice(game),"danger")
		"heal": return _say(Field.healing(game),"danger" if p.hp < p.max_hp else "relief")
		"death": return _say(game.skull_events.after_death(),"relief")
		"here": return _say(Places.here(game),"lookout")
		"bell": return _say(Places.bell(game),"curious")
		"talents": return _say(Field.answer(game,"talenty"),"curious")
		"memory": return _say(Lore.answer(p,"kim jestes",L.english()),"sad")
		"trust": return _say(Lore.answer(p,"ufac",L.english()),"warm" if Lore.knows(p,"crown") else "sad" if Lore.knows(p,"confession") else "curious")
	if Words.contains_any(q,["co powiedziales","powtorz","jeszcze raz","repeat that","what did you say"]):
		if not previous.is_empty() and not _last_answer.is_empty(): return _say(_last_answer,"annoyed")
		if game.skull_events and not game.skull_events.last_line.is_empty(): return _say(game.skull_events.last_line,"curious")
	if Words.contains_any(q,["zginalem","zginelam","zabilem sie","kto mnie zabil","czemu padlem","dlaczego padlem","why did i die","killed me"]):
		return _say(game.skull_events.after_death(),"sad")
	if Words.contains_any(q,["opowiedz wiecej","opowiedz o swiecie","tell me more","another tale","tell me about the world"]) or (q == "co jeszcze" and previous == label("lore")):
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
		_joke = (_joke + 1) % jokes.size()
		return _say(jokes[_joke],"laugh")
	if q in ["co kupic","co mam kupic","co polecasz kupic","co warto kupic","what should i buy"]: return _buy(game)
	var reply := Lore.answer(p,q,L.english())
	if not reply.is_empty():
		if Words.contains_any(q,["nie zostawie","obiecuj","przyjaciel","won t leave","friend"]): return _say(reply,"warm")
		if Words.contains_any(q,["rozbije cie","roztrzask","zmiazdze","smash you","crush you"]): return _say(reply,"afraid")
		if Lore.knows(p,"confession") and not Lore.knows(p,"crown") and Words.contains_any(q,["rozkaz","krol","koron","king","crown","order"]):
			return _say(reply,"royal")
		return _say(reply,"sad" if Lore.knows(p,"confession") else "curious")
	if Words.contains_any(q,["gra sie nazywa","jak sie nazywa gra","nazwa gry","co to za gra","w co gram","game called","what game"]):
		return _say(_t("Popielny Trakt. Pył w butach, popiół w zębach. Nazwa uczciwa.","Popielny Trakt. Dust in your boots, ash in your teeth. An honest name."),"amused")
	if q in ["czesc","siema","hej","witaj","elo","hello","hi","hej kostek","siema kostek","kostek"]:
		var nick: String = game.skull_memory.nickname()
		if not nick.is_empty(): return _say(_t("Witaj, %s. Co ci chodzi po głowie?","Hello, %s. What’s on your mind?") % nick,"warm")
		return _say(_t("Ciszej, mam dziś ciężką głowę. No, opowiadaj.","Softly. My head feels heavy today. Go on."),"amused")
	if q in ["dzieki","dziekuje","dziekuje ci","dobra dzieki","thanks","thank you"]:
		return _say(_t("Tylko nikomu nie mów, że się o ciebie martwię.","Don’t tell anyone I worry about you."),"relief")
	if Words.contains_any(q,["boisz","tchorz","afraid","coward"]):
		return _say(_t("Oczywiście, że nie. Za to twoje nogi wyglądają, jakby chciały stąd bardzo szybko odejść. Posłuchajmy ich.","Of course not. Your legs, on the other hand, look ready to run. Let’s listen to them."),"danger")
	if Words.contains_any(q,["co widzisz","gdzie jestem","co tu jest","co jest w poblizu","co tu moge","what do you see","where am i","what s around"]):
		return _say(Places.here(game),"curious")
	var shopping := Words.contains_any(q,["koszt","cena","cene","ceny","sklep","kupic","sprzed","za ile","stac mnie","towar","kram","zakup","kupie ","ile za ","sprzeda","cost","price","shop","sell","buy","afford"])
	if not shopping:
		if Words.contains_any(q,["zadani","quest","misj","cel zadania","objective"]): return _hint(game)
		if Words.contains_any(q,["lecze","leczy","wypi","pic ","uzyc mikstur","jak dziala tarcza","jak dziala swieta","umiejet","zdolnosc","talent","skill","heal","drink","use ","ability","pokon","zabic","defeat","how to fight"]):
			reply = Field.answer(game,question)
			if not reply.is_empty(): return _say(reply,"danger" if p.hp*3 <= p.max_hp else "curious")
	if not shopping or Words.contains_any(q,["gdzie","znajde","where"]):
		reply = Places.answer(game,question)
		if not reply.is_empty(): return _say(reply,"curious")
	reply = Trade.answer(game,question,previous)
	if not reply.is_empty():
		topic = "trade"
		return _say(reply,"thinking")
	reply = Field.answer(game,question)
	if not reply.is_empty(): return _say(reply,"curious")
	if Words.contains_any(q,["fabul","misja","zadani","quest","story","co wiesz o","ile koszt","w sklepie","gdzie jest","gdzie znajde","jaka jest cena","where is","tell me about"]):
		return _say(_t("Tego nie wiem. Mogę ci powiedzieć, co już ustaliliśmy albo gdzie szukać następnego tropu.","I don’t know that. I can tell you what we’ve found or where to look for the next clue."),"sad")
	mood = "curious"
	return ""

func heard(text: String):
	_last_answer = text

func review(game: Node, line: String) -> String:
	# Open conversation is for personality. Redirect generated claims about
	# sensitive lore and mutable values to the same sources as direct questions.
	var q := Words.normalize(line)
	var p: Dictionary = game.panel.wearer
	if Words.contains_any(q,["kosztuj","zlot","gold","costs ","level ","poziom ","nagrod","dmg"," exp "," hp "]):
		return _say(_t("Z liczbami wolę uważać. Zapytaj wprost o cenę, nagrodę albo swoje statystyki.","Let’s check the figures. Ask me directly about a price, reward or your stats."),"curious")
	if Words.contains_any(q,["krol","koron","krysztal","doradc","lazaret","zatrul","skazon","zepsuc","dworze","scieto","your king","the king","crown","crystal","adviser","advisor","infirmary","corrupt","tainted","warta","dobromir","ruta ","kazal","otrul","zatruc","rozka","execution","poison","afflicted","gornik","zamurow","dolny chodnik","lower tunnel","miner ","sack","chorazy","dzwonnik","bellkeeper"]):
		var safe := Lore.answer(p,q,L.english())
		return _say(Lore.answer(p,"kim jestes",L.english()) if safe.is_empty() else safe,"sad")
	if Words.contains_any(q,["jako model","jako sztuczna","as an ai","language model","jako asystent"]):
		return _say(Lore.answer(p,"kim jestes",L.english()),"annoyed")
	return line
