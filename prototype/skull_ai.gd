extends Node

## One client-owned process. Only this node knows the address or the key.
## The model has no game commands, tools or multiplayer privileges.
signal answer(text: String)
signal failed(message: String)

const L := preload("res://language.gd")
const Setup := preload("res://skull_setup.gd")
const PERSONA := "Masz na imię Kostek. Jesteś czaszką dawnego strażnika Popielnego Traktu. Rozmawiasz z bohaterem, który trzyma cię w dłoni. O sobie mów „ja”, a o graczu „ty”. To gracz wykonuje zadania. Odpowiadaj krótko, w 1–3 zdaniach, z odrobiną czarnego humoru. Najpierw odpowiedz konkretnie na pytanie. Nie wymyślaj mechanik, postaci ani celów. Gdy brak informacji, powiedz, że nie wiesz. Nie możesz wykonywać akcji. Aktualne fakty o grze mają pierwszeństwo przed historią rozmowy."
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
	var language := "Answer in English." if L.english() else "Odpowiadaj po polsku."
	var messages := [{"role":"system","content":PERSONA + " " + language + "\n" + facts}]
	messages.append_array(history)
	messages.append({"role":"user","content":_question})
	_payload = JSON.stringify({"model":"bielik","messages":messages,"stream":false,
		"temperature":0.55,"repeat_penalty":1.12,"max_tokens":128})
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
	if reply.is_empty():
		_reply_failed()
		return
	history.append({"role":"user","content":_question})
	history.append({"role":"assistant","content":reply})
	while history.size() > 6: history.pop_front()
	busy = false
	_payload = ""
	_question = ""
	_deadline = Time.get_ticks_msec() + IDLE_MS
	answer.emit(reply)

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
