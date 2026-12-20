extends SceneTree

const Treasure := preload("res://treasure.gd")
const Gear := preload("res://gear.gd")
const Classes := preload("res://hero_classes.gd")
const Bag := preload("res://backpack.gd")
const L := preload("res://language.gd")
const PEER := 42
const ENTRY := {"id":"treasure-test","name":"Iga","model":21}

class Arena extends "res://crypt.gd":
	var reject := false
	var feedback := ""
	func _ready():
		server_only = true
		save_path = "user://treasure-test-%d.cfg" % OS.get_process_id()
		load_world()
		set_physics_process(false)
		town.set_process(false)
	func replace_character_save() -> Error:
		return ERR_FILE_CANT_WRITE if reject else super()
	func tell_player(_id: int, message: String, _brief := false): feedback = message

var game := Arena.new()
var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func _initialize(): run.call_deferred()

func front(key: String) -> Vector2:
	var chest: StaticBody3D = game.chests[key]
	var point := chest.position + chest.basis.z*1.8
	return Vector2(point.x,point.z)

func check_sites(p: Dictionary):
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = game.walkers[PEER].get_child(0).shape
	var space := game.get_world_3d().direct_space_state
	for key in Treasure.SITES:
		var chest = game.chests[key]
		check(not chest.is_processing() and not chest.model and not chest.fx,"Grafika na serwerze · "+key)
		var point := front(key)
		query.transform.origin = Vector3(point.x,game.BODY_CENTER,point.y)
		check(space.intersect_shape(query,1).is_empty(),"Brak miejsca przed zamkiem · "+key)
		p.p = point
		check(game.nearby_treasure(p) == key and game.town.nearby(point).is_empty(),"Dostęp do skrzyni · "+key)
		check(game.cave.portal(point).is_empty() and not game.cave.near_ore(point),"Wejście lub ruda · "+key)
		for id in game.quest_sites.SITES:
			for stage in game.quest_sites.SITES[id]:
				check(game.quest_sites.nearby({id:stage},point).is_empty(),"Kolizja z zadaniem · "+key+" · "+id)
		if key != "chapel" and key != "vein":
			check(game.world_action(p).contains(Treasure.SITES[key].title),"Nazwa w podpowiedzi · "+key)
		var item := Treasure.prize(key,p)
		if not item.is_empty():
			check(not Gear.slot(item).is_empty() and Gear.ui_texture(item) != null,"Nieznany przedmiot · "+item)
	# Repeating E at a quest item must not consume a nearby cache.
	for sites in game.quest_sites.SITES.values():
		for site in sites.values():
			var relic: String = site[0]
			var at: Vector3 = game.quest_sites.get_node(relic).global_position
			p.p = Vector2(at.x,at.z)
			check(game.nearby_treasure(p).is_empty(),"Skrzynia w miejscu zbierania · "+relic)
	for job in Classes.IDS:
		var hero := {"class_id":job}
		for key in ["orcs","vein","chapel"]:
			var item := Treasure.prize(key,hero)
			check(Gear.tier(item) == (1 if key=="orcs" else 2) and Gear.ui_texture(item) != null,job+" · "+item)
			check(("cinder" if Classes.stat(hero) == "spell_power" else "edge") in item,job+" · runa")
	L.apply("en")
	for site in Treasure.SITES.values(): check(L.t(site.title) != site.title,"EN · "+site.title)
	p.p = front("mill")
	check(game.world_action(p) == "Open · Miller’s Chest","EN · otwieranie")
	L.apply("pl")

func check_barrier(p: Dictionary):
	var chest = game.chests.mill
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var slab := BoxShape3D.new()
	slab.size = Vector3(2,2,0.12)
	shape.shape = slab
	wall.add_child(shape)
	wall.transform = chest.transform.translated_local(Vector3(0,1,1))
	game.add_child(wall)
	await physics_frame
	await physics_frame
	p.p = front("mill")
	check(game.nearby_treasure(p).is_empty(),"Skrzynia przez ścianę")
	wall.free()
	await physics_frame

func check_claims(p: Dictionary):
	p.p = Vector2.ZERO
	game.activate_station(PEER)
	p.p = front("mill")
	p.hp = 0
	game.activate_station(PEER)
	p.hp = 5
	game.training_server = true
	game.activate_station(PEER)
	game.training_server = false
	check(p.treasures.is_empty() and p.gold == 0,"Zasięg, śmierć lub polana")
	game.reject = true
	game.activate_station(PEER)
	check(p.treasures.is_empty() and p.bag.is_empty() and p.potions == 0 and p.gold == 0,"Wycofanie nagrody po błędzie zapisu")
	check(game.lives.get_value(ENTRY.id,"treasures") == [] and game.lives.get_value(ENTRY.id,"gold") == 0,"Wycofanie stanu w pamięci")
	game.reject = false
	for i in 4: game.activate_station(PEER)
	check(p.treasures == ["mill"] and p.gold == 3 and p.potions == 2 and p.bag == {"bag0":"potion"},"Wielokrotne użycie E")
	check(game.world_action(p).is_empty() and not game.public_players()[PEER].has("treasures"),"Prywatność skrzyni")
	game.add_player(43,{"id":"second","name":"Ada","model":19})
	game.players[43].p = p.p
	game.activate_station(43)
	check(game.players[43].gold == 3 and p.gold == 3,"Niezależna nagroda dla drugiej postaci")
	p.p = front("chapel")
	game.activate_station(PEER)
	check(game.feedback == "Ukończ „Czerwony rozkaz”","Skarb czeka na ukończenie IV aktu.")
	p.quests[game.Quests.RAID] = 5
	game.activate_station(PEER)
	check(game.feedback == "Przyjmij zadanie u Warty","Brak wskazówki o Warcie")
	p.story_accepted = true
	var hints := ["Rozpal błękitny ogień","Zerwij łańcuch rytualny"]
	for i in hints.size():
		p.quests[game.Quests.STORY] = i
		game.activate_station(PEER)
		check(game.feedback == hints[i] and "chapel" not in p.treasures,"Pieczęć kaplicy · "+hints[i])
	p.quests[game.Quests.STORY] = 2
	game.activate_station(PEER)
	check(p.treasures == ["mill"] and game.feedback == "Pokonaj Dzwonnika","Pieczęć kaplicy")
	p.chapel = 1
	game.activate_station(PEER)
	check("iron_ring~edge~herb" in p.owned and "chapel" in p.treasures,"Pierścień kaplicy")
	p.p = front("vein")
	game.activate_station(PEER)
	check("vein" not in p.treasures and game.feedback == "Oczyść wyrobisko","Pieczęć wyrobiska")
	p.cave_run_id = "abc"
	p.cave_remaining = 0
	game.activate_station(PEER)
	check("war_bow~edge~herb" in p.owned and "vein" in p.treasures,"Łuk z wyrobiska")
	for key in Treasure.SITES:
		p.p = front(key)
		game.activate_station(PEER)
		check(key in p.treasures,"Brak nagrody · "+key)
	var saved := ConfigFile.new()
	check(saved.load(game.save_path) == OK and saved.get_value(ENTRY.id,"treasures",[]) == p.treasures,"Zapis na dysku")
	game.leave_world(PEER)
	game.lives = saved
	game.add_player(PEER,ENTRY)
	var back: Dictionary = game.players[PEER]
	for key in Treasure.SITES:
		back.p = front(key)
		game.activate_station(PEER)
	check(back.treasures.size() == Treasure.SITES.size() and back.owned == p.owned and back.bag == p.bag and back.gold == p.gold and back.potions == 5,"Stan po ponownym wejściu")

func check_capacity():
	var p: Dictionary = game.players[43]
	p.p = front("hamlet")
	p.potions = 0
	for i in Bag.SIZE: p.bag[Bag.bag_key(i)] = "helm"
	var original := p.duplicate(true)
	var item := Treasure.prize("hamlet",p)
	game.activate_station(43)
	check(p == original and "dwa miejsca" in game.feedback,"Pełny plecak")
	p.bag.erase("bag0")
	game.activate_station(43)
	check(p.gold == original.gold and p.treasures == original.treasures and "jedno miejsce" in game.feedback,"Ostatnie miejsce a dwa stosy")
	p.bag.bag0 = "potion"
	p.potions = 1
	p.owned.append(item)
	game.activate_station(43)
	check(p.gold == original.gold+5+game.Economy.sell_price(item) and p.owned == [item] and p.potions == 3 and p.bag.size() == Bag.SIZE,"Duplikat i stos mikstur przy pełnym plecaku")

func run():
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.add_player(PEER,ENTRY)
	check_sites(game.players[PEER])
	await check_barrier(game.players[PEER])
	check_claims(game.players[PEER])
	check_capacity()
	DirAccess.remove_absolute(game.save_path)
	game.free()
	await process_frame
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · 8 skrzyń, 6 klas, zapis, blokady, pojemność i prywatność łupów")
	quit(int(not failures.is_empty()))
