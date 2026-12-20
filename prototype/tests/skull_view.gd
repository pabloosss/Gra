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
	var reach := skull.head.position.z
	skull.set_listening(true)
	for fov in [55,75,100]:
		camera.fov = fov
		skull._process(0.5)
		var center := camera.unproject_position(skull.head.global_position)
		check(skull.hit_test(center) and not skull.hit_test(Vector2.ZERO),"Trafienie w czaszkę przy FOV %s" % fov)
	check(skull.head.position.z > reach,"Podczas rozmowy Kostek nachyla się do gracza.")
	skull.set_listening(false)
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
		if mood == "amused":
			check(skull.irises[0].scale.y < 0.1 and skull.irises[1].scale.y > 0.9,"Mrugnięcie jednym okiem.")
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
	var altar := View.new()
	root.add_child(altar)
	altar.bind_altar()
	var pieces := altar.head.get_child_count()
	altar._process(0.7)
	check(not altar.hand.opened and not altar.palm.visible and not altar.hit_test(Vector2.ZERO),"Model na postumencie nie korzysta z kamery ani dłoni.")
	altar.react("royal")
	altar._process(0.31)
	var locked := altar.jaw.rotation.x
	altar._process(0.07)
	check(locked < 0.05 and altar.jaw.rotation.x > 0.16,"Równy rytm rozkazu po zaciśnięciu szczęki.")
	check(not skull.jewel.albedo_color.is_equal_approx(altar.jewel.albedo_color),"Pieczęć więźnia i klejnot towarzysza są niezależne.")
	for remaining in [3,2,2,1,0]:
		altar.bind_altar(remaining)
		var visible := 0
		for seal in altar.seals:
			if seal.is_visible_in_tree(): visible += 1
		check(visible == remaining and altar.head.get_child_count() == pieces,"Zgaszenie kolejnej pieczęci bez powielania modelu.")
	check(altar.mood == "relief" and not altar.seal_cap.visible and not altar.talking,"Po zerwaniu pieczęci widać klejnot, a czaszka milczy.")
	altar.hide()
	check(not altar.is_processing(),"Po zabraniu czaszki znika nieruchomy model.")
	altar.free()
	camera.free()
	for failure in failures: printerr(failure)
	if failures.is_empty(): print("Kostek — model, reakcje i artykulacja OK")
	quit(0 if failures.is_empty() else 1)
