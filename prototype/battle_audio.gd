extends Node3D

const REACH := 24.0
const MAX_VOICES := 16
const FOLDER := "res://art/audio/tommusic/"
const CLIPS := {
	"swing":["sword_swing"],
	"quick_swing":["short_swing"],
	"heavy_swing":["heavy_swing"],
	"hit":["melee_hit","melee_hit_alt"],
	"bow":["bow"],
	"arrow_hit":["arrow_hit"],
	"spell":["cast"],
	"magic_hit":["magic_hit"],
	"block":["block"],
	"chest":["chest"],
	"treasure":["treasure"],
	"mine":["mine"]
}

# Reuse warmed clips and the normal voice budget for class techniques.
const NORMAL := {"pitch":1.0,"trim":0.0}
const TECHNIQUES := {
	"parry":{"cue":"block","pitch":1.29,"trim":-1.0},
	"evade":{"cue":"quick_swing","pitch":1.22,"trim":-3.0},
	"power_hit":{"cue":"hit","pitch":0.78,"trim":0.0},
	"power_draw":{"cue":"heavy_swing","pitch":0.83,"trim":-5.0}
}

var streams := {}
var voices: Array[AudioStreamPlayer3D] = []
var random := RandomNumberGenerator.new()
var next_voice := 0
var gain_db := -4.0
var world_db := -4.0

static func clip_path(clip: String) -> String:
	if clip == "treasure": return "res://art/audio/treasure.ogg"
	return FOLDER + clip + ".res"

static func clip_paths() -> Array[String]:
	var paths: Array[String] = []
	for choices in CLIPS.values():
		for clip in choices: paths.append(clip_path(clip))
	return paths

func prepare():
	for path in clip_paths():
		streams[path.get_file().get_basename()] = load(path)
	while voices.size() < 4: add_voice()

func add_voice() -> AudioStreamPlayer3D:
	var voice := AudioStreamPlayer3D.new()
	voice.max_distance = REACH
	voice.unit_size = 5.0
	voice.volume_db = gain_db
	add_child(voice)
	voices.append(voice)
	return voice

func set_gain(level: float, world_level := 1.0):
	gain_db = -4.0 + linear_to_db(maxf(level,0.00001))
	world_db = -4.0 + linear_to_db(maxf(world_level,0.00001))
	for voice in voices:
		voice.volume_db = world_db if voice.get_meta("ambient",false) else gain_db+voice.get_meta("trim",0.0)

func stop_all():
	for voice in voices:
		voice.stop()
		voice.stream = null

func _exit_tree():
	stop_all()
	streams.clear()

func play_at(cue: String, place: Vector2):
	var technique: Dictionary = TECHNIQUES.get(cue,NORMAL)
	cue = technique.get("cue",cue)
	if not CLIPS.has(cue): return
	var choices: Array = CLIPS[cue]
	var clip: String = choices[random.randi_range(0,choices.size()-1)]
	if not streams.has(clip):
		streams[clip] = load(clip_path(clip))
	var voice: AudioStreamPlayer3D
	for candidate in voices:
		if not candidate.playing:
			voice = candidate
			break
	if not voice:
		if voices.size() < MAX_VOICES:
			voice = add_voice()
		else:
			voice = voices[next_voice]
			next_voice = (next_voice+1) % MAX_VOICES
	voice.global_position = Vector3(place.x,1.3,place.y)
	var ambient := cue in ["chest","treasure","mine"]
	voice.set_meta("ambient",ambient)
	voice.set_meta("trim",technique.trim)
	voice.volume_db = world_db if ambient else gain_db+technique.trim
	voice.stream = streams[clip]
	# Keep the latch, lid stop and falling coins in sync with the animation.
	voice.pitch_scale = 1.0 if cue == "treasure" else random.randf_range(0.95,1.04)*technique.pitch
	voice.play()
