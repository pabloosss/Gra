extends SceneTree

const Audio := preload("res://battle_audio.gd")
var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func _initialize(): run.call_deferred()

func run():
	var audio := Audio.new()
	root.add_child(audio)
	audio.prepare()
	var clip := audio.streams.get("treasure") as AudioStreamOggVorbis
	check(clip and not clip.loop and clip.get_length() > 1.8,"Brak pełnego dźwięku otwarcia skrzyni.")
	audio.set_gain(0.0,0.5)
	audio.play_at("treasure",Vector2(4,8))
	var voice := audio.voices[0]
	check(voice.playing and voice.stream == clip and voice.pitch_scale == 1.0,"Rozjechana synchronizacja z wiekiem.")
	check(voice.global_position == Vector3(4,1.3,8) and is_equal_approx(voice.volume_db,audio.world_db),"Głośność lub położenie skrzyni.")
	audio.set_gain(1.0,0.0)
	check(voice.volume_db < -80.0,"Skrzynia gra po wyciszeniu świata.")
	audio.stop_all()
	audio.play_at("chest",Vector2.ZERO)
	check(voice.stream == audio.streams.get("chest") and voice.stream != clip,"Skrzynia treningowa ma własny dźwięk.")
	audio.stop_all()
	audio.free()
	await create_timer(0.12).timeout
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Synchronizacja dźwięku skrzyń i głośność świata")
	quit(int(not failures.is_empty()))
