extends Node

## One client-owned process. Only this node knows the address or the key.
## The model has no game commands, tools or multiplayer privileges.
signal answer(text: String)
signal failed(message: String)

const L := preload("res://language.gd")
const Setup := preload("res://skull_setup.gd")
const MODEL_ID := "qwen3.5-9b"
const Words := preload("res://skull_words.gd")
const PERSONA := "Play Kostek, a witty male talking skull on the Ashen Trail. Your friend is carrying you in one hand. You are just a head, with no body. You care about your friend and hide your fears behind dry humor. Answer their last question directly, even when they are playing make-believe. Keep the answer physically coherent. Never invent past events, quotes, people or game rules. Say when you don't know. Don't echo the question or repeat your previous line."
const IDLE_MS := 90000
const START_MS := 120000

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
	var threads := clampi(OS.get_processor_count()-2,1,6)
	_pid = OS.create_process(setup.executable_path(),PackedStringArray([
		"-m",setup.model_path(),"--host","127.0.0.1","--port",port,"--api-key",key,
		"--offline","--no-warmup","--no-ui","--log-disable","--sleep-idle-seconds","120",
		"--alias",MODEL_ID,"--jinja","--reasoning","off",
		"-ngl","0","-c","3072","-np","1","-t",str(mini(threads,4)),"-tb",str(threads)
	]))
	return _pid > 0

# Keep an imagined scene separate from earlier topics, including on follow-ups.
static func new_scene(question: String) -> bool:
	var q := Words.normalize(question) + " "
	for start in ["wyobraz sobie ","zalozmy ze ","zmienmy temat ","inny temat ","imagine ","let s say ","change the subject ","new topic "]:
		if q.begins_with(start): return true
	return false

# Hand-written hints, rejected replies and gaps in a conversation are
# boundaries. Never resume an unrelated exchange across one of them.
func messages_for(question: String, facts: String) -> Array:
	var en := L.english()
	var language := "Speak in one or two short English sentences. No narration." if en else "Odpowiedz po polsku w jednym krótkim zdaniu, bez narracji. Mów o sobie w rodzaju męskim."
	var messages := [{"role":"system","content":PERSONA + "\n" + facts + "\n" + language}]
	var recent := []
	var fresh := new_scene(question)
	for i in range(history.size()-2,-1,-2):
		if fresh or not history[i].get("share",false) or not history[i+1].get("share",false): break
		if history[i].content == question: break
		recent.push_front({"role":"assistant","content":history[i+1].content.left(220)})
		recent.push_front({"role":"user","content":history[i].content.left(210)})
		if recent.size() == 4 or new_scene(history[i].content): break
	messages.append_array(recent)
	messages.append({"role":"user","content":question})
	return messages

func request_for(question: String, facts: String) -> Dictionary:
	return {
		"model":MODEL_ID, "messages":messages_for(question,facts), "stream":false,
		"chat_template_kwargs":{"enable_thinking":false},
		"temperature":0.55, "top_p":0.8, "top_k":20, "min_p":0.0,
		"max_tokens":96, "stop":["\nGracz:","\nPlayer:","\nKostek:"]
	}

func ask(question: String, facts: String):
	if busy or question.strip_edges().is_empty(): return
	busy = true
	_question = question.strip_edges().left(280)
	_payload = JSON.stringify(request_for(_question,facts))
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

# Keep whole spoken sentences, drop role prefixes, new speakers and long
# digressions. A leading newline is not an empty response.
static func spoken(raw: String, truncated := false) -> String:
	# A mismatched template must never put reasoning or control tokens into memory.
	if "<think" in raw or "</think" in raw or "<|" in raw or "<tool_call" in raw: return ""
	var line := raw.strip_edges().trim_prefix("Kostek:").strip_edges().replace("**","").get_slice("\n",0)
	var end := -1
	var count := 0
	for i in mini(220,line.length()):
		if line[i] not in ".!?…" or (i+1 < line.length() and line[i+1] != " "): continue
		end = i
		count += 1
		if count == 2 or i >= 60: break
	if end >= 0: return line.left(end+1)
	return line if not truncated and line.length() <= 150 else ""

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
				reply = spoken(first.message.content,first.get("finish_reason","") == "length")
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
	var message := "Could not start Qwen 3.5 9B. Check free RAM." if L.english() else "Qwen 3.5 9B nie wystartował. Sprawdź wolną pamięć RAM."
	if OS.get_name() == "Windows":
		message += " Check Visual C++ 2015–2022 x64." if L.english() else " Sprawdź pakiet Visual C++ 2015–2022 x64."
	failed.emit(message)

func _reply_failed():
	stop()
	failed.emit("Qwen did not reply. Try again." if L.english() else "Qwen nie odpowiedział. Spróbuj ponownie.")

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
