extends SceneTree

const ZombieFoe := preload("res://zombie_visual.gd")
const Enemy := preload("res://trakt_enemy.gd")
const Expedition := preload("res://expedition.gd")
const Economy := preload("res://economy.gd")
const Gear := preload("res://gear.gd")
const Bag := preload("res://backpack.gd")
const Classes := preload("res://hero_classes.gd")
const Guide := preload("res://quest_guide.gd")
const L := preload("res://language.gd")
var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func _initialize(): call_deferred("run")

func check_legendaries():
	for profession in Classes.IDS:
		var actor := {"class_id":profession,"model":19,"owned":[],"vault":[]}
		var contract := Expedition.restore({"state":"active","clears":2})
		check("legendarna broń" in Expedition.terms(contract),"Zlecenie zapowiada legendarną broń.")
		Expedition.finish(contract,actor)
		var item: String = Gear.SIGNATURES[profession]
		check(contract.prize == item and Gear.tier(item) == Gear.Rarity.LEGENDARY,"Pierwsza broń pasuje do klasy · "+profession)
		check(Gear.WeaponData.scaling(item) == Classes.stat(actor),"Skalowanie broni pasuje do klasy · "+profession)
		actor.vault.append(item)
		for i in range(1,Classes.IDS.size()):
			contract = Expedition.restore({"state":"active","clears":2+i*2})
			Expedition.finish(contract,actor)
			check(contract.prize in Gear.SIGNATURES.values() and contract.prize not in actor.owned and contract.prize not in actor.vault,
				"Nagroda pomija plecak i schowek · "+profession)
			actor.owned.append(contract.prize)
		contract = Expedition.restore({"state":"active","clears":14})
		Expedition.finish(contract,actor)
		check(Gear.tier(contract.prize) == Gear.Rarity.EPIC and Gear.rune_count(contract.prize) == 2,
			"Pełna kolekcja daje łup z dwoma rytami · "+profession)
	var pending := Expedition.restore({"state":"ready","clears":2,"prize":"helm~edge~herb"})
	Expedition.finish(pending,{})
	check(pending.prize == "helm~edge~herb" and "dwoma rytami" in Expedition.terms(pending),"Starsza oczekująca nagroda pozostaje bez zmian.")
	L.apply("en")
	var ready := Guide.mine_entry(Expedition.restore({"state":"ready","clears":2,"prize":Gear.SIGNATURES.mage}),0,2)
	check("legendary weapon" in ready.reward and ready.reward.count(Gear.title(Gear.SIGNATURES.mage)) == 1,"Journal names the saved legendary once.")
	L.apply("pl")

func check_overseer(game, foe: Enemy):
	game.camera.position = Vector3(foe.home.x,1.65,foe.home.y)
	foe.expedition_tier = 2
	game.sync_enemies([foe.snapshot()])
	var miner: Node3D = game.enemy_nodes[0]
	check(miner is ZombieFoe,"Górnik wyrobiska korzysta z modelu popielnika.")
	check(not foe.is_overseer() and not miner.has_node("Uderzenie"),"Na głębi 2 górnik walczy jak zwykły popielnik.")
	foe.expedition_tier = 3
	var initial_hp: int = game.players[1].hp
	for id in [1,2,3]:
		if id > 1: game.add_player(id,{"id":"gornik%d" % id,"name":"Górnik","model":0})
		game.players[id].hp = 20
		game.players[id].p = foe.home + Vector2.LEFT * (id * 0.6)
	game.advance_enemy(foe)
	game.sync_enemies([foe.snapshot()])
	check(game.enemy_nodes[0] == miner and miner.get_node("Uderzenie").visible and "Nadzorca Żyły" in miner.get_meta("plate").caption.text,"Ten sam model pokazuje nazwę i krąg zapowiadający uderzenie.")
	check(foe.strike_at - game.tick >= 20,"Przynajmniej sekunda na unik.")
	game.players[2].p = foe.home + Vector2.LEFT * 2.55
	game.players[3].p = foe.home + Vector2.LEFT * 2.7
	game.tick = foe.strike_at - 1
	game.advance_enemy(foe)
	check(game.players[1].hp == 20 and game.players[2].hp == 20,"Brak obrażeń przed zakończeniem zamachu.")
	game.tick += 1
	game.advance_enemy(foe)
	check(game.players[1].hp < 20 and game.players[2].hp < 20 and game.players[3].hp == 20,"Fala trafia oboje w kręgu, opuszczenie kręgu pozwala uniknąć trafienia.")
	foe.expedition_tier = 2
	game.sync_enemies([foe.snapshot()])
	check(not miner.get_node("Uderzenie").visible and "Popielnik" in miner.get_meta("plate").caption.text,"Powrót na niższą głębię przywraca zwykłego przeciwnika.")
	foe.expedition_tier = 3
	game.players[1].hp = initial_hp
	game.leave_world(2)
	game.leave_world(3)

func run():
	check_legendaries()
	var game = load("res://crypt.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await physics_frame
	var markers = game.cave.get_node("Potwory").get_children()
	for marker in markers:
		var origin: Vector3 = marker.global_position
		var foe := Enemy.new(marker.species,Vector2(origin.x,origin.z))
		foe.cave_id = str(marker.name)
		game.enemies.append(foe)

	var save_path := OS.get_temp_dir().path_join("cave-%s.cfg" % Crypto.new().generate_random_bytes(8).hex_encode())
	game.save_path = save_path
	var hero := {"id":"wloczega","name":"Próba","model":0}
	game.add_player(1,hero)
	var p: Dictionary = game.players[1]
	var watch: Vector2 = game.town.point("Strazniczka")
	p.p = watch
	game.apply_item(1,"cave/accept/0")
	check(p.expedition.state == "idle","Nowa postać nie omija kampanii przez polecenie wyprawy.")
	p.chapel = 2
	p.story_accepted = true
	game.apply_item(1,"cave/accept/0")
	check(p.expedition.state == "idle","Przed odebraniem nagrody za dzwon wyrobisko jest zamknięte.")
	p.story_accepted = false
	game.apply_item(1,"cave/accept/0")
	check(p.expedition.state == "active","Po rozliczeniu dzwonu Warta wydaje zlecenie.")
	check(game.join_cave_run(1),"Nowa wyprawa.")
	var sample_site: Vector2 = game.cave.point(game.cave.ORE_SITE) + Vector2.LEFT * 1.6
	p.p = sample_site
	game.activate_station(1)
	check("iron_sample" not in p.owned,"Przed oczyszczeniem wyrobiska ruda pozostaje w żyle.")
	var first: Enemy = game.enemies[0]
	p.p = first.home
	game.deal_damage(1,first,first.hp)
	game.record_cave_death(first)
	check(p.expedition.slain == [first.cave_id],"Powtórne zgłoszenie śmierci nie zwiększa licznika.")
	game.tick += 5000
	game.advance_enemy(first)
	check(first.hp == 0,"Potwór nie odradza się podczas wyprawy.")

	game.leave_world(1)
	game.lives.clear()
	game.lives.load(save_path)
	game.load_cave_run()
	game.add_player(1,hero)
	p = game.players[1]
	check(game.join_cave_run(1) and first.hp == 0 and p.cave_remaining == markers.size()-1,"Postęp z dysku odtwarza rzeczywisty skład komór.")
	for foe in game.enemies:
		if foe.hp > 0:
			p.p = foe.home
			game.deal_damage(1,foe,foe.hp)
	check(p.expedition.state == "ready" and p.cave_remaining == 0,"Ostatni z różnych przeciwników zamyka zlecenie.")
	p.p = watch
	game.activate_station(1)
	check("iron_sample" not in p.owned,"Próbkę można zabrać tylko stojąc przy żyle.")
	check(game.join_cave_run(1),"Posiadacz zlecenia może wrócić po próbkę do swojego oczyszczonego wyrobiska.")
	p.p = sample_site
	var available_bag: Dictionary = p.bag.duplicate()
	for i in Bag.SIZE: p.bag[Bag.bag_key(i)] = "helm"
	game.activate_station(1)
	check(not p.expedition.ore_taken,"Pełny plecak nie zużywa próbki.")
	p.bag = available_bag
	game.save_path = save_path.path_join("unavailable.cfg")
	game.activate_station(1)
	game.save_path = save_path
	check(not p.expedition.ore_taken and "iron_sample" not in p.owned,"Nieudany zapis cofa podniesienie rudy.")
	game.activate_station(1)
	game.activate_station(1)
	check(p.expedition.ore_taken and p.owned.count("iron_sample") == 1 and p.bag.values().count("iron_sample") == 1,"Wielokrotne naciśnięcie E daje jedną próbkę.")
	game.leave_world(1)
	game.lives.clear()
	game.lives.load(save_path)
	game.add_player(1,hero)
	p = game.players[1]
	check("iron_sample" in p.bag.values() and p.expedition.ore_taken,"Próbka i stan żyły przetrwały ponowne logowanie.")
	p.p = Economy.SHOP
	var before_sale: int = p.gold
	game.apply_item(1,"sell/%s/iron_sample" % p.bag.find_key("iron_sample"))
	check("iron_sample" not in p.owned and p.gold == before_sale + 4,"Dobromir odkupuje próbkę z plecaka za 4 złota.")
	check(game.join_cave_run(1),"Po sprzedaży można ponownie wejść do wyrobiska.")
	p.p = sample_site
	game.activate_station(1)
	check("iron_sample" not in p.owned,"Po sprzedaży tej samej żyły nie można zebrać ponownie.")
	var start_gold: int = p.gold
	game.apply_item(1,"cave/claim/0")
	check(p.expedition.state == "ready","Rozliczenie wymaga powrotu do Warty.")
	p.p = watch
	game.apply_item(1,"cave/claim/0")
	game.apply_item(1,"cave/claim/0")
	check(p.gold == start_gold + 12 and p.expedition.clears == 1,"Zapłatę otrzymuje się jeden raz.")
	# Starsze postacie mogły ukończyć pierwszą wyprawę przed dzwonem.
	p.chapel = 0
	game.apply_item(1,"cave/accept/1")
	check(p.expedition.state == "idle","Próby głębi wymagają ukończenia dzwonnicy.")
	p.chapel = 2
	game.apply_item(1,"cave/accept/1")
	check(game.join_cave_run(1) and game.cave_run.tier == 1,"Pierwsza próba głębi.")
	check(not p.expedition.ore_taken,"Nowa wyprawa udostępnia nową próbkę po oczyszczeniu.")
	check(first.hp > int(Enemy.HEALTH[first.kind]),"Weterani mają podniesione życie.")
	for foe in game.enemies:
		p.p = foe.home
		game.deal_damage(1,foe,foe.hp)
	var prize: String = p.expedition.prize
	check(Gear.tier(prize) == 2,"Próba gwarantuje przedmiot z dwoma rytami.")
	p.p = watch
	for i in Bag.SIZE: p.bag[Bag.bag_key(i)] = "helm"
	start_gold = p.gold
	game.apply_item(1,"cave/claim/1")
	check(p.gold == start_gold and p.expedition.state == "ready" and prize == p.expedition.prize,"Pełny plecak zachowuje tę samą nagrodę.")
	p.bag.erase("bag15")
	game.apply_item(1,"cave/claim/1")
	check(prize in p.owned and p.gold == start_gold + 15 and p.expedition.clears == 2,"Nagroda za głębię.")
	for i in Bag.SIZE: p.bag.erase(Bag.bag_key(i))
	p.gold += 1000
	p.p = Economy.SHOP
	game.apply_item(1,"buy/seam_signet")
	game.apply_item(1,"buy/miners_knot")
	check("seam_signet" in p.owned and "miners_knot" not in p.owned,"Dobromir udostępnia właściwe zamówienie po pierwszej zapłacie za głębię.")

	for revision in range(2,7):
		p.p = watch
		game.apply_item(1,"cave/accept/%d" % revision)
		var expected := mini(revision,Expedition.MAX_DEPTH)
		if revision == 2:
			var old_run: Dictionary = game.cave_run.duplicate(true)
			var old_contract: Dictionary = p.expedition.duplicate(true)
			game.save_path = save_path.path_join("unavailable.cfg")
			check(not game.join_cave_run(1),"Błąd zapisu powstrzymuje wejście.")
			check(game.cave_run == old_run and game.lives.get_value("world","excavation") == old_run and p.expedition == old_contract and first.hp == 0,"Nieudane wejście zachowuje stan dotychczasowej komory i gracza.")
			game.save_path = save_path
		check(game.join_cave_run(1) and game.cave_run.tier == expected,"Rozpoczęcie głębi %d." % expected)
		if revision == 2:
			game.add_player(2,{"id":"mag","name":"Ina","model":20})
			var guest: Dictionary = game.players[2]
			guest.expedition = Expedition.restore({"state":"active","clears":2})
			check(game.join_cave_run(2),"Mag dołącza do wspólnej wyprawy.")
			guest.p = first.home
		for foe in game.enemies:
			check(foe.expedition_tier == expected and foe.hp == foe.max_health(),"Nowa wyprawa przywraca pełne zdrowie potwora.")
			if revision == 3 and foe.cave_id == "GornikZyly": check_overseer(game,foe)
			p.p = foe.home
			game.deal_damage(1,foe,foe.hp)
		var tier := Gear.Rarity.LEGENDARY if revision % 2 == 0 else Gear.Rarity.EPIC
		check(p.expedition.state == "ready" and Gear.tier(p.expedition.prize) == tier,"Nagroda po wyprawie %d na głębi %d." % [revision,expected])
		if revision == 2:
			check(p.expedition.prize == Gear.SIGNATURES.knight and game.players[2].expedition.prize == Gear.SIGNATURES.mage,
				"Drużyna z tej samej wyprawy odbiera osobne nagrody klasowe.")
			game.leave_world(2)
		if revision == 4:
			var rolled: String = p.expedition.prize
			var bag: Dictionary = p.bag.duplicate()
			for i in Bag.SIZE: p.bag[Bag.bag_key(i)] = "helm"
			p.p = watch
			game.apply_item(1,"cave/claim/4")
			check(p.expedition.prize == rolled and rolled not in p.owned,"Pełny plecak zachowuje legendę do odbioru.")
			p.bag = bag
			game.leave_world(1)
			game.lives.clear()
			game.lives.load(save_path)
			game.add_player(1,hero)
			p = game.players[1]
			check(p.expedition.prize == rolled and p.expedition.state == "ready","Ponowne wejście nie losuje nagrody od nowa.")
		var expected_gold := Expedition.gold(p.expedition)
		var expected_xp := Expedition.xp(p.expedition)
		var payout: String = p.expedition.prize
		if p.expedition.prize in p.owned: expected_gold += Economy.sell_price(p.expedition.prize)
		start_gold = p.gold
		var start_xp: int = p.xp
		p.p = watch
		game.apply_item(1,"cave/claim/%d" % revision)
		check(p.gold == start_gold + expected_gold and p.xp == start_xp + expected_xp and p.expedition.clears == revision + 1,"Właściwa zapłata za głębię %d." % expected)
		game.apply_item(1,"cave/claim/%d" % revision)
		check(p.gold == start_gold + expected_gold,"Wielokrotne żądanie nie powiela zapłaty.")
		if tier == Gear.Rarity.LEGENDARY:
			check(p.owned.count(payout) == 1 and p.bag.values().count(payout) == 1,"Do plecaka trafia jedna legendarna broń.")
		if revision in [2,3]:
			p.p = Economy.SHOP
			game.apply_item(1,"buy/miners_knot")
			check(("miners_knot" in p.owned) == (revision == 3),"Węzeł Głębi wymaga trzech rozliczonych prób.")
	check(Expedition.depth(p.expedition) == Expedition.MAX_DEPTH and p.expedition.clears == 7,"Piątą głębię można ukończyć kolejny raz.")
	game.leave_world(1)
	DirAccess.remove_absolute(save_path)
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Wspólne wyrobisko, zapis, unikatowe stanowiska i próby głębi")
	quit(0 if failures.is_empty() else 1)
