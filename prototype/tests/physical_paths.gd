extends SceneTree

const Enemy := preload("res://trakt_enemy.gd")
const ORIGIN := Vector2(0,-6)
const SECOND := 20
var game
var p: Dictionary
var failures := PackedStringArray()
var rank := 1

func _initialize(): run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append("Ranga %d · %s" % [rank,message])

func equip(keys: Array):
	game.tick += 500
	game.effects.clear_actor(1)
	game.enemies.clear()
	game.shots.clear()
	p.p = ORIGIN
	p.hp = 3
	p.max_hp = 20
	p.mana = 1
	p.max_mana = 20
	p.stamina = 1
	p.melee_weapon = ""
	p.offhand = ""
	p.talents = []
	for key in keys:
		for i in rank: p.talents.append(key)

func foe(x: float, distance := 1.0, kind := "orc") -> Enemy:
	var enemy := Enemy.new(kind,ORIGIN+Vector2(x,-distance),true)
	game.enemies.append(enemy)
	return enemy

func check_rage():
	equip(["bleed","leech","frenzy","rage","reap","blood_spray","hot_blood","rend","carnage","quake"])
	var victim := foe(0)
	var other := foe(2)
	var far := foe(2.6)
	victim.hp = 5
	victim.wound(victim.bleeds,1,game.tick,1)
	p.combo = 2
	p.skill_ready = game.tick+140
	var hits: int = p.hits
	game.effects.physical_hit(1,victim,2,"")
	check(victim.hp == 0 and p.combo == 0 and p.hits == hits+1,"Trzeci cios i Rozdarcie, bez kolejnej serii od fali")
	check(p.hp == 5+rank and p.leech_ready == game.tick+(5-rank)*SECOND,"Żniwa i Wampiryzm")
	check(p.stamina == 3+4*rank and p.skill_ready == game.tick+140-rank*SECOND,"Szał, Trzeci cios i Gorąca krew")
	var wave := ceili((4+rank)*0.25*rank)+1+rank
	check(other.hp == 14-wave and other.bleeds.get(1,{}).get("left",0) == rank+1,"Rzeź, Wstrząs i Rozbryzg krwi")
	check(far.hp == 14 and far.bleeds.is_empty(),"Wstrząs kończy się na 2,5 m")

func check_breaker():
	equip(["interrupt","shockwave","skull_crack","crusher","war_cry","dodge","counter","breath"])
	var victim := foe(0)
	var outer := foe(2+rank*0.5)
	var beyond := foe(2.1+rank*0.5)
	var boss := foe(-1,1,"warden")
	victim.strike_at = game.tick+5
	game.effects.physical_hit(1,victim,2,"")
	check(victim.hp == 12-rank and victim.strike_at == 0 and victim.pinned_until == game.tick+SECOND*rank,
		"Pęknięcie czaszki i Miażdżenie działają po przerwaniu")
	check(p.interrupt_ready == game.tick+SECOND*(7-rank) and outer.hp == victim.hp and beyond.hp == 14,
		"Zasięg Fali i czas odnowienia Przełamania")
	game.tick += 1
	game.receive_enemy_hit(1,victim)
	check(p.dodge_ready == game.tick+SECOND*(14-2*rank) and victim.hp == 11-2*rank,"Unik i Odwet")
	check(p.stamina == 4+2*rank and p.mana == 2+rank,"Drugi oddech")
	check(victim.pinned_until == game.tick+SECOND*rank and boss.pinned_until == 0,"Okrzyk bojowy pomija bossa")

func check_shield():
	equip(["block","aegis","shield_bash","sunburst","rally","mirror_shield"])
	p.offhand = "buckler"
	var archer := foe(0,4,"orc_archer")
	var close := foe(1)
	game.receive_enemy_hit(1,archer)
	check(p.block_ready == game.tick+SECOND*(9-rank) and p.aegis_until == game.tick+30+10*rank,"Parowanie i Bastion")
	check(archer.hp == 6-2*rank and archer.next_attack == game.tick+SECOND*(1+rank),"Lustrzana tarcza i Uderzenie tarczą")
	check(p.hp == 3+rank and close.hp == 14-rank,"Leczenie i Rozbłysk")
	game.receive_enemy_hit(1,close)
	check(close.hp == 14-rank and p.hp == 3+rank,"Bastion nie powtarza efektów parowania")

func check_oath():
	equip(["dodge","veil","mercy","zeal","vigil","consecrate"])
	var victim := foe(0)
	game.receive_enemy_hit(1,victim)
	check(p.hp == 3+rank and victim.hp == 13-2*rank and p.veil_until == game.tick+30+10*rank,
		"Łaska i Poświęcenie włączają się razem z Zasłoną")
	var ready: int = p.dodge_ready
	game.effects.physical_hit(1,victim,victim.hp,"")
	check(p.stamina == 1+rank and p.dodge_ready == ready-SECOND*rank,"Gorliwość i Czuwanie")

func check_volley():
	equip(["volley","barrage","barbs","snare","longshot","ricochet","pin","frenzy"])
	var victim := foe(0,7)
	var side := foe(1.5,7)
	p.barrage_count = 2
	var shot: Dictionary = game.add_shot(1,Vector3.FORWARD,4,"arrow",18,"hunting_bow")
	game.effects.launch_weapon(shot,p)
	check(game.shots.size() == 3 and p.stamina == 2*rank-1,"Deszcz strzał odnawia kondycję raz na trzy strzały")
	game.effects.arrow_impact(game.shots.values()[1],side)
	check(p.combo == 0 and side.hp == 13-rank and side.bleeds.get(1,{}).get("left",0) == rank+1,
		"Boczna strzała nakłada krwawienie bez naliczania serii")
	check(side.pinned_until == game.tick+SECOND*rank and side.pin_ready == game.tick+5*SECOND,"Sidła")
	game.effects.arrow_impact(shot,victim)
	check(victim.hp == 10-rank and victim.pinned_until == game.tick+30+10*rank,"Daleki strzał i Przygwożdżenie")
	check(side.hp == 13-rank-ceili((4+rank)*(1+rank)*0.25),"Odbicie zachowuje premię za dystans")

func check_hunt():
	equip(["bleed","hunt","hamstring","trail_mana","net","pack_hunt","split_arrow"])
	var victim := foe(0,4)
	var other := foe(2,4)
	var outer := foe(-1.5-rank,4)
	var beyond := foe(-1.6-rank,4)
	var shot := {"owner":1,"weapon":"hunting_bow","damage":2}
	game.effects.arrow_impact(shot,victim)
	check(victim.bleeds.get(1,{}).get("left",0) == 2+rank and victim.chill_until == 0,
		"Pierwsza strzała otwiera ranę, druga wyzwala premie")
	game.effects.arrow_impact(shot,victim)
	check(victim.chill_until == game.tick+SECOND*rank and p.stamina == 3+rank,"Podcięcie ścięgien i Pościg")
	victim.hp = 1
	other.wound(other.bleeds,1,game.tick,2)
	game.effects.arrow_impact(shot,victim)
	check(p.mana == 1+rank and other.pinned_until == game.tick+SECOND*rank,"Ożywczy trop i Sieć łowcy")
	check(other.hp == 13-2*rank and outer.hp == 13 and outer.pinned_until == (game.tick+SECOND if rank == 1 else 0) and beyond.hp == 14,
		"Odłamki i Łowy stada zachowują własne zasięgi")

func check_venom():
	equip(["toxic_cut","venom_feed","rupture","venom_cloud"])
	var victim := foe(0)
	var other := foe(2)
	game.effects.physical_hit(1,victim,1,"","scout_dagger")
	check(victim.hp == 13 and victim.bleeds.get(1,{}).get("left",0) == rank+1 and victim.poisons.get(1,{}).get("left",0) == rank+1,
		"Jadowita rana nakłada dwie rany, ale nie wyzwala od razu Pęknięcia")
	game.effects.physical_hit(1,victim,1,"","hooked_dagger")
	check(victim.hp == 11-rank,"Pęknięcie rany na kolejny cios")
	game.effects.physical_hit(1,victim,victim.hp,"","scout_dagger")
	check(p.hp == 3+rank and other.poisons.get(1,{}).get("left",0) == rank+1,"Smak jadu i Trująca chmura")
	equip(["ambush","venom"])
	victim = foe(0,1,"zombie")
	victim.hp = 11-rank
	game.effects.physical_hit(1,victim,2,"","scout_dagger")
	check(victim.hp == 7-rank and victim.poisons.get(1,{}).get("left",0) == rank+3,
		"Próg Zasadzki i czas Zatrucia")

func check_shadows():
	equip(["dodge","veil","flicker","smoke","poison_reply","backstep","shadow_blades"])
	var victim := foe(0)
	var other := foe(2)
	game.receive_enemy_hit(1,victim)
	check(victim.chill_until == game.tick+SECOND*rank and p.flicker_until == game.tick+SECOND*(3+rank*2),
		"Zasłona dymna i Krok cienia")
	check(victim.poisons.get(1,{}).get("left",0) == rank+1 and other.poisons.get(1,{}).get("left",0) == 2 and other.hp == 14-2*rank,
		"Ostrza cienia nie skracają trucizny z riposty")
	var ready: int = p.dodge_ready
	game.effects.physical_hit(1,victim,victim.hp,"","scout_dagger")
	check(p.dodge_ready == ready-SECOND*rank and p.flicker_until == 0,"Odskok skraca czas oczekiwania na Unik")

func check_execute():
	equip(["execute","cleave"])
	var victim := foe(0,1,"zombie")
	var other := foe(2)
	game.effects.physical_hit(1,victim,4,"")
	check(other.hp == 13-rank,"Obrażenia Szerokiego ciosu")
	victim.expedition_tier = 3
	var threshold := floori(victim.max_health()*(20+5*rank)*0.01)
	victim.hp = threshold+2
	game.effects.physical_hit(1,victim,1,"")
	check(victim.hp == threshold+1,"Egzekucja nie działa powyżej progu")
	game.effects.physical_hit(1,victim,1,"")
	check(victim.hp == 0 and p.stamina == 6,"Egzekucja na progu")

func check_barrier():
	equip(["quake","blood_spray"])
	var victim := foe(0)
	var secondary := foe(0.5)
	var distant := foe(2.8)
	var behind := foe(-2)
	secondary.hp = 1
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(0.25,4,1)
	wall.add_child(shape)
	wall.position = Vector3(-1,1.5,victim.pos.y)
	game.add_child(wall)
	await physics_frame
	game.effects.physical_hit(1,victim,victim.hp,"")
	check(secondary.hp == 0 and distant.hp == 14 and distant.bleeds.is_empty(),"Wtórne zabicie nie powoduje kolejnej fali")
	check(behind.hp == 14 and behind.bleeds.is_empty(),"Wstrząs i Rozbryzg krwi nie przechodzą przez ściany")
	wall.free()

func run():
	game = load("res://crypt.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.show_numbers = false
	await physics_frame
	var save := OS.get_temp_dir().path_join("fizyczne-%s.cfg" % Crypto.new().generate_random_bytes(8).hex_encode())
	game.save_path = save
	game.add_player(1,{"id":"test","name":"Próba","model":18})
	p = game.players[1]
	for i in range(1,4):
		rank = i
		check_rage()
		check_breaker()
		check_shield()
		check_oath()
		check_volley()
		check_hunt()
		check_venom()
		check_shadows()
		check_execute()
	await check_barrier()
	game.leave_world(1)
	game.free()
	DirAccess.remove_absolute(save)
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Trzy rangi talentów broni, tarczy, łuku i uników")
	quit(0 if failures.is_empty() else 1)
