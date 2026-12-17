extends SceneTree

const Enemy := preload("res://trakt_enemy.gd")
const Orc := preload("res://orc_visual.gd")
const ORIGIN := Vector2(0,-6)
var game
var hero: Dictionary
var failures := PackedStringArray()

func _initialize(): run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func prepare(kind: String, distance := 6.0) -> Enemy:
	var foe := Enemy.new(kind,ORIGIN + Vector2.UP * distance)
	game.enemies.assign([foe])
	game.shots.clear()
	hero.p = ORIGIN
	hero.hp = hero.max_hp
	hero.talents = []
	game.tick += 100
	game.advance_enemy(foe)
	check(foe.motion == "windup" and foe.strike_at == game.tick + Enemy.WINDUP[kind],"Czas przygotowania ataku " + kind)
	return foe

func release(foe: Enemy):
	game.tick = foe.strike_at - 1
	game.advance_enemy(foe)
	check(game.shots.is_empty() and hero.hp == hero.max_hp,"Przedwczesne obrażenia " + foe.kind)
	game.tick += 1
	game.advance_enemy(foe)
	check(foe.motion == "attack","Brak ataku " + foe.kind)

func finish_flight():
	for step in 32:
		if game.shots.is_empty(): return
		game.advance_shots()
		game.tick += 1
	check(game.shots.is_empty(),"Pocisk nie wygasł po pokonaniu zasięgu.")

func check_flight(kind: String):
	var foe := prepare(kind)
	release(foe)
	check(game.shots.size() == 1 and hero.hp == hero.max_hp,"Pocisk musi dolecieć do celu " + kind)
	if game.shots.is_empty(): return
	var shot: Dictionary = bytes_to_var(var_to_bytes(game.shots.values()[0]))
	var visual := preload("res://projectile_visual.gd").create(shot)
	check(visual.get_meta("kind") == Enemy.PROJECTILES[kind].kind,"Widok pocisku na kliencie " + kind)
	visual.free()
	finish_flight()
	check(hero.hp == hero.max_hp - Enemy.DAMAGE[kind] and foe.hp == foe.max_health(),"Pojedyncze trafienie " + kind)
	foe = prepare(kind)
	hero.p += Vector2.RIGHT * 2
	release(foe)
	finish_flight()
	check(hero.hp == hero.max_hp,"Zejście z linii strzału podczas celowania " + kind)
	foe = prepare(kind)
	hero.talents = ["dodge","counter"]
	hero.dodge_ready = 0
	release(foe)
	finish_flight()
	check(hero.hp == hero.max_hp and foe.hp == foe.max_health()-2,"Unik i kontra na pocisk " + kind)
	foe = prepare(kind)
	game.deal_damage(1,foe,foe.hp)
	game.tick += 30
	game.advance_enemy(foe)
	check(game.shots.is_empty() and foe.hp == 0,"Śmierć przerywa przygotowanie " + kind)
	game.tick = foe.respawn_at
	game.advance_enemy(foe)
	check(foe.hp == 0,"Odrodzenie w zasięgu wykrycia " + kind)
	hero.p += Vector2.DOWN*3
	game.advance_enemy(foe)
	check(foe.hp == foe.max_health(),"Odrodzenie po opuszczeniu obozu " + kind)

func check_cover():
	var foe := prepare("orc_archer")
	release(foe)
	var wall := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	collider.shape = BoxShape3D.new()
	collider.shape.size = Vector3(3,3,0.2)
	wall.add_child(collider)
	wall.position = Vector3(0,1.5,-9)
	game.add_child(wall)
	await physics_frame
	finish_flight()
	check(hero.hp == hero.max_hp,"Przeszkoda zatrzymuje strzałę.")
	wall.free()
	game.add_player(2,{"id":"second","name":"Obrońca","model":1})
	foe = prepare("orc_mage")
	release(foe)
	var ally: Dictionary = game.players[2]
	ally.p = ORIGIN + Vector2.UP*3
	ally.head = "helm"
	finish_flight()
	check(ally.hp == ally.max_hp-2 and hero.hp == hero.max_hp,"Pierwsza postać na drodze pocisku przyjmuje trafienie z redukcją pancerza.")
	game.leave_world(2)

func check_training_reset():
	game.training_server = true
	game.training_index = 0
	var foe := prepare("orc_archer")
	foe.training = true
	release(foe)
	hero.p = game.Training.STATIONS[0].p
	game.activate_station(1)
	check(game.shots.is_empty() and game.enemies.front().kind == "skeleton","Zmiana przywołania usuwa strzały poprzedniej grupy.")
	game.training_server = false

func check_models():
	game.camera.position = Vector3(0,1.65,-4)
	game.enemies.clear()
	for kind in Orc.MODELS: game.enemies.append(Enemy.new(kind,ORIGIN))
	for action in ["idle","walk","run","windup","attack","hurt","death","idle"]:
		var packet: Array = bytes_to_var(var_to_bytes(game.enemy_snapshot()))
		for entry in packet:
			entry.motion = action
			if action == "death": entry.hp = 0
		game.sync_enemies(packet)
		for i in packet.size():
			var actor := game.enemy_nodes.get(i) as Orc
			var species: String = packet[i].kind
			check(actor and actor.visible and actor.player.current_animation == action,species + " / " + action)
			if not actor: continue
			if actor.charge: check(actor.charge.visible == (action == "windup"),"Sygnalizacja ataku " + species)
			if action == "windup":
				var duration := actor.player.current_animation_length / actor.player.speed_scale
				check(absf(duration - Enemy.WINDUP[species]*game.STEP) < 0.001,"Zgodność animacji z serwerem " + species)
			if action == "death":
				actor.player.advance(1.0)
				check(not actor.visible,"Zakończenie animacji śmierci " + species)

func run():
	game = load("res://crypt.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.show_numbers = false
	await physics_frame
	var save := OS.get_temp_dir().path_join("ork-%s.cfg" % Crypto.new().generate_random_bytes(8).hex_encode())
	game.save_path = save
	game.add_player(1,{"id":"hero","name":"Próba","model":0})
	hero = game.players[1]
	check_models()
	var warrior := prepare("orc",1.3)
	release(warrior)
	check(hero.hp == hero.max_hp-3 and game.shots.is_empty(),"Wojownik uderza toporem.")
	warrior = prepare("orc",1.3)
	hero.p = warrior.pos + Vector2.UP
	release(warrior)
	check(hero.hp == hero.max_hp,"Wejście za plecy wojownika podczas zamachu.")
	for kind in Enemy.PROJECTILES: check_flight(kind)
	await check_cover()
	check_training_reset()
	game.leave_world(1)
	game.free()
	DirAccess.remove_absolute(save)
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Trzy modele orków, pociski, osłony, uniki i odrodzenia")
	quit(0 if failures.is_empty() else 1)
