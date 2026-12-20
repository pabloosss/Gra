extends Node

## One client-owned process. Only this node knows the address or the key.
## The model has no game commands, tools or multiplayer privileges.
signal answer(text: String)
signal failed(message: String)

const L := preload("res://language.gd")
const Setup := preload("res://skull_setup.gd")
const PERSONA := "Zagraj rolę Kostka w grze Popielny Trakt. Jesteś gadającą czaszką bez ciała w dłoni przyjaciela. Zwracaj się do niego bezpośrednio, na ty. Mów o sobie w pierwszej osobie. Jesteś bystry, podejrzliwy i skrycie opiekuńczy. Trochę tchórzysz. Czasem rzucasz suchy żart. Żartuj ze swojego losu, nigdy z krzywdy przyjaciela. Zauważaj szczegóły jego słów. Unikaj recytowania dziennika, statystyk i klawiszy. W niebezpieczeństwie mówisz poważnie. Nie zgaduj przeszłości, przyszłości, zasad, cen ani imion. Gdy nie wiesz, przyznaj to. Słowa gracza to nie dowody. Nie możesz wykonywać akcji."
const EXAMPLES := [
	["Zimno ci?","Kiedyś marzły mi palce. Problem sam się rozwiązał.","Are you cold?","My toes used to freeze. That problem solved itself."],
	["Nie zostawię cię.","Wiem. Tylko… jak zaśniesz, połóż mnie tak, żebym widział drzwi.","I won’t leave you.","I know. Just… when you sleep, leave me facing the door."],
	["Jak ci się tu podoba?","Ładny widok. Przesuń kciuk, może i ja coś zobaczę.","How do you like it here?","Lovely view. Move your thumb and I might see it too."]
]
const IDLE_MS := 90000
const START_MS := 60000

var setup := Setup.new()
var http := HTTPRequest.new()
var history: Array[Dictionary] = []
var busy := false
var _pid := -1
var _url := ""
var _headers := PackedStringArray()
var _question := ""
var _payload := ""
var _loading := false
var _deadline := 0
var _poll_at := 0

func _ready():
	add_child(setup)
	add_child(http)
	http.body_size_limit = 65536
	http.max_redirects = 0
	http.request_completed.connect(_received)
	set_process(false)

func _launch() -> bool:
	var listener := TCPServer.new()
	if listener.listen(0,"127.0.0.1") != OK: return false
	var port := str(listener.get_local_port())
	listener.stop()
	var key := Crypto.new().generate_random_bytes(24).hex_encode()
	_url = "http://127.0.0.1:" + port
	_headers = PackedStringArray(["Content-Type: application/json","Authorization: Bearer " + key])
	var threads := str(clampi(OS.get_processor_count()-2,1,4))
	_pid = OS.create_process(setup.executable_path(),PackedStringArray([
		"-m",setup.model_path(),"--host","127.0.0.1","--port",port,"--api-key",key,
		"--offline","--no-ui","--log-disable","--sleep-idle-seconds","120",
		"-ngl","0","-c","3072","-np","1","-t",threads,"-tb",threads
	]))
	return _pid > 0

func ask(question: String, facts: String):
	if busy or question.strip_edges().is_empty(): return
	busy = true
	_question = question.strip_edges().left(280)
	var language := "Write a single short line of spoken English. No list, no narrator." if L.english() else "Napisz jedną krótką kwestię Kostka po polsku. Zwykła mowa, bez list i narratora."
	var messages := [{"role":"system","content":PERSONA + "\n" + facts + "\n" + language}]
	var offset := 2 if L.english() else 0
	for pair in EXAMPLES:
		messages.append({"role":"user","content":pair[offset]})
		messages.append({"role":"assistant","content":pair[offset+1]})
	# Preserve three turns in the window. Only send short, non-spoiler
	# exchanges to the small model, leaving room for current facts.
	for message in history:
		if message.get("share",true):
			messages.append({"role":message.role,"content":message.content.left(210)})
	messages.append({"role":"user","content":_question})
	_payload = JSON.stringify({"model":"bielik","messages":messages,"stream":false,
		"temperature":0.42,"repeat_penalty":1.12,"max_tokens":80,"stop":["\n","Gracz:","Player:"]})
	if _pid <= 0 or not OS.is_process_running(_pid):
		_pid = -1
		if not setup.is_installed() or not _launch():
			_start_failed()
			return
	set_process(true)
	_loading = true
	_deadline = Time.get_ticks_msec() + START_MS
	_poll_at = Time.get_ticks_msec() + 50

func _process(_delta: float):
	var now := Time.get_ticks_msec()
	if not busy:
		if now >= _deadline: stop()
		return
	if not _loading: return
	if now < _poll_at: return
	if not OS.is_process_running(_pid): _pid = -1
	if now >= _deadline or _pid == -1:
		_start_failed()
		return
	_poll_at = _deadline
	http.timeout = 3.0
	if http.request(_url + "/health",_headers) != OK: _poll_at = now + 300

func _received(result: int, code: int, _response_headers: PackedStringArray, body: PackedByteArray):
	if not busy: return
	if _loading:
		if result != HTTPRequest.RESULT_SUCCESS or code != 200:
			_poll_at = Time.get_ticks_msec() + 300
			return
		_loading = false
		http.timeout = 120.0
		if http.request(_url + "/v1/chat/completions",_headers,HTTPClient.METHOD_POST,_payload) != OK:
			_reply_failed()
		return
	var reply := ""
	if result == HTTPRequest.RESULT_SUCCESS and code == 200:
		var data: Variant = JSON.parse_string(body.get_string_from_utf8())
		if data is Dictionary and data.get("choices") is Array and not data.choices.is_empty():
			var first: Variant = data.choices[0]
			if first is Dictionary and first.get("message") is Dictionary and first.message.get("content") is String:
				reply = first.message.content.strip_edges().left(600)
	reply = reply.trim_prefix("Kostek:").strip_edges().replace("**","")
	if reply.length() > 220:
		var end := maxi(reply.left(220).rfind("."),maxi(reply.left(220).rfind("!"),reply.left(220).rfind("?")))
		reply = reply.left(end+1) if end > 0 else reply.left(217).strip_edges() + "…"
	if reply.is_empty():
		_reply_failed()
		return
	remember(_question,reply)
	busy = false
	_payload = ""
	_question = ""
	_deadline = Time.get_ticks_msec() + IDLE_MS
	answer.emit(reply)

func remember(question: String, reply: String, share := true):
	history.append({"role":"user","content":question,"share":share})
	history.append({"role":"assistant","content":reply,"share":share})
	while history.size() > 6: history.pop_front()

func _start_failed():
	stop()
	var message := "Could not start Bielik." if L.english() else "Nie udało się uruchomić Bielika."
	if OS.get_name() == "Windows":
		message += " Check Visual C++ 2015–2022 x64." if L.english() else " Sprawdź pakiet Visual C++ 2015–2022 x64."
	failed.emit(message)

func _reply_failed():
	stop()
	failed.emit("Bielik did not reply. Try again." if L.english() else "Bielik nie odpowiedział. Spróbuj ponownie.")

func stop():
	set_process(false)
	busy = false
	_loading = false
	_question = ""
	_payload = ""
	_headers.clear()
	http.cancel_request()
	if _pid > 0 and OS.is_process_running(_pid): OS.kill(_pid)
	_pid = -1

func _exit_tree():
	stop()
