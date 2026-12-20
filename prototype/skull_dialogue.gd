extends RefCounted

const L := preload("res://language.gd")
const Story := preload("res://skull_story.gd")
const Lore := preload("res://skull_memories.gd")
const Trade := preload("res://skull_trade.gd")
const Field := preload("res://skull_field.gd")
const Places := preload("res://skull_places.gd")
const Words := preload("res://skull_words.gd")
const Talents := preload("res://talents.gd")
const LABELS := {
	"help":["Pomóż mi z zadaniem","Help with my quest"],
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
	"memory":["Co sobie przypominasz?","What do you remember?"],
	"offer":["Kto ma dla mnie pracę?","Who has work for me?"]
}
var mood := "neutral"
var _last_tale := ""
var _tale := 0
var _welcomed := false
var _next_topic := "here"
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
	if not game.nearby_site.is_empty(): return "here"
	if Talents.available(p) > 0 and _last_topic != "talents": return "talents"
	if _next_topic != "here": return _next_topic
	if p.p.distance_to(game.hearth_site) <= 3.0: return "here"
	if game.panel.journal_entries.is_empty() and _last_topic != "offer": return "offer"
	return "here"

func _say(line: String, feeling: String) -> String:
	mood = feeling
	return line

func greeting(game: Node) -> String:
	if _welcomed: return ""
	_welcomed = true
	match situation(game):
		"heal": return _say(Field.healing(game),"danger")
		"danger": return _say(Field.battle_advice(game),"danger")
		"buy": return _say(_t("Pytaj o ceny, zanim on zapyta, ile masz przy sobie.","Ask the prices before he asks how much you’re carrying."),"amused")
		"bell": return _say(_t("Słyszysz to? Przyłóż mnie bliżej. Tylko nie do samego dzwonu.","Hear that? Hold me closer. Just not against the bell."),"curious")
	return _say(_t("O, jesteś. Przekręć mnie trochę. Od godziny oglądam twój kciuk.","Oh, there you are. Turn me a little. I’ve been staring at your thumb for an hour."),"amused")

func _world(panel: Node) -> String:
	var tales := Story.tales(panel)
	var line := tales[_tale % tales.size()]
	if line == _last_tale:
		_tale += 1
		line = tales[_tale % tales.size()]
	_tale += 1
	_last_tale = line
	return _say(line,"curious")

func answer(game: Node, question: String, intent := "", previous := "") -> String:
	var panel: Node = game.panel
	var p: Dictionary = panel.wearer
	var q := Words.normalize(question)
	if intent.is_empty():
		for id in LABELS:
			if Words.normalize(label(id)) == q:
				intent = id
				break
	_last_topic = intent
	_next_topic = "here"
	match intent:
		"help","offer": return _say(Story.help(panel),"curious")
		"comment":
			_next_topic = "trust"
			return _say(Story.comment(panel),"sad")
		"lore":
			_next_topic = "memory"
			return _world(panel)
		"buy": return _say(Trade.shop_advice(game),"amused")
		"danger": return _say(Field.battle_advice(game),"danger")
		"heal": return _say(Field.healing(game),"danger" if p.hp < p.max_hp else "relief")
		"death": return _say(game.skull_events.after_death(),"relief")
		"here": return _say(Places.here(game),"curious")
		"bell": return _say(Places.bell(game),"curious")
		"talents": return _say(Field.answer(game,"talenty"),"curious")
		"memory": return _say(Lore.identity(p),"sad")
		"trust": return _say(Lore.secret(p,"ufac"),"annoyed")
	if Words.contains_any(q,["co powiedziales","powtorz","jeszcze raz","repeat that","what did you say"]):
		if not previous.is_empty() and not _last_answer.is_empty(): return _say(_last_answer,"annoyed")
		if game.skull_events and not game.skull_events.last_line.is_empty(): return _say(game.skull_events.last_line,"curious")
	if Words.contains_any(q,["zginalem","zginelam","zabilem sie","kto mnie zabil","czemu padlem","dlaczego padlem","why did i die","killed me"]):
		return _say(game.skull_events.after_death(),"sad")
	if Words.contains_any(q,["co jeszcze","opowiedz wiecej","tell me more","another tale"]) and previous in [label("lore"),label("comment")]:
		return _world(panel)
	var reply := Lore.secret(p,q)
	if not reply.is_empty():
		if Lore.knows(p,"confession") and not Lore.knows(p,"crown") and Words.contains_any(q,["rozkaz","krol","koron","king","crown","order"]):
			return _say(reply,"royal")
		return _say(reply,"sad" if Lore.knows(p,"confession") else "curious")
	if Words.contains_any(q,["gra sie nazywa","jak sie nazywa gra","nazwa gry","co to za gra","w co gram","game called","what game"]):
		return _say(_t("Popielny Trakt. Pył w butach, popiół w zębach. Nazwa uczciwa.","Popielny Trakt. Dust in your boots, ash in your teeth. An honest name."),"amused")
	if q in ["czesc","siema","hej","witaj","elo","hello","hi","hej kostek","siema kostek","kostek"]:
		return _say(_t("Ciszej, mam dziś ciężką głowę. No, opowiadaj.","Softly. My head feels heavy today. Go on."),"amused")
	if q in ["dzieki","dziekuje","dziekuje ci","dobra dzieki","thanks","thank you"]:
		return _say(_t("Tylko nikomu nie mów, że się o ciebie martwię.","Don’t tell anyone I worry about you."),"relief")
	if Words.contains_any(q,["boisz","tchorz","afraid","coward"]):
		return _say(_t("Oczywiście, że nie. Za to twoje nogi wyglądają, jakby chciały stąd bardzo szybko odejść. Posłuchajmy ich.","Of course not. Your legs, on the other hand, look ready to run. Let’s listen to them."),"danger")
	if Words.contains_any(q,["co widzisz","gdzie jestem","co tu jest","co jest w poblizu","co tu moge","what do you see","where am i","what s around"]):
		return _say(Places.here(game),"curious")
	var shopping := Words.contains_any(q,["koszt","cena","cene","ceny","sklep","kupic","sprzed","za ile","stac mnie","towar","kram","zakup","kupie ","ile za ","sprzeda","cost","price","shop","sell","buy","afford"])
	if not shopping:
		if Words.contains_any(q,["skad znasz","skad wiesz","dlaczego wiesz","how do you know"]):
			return _say(_t("Patrzę tam, gdzie mnie obrócisz, i słucham, co mówią ludzie. Czasem nawet ciebie.","I look where you point me and listen to what people say. Sometimes I even listen to you."),"amused")
		if Words.contains_any(q,["pomoc","pomoz mi","pomozesz","rady","porade","poradzisz","wskazowk","help me","advice"]) and q.split(" ").size() <= 3:
			if p.hp * 3 <= p.max_hp: return _say(Field.healing(game),"danger")
			if not Field.threat(game).is_empty(): return _say(Field.battle_advice(game),"danger")
			return _say(Story.help(panel),"curious")
		reply = Story.question(panel,q)
		if not reply.is_empty(): return _say(reply,"curious")
		if Words.contains_any(q,["lecze","leczy","wypi","pic ","uzyc mikstur","jak dziala tarcza","jak dziala swieta","umiejet","zdolnosc","talent","skill","heal","drink","use ","ability","pokon","zabic","defeat","how to fight"]):
			reply = Field.answer(game,question)
			if not reply.is_empty(): return _say(reply,"danger" if p.hp*3 <= p.max_hp else "curious")
	if not shopping or Words.contains_any(q,["gdzie","znajde","where"]):
		reply = Places.answer(game,question)
		if not reply.is_empty(): return _say(reply,"curious")
	reply = Trade.answer(game,question,previous)
	if not reply.is_empty(): return _say(reply,"amused")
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
	if Words.contains_any(q,["krol","koron","krysztal","doradc","lazaret","zatrul","skazon","zepsuc","dworze","scieto","your king","the king","crown","crystal","adviser","advisor","infirmary","corrupt","tainted"]):
		var safe := Lore.secret(p,q)
		return _say(Lore.identity(p) if safe.is_empty() else safe,"sad")
	if Words.contains_any(q,["jako model","jako sztuczna","as an ai","language model","jako asystent"]):
		return _say(Lore.identity(p),"annoyed")
	return line
