extends SceneTree

const Enemy := preload("res://trakt_enemy.gd")
const Quests := preload("res://quests.gd")
var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func _initialize(): call_deferred("run")

func run():
	var g = load("res://crypt.tscn").instantiate()
	root.add_child(g)
	await physics_frame
	g.set_physics_process(false)
	g.save_path = OS.get_temp_dir().path_join("quests-%s.cfg" % Crypto.new().generate_random_bytes(8).hex_encode())
	var entry := {"id":"first","name":"Bruna","model":0}
	g.add_player(1,entry)
	var p: Dictionary = g.players[1]
	check(p.quests.is_empty(),"Starszy zapis zaczyna ze zleceniami do przyjęcia.")
	g.apply_item(1,"quest/accept/Kupiec")
	check(p.quests.is_empty(),"Przyjęcie zlecenia wymaga rozmowy na miejscu.")
	for npc in Quests.JOBS:
		p.p = g.town.point(npc)
		g.apply_item(1,"quest/accept/"+npc)
		g.apply_item(1,"quest/claim/"+npc)
		check(p.quests[npc] == 0 and p.gold == 0,"Zapłata przed wykonaniem zlecenia.")
	var rat := Enemy.new("rat",Vector2(-5,-28),true)
	g.deal_damage(1,rat,rat.hp)
	check(p.quests.Kupiec == 0,"Trening nie może zaliczyć zadania.")
	for i in 2:
		var wild := Enemy.new("rat",Vector2(-5,-28))
		g.deal_damage(1,wild,wild.hp)
	check(p.quests.Kupiec == 2,"Łączny postęp po dwóch dzikich szczurach.")
	p.p = g.town.point("Kupiec")
	g.apply_item(1,"quest/accept/Kupiec")
	check(p.quests.Kupiec == 2,"Ponowne przyjęcie nie zeruje licznika.")
	var book: Vector3 = g.quest_sites.get_node("Ksiega").global_position
	p.p = Vector2(book.x,book.z)
	g.activate_station(1)
	check(p.quests.Strazniczka == 0,"Księga wymaga pokonania wartownika.")
	var guard := Enemy.new("skeleton",Vector2(-21,-70))
	g.deal_damage(1,guard,guard.hp)
	g.activate_station(1)
	check(p.quests.Strazniczka == 2,"Księga zostaje zapisana w dzienniku.")
	var herb: Vector3 = g.quest_sites.get_node("Srebrnik").global_position
	p.p = Vector2(herb.x,herb.z)
	g.activate_station(1)
	g.activate_station(1)
	check(p.quests.Zielarka == 1,"Wielokrotne zebranie nie powiela postępu.")
	g.apply_item(1,"quest/claim/Zielarka")
	check(p.gold == 0,"Zapłatę otrzymuje się u zleceniodawcy.")
	g.leave_world(1)
	g.lives.clear()
	check(g.lives.load(g.save_path) == OK,"Wczytanie postępów z dysku.")
	g.add_player(1,entry)
	p = g.players[1]
	var mana: int = p.max_mana
	var lvl: int = g.Journey.level(p.xp)
	for npc in Quests.JOBS:
		p.p = g.town.point(npc)
		g.apply_item(1,"quest/claim/"+npc)
		g.apply_item(1,"quest/claim/"+npc)
		check(p.quests[npc] == Quests.goal(npc)+1,"Odbiór zadania "+npc)
	check(p.gold == 25 and p.xp == 32,"Każda nagroda tylko raz.")
	check(p.max_mana == mana + g.Journey.level(p.xp)-lvl + 2,"Stała premia Ruty tylko raz.")
	g.leave_world(1)
	g.lives.clear()
	g.lives.load(g.save_path)
	g.add_player(1,entry)
	p = g.players[1]
	p.p = g.town.point("Kupiec")
	g.apply_item(1,"quest/claim/Kupiec")
	check(p.gold == 25,"Odebrana nagroda nie wraca po zalogowaniu.")
	g.leave_world(1)
	g.add_player(1,{"id":"second","name":"Tomir","model":1})
	check(g.players[1].quests.is_empty(),"Druga postać ma własny dziennik.")
	DirAccess.remove_absolute(g.save_path)
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Trzy zlecenia, warunki rozmowy, zapis postępu i jednorazowe nagrody")
	quit(0 if failures.is_empty() else 1)
