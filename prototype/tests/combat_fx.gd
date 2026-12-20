extends SceneTree

const Fx := preload("res://combat_fx.gd")
const Audio := preload("res://battle_audio.gd")
const Classes := preload("res://hero_classes.gd")
var errors := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: errors.append(message)

func _initialize(): run.call_deferred()

func check_visuals():
	var camera := Camera3D.new()
	var stage := Node3D.new()
	root.add_child(camera)
	root.add_child(stage)
	var from := Vector2(0,-6)
	var to := Vector2(0,-8)
	camera.position = Vector3(0,1.65,-6)
	Fx.play(stage,"attack",from,to,"mage")
	Fx.play(stage,"parry",from,to,"unknown")
	Fx.play(stage,"evade",to,to,"ranger")
	check(stage.get_child_count() == 0,"Brak efektu dla zwykłego ciosu, błędnej klasy i zerowego uniku.")
	for profession in Classes.IDS:
		for kind in ["parry","power","evade"]:
			Fx.play(stage,kind,from,to,profession)
			var fx := stage.get_child(-1) as Fx.Accent
			fx.set_process(false)
			var surface := fx.mesh
			check(fx.profession == profession and fx.kind == kind,"Właściwa klasa i akcja.")
			check(fx.get_child_count() == 0 and surface.get_surface_count() == 1,"Jeden obiekt na akcję.")
			for i in 4:
				camera.position.z = -8.0 + i
				fx._process(0.05)
				check(fx.mesh == surface and surface.get_surface_count() == 1,"Geometria narasta w czasie.")
				check(surface.get_aabb().size.is_finite() and surface.get_aabb().size.length() > 0,"Niepoprawna geometria.")
			fx._process(0.15)
	await process_frame
	check(stage.get_child_count() == 0,"Zakończony efekt pozostaje na mapie.")
	stage.free()
	camera.free()

func check_audio():
	var audio := Audio.new()
	root.add_child(audio)
	audio.prepare()
	var warm := audio.streams.size()
	var cues := ["parry","evade","power_draw","power_hit"]
	for i in cues.size():
		audio.play_at(cues[i],Vector2.ZERO)
		var voice := audio.voices[i]
		check(voice.playing and voice.stream != null,"Brak odgłosu · "+cues[i])
		check(absf(voice.pitch_scale-1.0)>0.1,"Barwa odgłosu · "+cues[i])
	check(warm == audio.streams.size() and warm == Audio.clip_paths().size(),"Doczytanie efektów przy pierwszej walce.")
	var before := audio.voices[2].volume_db
	audio.set_gain(0.5,0.0)
	check(is_equal_approx(audio.voices[2].volume_db,before+linear_to_db(0.5)),"Regulacja głośności technik.")
	audio.stop_all()
	audio.play_at("hit",Vector2.ZERO)
	check(is_equal_approx(audio.voices[0].volume_db,audio.gain_db),"Wzmocnienie po ponownym użyciu źródła.")
	audio.stop_all()
	audio.free()

func run():
	await check_visuals()
	check_audio()
	await create_timer(0.12).timeout
	for message in errors: push_error(message)
	if errors.is_empty(): print("OK · Techniki sześciu klas, wygaszanie efektów i dźwięk walki")
	quit(int(not errors.is_empty()))
