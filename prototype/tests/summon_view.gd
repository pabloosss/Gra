extends SceneTree

const View := preload("res://summon_view.gd")
const Foe := preload("res://skeleton_visual.gd")
const Cave := preload("res://cave.gd")
var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func _initialize(): run.call_deferred()

func check_stride(view: View, camera: Camera3D):
	camera.position = Vector3(0,1.65,7)
	var group := []
	for i in 5:
		group.append({"id":-i-1,"p":Vector2(i-2,0),"facing":0.0,"motion":&"run","hp":6,"max_hp":6,"rising":0})
	var state := {7:{"summons":group}}
	view.sync(state,camera,7)
	var guard := view.guards[Vector2i(7,-1)]
	var partner := view.guards[Vector2i(7,-2)]
	check(view.guards.size() == 5 and guard.body.position.y == 0,"Cała drużyna pojawia się bez ponownego wychodzenia z ziemi.")
	check(guard.player.current_animation_position != partner.player.current_animation_position,"Słudzy nie maszerują w identycznej fazie.")
	# Test actual left foot contact and rate at 60 fps with 20 Hz
	# snapshots, first following the owner, then at full pursuit speed.
	var rig := guard.body.get_node("Rig_Medium/Skeleton3D") as Skeleton3D
	var bone := rig.find_bone("toes.l")
	var contacts := 0
	var last := Vector3.ZERO
	for frame in 66:
		var speed := 4.0 if frame < 33 else 7.5
		if frame % 3 == 0:
			for unit in group: unit.p.y += speed/20
			view.sync(state,camera,7)
		var prev := guard.position
		view._process(1.0/60)
		guard.player.advance(1.0/60)
		check(is_equal_approx(guard.position.z-prev.z,speed/60),"Szkielet nie powinien zwalniać między pakietami.")
		check(is_equal_approx(guard.player.speed_scale*guard.RUN_RATE,speed),"Tempo kroków ma odpowiadać prędkości.")
		var toe := rig.global_transform * rig.get_bone_global_pose(bone).origin
		if frame > 2 and toe.y < 0.02 and last.y < 0.02:
			contacts += 1
			check(absf(toe.z-last.z) < 0.015,"Stopa ślizga się w trakcie biegu.")
		last = toe
	check(contacts >= 2,"Animacja powinna oprzeć stopę na ziemi.")
	var phase := guard.player.current_animation_position/guard.player.current_animation_length
	group[0].motion = &"walk"
	view.sync(state,camera,7)
	check(is_equal_approx(guard.player.current_animation_position/guard.player.current_animation_length,phase),"Zmiana biegu na chód zachowuje krok.")
	view._process(0.10)
	view._process(0.10)
	check(guard.player.speed_scale == 0.0,"Bez nowego położenia szkielet nie drepcze w miejscu.")
	group[0].motion = &"windup"
	group[0].facing = PI
	group[0].p = Vector2(0,-10)
	view.sync(state,camera,7)
	check(guard.position == Vector3(0,0,-10) and is_equal_approx(absf(guard.rotation.y),PI)
		and guard.player.speed_scale == 1.0,"Po podróży zmienia się pozycja, a zamach zachowuje właściwy czas.")
	view.clear()

func run():
	var view := View.new()
	var camera := Camera3D.new()
	var enemy := Foe.new()
	root.add_child(camera)
	root.add_child(view)
	root.add_child(enemy)
	camera.position = Vector3(0,1.65,4)
	var warrior := {"id":5,"p":Vector2(-1,0),"facing":0.0,"motion":&"idle","hp":6,"max_hp":6}
	var ally := warrior.duplicate()
	ally.p = Vector2(1,0)
	var state := {7:{"summons":[warrior]},8:{"summons":[ally]},9:{}}
	view.sync(bytes_to_var(var_to_bytes(state)),camera,7)
	var mine := view.guards[Vector2i(7,5)]
	var theirs := view.guards[Vector2i(8,5)]
	check(mine != theirs and mine.visible and theirs.visible,"Osobny szkielet każdego gracza.")
	check(mine.eyes.material_override and mine.helmet.material_override and mine.shield.material_override
		and not enemy.eyes.material_override and not enemy.helmet.material_override,"Barwy sług nie zmieniają wrogów.")
	check(mine.helmet.material_override == theirs.helmet.material_override and mine.seal.texture == theirs.seal.texture
		and mine.seal.modulate != theirs.seal.modulate,"Wspólne materiały i osobne znaki właściciela.")
	check(mine.body.position.y < 0 and mine.blade and mine.shield,"U wejścia do walki widać wyłanianie się i uzbrojenie.")
	warrior.hp = 3
	warrior.p.x = -1.5
	warrior.facing = 0.5
	for motion in [&"walk",&"run",&"windup",&"attack",&"idle"]:
		warrior.motion = motion
		view.sync(state,camera,7)
		check(view.guards[Vector2i(7,5)] == mine and mine.player.current_animation == motion,"Zmiana animacji bez podmiany modelu · "+motion)
		check(mine.blade.material_override == (mine.charged if motion == &"windup" else mine.edge),"Kolor ostrza · "+motion)
	view._process(0.02)
	check(mine.position.x < -1 and mine.position.x > -1.5 and mine.rotation.y > 0 and mine.rotation.y < 0.5,"Płynny ruch i obrót.")
	check(mine.fill.region_rect.size.x*2 == theirs.fill.region_rect.size.x,"Ubytek zdrowia zmniejsza pasek właściwego szkieletu.")
	camera.position = Vector3(1,1.65,0)
	view.sync(state,camera,7)
	check(not theirs.visible and mine.visible,"Bliski sługa nie zasłania kamery.")
	ally.p = Cave.ORIGIN
	view.sync(state,camera,7)
	check(view.guards.size() == 1 and not theirs.visible,"Sługa z wyrobiska znika z powierzchni.")
	warrior.hp = 0
	view.sync(state,camera,7)
	check(view.guards.is_empty() and not mine.visible and not view.is_processing(),"Poległy sługa znika z pola walki.")
	camera.position.x = Cave.ORIGIN.x-2
	view.sync(state,camera,7)
	check(view.guards.size() == 1,"W wyrobisku widać tamtejszego sługę.")
	view.sync({},camera,7)
	await process_frame
	check(view.get_child_count() == 0,"Wylogowanie usuwa modele i paski.")
	view.sync(state,camera,7)
	view.clear()
	await process_frame
	check(view.guards.is_empty() and view.get_child_count() == 0,"Powrót do obozu czyści widok.")
	check_stride(view,camera)
	view.free()
	enemy.free()
	camera.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("OK · Widok szkieletów, barwy, walka, zdrowie i piętra świata")
	quit(int(not failures.is_empty()))
