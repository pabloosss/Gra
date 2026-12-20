extends SceneTree

const Enemy := preload("res://trakt_enemy.gd")
const ORIGIN := Vector2(0,-6)
var game
var p: Dictionary
var failures := PackedStringArray()

func _initialize(): run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func check_interrupt():
	var target := Enemy.new("zombie",ORIGIN + Vector2.UP,true)
	game.enemies.assign([target])
	p.talents = ["dodge","counter","interrupt"]
	game.advance_enemy(target)
	var start: int = game.tick
	check(target.strike_at > start,"Przeciwnik rozpoczyna zamach.")
	game.attack(1,0)
	check(target.strike_at == 0 and target.swing_target == 0 and target.next_attack >= start+20,
		"Trafienie przerywa zamach i opóźnia kolejny atak.")
	check(target.bleeds.is_empty() and p.interrupt_ready == start+120,"Ścieżka uniku działa bez krwawienia.")
	check(game.enemy_snapshot()[0].get("interrupted",false),"Serwer wysyła potwierdzenie przerwania.")
	game.tick = start+16
	game.advance_enemy(target)
	check(target.strike_at == 0 and not game.enemy_snapshot()[0].get("interrupted",false),
		"Komunikat znika przed kolejnym zamachem.")

	game.tick = start+99
	var view := p.duplicate()
	game.effects.snapshot(view)
	game.hud.refresh_talents(view)
	check(view.interrupt_ticks == 21 and game.hud.interrupt.visible and game.hud.interrupt.value.text == "Przełamanie 2 s",
		"Czas do odnowienia na pasku zaokrągla się w górę.")
	game.tick = start+119
	game.advance_enemy(target)
	game.attack(1,0)
	check(target.strike_at > game.tick and p.interrupt_ready == start+120,"Przed upływem 6 s trafienie nie przerywa zamachu.")
	game.tick += 1
	game.effects.snapshot(view)
	game.hud.refresh_talents(view)
	check(view.interrupt_ticks == 0 and game.hud.interrupt.value.text == "Przełamanie","Po 6 s talent jest gotowy.")
	view.hp = 0
	game.hud.refresh_talents(view)
	check(not game.hud.interrupt.visible,"Martwa postać nie ma znacznika Przełamania.")
	view.hp = p.hp
	view.talents = []
	game.hud.refresh_talents(view)
	check(not game.hud.interrupt.visible,"Po zwrocie punktów znacznik pozostaje ukryty.")
	game.effects.physical_hit(1,target,1,"")
	check(target.strike_at == 0 and p.interrupt_ready == game.tick+120,"Przełamanie działa po odnowieniu.")

func check_wave():
	game.tick += 150
	var target := Enemy.new("orc_mage",ORIGIN + Vector2.UP*4,true)
	var near := Enemy.new("zombie",target.pos + Vector2.RIGHT*1.3,true)
	var edge := Enemy.new("zombie",target.pos + Vector2.UP*2.5,true)
	var far := Enemy.new("zombie",target.pos + Vector2.RIGHT*2.6,true)
	var hidden := Enemy.new("zombie",target.pos + Vector2.LEFT*2,true)
	game.enemies.assign([target,near,edge,far,hidden])
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(0.25,4,1)
	wall.add_child(shape)
	wall.position = Vector3(-1,1.5,target.pos.y)
	game.add_child(wall)
	await physics_frame
	p.talents = ["bleed","cleave","leech","interrupt","shockwave","execute"]
	p.melee_weapon = "hunting_bow"
	p.stamina = 10.0
	target.hp = 5
	near.hp = 4
	var kills: int = p.kills
	var hits: int = p.hits
	game.advance_enemy(target)
	game.attack(1,0)
	for i in 10:
		game.tick += 1
		game.advance_shots()
	check(target.hp == 0 and p.kills == kills+1 and p.hits == hits+1 and p.stamina == 12.0,
		"Strzała przerywa czar, dobija cel na progu 25% i zwraca 5 kondycji.")
	check(near.hp == 1 and near.bleeds.is_empty() and edge.hp == 7,
		"Fala do 2,5 m zadaje obrażenia strzały tylko raz, bez egzekucji i krwawienia.")
	check(hidden.hp == 10 and far.hp == 10,"Fala nie przenika przez ściany ani poza zasięg.")
	wall.free()

func check_execution():
	game.tick += 150
	var target := Enemy.new("orc_mage",ORIGIN + Vector2.UP,true)
	game.enemies.assign([target])
	p.talents = ["dodge","counter","interrupt","execute"]
	p.max_stamina = 22
	p.stamina = 19.0
	target.hp = 6
	game.effects.physical_hit(1,target,3,"")
	check(target.hp == 3 and p.stamina == 19.0 and p.interrupt_ready <= game.tick,
		"Pozostało więcej niż 25% życia. Brak egzekucji i przerwania bez zamachu.")
	game.effects.physical_hit(1,target,1,"")
	check(target.hp == 0 and p.stamina == 22.0,"Egzekucja respektuje wytrenowany limit kondycji.")
	target.respawn()
	p.stamina = 10.0
	game.effects.physical_hit(1,target,target.hp,"")
	check(p.stamina == 10.0,"Zwykły śmiertelny cios nie zwraca kondycji.")
	var overseer := Enemy.new("zombie",target.pos,true)
	overseer.cave_id = "GornikZyly"
	overseer.expedition_tier = 3
	for boss: Enemy in [overseer,Enemy.new("warden",target.pos,true)]:
		boss.hp = 4
		boss.strike_at = game.tick+10
		game.effects.physical_hit(1,boss,3,"")
		check(boss.hp == 1 and boss.strike_at == game.tick+10 and p.interrupt_ready <= game.tick,
			"Boss odpiera egzekucję i przerwanie bez zużycia talentu.")

func check_movement():
	var target := Enemy.new("zombie",ORIGIN + Vector2.UP*4,true)
	game.enemies.assign([target])
	game.advance_enemy(target)
	var normal := target.pos.distance_to(target.home)
	var before := target.pos
	target.chill_until = game.tick+60
	target.freeze_until = game.tick+20
	target.freeze_ready = game.tick+100
	target.interrupted_until = game.tick+16
	target.bleeds[1] = {"at":game.tick+100,"left":1}
	game.advance_enemy(target)
	check(normal > 0 and target.pos == before and target.motion == "idle","Zamrożony wróg nie biegnie w miejscu.")
	game.sync_enemies(game.enemy_snapshot())
	var plate = game.enemy_nodes[0].get_meta("plate")
	check(plate.frozen.visible and not plate.chilled.visible and plate.interrupted.visible and plate.bleeding.visible,
		"Zamrożenie zastępuje spowolnienie obok innych stanów.")
	game.tick += 20
	game.advance_enemy(target)
	game.sync_enemies(game.enemy_snapshot())
	check(is_equal_approx(target.pos.distance_to(before)*2,normal) and plate.chilled.visible and not plate.frozen.visible and not plate.interrupted.visible,
		"Po odmarznięciu wróg przemieszcza się o połowę wolniej. Znaczniki zmieniają się bez utraty życia.")
	before = target.pos
	game.tick += 40
	game.advance_enemy(target)
	game.sync_enemies(game.enemy_snapshot())
	check(is_equal_approx(target.pos.distance_to(before),normal) and not plate.chilled.visible,"Po 3 s wraca pełna prędkość.")
	target.interrupted_until = game.tick+16
	target.hit(target.hp,game.tick)
	game.sync_enemies(game.enemy_snapshot())
	target.respawn()
	game.sync_enemies(game.enemy_snapshot())
	check(target.interrupted_until == 0 and target.freeze_ready == 0 and not plate.interrupted.visible and not plate.bleeding.visible,
		"Po odrodzeniu nie zostają stare efekty.")

func run():
	game = load("res://crypt.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.show_numbers = false
	await physics_frame
	var save := OS.get_temp_dir().path_join("talenty-%s.cfg" % Crypto.new().generate_random_bytes(8).hex_encode())
	game.save_path = save
	game.add_player(1,{"id":"test","name":"Próba","model":18})
	p = game.players[1]
	p.p = ORIGIN
	p.strength = 3
	p.dexterity = 3
	game.tick = 100
	check_interrupt()
	await check_wave()
	check_execution()
	check_movement()
	game.leave_world(1)
	game.free()
	DirAccess.remove_absolute(save)
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Przerwanie, fala, egzekucja, ruch i znaczniki stanów")
	quit(0 if failures.is_empty() else 1)
