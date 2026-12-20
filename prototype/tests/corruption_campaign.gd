extends SceneTree
## Exercise the same entry, damage, station and save paths as the host.
## Players move directly to the markers. Terrain reachability has separate tests.

const Chapter := preload("res://corruption.gd")
const Cellar := preload("res://mill_layout.gd")
const Sites := preload("res://corruption_sites.gd")
const Enemy := preload("res://trakt_enemy.gd")
const Bag := preload("res://backpack.gd")
const HERO := {"id":"pierwsza","name":"Bruna","model":0}
const OTHER := {"id":"druga","name":"Mira","model":1}

var game
var chapter: Chapter
var p: Dictionary
var peer: Dictionary
var failures := PackedStringArray()

func _initialize():
	run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func enter(id: int, hero: Dictionary) -> Dictionary:
	game.add_player(id,hero)
	chapter.enter(id)
	return game.players[id]

func checkpoint(step: int, count := 0, seals := -1):
	var wanted := {"trakt_step":step,"count":count,"seals":7 if step >= 24 else maxi(0,seals)}
	var disk := ConfigFile.new()
	check(Chapter.state(p) == wanted,"Stan postaci %s zamiast %s" % [Chapter.state(p),wanted])
	check(disk.load(game.save_path) == OK and disk.get_value(HERO.id,"zepsucie",{}) == wanted,
		"Brak trwałego zapisu etapu %d przed wylogowaniem." % step)
	check(Chapter.companion(p) == (step >= 30),"Dostęp do Kostka na etapie %d." % step)

func rejoin(step: int, count := 0, seals := -1):
	game.leave_world(1)
	check(not chapter.waves.has(1) and game.enemies.all(func(e): return e.story_owner != 1),
		"Po wylogowaniu zostali przeciwnicy osobistej sceny.")
	game.lives.clear()
	check(game.lives.load(game.save_path) == OK,"Odczyt zapisu po rozłączeniu.")
	p = enter(1,HERO)
	checkpoint(step,count,seals)

func cannot_save(code: int, seal := 0):
	var before := p.duplicate(true)
	var path: String = game.save_path
	game.save_path = path.path_join("unavailable.cfg")
	var accepted := chapter.confirm(1,code,seal)
	game.save_path = path
	check(not accepted and game.players[1] == before and Chapter.saved(game.lives,HERO.id) == Chapter.state(before),
		"Nieudany zapis powinien cofnąć akcję, nagrodę i pamięć serwera przy %d." % code)

func action(step: int, next: int, at: Vector2):
	var label := "Etap %d. " % step
	if step not in [20,30]:
		p.p = Vector2(26,18)
		check(not chapter.confirm(1,step),label+"Interakcja z daleka.")
	p.p = at
	var health: int = p.hp
	p.hp = 0
	check(not chapter.confirm(1,step),label+"Martwa postać zatwierdziła etap.")
	p.hp = health
	check(chapter.interaction(p) == step and not chapter.confirm(1,next),label+"Pominięcie bieżącej czynności.")
	if step in [4,24,74]: cannot_save(step)
	var xp: int = p.xp
	var gold: int = p.gold
	var reward: Array = Chapter.Rewards.REWARDS.get(step,[0,0])
	check(chapter.confirm(1,step),label+"Brak zatwierdzenia na miejscu.")
	check(not chapter.confirm(1,step),label+"Podwójne zatwierdzenie.")
	check(p.gold == gold+reward[0] and p.xp == xp+reward[1],label+"Błędna zapłata lub PD.")
	checkpoint(next)

func locked_mine():
	p.p = game.town.point("Strazniczka")
	game.apply_item(1,"cave/accept/0")
	check(p.expedition.state == "idle","Przed odpoczynkiem Warta nie powinna wydawać zlecenia.")
	p.p = game.cave.point("Wejscie")
	game.tick += 20
	game.activate_station(1)
	check(p.p == game.cave.point("Wejscie"),"Wejście do wyrobiska przed zakończeniem aktu.")

func kill(foe: Enemy):
	p.p = foe.pos + Vector2.DOWN
	game.deal_damage(1,foe,foe.hp*4)
	var state := Chapter.state(p)
	game.deal_damage(1,foe,100)
	check(foe.hp == 0 and state == Chapter.state(p),"Powtórne trafienie pokonanego przeciwnika.")

func encounter(marker: Node) -> Enemy:
	var pos: Vector3 = marker.global_position
	return Enemy.new(marker.species,Vector2(pos.x,pos.z))

func check_patrol(kind: String, home: Vector2, outside: Vector2):
	var stray := Enemy.new(kind,outside)
	var target := Enemy.new(kind,home)
	stray.pos = home
	target.pos = outside
	game.enemies.append(stray)
	game.enemies.append(target)
	var common: Array = game.enemy_snapshot()
	var seen := chapter.for_viewer(1,common)
	check(not common.back().has("story_step") and not seen[-2].has("story_step"),"Tylko cel bohatera otrzymuje znacznik.")
	check(seen.back().get("story_step") == p.trakt_step and chapter.goal(p,seen) == outside,"Mapa śledzi zaliczany patrol poza rejonem.")
	game.enemies.erase(stray)
	game.enemies.erase(target)

func supplies_and_mill():
	var merchant: Vector2 = game.town.point("Kupiec")
	p.p = merchant
	game.apply_item(1,"quest/accept/Kupiec")
	check(p.quests.is_empty() and not Chapter.companion(p),"Stare zlecenia nie uruchamiają się w Zepsuciu.")
	locked_mine()
	action(0,1,merchant)
	action(1,2,Sites.SITES[1])
	action(2,3,Sites.SITES[2])
	action(3,4,Sites.SITES[3])
	action(4,10,merchant)
	rejoin(10)
	var ruta: Vector2 = game.town.point("Zielarka")
	action(10,11,ruta)
	check_patrol("rat",Cellar.HATCH,Vector2(-1,-12))
	check(chapter.goal(p,[]) == encounter(game.get_node("PopielnyTrakt/PunktyStartowe/Potwory/SzczurPrzyMlynie")).home,"Bez aktywnych szczurów trop wraca na skraj młyna.")
	kill(Enemy.new("rat",Vector2.ZERO))
	kill(Enemy.new("rat",Cellar.HATCH,true))
	kill(Enemy.new("skeleton",Cellar.HATCH))
	var from_mine := Enemy.new("rat",Cellar.HATCH)
	from_mine.cave_id = "GornikZyly"
	chapter.defeated(1,from_mine)
	checkpoint(11)
	var spawns := game.get_node("PopielnyTrakt/PunktyStartowe/Potwory") as Node
	var count := 0
	for marker in spawns.get_children():
		if marker.species != "rat": continue
		var rat := encounter(marker)
		if count == 0:
			peer.p = rat.pos
			game.deal_damage(2,rat,1)
		kill(rat)
		count += 1
		if count == 5: break
		checkpoint(11,count)
		if count == 3: rejoin(11,3)
	checkpoint(12)
	check(peer.trakt_step == 11 and peer.count == 1,"Wspólny szczur zaliczony tylko uczestnikom.")
	action(12,13,Sites.SITES[12])
	p.p = Cellar.HATCH
	check(not chapter.confirm(1,Chapter.ENTER) and not chapter.confirm(1,Chapter.OPEN),"Głos pod kratą nie otwiera piwnicy.")
	action(13,14,Cellar.HATCH)
	action(14,20,ruta)

func check_spawn(at: Vector2):
	var shape := CapsuleShape3D.new()
	shape.radius = 0.35
	shape.height = 1.8
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform.origin = Vector3(at.x,0.96,at.y)
	var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
	check(space.intersect_shape(query).is_empty(),"Nieprzyjaciel wewnątrz przeszkody przy %s." % at)
	check(not game.Town.safe(at),"Przeciwnik stoi w strefie chronionej przy %s." % at)

func wave(step: int, size: int) -> Array:
	chapter.tick_wave(1)
	var shared: Array = game.enemy_snapshot()
	var own := chapter.for_viewer(1,shared)
	check(chapter.for_viewer(2,shared) == shared and own.size() == shared.size()+size,
		"Widoczność fali %d tylko dla właściciela." % step)
	check(shared.all(func(row): return not row.has("story_step")),"Osobisty przeciwnik we wspólnej migawce.")
	var group: Dictionary = chapter.waves.get(1,{})
	check(group.get("step") == step and group.get("actors",[]).size() == size,
		"Skład grupy na etapie %d." % step)
	check(not chapter.confirm(1,step),"Walki nie można zatwierdzić jak rozmowy.")
	for foe: Enemy in group.get("actors",[]): check_spawn(foe.pos)
	return group.get("actors",[])

func isolated(foe: Enemy):
	p.p = foe.pos + Vector2.DOWN
	peer.p = p.p
	var health: int = foe.hp
	game.deal_damage(2,foe,100)
	check(foe.hp == health,"Obcy gracz zranił osobistego przeciwnika.")
	check(game.melee_target(p.p,0,1.3,"",1) == foe and not game.melee_target(p.p,0,1.3,"",2),
		"Dobór celu broni białej dla obu postaci.")
	var shot := Vector3(p.p.x,1.3,p.p.y)
	var tip := shot + Vector3.FORWARD*1.3
	check(game.projectile_target(shot,tip,null,p.p,1) == foe and not game.projectile_target(shot,tip,null,p.p,2),
		"Dobór celu pocisku dla obu postaci.")
	check(foe in game.skills.around(p.p,2,1) and foe not in game.skills.around(p.p,2,2),
		"Umiejętności obszarowe dotyczą właściwej fali.")
	check(game.skills.aim(p.p,0,0,2,1) == foe and not game.skills.aim(p.p,0,0,2,2),
		"Umiejętności celowane dotyczą właściwej fali.")
	game.advance_enemy(foe)
	check(foe.target == 1 and foe.strike_at > game.tick,"Wróg nie rozpoczął zamachu na właściwą postać.")
	var own_hp: int = p.hp
	var peer_hp: int = peer.hp
	game.tick = foe.strike_at
	game.advance_enemy(foe)
	check(peer.hp == peer_hp and p.hp < own_hp,"Cios dosięgnął niewłaściwego gracza.")

func return_to_cellar():
	p.p = Cellar.HATCH
	game.tick += 20
	check(chapter.confirm(1,Chapter.ENTER) and Cellar.inside(p.p),"Powrót do piwnicy.")
	check(not chapter.confirm(1,Chapter.ENTER),"Powtórne wejście bez wyjścia.")
	p.p = Cellar.EXIT
	check(not chapter.confirm(1,Chapter.EXIT),"Brak czasu ochronnego po przejściu.")

func seal(index: int, mask: int):
	p.p = Cellar.SEALS[index]
	var bit := 1 << index
	check(not chapter.confirm(1,23,7) and not chapter.confirm(1,23,0),"Nieprawidłowa pieczęć.")
	if index == 0: cannot_save(23,bit)
	check(chapter.confirm(1,23,bit) and not chapter.confirm(1,23,bit),"Jednokrotne zerwanie pieczęci %d." % bit)
	checkpoint(24 if mask == 7 else 23,0,mask)

func fill_bag() -> Dictionary:
	var old: Dictionary = p.bag.duplicate()
	for i in Bag.SIZE: p.bag[Bag.bag_key(i)] = "helm"
	return old

func mill_cellar():
	p.p = Cellar.HATCH
	check(not chapter.confirm(1,20),"Dialog z piwnicy nie może się odbyć na powierzchni.")
	check(chapter.confirm(1,Chapter.OPEN) and Cellar.inside(p.p),"Wejście z hakiem od Ruty.")
	check(not chapter.confirm(1,Chapter.OPEN) and p.trakt_step == 20,"Podwójne otwarcie klapy ominęło scenę.")
	action(20,21,p.p)
	var skeletons := wave(21,2)
	kill(skeletons[0])
	checkpoint(21,1)
	rejoin(21,1)
	check(chapter.goal(p,[]) == Cellar.HATCH and not chapter.waves.has(1),"Po powrocie z osady cel prowadzi do kraty.")
	return_to_cellar()
	kill(wave(21,1)[0])
	checkpoint(22)
	var guardian: Enemy = wave(22,1)[0]
	isolated(guardian)
	var path: String = game.save_path
	game.save_path = path.path_join("unavailable.cfg")
	game.deal_damage(1,guardian,guardian.hp)
	game.save_path = path
	check(guardian.hp == guardian.max_health(),"Po błędzie zapisu musi zostać dostępny Strażnik.")
	checkpoint(22)
	kill(guardian)
	chapter.tick_wave(1)
	checkpoint(23)
	p.p = Cellar.SEALS[2]
	check(not chapter.confirm(1,23,4),"Pieczęć postumentu przed bocznymi.")
	seal(1,2)
	rejoin(23,0,2)
	return_to_cellar()
	seal(0,3)
	p.p = Cellar.EXIT
	game.tick += 20
	check(chapter.confirm(1,Chapter.EXIT) and not Cellar.inside(p.p),"Wyjście po dwóch pieczęciach.")
	return_to_cellar()
	check(chapter.goal(p,[]) == Cellar.SEALS[2],"Po powrocie pozostaje tylko postument.")
	seal(2,7)
	rejoin(24)
	return_to_cellar()
	var bag := fill_bag()
	var owned: Array = p.owned.duplicate()
	action(24,30,Cellar.ALTAR)
	check(p.owned == owned and Bag.first_free(p.bag).is_empty(),"Kostek nie zajmuje miejsca w pełnym plecaku.")
	p.bag = bag
	check(not chapter.confirm(1,30),"Przy postumencie jeszcze nie pokazujemy kwitu.")
	p.p = Cellar.EXIT
	check(chapter.interaction(p) == 30,"Przy schodach rozmowa o kwicie ma pierwszeństwo przed wyjściem.")
	rejoin(30)
	check(Chapter.can_read_receipt(p),"Pomijana rozmowa o kwicie wraca po rozłączeniu.")
	action(30,31,p.p)

func investigation():
	var merchant: Vector2 = game.town.point("Kupiec")
	var watch: Vector2 = game.town.point("Strazniczka")
	action(31,32,merchant)
	action(32,33,Sites.SITES[32])
	action(33,34,Sites.SITES[33])
	action(34,40,merchant)
	action(40,41,merchant)
	p.p = merchant
	check(chapter.goal(p,[]) == Sites.HERBS[0] and not chapter.confirm(1,41),"Srebrnik trzeba zebrać w sadzie.")
	p.p = Sites.HERBS[1]
	check(chapter.goal(p,[]) == Sites.HERBS[1],"Najbliższa z dwóch kęp przed zbiorem.")
	cannot_save(41)
	check(chapter.confirm(1,41) and not chapter.confirm(1,41),"Nie wolno zerwać dwa razy tej samej gałązki.")
	checkpoint(41,2)
	check(chapter.goal(p,[]) == Sites.HERBS[0],"Po pierwszym zbiorze szlak prowadzi do pozostałej kępy.")
	rejoin(41,2)
	p.p = Sites.HERBS[1]
	check(not chapter.confirm(1,41),"Ponowne wejście nie odtwarza zebranej rośliny.")
	action(41,42,Sites.HERBS[0])
	action(42,43,game.town.point("Zielarka"))
	action(43,44,watch)
	action(44,45,Sites.SITES[44])
	action(45,50,game.hearth_site)
	var crossing_z: float = Sites.SITES[52].y
	check_patrol("skeleton",Vector2(-2,crossing_z),Vector2(1,crossing_z))
	kill(Enemy.new("skeleton",Vector2(-1,-30)))
	kill(Enemy.new("zombie",Chapter.HUNT[50]))
	checkpoint(50)
	var sentry := encounter(game.get_node("PopielnyTrakt/PunktyStartowe/Potwory/SzkieletNaCmentarzu"))
	check(chapter.goal(p,[]) == sentry.home,"Bez aktywnych wartowników trop wraca na cmentarz.")
	kill(sentry)
	checkpoint(51)
	action(51,52,Sites.SITES[51])
	check(chapter.goal(p,[]) == Sites.SITES[52] and not chapter.confirm(1,52),"Szuflada nie zastępuje stołu medyka w lazarecie.")
	rejoin(52)
	action(52,53,Sites.SITES[52])
	action(53,60,watch)

func siege():
	var watch: Vector2 = game.town.point("Strazniczka")
	for attempt in 3:
		action(60,61,watch)
		action(61,62,Sites.SITES[61])
		var soldiers := wave(62,2)
		check(chapter.for_viewer(1,[]).all(func(row): return row.role != "Chorąży"),"Chorąży nie może wejść z pierwszą falą.")
		isolated(soldiers[0])
		kill(soldiers[0])
		checkpoint(62,1)
		if attempt == 0:
			peer.p = game.town.point("Zielarka")
			peer.hp = 1
			game.activate_station(2)
			check(peer.hp == peer.max_hp,"W czasie cudzego oblężenia druga postać może się leczyć.")
			p.hp = 1
			game.receive_enemy_hit(1,soldiers[1])
			checkpoint(60)
			chapter.tick_wave(1)
			check(p.hp == 0 and not chapter.waves.has(1),"Po śmierci obrona czeka na ponowne zgłoszenie.")
			game.new_life(1)
			continue
		kill(soldiers[1])
		checkpoint(62,2)
		var escort := wave(62,3)
		check(chapter.for_viewer(1,[]).back().role == "Chorąży","Ostatni żołnierz niesie chorągiew.")
		check(not chapter.confirm(1,63) and soldiers[0] not in game.enemies,"Pierwsza fala ustępuje drugiej, a sztandar pozostaje niedostępny.")
		kill(escort[0])
		checkpoint(62,3)
		if attempt == 1:
			game.leave_world(1)
			game.lives.clear()
			check(game.lives.load(game.save_path) == OK,"Odczyt przerwanej obrony.")
			p = enter(1,HERO)
			check(p.trakt_step == 60 and p.count == 0 and not chapter.waves.has(1),"Po rozłączeniu obrona czeka na gracza.")
		else:
			kill(escort[2])
			checkpoint(62,4)
			kill(escort[1])
	chapter.tick_wave(1)
	checkpoint(63)
	check(peer.trakt_step == 11 and peer.count == 1 and not Chapter.companion(peer),"Oblężenie nie zmienia historii drugiej postaci.")
	action(63,64,Sites.SITES[63])
	action(64,70,watch)

func final_battle():
	action(70,71,Sites.SITES[70])
	var guards := wave(71,2)
	for soldier: Enemy in guards:
		check(soldier.home.distance_to(Sites.SITES[70]) < 7.0,"Straż królewska czeka za wrotami.")
	var guard: Enemy = guards[0]
	game.tick += 80 - game.tick % 80
	p.p = guard.pos + Vector2.DOWN
	game.deal_damage(1,guard,3)
	check(guard.hp == guard.max_health()-1,"Przednia osłona straży.")
	p.p = guard.pos + Vector2.UP
	game.deal_damage(1,guard,3)
	check(guard.hp == guard.max_health()-4,"Cios z tyłu omija osłonę.")
	kill(guard)
	checkpoint(71,1)
	rejoin(71,1)
	kill(wave(71,1)[0])
	checkpoint(72)
	var king: Enemy = wave(72,1)[0]
	check(king.home.distance_to(Sites.SITES[73]) <= 1.0,"Król walczy przy miejscu upadku korony.")
	p.p = king.pos + Vector2.DOWN*3
	game.tick += 100
	chapter.tick_wave(1)
	check(king.snapshot(game.tick).get("channel",false),"Król sygnalizuje rozkaz wskrzeszenia.")
	p.p = king.pos + Vector2.DOWN*1.6
	game.attack(1,0)
	check(king.channel_until == 0 and king.stagger_until > game.tick,"Przerwanie wskrzeszenia ciosem.")
	game.tick += 40
	wave(72,1)
	game.tick += 115
	chapter.tick_wave(1)
	game.tick += 40
	var servant: Enemy = wave(72,2)[1]
	check(servant.raised and servant.story_owner == 1,"Wskrzeszony sługa należy do walki gracza.")
	kill(servant)
	checkpoint(72)
	kill(king)
	chapter.tick_wave(1)
	checkpoint(73)
	rejoin(73)
	check(not chapter.waves.has(1),"Po pokonaniu króla nie trzeba walczyć ponownie.")
	action(73,74,Sites.SITES[73])
	rejoin(74)

func feast():
	var watch: Vector2 = game.town.point("Strazniczka")
	p.p = watch
	var bag := fill_bag()
	var before := p.duplicate(true)
	check(not chapter.confirm(1,74) and p == before,"Pełny plecak zachowuje całą nagrodę u Warty.")
	p.bag = bag
	action(74,75,watch)
	locked_mine()
	action(75,76,game.hearth_site)
	rejoin(76)
	locked_mine()
	action(76,80,game.hearth_site)
	rejoin(80)
	check(p.owned.count("bellheart") == 1 and p.bag.values().count("bellheart") == 1,"Jedna relikwia w plecaku.")
	p.p = watch
	check(not chapter.confirm(1,74) and not chapter.confirm(1,80),"Akt nie wypłaca nagrody drugi raz.")
	game.apply_item(1,"cave/accept/0")
	check(p.expedition.state == "active","Po odpoczynku można wziąć zlecenie na wyrobisko.")
	p.p = game.cave.point("Wejscie")
	game.activate_station(1)
	check(game.cave.inside(p.p),"Przejście do wyrobiska po zakończeniu aktu.")
	check(not game.public_players()[1].has("trakt_step"),"Stan fabuły nie może ujawniać się innym bohaterom.")
	game.leave_world(1)
	game.leave_world(2)
	p = enter(1,OTHER)
	check(p.trakt_step == 11 and p.count == 1 and not Chapter.companion(p) and p.chapel == 0,
		"Zmiana bohatera w tej samej sesji nie przenosi towarzysza ani finału.")
	game.leave_world(1)

func simultaneous_waves():
	for id in [1,2]:
		var entry := {"id":"fale%d" % id,"name":"Wartownik","model":0}
		game.lives.set_value(entry.id,"zepsucie",{"trakt_step":21})
		var hero := enter(id,entry)
		hero.p = Cellar.HATCH
		check(chapter.confirm(id,Chapter.ENTER),"Obie postacie muszą móc jednocześnie wznowić walkę.")
	var first: Enemy = chapter.waves[1].actors[0]
	var second: Enemy = chapter.waves[2].actors[0]
	check(first != second and first.pos == second.pos,"Niezależne szkielety w tym samym miejscu.")
	for id in [1,2]:
		game.players[id].p = first.pos + Vector2.DOWN
	game.attack(2,0)
	check(first.hp == first.max_health() and second.hp < second.max_health(),"Cios wybiera przeciwnika właściwej postaci.")
	game.deal_damage(2,second,second.hp)
	check(game.players[1].count == 0 and game.players[2].count == 1,"Własne liczniki po zabiciu szkieletu.")
	game.leave_world(2)
	check(chapter.for_viewer(1,game.enemy_snapshot()).size() == 2 and first in game.enemies and second not in game.enemies,
		"Wylogowanie jednej postaci nie usuwa drugiej fali.")
	game.leave_world(1)

func old_saves():
	for version in [1,2]:
		var entry := {"id":"dawny%d" % version,"name":"Tomir","model":0}
		var expected := {"Kupiec":4,"Zielarka":5,"Strazniczka":5}
		if version == 2: game.lives.set_value(entry.id,"quest_schema",2)
		game.lives.set_value(entry.id,"quests",{"Kupiec":2,"Zielarka":2,"Strazniczka":3} if version == 1 else expected)
		game.lives.set_value(entry.id,"xp",75)
		game.lives.set_value(entry.id,"gold",38)
		game.lives.set_value(entry.id,"owned",["bellheart"])
		game.lives.set_value(entry.id,"chapel",2)
		game.lives.set_value(entry.id,"expedition",{"state":"active","clears":2,"run":"stara","slain":["GornikZyly"]})
		for attempt in 2:
			p = enter(1,entry)
			check(p.quests == expected and p.trakt_step == 0 and not Chapter.companion(p),"Stare zadania nie zastępują spotkania z Kostkiem.")
			check(p.gold == 38 and p.xp == 75 and p.owned == ["bellheart"] and p.bag.values().has("bellheart"),"Historia nie zmienia starego wyposażenia i zasobów.")
			check(p.expedition.state == "active" and p.expedition.clears == 2 and p.expedition.slain == ["GornikZyly"],"Postęp poprzedniej wyprawy.")
			game.leave_world(1)
			game.lives.clear()
			check(game.lives.load(game.save_path) == OK,"Odczyt zapisu po migracji.")
	game.training_server = true
	var practice := {"id":"trening","name":"Próba","model":0}
	p = enter(1,practice)
	check(Chapter.companion(p) and chapter.interaction(p) == Chapter.NONE and not Chapter.can_read_receipt(p),"Trening bez automatycznych rozmów fabularnych.")
	game.leave_world(1)
	check(not game.lives.has_section_key(practice.id,"zepsucie"),"Trening nie zapisuje odblokowania Kostka.")

func run():
	game = load("res://crypt.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await physics_frame
	game.save_path = OS.get_temp_dir().path_join("zepsucie-%s.cfg" % Crypto.new().generate_random_bytes(8).hex_encode())
	chapter = game.chapter
	p = enter(1,HERO)
	game.lives.set_value(OTHER.id,"zepsucie",{"trakt_step":11})
	peer = enter(2,OTHER)
	supplies_and_mill()
	mill_cellar()
	investigation()
	siege()
	final_battle()
	feast()
	simultaneous_waves()
	old_saves()
	DirAccess.remove_absolute(game.save_path)
	game.queue_free()
	await create_timer(0.25).timeout
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Zepsucie Z01–Z08, dwie postacie, walka, zapis, nagrody i wyrobisko")
	quit(0 if failures.is_empty() else 1)
