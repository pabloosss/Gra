extends SceneTree

const Enemy := preload("res://trakt_enemy.gd")
const ORIGIN := Vector2(0,-6)
var game
var p: Dictionary
var failures := PackedStringArray()

func _initialize(): run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func advance_shots(count: int):
	for i in count:
		game.tick += 1
		game.advance_shots()

func check_fire():
	var target := Enemy.new("warden",ORIGIN + Vector2.UP*5,true)
	var nearby := Enemy.new("zombie",target.pos + Vector2(1.7,0),true)
	var far := Enemy.new("zombie",target.pos + Vector2(2.8,0),true)
	var hidden := Enemy.new("zombie",target.pos + Vector2(-1.7,0),true)
	game.enemies.assign([target,nearby,far,hidden])
	var wall := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	collider.shape = BoxShape3D.new()
	collider.shape.size = Vector3(0.25,4,1)
	wall.add_child(collider)
	wall.position = Vector3(-1,1.5,target.pos.y)
	game.add_child(wall)
	await physics_frame
	p.talents = ["twin"]
	p.spell_power = 5
	p.mana = 2
	game.launch(1,Vector3.FORWARD)
	p.p += Vector2.RIGHT*4
	advance_shots(3)
	check(game.shots.size() == 1 and p.mana == 0,"Pierwsza kula zużywa 2 many.")
	advance_shots(1)
	check(game.shots.size() == 2,"Druga kula wylatuje po 0,2 s.")
	advance_shots(12)
	check(target.hp == target.max_health()-8 and nearby.hp == nearby.max_health() and p.mana == 0,
		"Druga kula zachowuje tor pierwszej, zadaje 3 z 5 obrażeń i nie wymaga dodatkowej many.")
	p.p = ORIGIN
	p.talents = ["twin","blast","siphon","echo"]
	p.mana = 3
	target.respawn()
	nearby.hp = 3
	game.launch(1,Vector3.FORWARD)
	advance_shots(16)
	check(target.hp == target.max_health()-10 and nearby.hp == 0 and far.hp == far.max_health(),
		"Dwie pełne kule i eksplozja w promieniu 2,5 m bez ponownego trafienia głównego celu.")
	check(p.mana == 2 and p.kills == 1,"Zabicie przez eksplozję oddaje 1 many i liczy się raz.")
	check(hidden.hp == hidden.max_health(),"Wybuch nie przenika przez przeszkodę.")
	wall.free()
	p.mana = p.max_mana
	target.hp = 5
	nearby.respawn()
	nearby.hp = 2
	hidden.hp = 2
	game.launch(1,Vector3.FORWARD)
	advance_shots(16)
	check(p.mana == p.max_mana and p.kills == 4 and game.drops.size() == 4,
		"Każdy pokonany wróg daje jedną nagrodę, a mana nie przekracza maksimum.")

func check_fan():
	game.shots.clear()
	var left := Enemy.new("zombie",ORIGIN + Vector2(-2.14,-8),true)
	var right := Enemy.new("zombie",ORIGIN + Vector2(2.14,-8),true)
	var hidden := Enemy.new("zombie",left.pos + Vector2.LEFT*1.3,true)
	var nearest := Enemy.new("zombie",left.pos + Vector2.UP*1.7,true)
	var farther := Enemy.new("zombie",left.pos + Vector2.UP*2.4,true)
	var outside := Enemy.new("zombie",right.pos + Vector2.RIGHT*2.6,true)
	game.enemies.assign([left,right,hidden,farther,nearest,outside])
	var wall := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	collider.shape = BoxShape3D.new()
	collider.shape.size = Vector3(0.25,4,1)
	wall.add_child(collider)
	wall.position = Vector3(left.pos.x-0.7,1.5,left.pos.y)
	game.add_child(wall)
	await physics_frame
	left.hp = 3
	nearest.hp = 3
	var kills: int = p.kills
	p.talents = ["fan","scatter","siphon","twin","echo","blast","chain","frost"]
	p.spell_power = 5
	p.mana = 3
	game.launch(1,Vector3.FORWARD)
	check(game.shots.size() == 3 and p.mana == 1,"Wachlarz natychmiast wypuszcza trzy kule za 2 many.")
	advance_shots(16)
	check(right.hp == 7 and right.chill_until == 0 and outside.hp == 10 and game.shots.size() == 2,
		"Boczne kule lecą na obie strony, zadają 3 z 5 obrażeń bez chłodu i nie powielają się z drugą kulą.")
	check(left.hp == 0 and nearest.hp == 0 and hidden.hp == 10 and farther.hp == 10,
		"Boczna kula przeskakuje raz na najbliższy widoczny cel w promieniu 2,5 m bez kolejnego wybuchu.")
	check(p.mana == 3 and p.kills == kills+2,"Boczna kula i przeskok dają po jednym zabójstwie i punkcie many.")
	game.shots.clear()
	wall.free()

func check_chain():
	var target := Enemy.new("zombie",ORIGIN + Vector2.UP*5,true)
	var nearby := Enemy.new("zombie",target.pos + Vector2.RIGHT*2,true)
	var far := Enemy.new("zombie",nearby.pos + Vector2.RIGHT*2,true)
	game.enemies.assign([target,nearby,far])
	game.add_player(2,{"id":"mage","name":"Mag","model":19})
	var guest: Dictionary = game.players[2]
	guest.p = ORIGIN
	guest.talents = ["blast","chain","siphon","twin"]
	guest.spell_power = 5
	guest.mana = 4
	var kills: int = p.kills
	target.hp = 5
	game.launch(2,Vector3.FORWARD)
	advance_shots(16)
	check(nearby.hp == 5 and far.hp == 10,"Zabójstwo główną kulą zastępuje zwykły wybuch jednym pełnym wybuchem.")
	target.respawn()
	target.hp = 8
	nearby.hp = 6
	game.launch(2,Vector3.FORWARD)
	advance_shots(16)
	check(nearby.hp == 0 and far.hp == 10,"Druga kula zabija i wybucha za 3. Ofiara wybuchu nie wybucha ponownie.")
	check(guest.kills == 3 and guest.mana == 3 and p.kills == kills,"Zabójstwa i mana wracają do rzucającego czar.")
	game.leave_world(2)

func check_frost():
	var target := Enemy.new("warden",ORIGIN + Vector2.UP*5,true)
	var nearby := Enemy.new("warden",target.pos + Vector2.RIGHT*2,true)
	game.enemies.assign([target,nearby])
	p.talents = ["frost","frostbite","shatter","twin","blast"]
	p.mana = 4
	p.spell_power = 3
	game.launch(1,Vector3.FORWARD)
	advance_shots(7)
	check(target.chill_until == game.tick+60 and target.freeze_until == 0 and nearby.chill_until == 0,
		"Pierwsze trafienie chłodzi wyłącznie główny cel przez 3 s.")
	advance_shots(3)
	var start: int = game.tick
	check(target.freeze_until == start+20 and target.freeze_ready == start+100,
		"Druga kula zamraża schłodzony cel na sekundę z odnowieniem 5 s.")
	var shot := {"owner":1,"damage":3}
	game.effects.cast_fireball(shot,["frost","frostbite","shatter","blast","chain"])
	game.effects.fire_impact(shot,target)
	check(target.hp == target.max_health()-10 and nearby.hp == nearby.max_health()-4 and target.freeze_until == 0 and target.chill_until == 0,
		"Rozbicie lodu zużywa oba efekty, zadaje 2 dodatkowe obrażenia celowi i jeden raz rani sąsiada.")
	game.tick = start+98
	game.effects.fire_impact(shot,target)
	game.tick += 1
	game.effects.fire_impact(shot,target)
	check(target.freeze_until == 0,"Rozbicie lodu nie kasuje odnowienia zamrożenia.")
	game.tick += 1
	game.effects.fire_impact(shot,target)
	check(target.freeze_until == game.tick+20,"Po 5 s znów można zamrozić wroga.")
	target.hp = 4
	var before := nearby.hp
	game.effects.fire_impact(shot,target)
	check(target.hp == 0 and nearby.hp == before-2,"Śmierć od odłamków nie wywołuje kolejnej eksplozji.")
	target.respawn()
	check(target.freeze_ready == 0 and target.chill_until == 0 and target.freeze_until == 0,
		"Po odrodzeniu nie zostają efekty zimna ani ich odnowienie.")

func check_physical():
	var target := Enemy.new("warden",ORIGIN + Vector2.UP*1.8,true)
	var left := Enemy.new("zombie",target.pos + Vector2(-1.7,0),true)
	var right := Enemy.new("zombie",target.pos + Vector2(2,0),true)
	game.enemies.assign([target,left,right])
	target.next_attack = game.tick + 200
	p.talents = ["bleed","cleave","leech","frenzy"]
	p.strength = 3
	p.hp = 2
	game.attack(1,PI)
	game.tick += 10
	var start: int = game.tick
	game.attack(1,0)
	check(target.snapshot().get("bleeding",false) and p.hp == 2,"Pierwszy cios nakłada krwawienie bez leczenia.")
	check(left.hp == 8 and right.hp == 10 and not left.snapshot().get("bleeding",false),
		"Tylko najbliższy sąsiad dostaje połowę obrażeń bez dodatkowego krwawienia.")
	game.tick = start+10
	game.attack(1,0)
	game.tick = start+20
	game.advance_enemy(target)
	check(target.hp == target.max_health()-7 and p.hp == 3,"Ponowny cios leczy i nie opóźnia pierwszej utraty życia.")
	game.tick = start+23
	game.attack(1,0)
	check(target.hp == target.max_health()-13 and p.hp == 3,
		"Trzecie trafienie ma podwójną siłę. Pudło, krwawienie i ciosy poboczne nie zwiększają serii.")
	for elapsed in [40,60,80,100]:
		game.tick = start+elapsed
		game.advance_enemy(target)
	check(target.hp == target.max_health()-16 and not target.snapshot().get("bleeding",false),
		"Odświeżone krwawienie zadaje jeszcze 3 pojedyncze obrażenia i znika.")

	p.melee_weapon = "hunting_bow"
	game.enemies.assign([target])
	target.respawn()
	target.pos = ORIGIN + Vector2.UP*4
	game.attack(1,0)
	advance_shots(14)
	check(target.snapshot().get("bleeding",false),"Strzała nakłada krwawienie.")
	game.attack(1,0)
	advance_shots(5)
	check(p.hp == 4,"Kolejne trafienie łukiem leczy po odnowieniu talentu.")
	var kills: int = p.kills
	target.hp = 1
	for i in 25:
		game.tick += 1
		game.advance_enemy(target)
	check(target.hp == 0 and p.kills == kills+1,"Śmierć od krwawienia przyznaje dokładnie jedno zabójstwo.")
	target.respawn()
	check(not target.snapshot().get("bleeding",false),"Odrodzony przeciwnik nie krwawi.")

func check_dodge():
	var enemy := Enemy.new("zombie",ORIGIN + Vector2.UP,true)
	enemy.swing_target = 1
	game.enemies.assign([enemy])
	p.talents = ["dodge","counter","breath","veil"]
	p.max_hp = 10
	p.hp = p.max_hp
	p.mana = 2
	p.stamina = 10.0
	var start: int = game.tick
	game.resolve_enemy_strike(enemy)
	check(p.hp == 10 and enemy.hp == 8 and p.mana == 4 and p.stamina == 15.0,"Unik odbija 2 obrażenia i odnawia zasoby.")
	game.tick = start+39
	game.resolve_enemy_strike(enemy)
	check(p.hp == 10 and enemy.hp == 8 and p.mana == 4,"Odporność przez 2 s nie uruchamia kolejnej kontry.")
	for elapsed in [40,239]:
		game.tick = start+elapsed
		game.resolve_enemy_strike(enemy)
	check(p.hp == 4,"Po 2 s odporność znika, a przed 12 s unik nadal się odnawia.")
	p.mana = p.max_mana-1
	p.stamina = 19.0
	game.tick = start+240
	game.resolve_enemy_strike(enemy)
	check(p.hp == 4 and enemy.hp == 6 and p.mana == p.max_mana and p.stamina == 20.0,"Unik wraca po 12 s i respektuje limity zasobów.")

func check_party():
	var enemy := Enemy.new("warden",ORIGIN + Vector2.UP,true)
	enemy.next_attack = game.tick + 200
	game.enemies.assign([enemy])
	game.add_player(2,{"id":"guest","name":"Gość","model":19})
	game.players[2].p = ORIGIN
	game.players[2].talents = ["bleed"]
	p.talents = ["bleed"]
	p.melee_weapon = ""
	game.attack(1,0)
	game.tick += 5
	game.attack(2,0)
	var hp := enemy.hp
	game.tick += 15
	game.advance_enemy(enemy)
	check(enemy.hp == hp-1,"Atak drugiej postaci nie opóźnia krwawienia wywołanego przez pierwszą.")
	game.tick += 5
	game.advance_enemy(enemy)
	check(enemy.hp == hp-2,"Druga postać powoduje niezależne krwawienie.")
	game.leave_world(2)
	check(enemy.bleeds.keys() == [1],"Odejście gracza usuwa tylko jego krwawienie.")
	game.tick += 20
	game.advance_enemy(enemy)
	check(enemy.hp == hp-3 and enemy.snapshot().get("bleeding",false),"Krwawienie od pierwszej postaci nadal zadaje obrażenia.")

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
	game.tick = 100
	await check_fire()
	check_physical()
	check_dodge()
	check_party()
	await check_fan()
	check_chain()
	check_frost()
	game.leave_world(1)
	game.free()
	DirAccess.remove_absolute(save)
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Talenty ognia, ataków fizycznych i przetrwania")
	quit(0 if failures.is_empty() else 1)
