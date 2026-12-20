extends SceneTree

const ZombieFoe := preload("res://zombie_visual.gd")
const Enemy := preload("res://trakt_enemy.gd")
const Game := preload("res://crypt.gd")
var failures := PackedStringArray()
var clients: Array[Game] = []

# Use the production server's spawn initialization, without binding a port during tests.
class Host extends "res://crypt.gd":
	func _ready():
		server_only = true
		training_server = true
		load_world()
		set_physics_process(false)

var host := Host.new()

func _initialize(): call_deferred("run")

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func add_world(game: Game):
	var view := SubViewport.new()
	view.own_world_3d = true
	root.add_child(view)
	view.add_child(game)
	game.set_physics_process(false)

func replicate():
	var packet: PackedByteArray = var_to_bytes(host.enemy_snapshot())
	for client in clients:
		client.sync_enemies(bytes_to_var(packet))

func spawn_index(kind: String, below := false) -> int:
	for i in host.enemies.size():
		var foe := host.enemies[i]
		if foe.kind == kind and below == (not foe.cave_id.is_empty()): return i
	return -1

func show_phase(index: int, phase: StringName):
	replicate()
	for client in clients:
		var actor: Node3D = client.enemy_nodes[index]
		var player := actor.get_node_or_null("Motion") as AnimationPlayer
		check(player != null and player.current_animation == phase,"Widok gracza: " + phase)

func height_of_rig(actor: Node3D) -> float:
	var bounds := AABB()
	# Include the helmet on the head attachment as well as skinned body meshes.
	for part: MeshInstance3D in actor.find_children("Skeleton_Warrior_*","MeshInstance3D",true,false):
		var box: AABB = part.global_transform * part.get_aabb()
		bounds = bounds.merge(box) if bounds.has_volume() else box
	return bounds.size.y

func bones_move(actor: Node3D, player: AnimationPlayer) -> bool:
	var rig: Skeleton3D = actor.find_children("*","Skeleton3D",true,false).front()
	player.advance(0.08)
	var before: Array[Quaternion] = []
	for bone in rig.get_bone_count(): before.append(rig.get_bone_pose_rotation(bone))
	player.advance(0.09)
	for bone in rig.get_bone_count():
		if before[bone].angle_to(rig.get_bone_pose_rotation(bone)) > 0.01: return true
	return false

# The mill, graveyard and chapel are separate streaming areas. Approach
# the actual marker of each model without raising the camera's far plane.
func observe(index: int) -> Node3D:
	var point := host.enemies[index].pos
	clients[0].camera.position = Vector3(point.x,1.7,point.y+3)
	replicate()
	var actor: Node3D = clients[0].enemy_nodes[index]
	check(actor.visible,"Brak modelu po podejściu do przeciwnika przy %s" % point)
	return actor

func check_models():
	var surface := spawn_index("skeleton")
	var cave := spawn_index("skeleton",true)
	var warden := spawn_index("warden")
	if surface < 0 or cave < 0 or warden < 0:
		check(false,"Brak przeciwnika na rzeczywistym punkcie mapy.")
		return
	var client := clients[0]
	var boss := observe(warden)
	var bone_guard := observe(surface)
	var lookout := client.camera.position
	check(bone_guard.find_children("*","Skeleton3D",true,false).size() == 1,"Wartownik z cmentarza ma szkielet przestrzenny.")
	check(boss.find_children("*","Skeleton3D",true,false).size() == 1,"Dzwonnik ma szkielet przestrzenny.")
	var height := height_of_rig(bone_guard)
	check(height > 2.4 and height < 2.65,"Wysokość wartownika w metrach: %f" % height)
	check(height > 0.1 and absf(height_of_rig(boss)/height - 1.38) < 0.012,"Większa sylwetka Dzwonnika.")
	check(absf(bone_guard.position.y)<0.02 and absf(bone_guard.get_node("Wykrycie").global_position.y-0.035)<0.01,"Stopy i krąg wykrycia przy podłożu.")
	var hand_items := []
	for attachment: BoneAttachment3D in bone_guard.find_children("*","BoneAttachment3D",true,false):
		if attachment.get_child_count(): hand_items.append(attachment.bone_name)
	check(&"handslot.r" in hand_items and &"handslot.l" in hand_items,"Broń i tarcza w różnych dłoniach.")
	var rat := observe(spawn_index("rat"))
	check(is_zero_approx(rat.position.y) and bones_move(rat,rat.player),"Szczur ma animowany szkielet i stoi na ziemi.")
	var zombie := observe(spawn_index("zombie")) as ZombieFoe
	check(zombie != null and is_zero_approx(zombie.position.y),"Popielnik używa modelu ustawionego stopami na ziemi.")
	if zombie:
		zombie.set_motion(&"windup")
		check(zombie.player.current_animation == &"windup","Popielnik zapowiada cios animacją zamachu.")
		zombie.set_motion(&"attack")
		check(zombie.player.current_animation == &"attack","W chwili ciosu Popielnik przechodzi do klatki uderzenia.")
		zombie.set_motion(&"run")
		check(bones_move(zombie,zombie.player),"Animacja biegu porusza kośćmi Popielnika.")
		zombie.set_motion(&"idle")
	observe(surface)
	var cavern: Enemy = host.enemies[cave]
	cavern.expedition_tier = 2
	cavern.respawn()
	client.camera.position.x = cavern.pos.x
	client.camera.position.z = cavern.pos.y
	replicate()
	var miner: Node3D = client.enemy_nodes[cave]
	check(miner.has_node("Motion") and miner.get_meta("plate").caption.text.ends_with("%d / %d HP" % [cavern.hp,cavern.hp]),"Model i skalowane życie w wyrobisku.")
	check(not bone_guard.visible and not clients[1].enemy_nodes.has(cave),"Dwaj gracze widzą potwory w swoich strefach.")
	client.camera.position = lookout
	replicate()
	check(not miner.visible and bone_guard.visible,"Powrót z wyrobiska przywraca wartownika.")
	client.camera.position = client.start_marker.global_position

func check_training():
	var first := clients[0]
	var hero := {"id":"szkielet_test","name":"Próba","cloak":0}
	host.add_player(1,hero)
	var p: Dictionary = host.players[1]
	var index := host.training_index
	p.p = host.Training.STATIONS[0].p
	host.activate_station(1)
	if host.enemies.size() <= index:
		check(false,"Przycisk treningowy nie przywołał przeciwnika.")
		return
	var foe := host.enemies[index]
	check(foe.training and foe.kind == "skeleton","Przycisk przywołuje szkieleta, zachowując punkty świata.")
	show_phase(index,"idle")
	var actor: Node3D = first.enemy_nodes[index]
	var animator := actor.get_node_or_null("Motion") as AnimationPlayer
	if not animator: return
	p.p = foe.pos + Vector2.UP * 4
	host.advance_enemy(foe)
	show_phase(index,"run")
	check(bones_move(actor,animator),"Klip biegu rzeczywiście zgina kości modelu.")
	var angle := atan2((p.p-foe.pos).x,(p.p-foe.pos).y)
	check(foe.snapshot().has("facing") and absf(angle_difference(foe.snapshot().get("facing",0),angle)) < 0.1,"Serwer przesyła kierunek pościgu.")
	# The second viewer looks from the opposite side; the guard must still face its target.
	clients[1].camera.rotation.y = PI
	for client in clients:
		client._process(0.5)
		check(absf(angle_difference(client.enemy_nodes[index].rotation.y,angle)) < 0.12,"Kierunek modelu nie zależy od kamery gracza.")
	p.p = foe.pos + Vector2.UP * 2.0
	host.advance_enemy(foe)
	show_phase(index,"walk")
	p.p = foe.pos + Vector2.UP
	var initial_hp: int = p.hp
	host.advance_enemy(foe)
	show_phase(index,"windup")
	animator.advance(0.10)
	var before := animator.current_animation_position
	replicate()
	check(is_equal_approx(before,animator.current_animation_position) and p.hp == initial_hp,"Kolejny pakiet nie przerywa zamachu ani nie przyspiesza trafienia.")
	host.tick = foe.strike_at
	host.advance_enemy(foe)
	show_phase(index,"attack")
	check(p.hp == initial_hp - Enemy.DAMAGE.skeleton,"Cios odbiera życie w chwili ataku.")
	host.tick = foe.next_attack
	host.advance_enemy(foe)
	p.p = foe.pos + Vector2.DOWN
	host.tick = foe.strike_at - 1
	host.advance_enemy(foe)
	host.tick += 1
	host.advance_enemy(foe)
	check(p.hp == initial_hp - Enemy.DAMAGE.skeleton,"Odejście za plecy po rozpoczęciu zamachu pozwala uniknąć miecza.")
	host.deal_damage(1,foe,1)
	show_phase(index,"hurt")
	check(actor.get_meta("plate").caption.text.ends_with("6 / 7 HP"),"Pasek wartownika pokazuje trafienie.")
	host.deal_damage(1,foe,foe.hp)
	show_phase(index,"death")
	host.tick += 1
	replicate()
	check(not actor.get_node("Wykrycie").is_visible_in_tree() and not actor.get_node("Poscig").is_visible_in_tree(),"Kręgi znikają przy śmierci.")
	# A fresh observer receiving only the dead snapshot must not replay the fall.
	clients[1].sync_enemies([])
	replicate()
	check(not clients[1].enemy_nodes.has(index),"Martwy przeciwnik nie powstaje przy dołączeniu nowego obserwatora.")
	await create_timer(1.05).timeout
	replicate()
	check(not actor.visible and not actor.get_meta("plate").visible,"Po animacji zwłoki i pasek znikają przy kolejnych pakietach.")
	host.tick = foe.respawn_at
	host.advance_enemy(foe)
	show_phase(index,"idle")
	check(first.enemy_nodes[index].visible and first.enemy_nodes[index].get_meta("plate").caption.text.ends_with("7 / 7 HP"),"Odrodzony wartownik stoi z pełnym życiem.")
	p.p = host.Training.STATIONS[1].p
	host.activate_station(1)
	replicate()
	check(first.enemy_nodes[index] is ZombieFoe,"Przywołanie zombie zastępuje wartownika modelem Popielnika.")
	host.tick = host.spawn_lock
	p.p = host.Training.STATIONS[0].p
	host.activate_station(1)
	show_phase(index,"idle")
	check_summoning_stones(index,p)
	host.leave_world(1)

func check_summoning_stones(index: int, p: Dictionary):
	var permanent := host.enemies.slice(0,index)
	var arrival := host.player_spawn(1)
	check(Vector2(arrival.x,arrival.z).distance_to(host.Economy.CHEST) < 5,"Postać treningowa zaczyna przy skrzyni polany.")
	var expected := [["skeleton"],["zombie"],["rat"],["rat","rat","rat"],["skeleton","zombie"],["warden"],
		["orc"],["orc_archer"],["orc_mage"]]
	check(host.Training.STATIONS.size() == expected.size(),"Na polanie stoi dziewięć kamieni.")
	for i in expected.size():
		var site: Dictionary = host.Training.STATIONS[i]
		p.p = site.p
		host.tick = host.spawn_lock
		p.hp = 1
		p.mana = 0
		p.stamina = 0.0
		host.activate_station(1)
		check(p.hp == p.max_hp and p.mana == p.max_mana and p.stamina == 20.0,"Przywołanie przygotowuje zasoby do następnej próby.")
		var pack := host.enemies.slice(index)
		var kinds := []
		var homes := []
		for foe in pack:
			kinds.append(foe.kind)
			check(foe.training and not homes.has(foe.home),"Każde przywołanie ma własny punkt w szyku.")
			var shape := PhysicsShapeQueryParameters3D.new()
			shape.shape = host.walkers[1].get_child(0).shape
			shape.transform.origin = Vector3(foe.home.x,host.start_marker.global_position.y + host.BODY_CENTER,foe.home.y)
			check(host.get_world_3d().direct_space_state.intersect_shape(shape).is_empty(),"Przeciwnik pojawia się na otwartym terenie.")
			homes.append(foe.home)
		check(kinds == expected[i],site.prompt + " – skład spotkania")
		check(host.enemies.slice(0,index) == permanent,"Przywołanie zachowuje obsadę świata i wyrobiska.")
		host.activate_station(1)
		check(host.enemies.slice(index) == pack,"Ponowne E w tym samym takcie zachowuje przywołanie.")
		replicate()
		for client in clients:
			for j in kinds.size():
				check(client.enemy_nodes[index+j].get_meta("species") == kinds[j],"Obserwator otrzymuje właściwy skład polany.")
			check(not client.enemy_nodes.has(index + kinds.size()),"Poprzedni oddział znika u obserwatora.")
		var old_chapel: int = p.chapel
		var old_xp: int = p.xp
		host.deal_damage(1,host.enemies[index],host.enemies[index].hp)
		check(p.chapel == old_chapel and p.xp == old_xp,"Trening nie przyznaje postępu fabularnego ani doświadczenia dla " + kinds[0])
	var last: Enemy = host.enemies[index]
	host.training_server = false
	p.p = host.Training.STATIONS[0].p
	host.tick = host.spawn_lock
	host.activate_station(1)
	check(host.enemies[index] == last,"Na zwykłym serwerze kamienie nie aktywują polany.")
	host.training_server = true

func run():
	host.save_path = OS.get_temp_dir().path_join("szkielet-%s.cfg" % Crypto.new().generate_random_bytes(8).hex_encode())
	add_world(host)
	for i in 2:
		var client: Game = load("res://crypt.tscn").instantiate()
		add_world(client)
		clients.append(client)
	await physics_frame
	await physics_frame
	check_models()
	await check_training()
	DirAccess.remove_absolute(host.save_path)
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Szkielet 3D na Trakcie, w jaskini i na treningu, dwaj obserwatorzy i pełny cykl walki")
	quit(0 if failures.is_empty() else 1)
