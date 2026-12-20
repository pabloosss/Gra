extends SceneTree

const Cellar := preload("res://mill_cellar.gd")
const L := preload("res://language.gd")
var failures := PackedStringArray()

func _initialize():
	run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func run():
	var world: Node3D = load("res://popielny_trakt.tscn").instantiate()
	world.get_node("Wedrowiec").free()
	root.add_child(world)
	var site := Cellar.new()
	site.name = "Piwnica"
	world.add_child(site)
	site.present(false,false,0,false)
	check(not site.room and not site.relic and not site.knock,"Do Z02 nic nie słychać. Scena piwnicy czeka na wejście.")
	check(site.has_node("Wlaz") and site.hatch.position == Cellar.point(Cellar.HATCH),"Punkt mapy przy włazie.")
	var avatar := CharacterBody3D.new()
	var capsule := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.height = 1.8
	shape.radius = 0.35
	capsule.shape = shape
	avatar.add_child(capsule)
	world.add_child(avatar)
	await physics_frame
	avatar.position = Cellar.point(Cellar.HATCH,0.91)
	check(not avatar.test_move(avatar.global_transform,Vector3(0,0,2.7)),"Powrót spod młyna na drogę jest drożny.")
	site.present(false,true,0,false)
	check(site.hatch.visible and not site.room and site.knock.playing,"Słychać stukanie bez ładowania czaszki.")
	world.set_surface_visible(false)
	site.present(true,false,0,false)
	check(site.room.is_visible_in_tree() and site.relic.is_visible_in_tree() and site.relic.mouth != null and site.relic.unbroken == 3,"Widać ołtarz po ukryciu powierzchni.")
	site.relic.react("royal")
	site.relic._process(0.35)
	site.present(true,false,0,false)
	check(site.seals[2].seal_light.light_energy > 5.0,"Pieczęć rozbłyska przy wymuszonym rozkazie.")
	check(not site.hatch.visible and site.water.playing and site.knock.playing,"Pod ziemią słychać wodę i żarna.")
	for p: Vector2 in [Cellar.EXIT,Cellar.ALTAR,Cellar.SEALS[0],Cellar.SEALS[1],Cellar.SEALS[2]]:
		var start := Cellar.point(Cellar.CENTER,0.91)
		var goal := Cellar.point(p,0.91)
		avatar.position = start
		avatar.move_and_collide(goal-start)
		check(avatar.position.distance_to(goal) < 1.5,"Dojście do celu w piwnicy %s" % p)
	avatar.position = Cellar.point(Cellar.CENTER,0.91)
	for dir: Vector3 in [Vector3.LEFT,Vector3.RIGHT]:
		check(not avatar.test_move(avatar.global_transform,dir*8.15),"Przejście bokiem przez poszerzoną piwnicę.")
	for dir: Vector3 in [Vector3.FORWARD,Vector3.BACK,Vector3.LEFT,Vector3.RIGHT]:
		check(avatar.test_move(avatar.global_transform,dir*12),"Brak przejścia przez ściany.")
	site.present(true,false,2,false)
	check(site.faults[1].visible and site.seals[0].visible and site.knock.playing and site.rattle.playing,"Najpierw można zerwać pieczęć spustu.")
	site.present(false,true,2,false)
	site.present(true,false,2,false)
	check(not site.chains[1].visible and not site.rattle.playing and site.relic.unbroken == 2,"Po powrocie zerwany łańcuch nie spada ponownie.")
	site.present(true,false,3,false)
	check(not site.knock.playing and site.altar_sign.visible and site.relic.unbroken == 1,"Żarna milkną. Zostaje postument.")
	L.apply("en")
	site.refresh_language()
	check(site.altar_sign.text == "Pedestal","Etykiety reagują na zmianę języka.")
	L.apply("pl")
	site.set_effects(0)
	check(is_zero_approx(site.water.volume_linear) and is_zero_approx(site.rattle.volume_linear),"Wyciszenie odgłosów piwnicy.")
	site.present(true,false,7,false)
	check(site.relic.visible and site.relic.unbroken == 0 and site.water.playing,"Po zerwaniu pieczęci czaszka czeka na rozmowę.")
	site.present(true,false,7,true)
	check(not site.relic.visible,"Po zabraniu Kostka postument jest pusty.")
	site.present(false,false,0,false)
	check(not site.water.playing and not site.knock.playing and not site.rattle.playing,"Cisza po wylogowaniu.")
	site.present(true,false,0,false)
	await create_timer(0.72).timeout
	check(site.relic.unbroken == 3 and site.chains.all(func(c): return c.visible),"Nowa postać nie dziedziczy zerwanych pieczęci ani animacji.")
	site.present(false,false,0,false)
	world.queue_free()
	preload("res://people.gd").release()
	await create_timer(0.24).timeout
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Piwnica, droga, pieczęcie obu stron, dźwięk i przywracanie po powrocie.")
	quit(0 if failures.is_empty() else 1)
