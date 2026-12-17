extends Control

const GAME := "res://crypt.tscn"
# Resolve the shared camp props on the main thread. Loading these embedded
# resources first in the world loader leaks references on Godot 4.8.
const CAMP_PROPS := preload("res://camp_outpost.gd")
const GameSettings := preload("res://game_settings.gd")
const FOES := [
	"res://art/enemies/kaykit_skeleton/warrior.glb",
	"res://art/enemies/kaykit_skeleton/motion.res",
	"res://art/characters/adventurers/Barbarian.glb",
	"res://art/enemies/popielnik/popielnik_palette.png",
	"res://art/mine/blade.glb",
	"res://art/mine/shield.glb"
]
var stage: Label
var progress: ProgressBar
var resources: Array[Resource] = []

func _ready():
	if "--server" in OS.get_cmdline_user_args():
		get_tree().change_scene_to_file.call_deferred(GAME)
		return
	var prefs := GameSettings.new()
	prefs.load(GameSettings.PATH)
	prefs.apply_window(get_window())
	stage = Label.new()
	progress = ProgressBar.new()
	var background := preload("res://login_backdrop.gd").new()
	add_child(background)
	background.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	add_child(column)
	column.set_anchors_and_offsets_preset(PRESET_CENTER_LEFT)
	column.position += Vector2(48,-76)
	column.custom_minimum_size.x = 340
	column.add_theme_constant_override("separation",14)
	var title := Label.new()
	title.text = "Popielny Trakt"
	title.add_theme_font_size_override("font_size",36)
	title.modulate = Color("#e7bd77")
	column.add_child(title)
	column.add_child(stage)
	progress.show_percentage = false
	progress.custom_minimum_size.y = 7
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#dba95b")
	progress.add_theme_stylebox_override("fill",fill)
	column.add_child(progress)
	var tip := Label.new()
	tip.text = ["M   Otwórz mapę Traktu", "J   Sprawdź dziennik zadań", "I   Otwórz ekwipunek"].pick_random()
	tip.modulate = Color("#c2b9ae")
	column.add_child(tip)
	stage.text = "Wczytywanie świata…"
	await get_tree().process_frame
	var world := await fetch("res://popielny_trakt.tscn",0,70)
	if world:
		stage.text = "Przygotowywanie przeciwników…"
		for i in FOES.size():
			var asset := await fetch(FOES[i],70 + i * 4,4)
			if not asset: break
			resources.append(asset)
	stage.text = "Przygotowywanie menu…"
	await get_tree().process_frame
	var scene := load(GAME) as PackedScene if world and resources.size() == FOES.size() else null
	if not scene:
		stage.text = "Błąd wczytywania zasobów gry."
		var retry := Button.new()
		retry.text = "Spróbuj ponownie"
		retry.pressed.connect(func(): get_tree().reload_current_scene.call_deferred())
		column.add_child(retry)
		return
	progress.value = 100
	await get_tree().process_frame
	var game := scene.instantiate()
	game.set_meta("startup_resources",resources)
	get_tree().root.add_child(game)
	get_tree().current_scene = game
	queue_free()

func fetch(path: String, start: float, weight: float) -> Resource:
	if ResourceLoader.load_threaded_request(path) != OK: return null
	var fraction := []
	while true:
		var state := ResourceLoader.load_threaded_get_status(path,fraction)
		if state == ResourceLoader.THREAD_LOAD_LOADED:
			progress.value = start + weight
			return ResourceLoader.load_threaded_get(path)
		if state != ResourceLoader.THREAD_LOAD_IN_PROGRESS: return null
		if not fraction.is_empty(): progress.value = start + weight * fraction[0]
		await get_tree().process_frame
	return null
