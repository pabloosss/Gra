extends RefCounted

## Player statements can be quoted, never promoted to world facts.
const Memory := preload("res://skull_memory.gd")
const Words := preload("res://skull_words.gd")
const L := preload("res://language.gd")
var mood := "warm"
var setting := false

static func _t(pl: String, en: String) -> String:
	return en if L.english() else pl

static func _match(text: String, pattern: String) -> String:
	var regex := RegEx.new()
	if regex.compile("(?i)^"+pattern) != OK: return ""
	var found := regex.search(text)
	return found.get_string(1).strip_edges() if found else ""

static func _failed() -> String:
	return _t("Nie udało mi się tego zapisać. Zajrzyj do pamięci.","I couldn’t save that. Check my memory.")

func _preference(mem: Memory, key: String, value: Variant, line: String) -> String:
	mood = "nod"
	setting = true
	return line if mem.change(key,value) else _failed()

static func _asks_about_history(q: String) -> bool:
	if q in ["o czym gadalismy","o czym ostatnio gadalismy","o czym rozmawialismy",
		"o czym ostatnio rozmawialismy","what did i say","what was my last message","what did we talk about"]:
		return true
	if Words.contains_any(q,["pisalem o ","pisalam o ","mowilem o ","mowilam o ","what did i say about ","what did i write about "]):
		return true
	var query := q.trim_prefix("czy ").trim_prefix("pamietasz ").trim_prefix("przypomnij mi ")
	if not query.begins_with("co "): return false
	var words := query.split(" ",false)
	var verb := false
	for word in words:
		if word in ["pisalem","pisalam","napisalem","napisalam","mowilem","mowilam"]: verb = true
		elif word not in ["co","ja","ci","do","ciebie","ostatnio","wczesniej","przed","chwila"]: return false
	return verb

# Quote a specific personal note even after the rolling transcript has expired.
# Only match a named personal subject, never a guess about a quest or the world.
static func _personal_note(mem: Memory, q: String) -> String:
	var subject := _match(q,"(?:(?:jak (?:ma na imie|sie nazywa|nazywa sie)|jak[iaeo] jest|pamietasz) ((?:moj|moja|moje|moi) .+))$")
	if subject.is_empty():
		subject = _match(q,"(?:what is|what s|do you remember) (my .+)$").trim_suffix(" s name")
	if subject.is_empty(): return ""
	var notes := mem.notes()
	notes.reverse()
	for note in notes:
		if Words.normalize(note).begins_with(subject + " "):
			return _t("Pamiętam twoje słowa „%s”.","I remember you saying “%s”.") % note.trim_suffix(".")
	return ""

func _last(mem: Memory, q: String) -> String:
	var quotes := mem.history()
	quotes.reverse()
	var needle := ""
	for prefix in ["napisalem o ","napisalam o ","pisalem o ","pisalam o ","mowilem o ","mowilam o ","say about ","write about "]:
		if prefix in q:
			needle = q.get_slice(prefix,1)
			break
	for pair in quotes:
		if pair.topic == "recall": continue
		var text: String = pair.question
		if not needle.is_empty() and not needle in Words.normalize(text):
			# "o łukach" can refer back to "lubię łuki".
			var stem := needle
			for ending in ["ach","ami","ow","ie","u"]:
				if needle.ends_with(ending) and needle.length() - ending.length() >= 3:
					stem = needle.trim_suffix(ending)
					break
			if stem == needle or not (" "+stem) in (" "+Words.normalize(text)): continue
		return _t("Twoje słowa brzmiały „%s”.","You said “%s”.") % text.trim_suffix(".")
	return _t("Tego nie mam w pamięci. Przypomnisz mi?","I don’t remember that. Will you remind me?")

func answer(mem: Memory, raw: String) -> String:
	mood = "warm"
	setting = false
	var text := raw.strip_edges().trim_suffix(".").trim_suffix("!").strip_edges()
	var q := Words.normalize(text)
	if q.begins_with("kostek ") or q.begins_with("kostku "):
		text = text.substr(6).strip_edges().trim_prefix(",").strip_edges()
		q = Words.normalize(text)
	var explicit_note := q.begins_with("zapamietaj ") or q.begins_with("remember that ")
	if explicit_note:
		text = _match(text,"(?:zapami[eę]taj|remember)[,: ]+(?:(?:[zż]e|that) +)?(.+)")
		q = Words.normalize(text)
	var nick := _match(text,"(?:m[oó]w (?:do mnie|mi|na mnie)|nazywaj mnie|zwracaj si[eę] do mnie|mam na imi[eę]|wo[lł]aj na mnie|call me|my name is) +(.+)")
	if Words.contains_any(Words.normalize(nick),["o tym","o sobie"]) or Words.normalize(nick).begins_with("o "):
		nick = ""
	if _asks_about_history(q):
		if not mem.enabled(): return _off()
		mood = "thinking"
		return _last(mem,q)
	if Words.contains_any(q,["jak mam na imie","moje imie","moj pseudonim","jak sie nazywam","jak na mnie mowisz","jak masz do mnie mowic","what s my name","what is my name","my nickname"]):
		if not mem.enabled(): return _off()
		if mem.nickname().is_empty(): return _t("Jak mam się do ciebie zwracać? Powiedz choćby „Mów mi Wilk”.","What should I call you? Try “Call me Wolf”.")
		return _t("%s. A myślisz, że po co mi tyle miejsca w głowie?","%s. What do you think all this space in my head is for?") % mem.nickname() if mem.likes_jokes() else mem.nickname()+"."
	if not explicit_note and mem.enabled():
		var known := _personal_note(mem,q)
		if not known.is_empty():
			mood = "thinking"
			return known
	if Words.contains_any(q,["co o mnie wiesz","co wiesz o mnie","co pamietasz o mnie","co o mnie pamietasz","co lubie","co zapamietales","pamietasz mnie","what do you remember about me","what do i like","what do you know about me"]):
		if not mem.enabled(): return _off()
		var lines := PackedStringArray()
		if not mem.nickname().is_empty(): lines.append(_t("Znam cię jako %s.","I call you %s.") % mem.nickname())
		var notes := mem.notes()
		if notes.is_empty() and ("lubie" in q or "i like" in q):
			return _t("Jeszcze tego nie wiem. Co lubisz?","You haven’t told me yet. What do you like?")
		if not notes.is_empty():
			var note: String = notes.back()
			if "lubie" in q or "i like" in q:
				notes.reverse()
				for item in notes:
					if Words.contains_any(Words.normalize(item),["lubie","wole","prefer","i like"]):
						if not L.english() and Words.normalize(item) in ["lubie luki","wole luki"]:
							if not mem.likes_jokes() or mem.style() == "short": return "Lubisz łuki."
							mood = "wink"
							return "Lubisz łuki. Ja też wolę, kiedy między nami a kłopotami jest ze trzydzieści kroków."
						note = item
						break
				if not Words.contains_any(Words.normalize(note),["lubie","wole","prefer","i like"]):
					return _t("Jeszcze tego nie wiem. Co lubisz?","You haven’t told me yet. What do you like?")
			lines.append(_t("Pamiętam twoje słowa „%s”.","I remember you saying “%s”.") % note.trim_suffix("."))
		if mem.style() == "short": lines.append(_t("Lubię, gdy każesz mi się streszczać.","You like me to keep it brief.") if mem.likes_jokes() else _t("Wolisz krótkie wskazówki.","You prefer short hints."))
		if not lines.is_empty(): return " ".join(lines)
		return _last(mem,q)
	if q in ["zapomnij wszystko","wyczysc pamiec","usun pamiec","zapomnij o mnie","forget everything","clear memory"]:
		return _t("Otwórz „Pamięć” i potwierdź wyczyszczenie. Chcę mieć pewność, że tego chcesz.","Open Memory and confirm the reset. I want to be sure.")
	if not mem.enabled():
		if explicit_note or not nick.is_empty() or q in ["zapamietaj","wlacz pamiec","turn on memory"]: return _off()
		return ""
	if q in ["zapomnij moje imie","zapomnij moje przezwisko","forget my name"]:
		return _preference(mem,"nickname","",_t("Dobrze. Przestanę cię tak nazywać.","All right. I won’t call you that anymore."))
	if not nick.is_empty():
		nick = nick.trim_prefix("„").trim_suffix("”").strip_edges()
		if Memory.clean_name(nick).is_empty(): return _t("Podaj mi samo imię albo przezwisko. Do 24 znaków.","Just a name or nickname, up to 24 characters.")
		return _preference(mem,"nickname",nick,_t("%s. Dobrze, tak będę cię wołał.","%s. That’s what I’ll call you.") % nick)
	if q in ["mow krotko","pisz krotko","krocej","krotko i na temat","streszczaj sie","mniej gadania","wole krotkie odpowiedzi","krotsze odpowiedzi","keep it short","be brief","shorter"]:
		return _preference(mem,"style","short",_t("Dobrze. Krótko.","All right. Brief it is."))
	if q in ["mow dokladniej","mow wiecej","wyjasniaj dokladniej","dawaj wiecej szczegolow","wole dluzsze odpowiedzi","mow szczegolowo","more detailed hints","give me detailed hints"]:
		return _preference(mem,"style","detail",_t("Będę ci podpowiadał, na co patrzeć po drodze.","I’ll point out what to look for along the way."))
	if q in ["mow normalnie","zwykle podpowiedzi","normal hints"]:
		return _preference(mem,"style","normal",_t("Wróćmy do tego, jak gadaliśmy wcześniej.","Back to our usual pace, then."))
	if q in ["bez zartow","nie zartuj","przestan zartowac","badz powazny","nie wyglupiaj sie","mniej zartow","no jokes","be serious"]:
		return _preference(mem,"humor",false,_t("Rozumiem. Potraktuję to poważnie.","I understand. I’ll take this seriously."))
	if q in ["wiecej zartow","mozesz zartowac","zartuj wiecej","lubie twoje zarty","more jokes","you can joke"]:
		return _preference(mem,"humor",true,_t("Zapamiętam. Świadków nie było, ale zapamiętam.","I’ll remember that. No witnesses, sadly."))
	if q in ["badz ciszej","ciszej w drodze","mniej komentarzy","mniej gadaj","fewer comments","keep quiet"]:
		return _preference(mem,"quiet",true,_t("Przyciszę się. Gdy zrobi się groźnie, ostrzegę cię.","I’ll keep quiet. I’ll warn you if there’s trouble."))
	if q in ["wiecej komentarzy","odzywaj sie","odzywaj sie czesciej","speak up","more comments"]:
		return _preference(mem,"quiet",false,_t("Dobrze. Dam znać, gdy coś zauważę.","I’ll tell you if I spot anything."))
	if q == "zapamietaj": return _t("Co mam zapamiętać? Powiedz na przykład „Zapamiętaj, że lubię łuki”.","Try saying “Remember that I like bows”.")
	if explicit_note or q.begins_with("lubie ") or q.begins_with("wole ") or q.begins_with("i like ") or q.begins_with("i prefer "):
		if text.length() > 160: return _t("Skróć mi to do 160 znaków. Chcę zapamiętać całość.","Keep it under 160 characters so I can remember it all.")
		setting = true
		mem.add_note(text)
		if not mem.saved: return _failed()
		mood = "thinking"
		if not L.english() and q in ["lubie luki","wole luki"] and mem.likes_jokes():
			return "Łuki, zapamiętam. Tylko nie wieszaj mnie na cięciwie."
		return _t("Zapamiętam twoje słowa „%s”.","I’ll remember your words “%s”.") % text
	return ""

func _off() -> String:
	return _t("Pamięć jest wyłączona. Możesz ją włączyć u góry rozmowy.","Memory is off. You can enable it at the top of our chat.")
