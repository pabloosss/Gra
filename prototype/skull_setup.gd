extends Node
## A Steam depot can supply ai/ next to the executable. F5 uses the same
## layout next to project.godot. Only an explicit install() uses the network.
signal progress(message: String)
signal completed(success: bool, message: String)

const MODEL := "Bielik-1.5B-v3.0-Instruct.Q8_0.gguf"
const MODEL_URL := "https://huggingface.co/speakleash/Bielik-1.5B-v3.0-Instruct-GGUF/resolve/d3f43577b7b23c3e8a9671e1b35d26d74736277f/" + MODEL + "?download=true"
const MODEL_SHA := "014fc8a22eb85c557e395476071bacd14dd8c8a69dedb96e5dd17e8bb7cee9c3"
const MODEL_BYTES := 1699568288
const RUNTIME_URL := "https://github.com/ggml-org/llama.cpp/releases/download/b13530/llama-b13530-bin-win-cpu-x64.zip"
const RUNTIME_SHA := "961b6b98694d0160ca7ba4b82d8b9357ce64b6804e574c0719237b25f57117cf"
const RUNTIME_BYTES := 27725484
const CACHE := "user://ai/b13530-014fc8a2"
const ARCHIVE := "runtime.zip"
const SERVER := "llama-server.exe"
const RUNTIME_FILES := [
	SERVER, "llama-server-impl.dll", "llama-common.dll", "llama.dll", "mtmd.dll",
	"ggml.dll", "ggml-base.dll", "ggml-cpu-x64.dll", "libomp.dll", "LICENSE-LLVM-OpenMP",
]

var _stage := ""
var _request: HTTPRequest
var _model_download := false
var _downloaded := 0
var _last_change := 0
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
		_finish(false,"Nie udało się utworzyć folderu dla Bielika.")
		return
	var folder := DirAccess.open(_stage)
	if folder and folder.get_space_left() > 0 and folder.get_space_left() < 1820000000:
		_finish(false,"Zwolnij przynajmniej 1,82 GB na dysku z danymi gry.")
		return
	set_process(true)
	_download(false)

func _download(model: bool):
	_model_download = model
	_downloaded = 0
	_last_change = Time.get_ticks_msec()
	_request = HTTPRequest.new()
	add_child(_request)
	_request.use_threads = true
	_request.accept_gzip = false
	_request.max_redirects = 8
	_request.download_chunk_size = 512 * 1024
	_request.download_file = _stage.path_join(MODEL if model else ARCHIVE)
	_request.body_size_limit = MODEL_BYTES if model else RUNTIME_BYTES
	_request.request_completed.connect(_download_complete)
	var error := _request.request(MODEL_URL if model else RUNTIME_URL)
	if error != OK:
		_finish(false,"Nie udało się rozpocząć pobierania. Spróbuj ponownie.")
	else:
		progress.emit("Pobieranie Bielika…" if model else "Pobieranie silnika llama.cpp…")

func _process(_delta: float):
	if _worker:
		if _worker.is_alive(): return
		var error: String = _worker.wait_to_finish()
		_worker = null
		if not error.is_empty():
			_finish(false,error)
		elif _model_download:
			_publish()
		else:
			_download(true)
		return
	if not _request: return
	var bytes := _request.get_downloaded_bytes()
	var total := MODEL_BYTES if _model_download else RUNTIME_BYTES
	var now := Time.get_ticks_msec()
	if bytes != _downloaded:
		var percent := int(100.0 * bytes / total)
		if percent != int(100.0 * _downloaded / total):
			progress.emit("Pobieranie %s · %d%%" % ["Bielika" if _model_download else "llama.cpp",percent])
		_downloaded = bytes
		_last_change = now
	elif now - _last_change > 90000:
		_finish(false,"Pobieranie utknęło. Sprawdź połączenie i spróbuj ponownie.")

func _download_complete(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray):
	_request.queue_free()
	_request = null
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_finish(false,"Błąd pobierania %s (HTTP %d, kod %d). Spróbuj ponownie." % ["Bielika" if _model_download else "llama.cpp",code,result])
		return
	_stop = Semaphore.new()
	_worker = Thread.new()
	if _worker.start(_verify.bind(_stage,_model_download,_stop),Thread.PRIORITY_LOW) != OK:
		_worker = null
		_finish(false,"Nie udało się rozpocząć weryfikacji plików.")
		return
	progress.emit("Weryfikacja modelu…" if _model_download else "Weryfikacja i rozpakowanie llama.cpp…")

# A cancellable worker keeps hashing 1.7 GB off the game thread.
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
	if not FileAccess.file_exists(stage.path_join(SERVER)):
		return "W pobranej paczce brakuje silnika rozmów."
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
	if _request:
		_request.request_completed.disconnect(_download_complete)
		_request.cancel_request()
		_request.queue_free()
		_request = null
	if _worker:
		_stop.post()
		_worker.wait_to_finish()
		_worker = null
	_clear_stage(_stage)
	_stage = ""

func _exit_tree():
	cancel()
