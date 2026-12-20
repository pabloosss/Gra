extends Control

const L := preload("res://language.gd")
const GAME := "res://crypt.tscn"
# Resolve the trail and its camp_outpost base on the main thread. Loading
# embedded props and smoke first in the world loader leaks references on 4.8.
const TRAIL_PROPS := preload("res://pilgrim_trail.gd")
const GameSettings := preload("res://game_settings.gd")
const Gear := preload("res://gear.gd")
const Style := preload("res://crypt_theme.gd")
const Weapons := preload("res://weapon_data.gd")
const Audio := preload("res://battle_audio.gd")
const Orc := preload("res://orc_visual.gd")
const Projectile := preload("res://projectile_visual.gd")
const People := preload("res://people.gd")
const PARALLEL_LOADS := 10
const COMBAT := [
	"res://art/fire_projectile.png",
	"res://art/weapons/gestures.res",
	"res://art/animations/ual/adventurer.res",
	"res://art/characters/adventurers/motion.res",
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
	L.apply(prefs.language())
	prefs.apply_window(get_window())
	stage = Label.new()
	stage.add_theme_color_override("font_color",Style.PAPER)
	progress = ProgressBar.new()
	var background := preload("res://login_backdrop.gd").new()
	add_child(background)
	background.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	add_child(column)
	column.set_anchors_and_offsets_preset(PRESET_CENTER_LEFT)
	column.position += Vector2(50,-92)
	column.custom_minimum_size.x = 340
	column.add_theme_constant_override("separation",14)
	var title := Label.new()
	title.text = "Popielny Trakt"
	title.add_theme_font_override("font",Style.heading_font())
	title.add_theme_font_size_override("font_size",40)
	title.add_theme_constant_override("outline_size",3)
	title.modulate = Color("#e7bd77")
	column.add_child(title)
	var rule := TextureRect.new()
	rule.texture = preload("res://art/menu/rule.svg")
	rule.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rule.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rule.custom_minimum_size.y = 11
	column.add_child(rule)
	var caption := HBoxContainer.new()
	column.add_child(caption)
	stage.size_flags_horizontal = SIZE_EXPAND_FILL
	caption.add_child(stage)
	var percent := Label.new()
	percent.add_theme_color_override("font_color",Style.GOLD)
	percent.text = "0%"
	caption.add_child(percent)
	progress.value_changed.connect(func(value): percent.text = "%d%%" % int(value))
	progress.show_percentage = false
	progress.custom_minimum_size.y = 7
	var fill := Style.surface(Color("#be7f38"),Color("#e9bb70"),0)
	progress.add_theme_stylebox_override("background",Style.surface(Style.INK,Style.BORDER,0))
	progress.add_theme_stylebox_override("fill",fill)
	column.add_child(progress)
	var tip := Label.new()
	tip.text = ["M   Otwórz mapę Traktu", "J   Sprawdź dziennik zadań", "I   Otwórz ekwipunek"].pick_random()
	tip.modulate = Color("#c2b9ae")
	column.add_child(tip)
	stage.text = "Wczytywanie świata…"
	await get_tree().process_frame
	var world := await fetch("res://popielny_trakt.tscn",0,55)
	var scene: PackedScene
	if world:
		stage.text = "Przygotowywanie walki i wyposażenia…"
		if await fetch_combat():
			stage.text = "Przygotowywanie menu…"
			await get_tree().process_frame
			# Generate the shared menu and HUD emblems once, outside gameplay.
			var until := Time.get_ticks_usec() + 2500
			for key in Style.Emblems.PAINT.keys() + ["coin","stats","map","journal","talents","bag"]:
				Style.Emblems.icon(key)
				if Time.get_ticks_usec() >= until:
					await get_tree().process_frame
					until = Time.get_ticks_usec() + 2500
			scene = load(GAME)
	if not scene:
		stage.text = "Błąd wczytywania zasobów gry."
		var retry := Button.new()
		retry.text = "Spróbuj ponownie"
		retry.pressed.connect(func(): get_tree().reload_current_scene.call_deferred())
		column.add_child(retry)
		return
	progress.value = 88
	await get_tree().process_frame
	var game := scene.instantiate()
	game.set_meta("startup_resources",resources)
	get_tree().root.add_child(game)
	game.panel.hide()
	stage.text = "Przygotowywanie broni i efektów…"
	game.battle_audio.prepare()
	# Budget expensive scene instances and SVG rasterization across loading frames.
	var deadline := Time.get_ticks_usec() + 2500
	var items := Weapons.MODELS.keys() + Gear.BASE_NAMES.keys()
	for i in items.size():
		var id: String = items[i]
		if Weapons.MODELS.has(id): game.sword.prepare_weapon(id)
		else:
			Gear.ui_texture(id)
			if Gear.slot(id) == "gloves": game.sword.hands.prepare(id)
		if Time.get_ticks_usec() >= deadline:
			progress.value = 88 + 9.0 * (i+1) / items.size()
			await get_tree().process_frame
			deadline = Time.get_ticks_usec() + 2500
	progress.value = 98
	stage.text = "Przygotowywanie grafiki osady i kopalni…"
	await get_tree().process_frame
	var preview: Camera3D = await game.get_node("PopielnyTrakt").warm_up_world()
	if preview:
		progress.value = 99
		warm_up_combat(game,preview)
		await RenderingServer.frame_post_draw
	progress.value = 100
	await get_tree().process_frame
	get_tree().current_scene = game
	game.panel.show()
	queue_free()

# Draw representative materials, rigs and glyphs on the private preview only.
# Loading a PackedScene alone does not compile its first rendered shader variant.
func warm_up_combat(game: Node, preview: Camera3D):
	for id in ["guard_sword","war_bow","march_mace"]:
		var hands: Node3D = game.HeldWeapon.new()
		hands.set_weapon(id)
		preview.add_child(hands)
	# Rasterize the sigil and cache the guard's materials before the first cast.
	var guard: Node3D = game.summon_view.create_guard(true,preview)
	guard.position = Vector3(1,-1.2,-3)
	var actors := [game.SkeletonFoe.new(),game.ZombieFoe.new()]
	for kind in Orc.MODELS: actors.append(Orc.new(kind))
	for i in actors.size():
		var actor: Node3D = actors[i]
		actor.position = Vector3(i - 2,-1.6,-4)
		preview.add_child(actor)
	var rat := AnimatedSprite3D.new()
	rat.sprite_frames = game.enemy_view.rat_frames
	rat.animation = &"idle"
	rat.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	rat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	rat.position = Vector3(0,-0.5,-2)
	preview.add_child(rat)
	game.enemy_view.add_range_ring(rat,1.0,Color("#e3aa5b88"))
	var digits: Label3D = game.damage_label()
	digits.text = "0123456789"
	digits.position.z = -3.0
	preview.add_child(digits)
	for kind in ["fireball","arcane","orc_bolt","orc_arrow","ghost"]:
		var shot := Projectile.create({"kind":kind,"v":Vector3.FORWARD})
		shot.position.z = -2.0
		preview.add_child(shot)
	Projectile.blast(preview,Vector2(0,-3),game.TalentCombat.RADIUS,"blast")

# Keep references for the lifetime of the client. A resource loader cache entry
# alone is weak, so unequipping an item could otherwise evict its icon or model.
static func combat_paths() -> Array:
	var paths := COMBAT + Orc.MODELS.values() + Weapons.MODELS.values() + Weapons.ARROWS.values()
	paths.append_array(Audio.clip_paths())
	for build in People.BUILDS: paths.append("res://art/animations/ual/%s.res" % build)
	for anim in ["idle","walk","run","attack","hurt"]:
		paths.append("res://art/arena/rat_%s.png" % anim)
	for id in Weapons.MODELS.keys() + Gear.BASE_NAMES.keys():
		var path := Gear.texture_path(id)
		if not paths.has(path): paths.append(path)
	return paths

func fetch_combat() -> bool:
	var paths := combat_paths()
	var pending: Array[String] = []
	var failed := false
	var next := 0
	# On failure, drain outstanding requests before offering a retry.
	while not pending.is_empty() or (not failed and next < paths.size()):
		while not failed and next < paths.size() and pending.size() < PARALLEL_LOADS:
			var path: String = paths[next]
			next += 1
			if ResourceLoader.load_threaded_request(path) != OK:
				failed = true
				break
			pending.append(path)
		for i in range(pending.size()-1,-1,-1):
			var path := pending[i]
			if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				continue
			pending.remove_at(i)
			var asset := ResourceLoader.load_threaded_get(path)
			if asset: resources.append(asset)
			else: failed = true
		progress.value = 55 + 31.0 * resources.size() / paths.size()
		if not pending.is_empty(): await get_tree().process_frame
	return not failed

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
