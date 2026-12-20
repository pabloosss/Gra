extends RefCounted

## Thread of the current conversation. Preserve the subject of a short follow-up,
## never a stale price, position, health value or unconfirmed quest transition.
const Words := preload("res://skull_words.gd")
const L := preload("res://language.gd")
const Memory := preload("res://skull_memory.gd")
const SUBJECTS := {
	"ruta":["ruta","rute","ruty","rucie","zielarka","zielarke","herbalist"],
	"dobromir":["dobromir","dobromira","dobromirem","kupca","kupiec","kupcem","merchant"],
	"warta":["warta","warte","warty","warcie","strazniczka","strazniczke","gatekeeper"],
	"kostnica":["kostnica","kostnice","kostnicy","mortuary","morgue"],
	"cmentarz":["cmentarz","cmentarzu","cmentarza","cemetery","graveyard"],
	"wartownik":["wartownika","wartownik","wartownikiem","sentry"],
	"mlyn":["mlyn","mlyna","mlynie","mlynem","mill"],
	"kaplica":["kaplica","kaplicy","kaplice","chapel"],
	"ognisko":["ognisko","ognisku","ogniska","campfire"],
	"schowek":["schowek","schowka","schowku","stash"],
	"wyrobisko":["wyrobisko","wyrobiska","wyrobisku","mine"],
}
const FOLLOW_LOCATION := ["gdzie","gdzie to jest","gdzie dokladnie","gdzie konkretnie","gdzie szukac","gdzie go znajde","gdzie ja znajde","gdzie on jest","gdzie ona jest","gdzie jest ona","gdzie jest on","gdzie stoi","gdzie jej szukac","gdzie go szukac","jak tam dojsc","jak tam trafic","jak dojsc","ktoredy","jak daleko","gdzie mam stanac","gdzie mam stac","jak do niej dojsc","jak do niego dojsc","where","where exactly","where is she","where is he","where is it","how far","how do i get there"]
const MORE := ["dokladniej","rozwin","powiedz wiecej","opowiedz wiecej","wiecej","cos wiecej","co konkretnie","co masz na mysli","co jeszcze","co z tego","i co","co potem","i co potem","co z nim","co z nia","powiedz cos wiecej","be more specific","tell me more","what else","go on","what do you mean"]
const WHY := ["po co","po co to","dlaczego","czemu","dlaczego tak","czemu tak","czemu tak mowisz","dlaczego tak myslisz","skad wiesz","why","why is that","how do you know"]
const WRONG := ["powtarzasz sie i bredzisz","bredzisz i powtarzasz sie","znowu bredzisz","znow bredzisz","gadasz bez sensu","nie o to pytam","nie o to pytalem","nie o to pytalam","nie o to chodzi","nie o to mi chodzi","nie o tym mowie","nie rozumiesz","gadasz glupoty","gadasz bzdury","bredzisz","co ty bredzisz","ale bredzisz","co ty gadasz","nic nie rozumiem","zmyslasz","bzdura","to nieprawda","to nie ma sensu","to nie to","pomyliles sie","that s wrong","that s not what i asked","you re making things up"]
const AGAIN := ["znow sie powtarzasz","znowu sie powtarzasz","ile razy bedziesz to powtarzal","to juz wiem","caly czas mowisz to samo","powtarzasz sie","ciagle sie powtarzasz","znowu to samo","mowisz to samo","ciagle to samo","juz to mowiles","to juz mowiles","juz to wiem","wiem to","nie powtarzaj sie","przestan sie powtarzac","powiedz cos innego","cos innego","powiedz inaczej","inaczej","nie powtarzaj","you said that already","you re repeating yourself","stop repeating yourself","something else","say it differently"]
var recent: Array[String] = []
var last := ""
var subject := ""
var shop_request := ""
var _step := -1
var _english := false
var _past: Array[String] = []

static func clean(text: String) -> String:
	var q := Words.normalize(text).trim_suffix(" xd")
	for name in ["kostku","kostek"]:
		q = q.trim_prefix(name + " ").trim_suffix(" " + name)
	return q.trim_prefix("ej ").trim_prefix("no ").trim_prefix("a ").trim_prefix("powiedz mi ")

static func subject_of(q: String) -> String:
	var words := q.split(" ",false)
	for key in SUBJECTS:
		for word in SUBJECTS[key]:
			if word in words: return key
	return ""

func begin(mem: Memory, step: int):
	if _step == step and _english == L.english(): return
	last = ""
	subject = ""
	shop_request = ""
	recent.clear()
	_past.clear()
	for pair in mem.history():
		if pair.step == step:
			heard(pair.reply)
			if _step == -1: # reload only the controls of recent turns, never their values
				var q := clean(pair.question)
				var follow := q in WHY or q in MORE or q in FOLLOW_LOCATION or q in AGAIN
				if last == "trade" and pair.topic == "trade":
					follow = preload("res://skull_trade.gd")._follow_up(q)
				commit(pair.topic,q,pair.question,follow)
	_step = step
	_english = L.english()

func heard(line: String):
	if line.is_empty(): return
	recent.append(line)
	_past.append(Words.normalize(line))
	if recent.size() > 10:
		recent.pop_front()
		_past.pop_front()

func seen(line: String) -> bool:
	return Words.normalize(line) in _past

# Pick the first unused observation. Once a pool is exhausted, prefer the
# least recently spoken one, even across a close/reopen or a saved session.
func pick(lines: Array) -> String:
	var best := ""
	var oldest := _past.size()
	for line in lines:
		if line.is_empty(): continue
		var rank := _past.rfind(Words.normalize(line))
		if rank < 0: return line
		if rank < oldest:
			best = line
			oldest = rank
	return best

func commit(topic: String, q: String, original: String, follow: bool):
	if topic == "repeat": return
	last = topic
	if not follow:
		subject = subject_of(q) if topic in ["person","place","combat","lore"] else ""
	if topic != "trade":
		shop_request = ""
	elif not follow:
		shop_request = original

func reject_model(line: String, question: String) -> bool:
	var plain := Words.normalize(line)
	if plain.is_empty() or plain == Words.normalize(question) or plain in _past: return true
	# Compare the wording, ignoring punctuation and short connective words.
	var tokens := {}
	for word in plain.split(" ",false):
		if word.length() >= 3: tokens[word] = true
	if tokens.size() < 4: return false
	for old in _past:
		var other := {}
		var shared := 0
		for word in old.split(" ",false):
			if word.length() < 3 or other.has(word): continue
			other[word] = true
			if tokens.has(word): shared += 1
		if shared >= 4 and shared * 5 >= maxi(tokens.size(),other.size()) * 4: return true
	return false
