extends Node

const Settings := preload("res://game_settings.gd")
const TURN := preload("res://art/chronicle/sounds/turn.ogg")
const SEAL := preload("res://art/chronicle/sounds/seal.ogg")
const CHAPTER := preload("res://art/chronicle/sounds/chapter.ogg")

# Turning a page must not cut off the chime for completing an act.
var page := AudioStreamPlayer.new()
var chime := AudioStreamPlayer.new()
var prefs: Settings

func _init(settings: Settings):
	prefs = settings
	page.stream = TURN
	add_child(page)
	add_child(chime)

func _ready():
	apply_settings()

func apply_settings():
	# Master volume and background mute are already applied on the main bus.
	var level := float(prefs.option("world_volume")) / 100.0
	for voice in [page,chime]:
		voice.volume_db = -4.0 + linear_to_db(maxf(level,0.00001))
		if level <= 0.0: voice.stop()

func turn():
	if prefs.option("world_volume") > 0: page.play()

func advance(finished: bool):
	if prefs.option("world_volume") <= 0: return
	chime.stream = CHAPTER if finished else SEAL
	chime.play()
