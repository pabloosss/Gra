extends Node

## Client-only music, environment and local movement. Spatial combat, quest
## sounds and dialogue keep their own players and volume controls.
const Gear := preload("res://gear.gd")
const Journey := preload("res://journey.gd")
const Road := preload("res://pilgrim_road.gd")
const ROOT := "res://art/audio/"
const SCORE := ["embers","pilgrim","hollow","iron","crown"]
const AMBIENCE := ["camp","night","cave","fire","river"]
const FX := ["blade","bow","focus","coin","pack","legend","drink","level","fall","travel",
	"wood1","wood2","wood3","stone1","stone2","stone3","dirt1","dirt2","dirt3"]
const POOL := 6

static func clip_paths() -> Array[String]:
	var paths: Array[String] = []
	for id in SCORE: paths.append(ROOT+"score/"+id+".ogg")
	for id in AMBIENCE: paths.append(ROOT+"ambience/"+id+".ogg")
	for id in FX: paths.append(ROOT+"fx/"+id+".ogg")
	return paths

# Fade in linear amplitude. Keep the playhead so returning from a short
# encounter doesn't restart the song. Inactive layers don't decode audio.
class Layer extends AudioStreamPlayer:
	var amount := 0.0
	var target := 0.0
	var resume_at := 0.0
	var music: bool

	func _init(clip: AudioStream, is_music: bool):
		stream = clip
		music = is_music
		volume_db = -80.0

	func tick(dt: float, gain: float, duration: float):
		amount = move_toward(amount,target,dt/duration)
		if amount <= 0.0 or gain <= 0.0:
			if playing:
				resume_at = fmod(get_playback_position(),stream.get_length())
				stop()
			return
		var dB := linear_to_db(amount*gain)
		if not is_equal_approx(dB,volume_db): volume_db = dB
		if not playing: play(resume_at)

var layers: Dictionary[String,Layer] = {}
var clips := {}
var voices: Array[AudioStreamPlayer] = []
var random := RandomNumberGenerator.new()
var roads: Array[PackedVector2Array] = []
var bridge := Vector2.INF
var axis := Vector2.UP
var hearth := Vector2.INF
var score := "embers"
var terrain := ""
var threat := ""
var linger := 0.0
var music_gain := 0.0
var world_gain := 0.0
var effects_gain := 0.0
var duck := 1.0
var speaking := false
var output_active := true
var previous := Vector2.INF
var stride := 0.0
var last_step := 0
var last_hits := 0
var last_hp := 0
var last_pickup := 0
var last_level := 0
var last_weapon := ""
var last_potions := 0
var last_gold := 0
var last_owned: Array = []

func prepare(world: Node3D, fire: Vector2):
	# Don't decode into a null driver unless a recording or bus effect uses it.
	output_active = AudioServer.get_driver_name() != "Dummy" or not Engine.get_write_movie_path().is_empty() or AudioServer.get_bus_effect_count(0) > 0
	set_process(output_active)
	hearth = fire
	var crossing := world.global_transform * Road.approach(world,3)
	bridge = Vector2(crossing.origin.x,crossing.origin.z)
	axis = Vector2(crossing.basis.z.x,crossing.basis.z.z).normalized()
	for child in Road.main_roads(world):
		var half := Vector3.BACK*(child.mesh as BoxMesh).size.z*0.5
		var a := child.to_global(-half)
		var b := child.to_global(half)
		roads.append(PackedVector2Array([Vector2(a.x,a.z),Vector2(b.x,b.z)]))
	for path in clip_paths():
		var id := path.get_file().get_basename()
		if id in FX:
			clips[id] = load(path)
		else:
			var layer := Layer.new(load(path),id in SCORE)
			layers[id] = layer
			add_child(layer)
	for i in POOL:
		var voice := AudioStreamPlayer.new()
		voices.append(voice)
		add_child(voice)
	menu()

func apply_settings(prefs: ConfigFile):
	music_gain = clampf(prefs.option("music")/100.0,0,1)*db_to_linear(-8.0)
	world_gain = clampf(prefs.option("world_volume")/100.0,0,1)
	effects_gain = clampf(prefs.option("effects")/100.0,0,1)
	for voice in voices:
		if voice.playing: set_gain(voice)
	mix(0.0)

func menu():
	previous = Vector2.INF
	last_owned = []
	stride = 0.0
	threat = ""
	linger = 0.0
	speaking = false
	for voice in voices: voice.stop()
	environment("embers","",0.0,0.0)

func environment(song: String, bed: String, fire: float, river: float):
	score = song
	for key in SCORE: layers[key].target = 1.0 if key == song else 0.0
	for key in AMBIENCE: layers[key].target = 0.60 if key == bed else 0.0
	layers.fire.target = fire
	layers.river.target = river

func _process(dt: float):
	if linger > 0.0:
		linger = maxf(0.0,linger-dt)
		if linger == 0.0: threat = ""
	mix(dt)

func mix(dt: float):
	if not output_active: return
	duck = move_toward(duck,0.33 if speaking else 1.0,dt*(3.6 if speaking else 0.85))
	var combat := score in ["iron","crown"]
	for key in layers:
		var layer := layers[key]
		if layer.amount == 0.0 and layer.target == 0.0: continue
		if layer.music:
			layer.tick(dt,music_gain*duck,0.85 if combat else 2.2)
		else:
			layer.tick(dt,world_gain*0.30*sqrt(duck),1.6)

func set_gain(voice: AudioStreamPlayer):
	var gain := effects_gain if voice.get_meta("equipment",false) else world_gain
	if gain <= 0.0:
		voice.stop()
		return
	voice.volume_db = voice.get_meta("trim",0.0)+linear_to_db(gain)

func play_fx(id: String, trim: float, pitch := 1.0):
	if not output_active: return
	var equipment := id in ["blade","bow","focus"]
	if (effects_gain if equipment else world_gain) <= 0.0: return
	for voice in voices:
		if voice.playing: continue
		voice.set_meta("equipment",equipment)
		voice.set_meta("trim",trim)
		set_gain(voice)
		voice.pitch_scale = pitch
		voice.stream = clips[id]
		voice.play()
		return

func draw_weapon(item: String):
	match Gear.WeaponData.stats(item).kind:
		"magic": play_fx("focus",-12.0)
		"bow": play_fx("bow",-8.0)
		_: play_fx("blade",-11.0,random.randf_range(0.96,1.04))

func surface(point: Vector2, indoors: bool, below: bool, safe: bool) -> String:
	if below: return "stone"
	var delta := point-bridge
	if indoors or (absf(delta.dot(axis)) <= 4.1 and absf(delta.dot(axis.orthogonal())) <= 2.48):
		return "wood"
	if safe: return "stone"
	for segment in roads:
		var closest := Geometry2D.get_closest_point_to_segment(point,segment[0],segment[1])
		if point.distance_squared_to(closest) < 3.24: return "stone"
	return "dirt"

func steps(p: Dictionary, distance: float, indoors: bool, below: bool, safe: bool):
	var motion: StringName = p.get("motion",&"idle")
	if distance <= 0.0001 or distance > 1.25 or motion not in [&"walk",&"run"]:
		stride = 0.0
		return
	var running := motion == &"run"
	var length := 1.73 if running else 1.52
	stride += distance
	if stride < length: return
	stride -= length
	terrain = surface(p.p,indoors,below,safe)
	last_step = (last_step+random.randi_range(0,1))%3+1
	var trim := -6.5 if terrain == "stone" else -10.0
	play_fx(terrain+str(last_step),trim+(2.0 if running else 0.0),random.randf_range(.94,1.05)*(1.12 if running else 1.0))

func pickup(p: Dictionary):
	var cue := "coin"
	for item: String in p.get("owned",[]):
		if item in last_owned: continue
		if Gear.tier(item) == Gear.Rarity.LEGENDARY:
			play_fx("legend",-7.0)
			return
		cue = "pack"
	play_fx(cue,-10.0,random.randf_range(.97,1.04))

func changes(p: Dictionary, distance: float, weapon: String, level: int, pickup_at: int, shopping: bool):
	if p.hp <= 0:
		if last_hp > 0: play_fx("fall",-8.0)
		return
	if last_hp <= 0: return
	if distance > 4.0: play_fx("travel",-9.5)
	if pickup_at > last_pickup: pickup(p)
	elif shopping and p.get("gold",0) != last_gold: play_fx("coin",-11.0)
	if p.get("potions",0) < last_potions and not shopping: play_fx("drink",-8.5)
	if weapon != last_weapon and not weapon.is_empty(): draw_weapon(weapon)
	if level > last_level: play_fx("level",-8.0)

# The server's combat timer also starts on a missed attack. Require an
# encounter, and let the last phrase ring out before returning to exploration.
func danger(p: Dictionary, encounters: Array, safe: bool, fresh: bool):
	if safe or p.hp <= 0 or fresh:
		threat = ""
		linger = 0.0
		return
	var hit: bool = p.get("hits",0) > last_hits or p.hp < last_hp
	if p.get("combat_ticks",0) <= 0 and not hit: return
	var close := false
	for foe: Dictionary in encounters:
		if foe.hp <= 0 or foe.p.distance_squared_to(p.p) > 24.0*24.0: continue
		if foe.kind == "warden" or foe.get("overseer",false):
			threat = "crown"
			linger = 3.0
			return
		if foe.p.distance_squared_to(p.p) <= 12.0*12.0: close = true
	if close or hit:
		if close or threat.is_empty(): threat = "iron"
		linger = 3.0

func sync(p: Dictionary, encounters: Array, indoors: bool, below: bool, safe: bool, walking: bool, shopping: bool):
	if not output_active: return
	var pos: Vector2 = p.p
	var initial := previous == Vector2.INF
	var distance := 0.0 if initial else previous.distance_to(pos)
	var level := Journey.level(p.get("xp",0))
	var weapon := Gear.base(p.get("melee_weapon",""))
	var pickup_at: int = p.get("pickup_at",0)
	if not initial: changes(p,distance,weapon,level,pickup_at,shopping)
	if walking and p.hp > 0: steps(p,distance,indoors,below,safe)
	else: stride = 0.0
	danger(p,encounters,safe,initial or distance > 4.0 or last_hp <= 0)
	var interior := indoors or below
	var bed := "cave" if interior else ("camp" if safe else "night")
	var song := "hollow" if interior else ("embers" if safe else "pilgrim")
	var fire := 1.0-smoothstep(2.0,16.0,pos.distance_to(hearth)) if safe else 0.0
	var river := 1.0-smoothstep(3.0,24.0,pos.distance_to(bridge)) if not interior else 0.0
	environment(song if threat.is_empty() else threat,bed,fire,river)
	previous = pos
	last_hp = p.hp
	last_hits = p.get("hits",0)
	last_pickup = pickup_at
	last_level = level
	last_weapon = weapon
	last_gold = p.get("gold",0)
	last_potions = p.get("potions",0)
	var owned: Array = p.get("owned",[])
	if owned != last_owned: last_owned = owned.duplicate()

func _exit_tree():
	for layer in layers.values(): layer.stop()
	for voice in voices: voice.stop()
