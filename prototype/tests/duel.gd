extends SceneTree

const Enemy := preload("res://trakt_enemy.gd")
const Style := preload("res://combat_style.gd")
const HERE := Vector2(0,-6)
const ID := 12

class Arena extends "res://crypt.gd":
	func _ready():
		server_only = true
		load_world()
		set_physics_process(false)
	func send_view(_id: int, _public: Dictionary, _encounters: Array): pass
	func save_gear(_id: int) -> Error: return OK

var game := Arena.new()
var errors := PackedStringArray()

func check(ok: bool, what: String):
	if not ok: errors.append(what)

func _initialize(): run.call_deferred()

func hero(kind: String) -> Dictionary:
	if game.players.has(ID): game.leave_world(ID)
	game.enemies.clear()
	game.lives.clear()
	game.shots.clear()
	game.tick += 500
	game.equip_starter(kind,kind)
	game.add_player(ID,{"class_id":kind,"name":"Rita","id":kind,"model":game.Classes.IDS.find(kind)+18})
	var player: Dictionary = game.players[ID]
	var item: String = game.Classes.INFO[kind][2]
	check(game.Bag.transfer(player,"bag0",game.Gear.slot(item),item,""),"Uzbrojenie do pojedynku · "+kind)
	player.p = HERE
	player.facing = PI
	return player

func foe(at: Vector2, kind := "orc") -> Enemy:
	var enemy := Enemy.new(kind,HERE+at,true)
	game.enemies.append(enemy)
	return enemy

func view() -> Dictionary:
	var result := {}
	game.combat.snapshot(ID,result)
	return result

func charge(p: Dictionary, fire := false):
	check(game.combat.begin(ID,fire),"Początek ładowania · "+p.class_id)
	game.tick += Style.charge_ticks(p.class_id)
	check(game.combat.release(ID,0,0),"Mocny atak · "+p.class_id)

func flight():
	for i in 28:
		if game.shots.is_empty(): return
		game.tick += 1
		game.advance_shots()

func test_timing():
	var p := hero("knight")
	var e := foe(Vector2.UP)
	check(not game.combat.release(ID,0,0),"Nie ma ciosu bez rozpoczęcia")
	game.combat.begin(ID,false)
	game.tick += Style.charge_ticks("knight")-1
	check(game.combat.release(ID,0,0) and e.hp == e.max_health()-2 and p.stamina == 17,"Serwer odrzuca zbyt wczesny mocny atak")
	check(not game.combat.release(ID,0,0),"Pojedyncze zwolnienie")
	game.tick = p.next-2
	game.combat.begin(ID,false)
	game.combat.release(ID,0,0)
	check(p.attack_serial == 1,"Bufor nie skraca odnowienia")
	game.tick = p.next
	game.combat.advance(ID,p)
	check(p.attack_serial == 2,"Jeden cios z bufora")
	game.combat.begin(ID,false)
	p.melee_weapon = "greatsword"
	game.tick += 50
	check(not game.combat.release(ID,0,0) and p.attack_serial == 2,"Zmiana broni przerywa ładowanie")
	game.combat.begin(ID,false)
	check(not game.combat.release(ID,NAN,0),"Nieprawidłowy kierunek")
	p.p = Vector2(0,10)
	check(not game.combat.defend(ID,true,0,Vector2.ZERO) and not game.combat.begin(ID,true),"Azyl blokuje atak i obronę")
	p.p = HERE
	p.stamina = 0.0
	game.attack(ID,0)
	check(p.attack_serial == 2 and not game.combat.defend(ID,true,0,Vector2.ZERO),"Koszt kondycji")
	check(not game.public_players()[ID].has("riposte_ticks"),"Dane prywatne")

func test_guard():
	var p := hero("knight")
	var e := foe(Vector2.UP)
	check(game.combat.defend(ID,true,0,Vector2.ZERO),"Parada")
	game.tick += 4
	game.receive_enemy_hit(ID,e)
	check(p.hp == 5 and view().riposte_ticks == 36,"Parada otwiera okno kontry")
	game.combat.defend(ID,false,0,Vector2.ZERO)
	check(not game.combat.defend(ID,true,0,Vector2.ZERO),"Zakaz ciągłego odnawiania parady")
	game.attack(ID,0)
	check(e.hp == e.max_health()-4 and view().riposte_ticks == 0,"Kontra zużywa się raz")
	game.tick += 24
	game.combat.defend(ID,true,0,Vector2.ZERO)
	game.receive_enemy_hit(ID,e,HERE+Vector2.DOWN)
	check(p.hp == 3 and view().riposte_ticks == 0,"Garda przepuszcza cios z tyłu")
	game.tick += 10
	var before: float = p.stamina
	game.receive_enemy_hit(ID,e)
	check(p.hp == 3 and p.stamina < before,"Utrzymanie tarczy kosztuje kondycję")
	p.stamina = 0.5
	game.receive_enemy_hit(ID,e)
	check(p.hp == 1 and not view().get("guarding",false),"Przełamanie obrony przy braku kondycji")
	p = hero("knight")
	e = foe(Vector2.UP)
	p.stamina = Style.defense_cost("knight")
	game.combat.defend(ID,true,0,Vector2.ZERO)
	game.tick += 3
	game.combat.advance(ID,p)
	game.receive_enemy_hit(ID,e)
	check(p.hp == 5 and p.stamina > 0,"Pełne okno parady za ostatnie punkty kondycji")
	game.combat.defend(ID,false,0,Vector2.ZERO)
	e.strike_at = game.tick+15
	charge(p)
	check(e.strike_at == 0 and e.stagger_until > game.tick,"Tarcza przerywa zamach")
	check(not game.combat.stagger(e,12),"Brak łańcucha ogłuszeń")
	check(not game.combat.stagger(foe(Vector2.UP*2,"warden"),12),"Odporność bossa")

func test_melee():
	var p := hero("barbarian")
	var e := foe(Vector2(0,-1.7))
	var side := foe(Vector2(0.7,-0.6))
	var behind := foe(Vector2(0,0.2))
	for i in 2:
		game.attack(ID,0)
		game.tick = p.next
	check(e.hp == 8 and side.hp == 14 and behind.hp == 14,"Cel w osi i brak ciosu w tył")
	check(view().momentum == 2,"Dwa trafienia dają furię")
	charge(p)
	check(e.hp == 1 and side.hp < 14 and view().get("momentum",0) == 0,"Wydanie furii i rozłupanie")
	p = hero("rogue")
	e = foe(Vector2.UP)
	e.facing = PI
	charge(p)
	check(e.hp == 9 and view().combat_note == "flank","Zasadzka od tyłu")
	game.tick = p.next
	game.combat.defend(ID,true,0,Vector2.RIGHT)
	game.receive_enemy_hit(ID,e)
	check(view().riposte_ticks > 0 and p.hp == 5,"Idealny unik")
	game.tick += 6
	e.hp = 1
	charge(p)
	check(e.hp == 0 and view().defense_ticks == 0,"Zabójstwo odnawia unik")

func test_rat_contacts():
	hero("ranger")
	var rat := foe(Vector2.UP*1.52,"rat")
	var reach: float = game.WeaponData.stats("brass_knuckles").reach
	check(game.melee_target(HERE,0,reach,"jab") == rat,"Kastet dosięga pyska szczura")
	check(game.melee_target(HERE,PI,reach,"jab") == null,"Bez trafienia za plecami")
	var eye := Vector3(HERE.x,1.55,HERE.y)
	check(game.projectile_target(eye,eye+Vector3.FORWARD*2) == rat,"Strzał z bliska w szczura")
	rat.pos = HERE+Vector2.UP*5
	check(game.melee_target(HERE,0,reach,"jab") == null,"Za daleko na cios")
	var step := eye+Vector3.FORWARD*4.5
	check(game.projectile_target(step,step+Vector3.FORWARD,null,HERE) == null,"Daleki strzał nad szczurem")
	check(game.projectile_target(eye,Vector3(rat.pos.x,0.7,rat.pos.y)) == rat,"Trafienie w nowy tułów")

func test_shots():
	var p := hero("ranger")
	var first := foe(Vector2.UP*3)
	var second := foe(Vector2.UP*5)
	var third := foe(Vector2.UP*6)
	charge(p)
	flight()
	check(first.hp == 10 and second.hp == 10 and third.hp == 14,"Jedna strzała przeszywa tylko dwa cele")
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var block := BoxShape3D.new()
	block.size = Vector3(3,4,0.35)
	shape.shape = block
	wall.add_child(shape)
	wall.position = Vector3(0,1.5,HERE.y-4)
	game.add_child(wall)
	await physics_frame
	game.tick = p.next
	charge(p)
	flight()
	check(first.hp == 6 and second.hp == 10,"Przeszycie nie przechodzi przez ściany")
	wall.free()
	p = hero("mage")
	var e := foe(Vector2.UP*3)
	var side := foe(Vector2(2,-3))
	p.mana = 0
	game.launch(ID,Vector3.FORWARD)
	flight()
	check(p.mana == 2 and p.stamina == 17 and e.hp < 14,"Iskra pozwala wrócić do rzucania zaklęć")
	game.tick = p.cast
	charge(p,true)
	flight()
	check(side.hp < 14 and p.mana == 1,"Wyładowanie trafia grupę")
	game.tick += 30
	game.combat.defend(ID,true,0,Vector2.ZERO)
	var from := Vector3(HERE.x,1.2,HERE.y-0.8)
	var archer := foe(Vector2.DOWN*3,"orc_archer")
	check(game.enemy_shot_hit({"source":game.enemies.find(archer)},from,from+Vector3.BACK),"Test trafienia pociskiem")
	check(p.hp == 5 and p.mana == 3 and view().momentum == 2,"Parada zależy od toru pocisku, a nie od bieżącej pozycji strzelca")

func test_guardians():
	var p := hero("necromancer")
	var target := foe(Vector2.UP*4)
	game.necromancy.cast(ID)
	p.hp = 2
	game.tick = p.cast
	var next := game.tick+50
	for unit: Dictionary in game.necromancy.units.values():
		unit.ready = next
		unit.hp = 2
	charge(p)
	flight()
	check(p.hp == 3 and game.necromancy.focus[ID] == target,"Żniwa leczą i wskazują cel")
	for unit: Dictionary in game.necromancy.units.values():
		check(unit.ready == next-12,"Szybszy powrót szkieletu do ataku")
	game.combat.defend(ID,true,0,Vector2.ZERO)
	game.receive_enemy_hit(ID,target)
	for unit: Dictionary in game.necromancy.units.values():
		check(unit.hp == 3,"Całun leczy straż")
	game.combat.defend(ID,false,0,Vector2.ZERO)
	game.tick = p.next
	charge(p)
	flight()
	check(p.hp == 3,"Ograniczenie leczenia Żniwami")
	game.leave_world(ID)
	check(not game.combat.states.has(ID),"Sprzątanie stanu po wylogowaniu")

func run():
	root.add_child(game)
	await physics_frame
	test_timing()
	test_guard()
	test_melee()
	test_rat_contacts()
	await test_shots()
	test_guardians()
	for message in errors: printerr(message)
	if errors.is_empty(): print("OK · techniki, kondycja, uniki, parady, kontrataki i ciosy sześciu klas")
	game.queue_free()
	await process_frame
	quit(0 if errors.is_empty() else 1)
