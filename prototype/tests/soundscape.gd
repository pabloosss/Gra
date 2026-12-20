extends SceneTree

const Game := preload("res://crypt.gd")
const Sound := preload("res://soundscape.gd")
var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func count_fx(sound: Sound, id: String) -> int:
	var count := 0
	for voice in sound.voices:
		if voice.playing and voice.stream == sound.clips[id]: count += 1
	return count

func _initialize(): run.call_deferred()

func run():
	var tap := AudioEffectCapture.new()
	tap.buffer_length = 1.0
	var index := AudioServer.get_bus_effect_count(0)
	AudioServer.add_bus_effect(0,tap)
	var game := Game.new()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	var sound := game.soundscape
	sound.set_process(false)
	var prefs := game.panel.prefs
	prefs.clear()
	game.apply_settings(false)
	sound.mix(3.0)
	await process_frame
	tap.clear_buffer()
	await create_timer(0.45).timeout
	var peak := 0.0
	for frame in tap.get_buffer(tap.get_frames_available()):
		peak = maxf(peak,frame.length())
	check(peak > 0.0001 and peak < 1.0,"Brak sygnału muzyki lub przesterowanie.")
	check(sound.layers.size() == 10 and sound.clips.size() == 19,"Brak nagrań.")
	for layer in sound.layers.values():
		check(layer.stream.loop and layer.stream.get_length() > 5.0,"Tło bez pętli.")
	for clip in sound.clips.values():
		check(not clip.loop and clip.get_length() > 0.01,"Nieprawidłowy efekt jednorazowy.")
	check(sound.layers.embers.playing and not sound.layers.camp.playing,"W menu powinna grać tylko muzyka.")
	var p := {"p":game.hearth_site,"hp":8,"hits":0,"xp":0,"motion":&"idle",
		"gold":0,"owned":[],"potions":2,"melee_weapon":"","pickup_at":3}
	sound.sync(p,[],false,false,true,true,false)
	sound.mix(3.0)
	check(sound.layers.fire.playing and sound.layers.camp.playing,"Brak odgłosów osady.")
	check(count_fx(sound,"coin") == 0,"Logowanie odtworzyło dawny łup.")
	check(sound.surface(sound.bridge,false,false,false) == "wood","Pomost powinien być drewniany.")
	check(sound.surface(Vector2(100,-10),false,false,false) == "dirt","Brak kroków na ziemi.")
	p.motion = &"walk"
	for i in 8:
		p.p += Vector2.RIGHT * 0.2
		sound.sync(p,[],false,false,true,true,false)
	var first := sound.last_step
	check(first > 0 and count_fx(sound,"stone"+str(first)) == 1,"Brak kroków na bruku.")
	for i in 8: sound.steps(p,0.2,true,false,false)
	check(sound.terrain == "wood" and sound.last_step != first,"Powtórzony krok na innej nawierzchni.")
	sound.steps(p,0.0,true,false,false)
	check(sound.stride == 0.0,"Marsz pod ścianą.")
	p.p = sound.bridge
	sound.sync(p,[],false,false,false,true,false)
	sound.mix(0.25)
	check(sound.layers.embers.playing and sound.layers.pilgrim.playing,"Brak przejścia między motywami.")
	check(count_fx(sound,"travel") == 1 and sound.layers.river.playing,"Brak teleportacji lub szumu wody.")
	sound.mix(3.0)
	check(not sound.layers.embers.playing and not sound.layers.fire.playing,"Wyciszone pętle nadal grają.")
	var volume := sound.layers.pilgrim.volume_db
	sound.speaking = true
	sound.mix(0.5)
	check(sound.layers.pilgrim.volume_db < volume-8.0,"Muzyka nie cichnie podczas rozmowy.")
	sound.speaking = false
	p.combat_ticks = 70
	sound.sync(p,[],false,false,false,true,false)
	check(sound.score == "pilgrim","Zamach w pustym polu włączył muzykę walki.")
	var foes := [{"p":p.p+Vector2.UP,"hp":5,"kind":"orc"}]
	sound.sync(p,foes,false,false,false,true,false)
	check(sound.score == "iron","Brak muzyki walki.")
	foes[0].kind = "warden"
	sound.sync(p,foes,false,false,false,true,false)
	check(sound.score == "crown","Brak muzyki bossa.")
	p.combat_ticks = 0
	sound._process(3.5)
	sound.sync(p,[],false,false,false,true,false)
	check(sound.score == "pilgrim","Muzyka walki nie wygasła.")
	p.owned.append("pyre_axe")
	p.pickup_at = 120
	for i in 3: sound.sync(p,[],false,true,false,true,false)
	sound.mix(3.0)
	check(count_fx(sound,"legend") == 1,"Legenda powinna zabrzmieć dokładnie raz.")
	check(sound.layers.hollow.playing and sound.layers.cave.playing and not sound.layers.river.playing,"Błędne tło kopalni.")
	prefs.set_value("game","music",0)
	game.apply_settings(false)
	check(not sound.layers.hollow.playing and sound.layers.cave.playing,"Wyciszenie muzyki zmieniło otoczenie.")
	prefs.set_value("game","music",55)
	prefs.set_value("game","world_volume",0)
	game.apply_settings(false)
	sound.draw_weapon("thorn_bow")
	check(sound.layers.hollow.playing and not sound.layers.cave.playing and count_fx(sound,"legend") == 0,"Błąd wyciszania świata.")
	check(count_fx(sound,"bow") == 1,"Suwak otoczenia wyciszył broń.")
	prefs.set_value("game","effects",0)
	game.apply_settings(false)
	check(count_fx(sound,"bow") == 0,"Nie wyciszono odgłosu łuku.")
	sound.menu()
	sound.mix(3.0)
	check(sound.layers.embers.playing and not sound.layers.hollow.playing,"Brak powrotu do menu.")
	game.free()
	# The audio thread releases stopped Vorbis playbacks after the mix buffer drains.
	await process_frame
	await create_timer(0.35).timeout
	AudioServer.remove_bus_effect(0,index)
	for message in failures: printerr(message)
	quit(0 if failures.is_empty() else 1)
