extends SceneTree

const Enemy := preload("res://trakt_enemy.gd")
const View := preload("res://enemy_view.gd")
const Plate := preload("res://health_plate.gd")
var failures := PackedStringArray()
var camera := Camera3D.new()
var destinations := {}
var view := View.new(destinations,make_plate)

func _initialize(): run.call_deferred()

func make_plate(actor: Node3D, tint: Color):
	var plate := Plate.new()
	root.add_child(plate)
	plate.setup(actor,tint)
	actor.set_meta("plate",plate)

func check(ok: bool, message: String):
	if not ok and not failures.has(message): failures.append(message)

func patrol(kind: String, at: Vector2) -> Dictionary:
	return {"kind":kind,"p":at,"facing":0.0,"hp":Enemy.HEALTH[kind],"motion":"walk","patrolling":true}

func check_strides():
	var party := []
	for kind in ["skeleton","skeleton","zombie","orc","orc_archer","orc_mage","warden"]:
		party.append(patrol(kind,Vector2(party.size()-3,-8)))
	view.sync_enemies(party,camera,true,true)
	var lead: Node3D = view.enemy_nodes[0]
	var player: AnimationPlayer = lead.player
	check(player.current_animation_position != view.enemy_nodes[1].player.current_animation_position,
		"Wartownicy powinni stawiać kroki w różnych fazach.")
	# 20 Hz server, 60 Hz render. Measure actual toe contact, not just the root.
	var rig: Skeleton3D = lead.body.get_node("Rig_Medium/Skeleton3D")
	var bone := rig.find_bone("toes.r")
	var last := Vector3.ZERO
	var contacts := 0
	for frame in 96:
		if frame % 3 == 0:
			for unit in party: unit.p.y += Enemy.SPEED[unit.kind] * Enemy.Patrol.PACE * View.STEP
			view.sync_enemies(party,camera,true,true)
		var prev := lead.position
		view._process(1.0/60)
		for actor in view.enemy_nodes.values(): actor.player.advance(1.0/60)
		check(is_equal_approx(lead.position.z - prev.z,Enemy.SPEED.skeleton * Enemy.Patrol.PACE / 60),"Równy ruch między pakietami.")
		var toe := rig.global_transform * rig.get_bone_global_pose(bone).origin
		if frame > 5 and toe.y < 0.022 and last.y < 0.022:
			contacts += 1
			check(absf(toe.z - last.z) < 0.016,"Stopa ślizga się w marszu.")
		last = toe
	check(contacts >= 6,"Wartownik nie opiera stopy na podłożu.")
	var phase := player.current_animation_position/player.current_animation_length
	for unit in party:
		unit.motion = "run"
		unit.erase("patrolling")
		unit.p.y += Enemy.SPEED[unit.kind] * 1.8 * View.STEP
	view.sync_enemies(party,camera,false,true)
	check(is_equal_approx(player.current_animation_position / player.current_animation_length,phase),"Bieg zachowuje fazę kroku.")
	for actor in view.enemy_nodes.values():
		check(actor.motion == &"run" and actor.player.speed_scale > 0.4,"Brak biegu " + actor.get_meta("species"))
	var speed := player.speed_scale
	view._process(View.STEP)
	party[0].p.y += Enemy.SPEED.skeleton * 0.9 * View.STEP
	view.sync_enemies(party,camera,false,true)
	check(is_equal_approx(player.speed_scale,speed * 0.5),"Spowolnienie ruchu powinno spowalniać też kroki.")
	view._process(View.STEP)
	view._process(View.STEP)
	check(player.speed_scale == 0 and not destinations.has(lead),"Bez nowego położenia wartownik nie drepcze.")
	party[0].motion = "windup"
	party[0].windup_ticks = 5
	view.sync_enemies(party,camera,false,true)
	check(player.speed_scale == 1 and is_equal_approx(player.current_animation_position / player.current_animation_length,4.0/9.0),
		"Po zatrzymaniu kroków zamach wraca do zegara serwera.")
	view.clear()

func check_distant():
	var unit := patrol("orc",Vector2(30,-43))
	check(unit.p.length() > camera.far + 4 and camera.is_position_in_frustum(Vector3(30,1,-43)),"Punkt testowy przy brzegu kadru.")
	view.sync_enemies([unit],camera,true,true)
	view._process(View.STEP)
	if not view.enemy_nodes.has(0):
		check(false,"Patrol zniknął przy brzegu kadru.")
		return
	var orc: Node3D = view.enemy_nodes[0]
	check(not orc.is_processing(),"Daleki ork pomija animację oczu.")
	var player: AnimationPlayer = orc.player
	var start := player.current_animation_position
	unit.p.y += 0.05
	view.sync_enemies([unit],camera,true,true)
	view._process(View.STEP)
	check(player.current_animation_position > start and player.callback_mode_process == AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL,
		"Daleki patrol animuje się w rytm pakietów.")
	check(not orc.get_node("Wykrycie").visible and not orc.get_node("Poscig").visible,"Kręgi dalekich patroli są wyłączone.")
	unit.p = Vector2(0,-65)
	view.sync_enemies([unit],camera,true,true)
	check(not orc.visible and view.strides.is_empty(),"Uśpiony model nie zajmuje kolejki ruchu.")
	unit.p = Vector2(0,-8)
	view.sync_enemies([unit],camera,true,true)
	unit.p.x += 0.05
	unit.facing = PI/2
	view.sync_enemies([unit],camera,true,true)
	view.update_facing(0.5)
	orc.advance_face(View.STEP)
	check(orc.is_processing() and orc.gaze.x > 0.0,"Po zbliżeniu ork spogląda w stronę skrętu.")
	check(orc.visible and orc.rotation.y > 0 and orc.rotation.y < PI/4,"Patrol łagodnie skręca po powrocie w zasięg.")
	check(orc.get_node("Wykrycie").visible and player.callback_mode_process == AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE and player.speed_scale > 0,
		"Z bliska wracają animacja w pełnym tempie i kręgi.")
	unit.p = Vector2(0,-36)
	view.sync_enemies([unit],camera,true,true)
	check(not orc.is_processing() and orc.gaze.is_zero_approx(),"W oddali oczy wracają do pozycji spoczynkowej.")
	unit.hp = 0
	view.sync_enemies([unit],camera,true,true)
	check(orc.lid == 1.0,"Daleki ork zamyka oczy po śmierci.")
	check(player.current_animation == &"death" and player.callback_mode_process == AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE,
		"Śmierć dalekiego orka nie czeka na kolejny pakiet.")
	player.advance(1.0)
	check(not orc.visible and view.strides.is_empty(),"Po śmierci model znika i przestaje się poruszać.")
	view.clear()

func check_offscreen():
	var party := [patrol("orc",Vector2(0,37)),patrol("skeleton",Vector2(0,-39)),
		patrol("rat",Vector2(0,5)),patrol("orc_archer",Vector2(0,65))]
	camera.far = 120
	camera.rotation.y = 0.0
	view.sync_enemies(party,camera,false,true)
	check(view.enemy_nodes.has(2) and view.enemy_nodes[2].visible,"Bliski wróg za plecami nadal działa.")
	view._process(View.STEP)
	check(view.enemy_nodes.has(1) and not view.enemy_nodes.has(0),"Widoczny patrol ma pierwszeństwo w kolejce.")
	view._process(View.STEP)
	var orc: Node3D = view.enemy_nodes[0]
	check(not orc.visible and not orc.can_process() and not view.enemy_nodes.has(3),
		"Za plecami tylko bliższa grupa czeka w pamięci.")
	camera.rotation.y = PI
	party[0].p.x += 2
	view.sync_enemies(party,camera,false,true)
	check(orc == view.enemy_nodes[0] and orc.visible and orc.position.x == 2,
		"Obrót wznawia ten sam model przy aktualnej pozycji serwera.")
	check(not view.enemy_nodes[1].visible and not view.enemy_nodes[1].can_process(),
		"Odległy patrol poza kadrem nie animuje się.")
	view._process(View.STEP)
	check(view.enemy_nodes.has(3) and view.enemy_nodes[3].visible,"Odległy patrol pojawia się po obrocie.")
	view.clear()
	camera.rotation.y = 0.0
	camera.far = 45

func check_rat():
	var unit := patrol("rat",Vector2(0,-6))
	view.sync_enemies([unit],camera,false,true)
	var rat: Node3D = view.enemy_nodes[0]
	unit.p.x += 0.07
	unit.facing = PI/2
	view.sync_enemies([unit],camera,false,true)
	view.update_facing(1)
	check(rat.motion == &"walk" and rat.basis.z.is_equal_approx(Vector3.RIGHT) and rat.player.speed_scale > 0,"Szczur idzie w prawo.")
	view._process(View.STEP)
	camera.rotation.y = PI
	unit.p.x += 0.07
	view.sync_enemies([unit],camera,false,true)
	check(rat.basis.z.is_equal_approx(Vector3.RIGHT),"Obrót kamery nie zmienia kierunku szczura.")
	unit.motion = "windup"
	view.sync_enemies([unit],camera,false,true)
	check(rat.motion == &"windup" and is_equal_approx(rat.player.current_animation_length / rat.player.speed_scale,Enemy.WINDUP.rat * View.STEP),"Szczur zapowiada skok w rytmie serwera.")
	view.clear()

func run():
	root.add_child(camera)
	root.add_child(view)
	camera.position = Vector3(0,1.65,0)
	camera.far = 45
	check_strides()
	check_distant()
	check_offscreen()
	check_rat()
	check(view.strides.is_empty() and not view.is_processing() and destinations.is_empty(),"Sprzątanie ruchu po zmianie świata.")
	view.queue_free()
	camera.queue_free()
	await process_frame
	await process_frame
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Marsz, bieg, szczury, zasięgi i odległe patrole")
	quit(0 if failures.is_empty() else 1)
