extends RefCounted

## One client and one hero at a time. Nothing here enters actor snapshots,
## RPCs, the character save, or the list of confirmed story discoveries.
const Words := preload("res://skull_words.gd")
const FOLDER := "user://kostek"
const MAX_PAIRS := 12
const MAX_NOTES := 6
const STYLES := ["normal","short","detail"]
var _file := ""
var _state := _empty()
var saved := true
var returning := false

static func _empty() -> Dictionary:
	return {"enabled":true,"nickname":"","style":"normal","quiet":false,"humor":true,"history":[],"notes":[]}

static func _path(server: String, account: String, hero: String, training: bool) -> String:
	if server.is_empty() or account.is_empty() or hero.is_empty(): return ""
	# Use the connection address selected at sign-in, never a path sent by a server.
	var scope := JSON.stringify([server.trim_suffix("/"),account,hero,training])
	return FOLDER.path_join(scope.sha256_text()+".json")

static func remove_character(server: String, account: String, hero: String, training: bool):
	var path := _path(server,account,hero,training)
	if path.is_empty(): return
	for target in [path,path+".tmp"]:
		if FileAccess.file_exists(target):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(target))

func reset():
	_file = ""
	_state = _empty()
	returning = false
	saved = true

func bind(server: String, account: String, hero: String, training: bool, step: int):
	reset()
	_file = _path(server,account,hero,training)
	if _file.is_empty() or not FileAccess.file_exists(_file): return
	var file := FileAccess.open(_file,FileAccess.READ)
	if not file or file.get_length() > 131072:
		saved = false
		return
	var data = JSON.parse_string(file.get_as_text())
	file.close()
	if not data is Dictionary or data.get("schema") != 1:
		saved = false
		return
	for key in ["enabled","quiet","humor"]:
		if data.get(key) is bool: _state[key] = data[key]
	if data.get("nickname") is String: _state.nickname = clean_name(data.nickname)
	if data.get("style") in STYLES: _state.style = data.style
	if data.get("notes") is Array:
		for note in data.notes.slice(-MAX_NOTES):
			if note is String and not note.strip_edges().is_empty(): _state.notes.append(note.left(160))
	if data.get("history") is Array:
		for pair in data.history.slice(-MAX_PAIRS):
			if not pair is Dictionary or not pair.get("question") is String or not pair.get("reply") is String: continue
			if not (pair.get("step") is float or pair.get("step") is int): continue
			# A restored, earlier save must never recall a future confession.
			if pair.step > step or pair.step < 30: continue
			_state.history.append({"question":pair.question.left(280),"reply":pair.reply.left(640),
				"step":int(pair.step),"free":pair.get("free") == true,"topic":str(pair.get("topic","")).left(16)})
	returning = enabled() and not _state.history.is_empty()

func _store() -> bool:
	if _file.is_empty(): return true # short-lived offline test sessions
	var dir := ProjectSettings.globalize_path(FOLDER)
	if DirAccess.make_dir_recursive_absolute(dir) != OK: return false
	var temp := _file+".tmp"
	var stream := FileAccess.open(temp, FileAccess.WRITE)
	if not stream: return false
	stream.store_string(JSON.stringify(_state.merged({"schema":1})))
	stream.flush()
	var ok := stream.get_error() == OK
	stream.close()
	var src := ProjectSettings.globalize_path(temp)
	if ok and DirAccess.rename_absolute(src,ProjectSettings.globalize_path(_file)) == OK: return true
	DirAccess.remove_absolute(src)
	return false

func enabled() -> bool: return _state.enabled
func nickname() -> String: return _state.nickname if enabled() else ""
func style() -> String: return _state.style if enabled() else "normal"
func likes_jokes() -> bool: return not enabled() or _state.humor
func prefers_quiet() -> bool: return enabled() and _state.quiet
func history() -> Array: return _state.history.duplicate(true) if enabled() else []
func notes() -> Array: return _state.notes.duplicate() if enabled() else []

func profile() -> Dictionary:
	var result := _state.duplicate(true) if enabled() else _empty()
	result.enabled = enabled()
	result.saved = saved
	return result

static func clean_name(raw: String) -> String:
	var name := raw.strip_edges()
	if name.length() > 24 or name.is_empty(): return ""
	for c in name:
		if c == c.to_lower() and c == c.to_upper() and not c in "0123456789 -_": return ""
	return name if not Words.normalize(name).is_empty() else ""

func change(key: String, value: Variant) -> bool:
	if not enabled() and key not in ["enabled","clear"]: return false
	match key:
		"enabled","quiet","humor":
			if not value is bool: return false
			_state[key] = value
		"style":
			if not value in STYLES: return false
			_state.style = value
		"nickname":
			if not value is String: return false
			var nick := clean_name(value)
			if not value.strip_edges().is_empty() and nick.is_empty(): return false
			_state.nickname = nick
		"forget":
			if not value is int or value < 0 or value >= _state.notes.size(): return false
			_state.notes.remove_at(value)
		"clear":
			if value != true: return false
			var on := enabled()
			_state = _empty()
			_state.enabled = on
			returning = false
		_: return false
	saved = _store()
	return saved

func add_note(text: String):
	var note := text.strip_edges().left(160)
	if not enabled() or note.is_empty(): return
	for old in _state.notes.duplicate():
		if Words.normalize(old) == Words.normalize(note): _state.notes.erase(old)
	_state.notes.append(note)
	while _state.notes.size() > MAX_NOTES: _state.notes.pop_front()
	saved = _store()

func remember(question: String, reply: String, step: int, free: bool, topic: String):
	if not enabled() or question.is_empty() or reply.is_empty() or step < 30: return
	_state.history.append({"question":question.left(280),"reply":reply.left(640),
		"step":step,"free":free,"topic":topic})
	while _state.history.size() > MAX_PAIRS: _state.history.pop_front()
	saved = _store()

func recent(topic: String, step := -1) -> int:
	if not enabled(): return 0
	var count := 0
	for pair in _state.history.slice(-6):
		if pair.topic == topic and (step < 0 or pair.step == step): count += 1
	return count

func restore_chat(ai: Node, step: int):
	ai.history.clear()
	if not enabled(): return
	for pair in _state.history.slice(-3):
		if pair.step <= step:
			ai.remember(pair.question,pair.reply,pair.free and pair.step == step)

# Preferences only. Raw quotes, personal notes and guesses about the plot
# are never appended to the system instructions.
func guidance() -> String:
	if not enabled(): return ""
	var hints := PackedStringArray()
	if style() == "short": hints.append("Gracz woli jedno krótkie zdanie.")
	if style() == "detail": hints.append("Gracz lubi konkretny szczegół i wyjaśnienie przyczyny.")
	if not likes_jokes(): hints.append("Zachowaj powagę. Bez żartów i droczenia się.")
	return " ".join(hints)

# Only established catalogue terms go into the merchant query.
func weapon() -> String:
	var list := notes()
	list.reverse()
	for item in list:
		var q := Words.normalize(item)
		if not q.begins_with("lubie ") and not q.begins_with("wole ") and not q.begins_with("i like ") and not q.begins_with("i prefer "): continue
		var categories := {"luk":"łuk","bow":"łuk","miec":"miecz","sword":"miecz","topor":"topór","axe":"topór","kostur":"kostur","staf":"kostur","sztylet":"sztylet","dagger":"sztylet"}
		for word in q.split(" "):
			for root in categories:
				if word.begins_with(root): return categories[root]
	return ""
