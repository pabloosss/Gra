extends SceneTree
## Run after importing the project. No window, network or language model required.
const View := preload("res://skull_view.gd")
var failures := PackedStringArray()

func _initialize():
	run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func run():
	var camera := Camera3D.new()
	root.add_child(camera)
	var skull := View.new()
	camera.add_child(skull)
	check(not skull.is_processing() and not skull.hand.opened,"Ukryta czaszka nie tworzy modelu ani nie animuje.")
	skull.draw()
	var count := skull.head.get_child_count()
	check(skull.is_processing() and skull.eyes.scale.y < 0.1,"Wybudzenie po wyjęciu.")
	skull._process(0.7)
	check(skull.eyes.scale.y > 0.9 and skull.halo.albedo_color.a > 0.4,"Zapalenie oczu.")
	check(skull.token.mesh != null and skull.head.has_node("Fracture"),"Żeton z koroną i pęknięcia.")
	skull.set_thinking(true)
	skull._process(0.32)
	check(skull.gaze_offset.y > 0.6,"Spojrzenie w górę podczas namysłu.")
	skull.set_thinking(false)
	skull.set_talking(true)
	skull.articulate("Aż")
	skull._process(0.1)
	var open := skull.jaw.rotation.x
	skull.articulate("m")
	skull._process(0.1)
	check(open > 0.35 and skull.jaw.rotation.x < open*0.5,"Samogłoska i domknięcie ust.")
	skull.articulate("bo…")
	check(skull.vowel == 0.0,"Pauza również przy kilku znakach na klatkę.")
	skull.set_talking(false)
	skull._process(0.2)
	check(skull.speech == 0.0 and skull.jaw.rotation.x < 0.06,"Wygaszenie artykulacji.")
	for mood in View.REACTIONS:
		skull.react(mood)
		skull._process(0.3)
		check(skull.mood == mood,"Reakcja " + mood)
		if mood == "royal":
			check(skull.halo.albedo_color.r > skull.halo.albedo_color.g and skull.jewel.albedo_color.r > 0.9,"Rozkaz króla barwi oczy i kryształ.")
		skull._process(1.6)
		check(skull.mood == "neutral" and skull.jewel.albedo_color.is_equal_approx(View.SPIRIT),"Powrót do spoczynku po " + mood)
	skull.set_talking(true)
	skull.articulate("ą")
	skull.react("danger")
	skull.hide()
	check(not skull.is_processing(),"Schowanie zatrzymuje animacje.")
	skull.draw()
	check(skull.head.get_child_count() == count and not skull.talking and skull.vowel == 0.0 and skull.mood == "neutral","Ponowne wyjęcie czyści reakcję i korzysta z istniejącego modelu.")
	camera.free()
	for failure in failures: printerr(failure)
	if failures.is_empty(): print("Kostek — model, reakcje i artykulacja OK")
	quit(0 if failures.is_empty() else 1)
