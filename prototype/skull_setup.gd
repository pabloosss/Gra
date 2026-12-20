extends Node
## A Steam depot can supply ai/ next to the executable. F5 uses the same
## layout next to project.godot. Only an explicit install() uses the network.
signal progress(message: String)
signal completed(success: bool, message: String)

const MODEL := "Qwen3.5-9B-Q4_K_M.gguf"
const MODEL_URL := "https://huggingface.co/unsloth/Qwen3.5-9B-GGUF/resolve/3885219b6810b007914f3a7950a8d1b469d598a5/" + MODEL
const MODEL_SHA := "03b74727a860a56338e042c4420bb3f04b2fec5734175f4cb9fa853daf52b7e8"
const MODEL_BYTES := 5680522464
const RUNTIME_URL := "https://github.com/ggml-org/llama.cpp/releases/download/b13530/llama-b13530-bin-win-cpu-x64.zip"
const RUNTIME_SHA := "961b6b98694d0160ca7ba4b82d8b9357ce64b6804e574c0719237b25f57117cf"
const RUNTIME_BYTES := 27725484
const CACHE := "user://ai/b13530-03b74727"
const ARCHIVE := "runtime.zip"
const SERVER := "llama-server.exe"
const RUNTIME_FILES := [
	SERVER, "llama-server-impl.dll", "llama-common.dll", "llama.dll", "mtmd.dll",
	"ggml.dll", "ggml-base.dll", "ggml-cpu-x64.dll", "libomp.dll", "LICENSE-LLVM-OpenMP",
]

var _stage := ""
var _worker: Thread
var _stop: Semaphore

func _ready():
	set_process(false)

func can_install() -> bool:
	return OS.get_name() == "Windows" and Engine.get_architecture_name() == "x86_64"

func _folder() -> String:
	var folder := OS.get_executable_path().get_base_dir().path_join("ai")
	if OS.has_feature("editor"):
		folder = ProjectSettings.globalize_path("res://ai")
	if FileAccess.file_exists(folder.path_join(_server_name())) and _has_model(folder):
		return folder
	return ProjectSettings.globalize_path(CACHE)

func _has_model(folder: String) -> bool:
	var file := FileAccess.open(folder.path_join(MODEL), FileAccess.READ)
	return file != null and file.get_length() == MODEL_BYTES

func _server_name() -> String:
	return SERVER if OS.get_name() == "Windows" else "llama-server"

func executable_path() -> String:
	return _folder().path_join(_server_name())

func model_path() -> String:
	return _folder().path_join(MODEL)

func is_installed() -> bool:
	var folder := _folder()
	if folder != ProjectSettings.globalize_path(CACHE): return true
	if not can_install(): return false
	for name in RUNTIME_FILES:
		if not FileAccess.file_exists(folder.path_join(name)): return false
	return _has_model(folder)

func is_installing() -> bool:
	return not _stage.is_empty()

func install():
	if is_installing(): return
	if is_installed():
		completed.emit(true,"")
		return
	if not can_install():
		completed.emit(false,"Automatyczne pobieranie jest dostępne w Windows x64.")
		return
	# Separate staging directories also allow two clients to start concurrently.
	_stage = ProjectSettings.globalize_path(CACHE) + ".part-" + Crypto.new().generate_random_bytes(8).hex_encode()
	if DirAccess.make_dir_recursive_absolute(_stage) != OK:
		_finish(false,"Nie udało się utworzyć folderu dla Qwen 3.5 9B.")
		return
	var folder := DirAccess.open(_stage)
	if folder and folder.get_space_left() > 0 and folder.get_space_left() < 6000000000:
		_finish(false,"Zwolnij przynajmniej 6 GB na dysku z danymi gry.")
		return
	_stop = Semaphore.new()
	_worker = Thread.new()
	if _worker.start(_install_into.bind(_stage,_stop),Thread.PRIORITY_LOW) != OK:
		_worker = null
		_finish(false,"Nie udało się rozpocząć pobierania.")
		return
	set_process(true)

func _process(_delta: float):
	if not _worker or _worker.is_alive(): return
	var error: String = _worker.wait_to_finish()
	_worker = null
	if error.is_empty(): _publish()
	else: _finish(false,error)

# Discard notifications from a cancelled or already completed installation.
func _show_progress(stage: String, message: String):
	if stage == _stage: progress.emit(message)

func _install_into(stage: String, stop: Semaphore) -> String:
	for model in [false,true]:
		var report := func(message: String): _show_progress.call_deferred(stage,message)
		var path := stage.path_join(MODEL if model else ARCHIVE)
		var error := _download(MODEL_URL if model else RUNTIME_URL,path,
			MODEL_BYTES if model else RUNTIME_BYTES,"Qwen 3.5 9B" if model else "llama.cpp",stop,report)
		if not error.is_empty(): return error
		report.call("Weryfikacja modelu…" if model else "Weryfikacja i rozpakowanie llama.cpp…")
		error = _verify(stage,model,stop)
		if not error.is_empty(): return error
	return ""

# HTTPRequest in Godot 4.7 uses signed 32-bit sizes even with download_file.
# HTTPClient keeps a 64-bit body length. Stream to disk on the worker thread.
static func _download(url: String, path: String, total: int, label: String, stop: Semaphore, report: Callable) -> String:
	var failure := "Błąd pobierania %s. Sprawdź połączenie i spróbuj ponownie." % label
	report.call("Pobieranie %s…" % label)
	for redirect in 9:
		if stop.try_wait(): return "Anulowano."
		if not url.begins_with("https://"): return failure
		var address := url.trim_prefix("https://")
		var host := address.get_slice("/",0)
		if host.is_empty() or host == address: return failure
		var client := HTTPClient.new()
		client.read_chunk_size = 512 * 1024
		if client.connect_to_host(host,443,TLSOptions.client()) != OK: return failure
		var deadline := Time.get_ticks_msec() + 90000
		var sent := false
		while not client.has_response():
			if stop.try_wait(): return "Anulowano."
			if Time.get_ticks_msec() >= deadline or client.poll() != OK: return failure
			if client.get_status() == HTTPClient.STATUS_CONNECTED and not sent:
				var resource := address.substr(host.length())
				if client.request(HTTPClient.METHOD_GET,resource,["Accept-Encoding: identity"]) != OK: return failure
				sent = true
			elif client.get_status() not in [HTTPClient.STATUS_RESOLVING,HTTPClient.STATUS_CONNECTING,
					HTTPClient.STATUS_REQUESTING,HTTPClient.STATUS_CONNECTED,HTTPClient.STATUS_BODY]:
				return failure
			OS.delay_msec(5)
		var code := client.get_response_code()
		if code in [301,302,303,307,308]:
			url = ""
			for header in client.get_response_headers():
				if header.to_lower().begins_with("location:"):
					url = header.substr(9).strip_edges()
					break
			client.close()
			continue
		if code != 200: return "Błąd pobierania %s (HTTP %d)." % [label,code]
		return _copy_body(client,path,total,label,stop,report)
	return failure

static func _copy_body(client: HTTPClient, path: String, total: int, label: String, stop: Semaphore, report: Callable) -> String:
	var incomplete := "Niepełny plik %s. Spróbuj ponownie." % label
	if client.get_response_body_length() not in [-1,total]: return incomplete
	var file := FileAccess.open(path,FileAccess.WRITE)
	if not file: return "Nie udało się utworzyć pliku %s." % label
	var received := 0
	var percent := 0
	var last := Time.get_ticks_msec()
	while client.get_status() == HTTPClient.STATUS_BODY:
		if stop.try_wait(): return "Anulowano."
		if client.poll() != OK: return incomplete
		var block := client.read_response_body_chunk()
		if block.is_empty():
			if Time.get_ticks_msec() - last > 90000: return "Pobieranie utknęło. Sprawdź połączenie."
			OS.delay_msec(3)
			continue
		last = Time.get_ticks_msec()
		received += block.size()
		if received > total: return incomplete
		if not file.store_buffer(block): return "Nie udało się zapisać %s. Sprawdź wolne miejsce." % label
		var next := int(100.0 * received / total)
		if next > percent:
			percent = next
			report.call("Pobieranie %s · %d%%" % [label,percent])
	file.close()
	return "" if received == total else incomplete

static func _verify(stage: String, model: bool, stop: Semaphore) -> String:
	var path := stage.path_join(MODEL if model else ARCHIVE)
	var file := FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length() != (MODEL_BYTES if model else RUNTIME_BYTES):
		return "Pobrano niepełny plik. Sprawdź wolne miejsce i spróbuj ponownie."
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	while file.get_position() < file.get_length():
		if stop.try_wait(): return "Anulowano."
		var block := file.get_buffer(1024 * 1024)
		if block.is_empty(): return "Nie udało się odczytać pobranego pliku."
		hash.update(block)
	file.close()
	if hash.finish().hex_encode() != (MODEL_SHA if model else RUNTIME_SHA):
		return "Suma kontrolna pliku jest nieprawidłowa. Ponów pobieranie."
	if model: return ""
	var zip := ZIPReader.new()
	if zip.open(path) != OK: return "Nie udało się odczytać paczki llama.cpp."
	for name in zip.get_files():
		if stop.try_wait(): return "Anulowano."
		if name != name.get_file(): continue
		if name not in RUNTIME_FILES and not name.match("ggml-cpu-*.dll"): continue
		var data := zip.read_file(name)
		var output := FileAccess.open(stage.path_join(name),FileAccess.WRITE)
		if data.is_empty() or not output or not output.store_buffer(data):
			return "Nie udało się zapisać składników llama.cpp."
		output.close()
	zip.close()
	DirAccess.remove_absolute(path)
	for name in RUNTIME_FILES:
		if not FileAccess.file_exists(stage.path_join(name)):
			return "W pobranej paczce brakuje pliku %s." % name
	return ""

func _publish():
	var cache := ProjectSettings.globalize_path(CACHE)
	if not is_installed() and DirAccess.dir_exists_absolute(cache):
		# A broken installation can be replaced without ever launching partial files.
		var old := _stage + ".old"
		if DirAccess.rename_absolute(cache,old) == OK: _clear_stage(old)
	if not is_installed() and DirAccess.rename_absolute(_stage,cache) == OK: _stage = ""
	if is_installed(): _finish(true,"")
	else: _finish(false,"Nie udało się zapisać plików AI. Spróbuj ponownie.")

static func _clear_stage(folder: String):
	if folder.is_empty() or not DirAccess.dir_exists_absolute(folder): return
	for name in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)

func _finish(success: bool, message: String):
	cancel()
	completed.emit(success,message)

func cancel():
	set_process(false)
	if _worker:
		_stop.post()
		_worker.wait_to_finish()
		_worker = null
	_clear_stage(_stage)
	_stage = ""

func _exit_tree():
	cancel()
