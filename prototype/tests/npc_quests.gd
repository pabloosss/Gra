extends SceneTree

const Guide := preload("res://quest_guide.gd")
const Enemy := preload("res://trakt_enemy.gd")
const Quests := preload("res://quests.gd")
var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func _initialize(): call_deferred("run")

func check_guide(world: Node3D):
	for npc in Quests.JOBS:
		var goal := Quests.goal(npc)
		for stage in range(-1,goal+2):
			var states := {npc:stage}
			var row := Guide.entry(npc,states,0,{},7)
			var path := Guide.target_path(npc,states,0,{})
			if stage > goal:
				check(row.status == "done" and row.index == row.steps.size() and path.is_empty(),"Odebrane zlecenie ma zamknięte wszystkie kroki.")
			else:
				check(row.index < row.steps.size() and world.has_node(path),"Bieżący etap ma opis oraz rzeczywisty punkt na mapie.")
	var mill := Guide.entry("Kupiec",{"Kupiec":1},0,{},7)
	check("1/2" in mill.steps[mill.index] and "SzczurZaMlynem" in str(Guide.target_path("Kupiec",{"Kupiec":1},0,{})),"Drugi szczur ma czytelny licznik i prowadzi za młyn.")
	var contract := Guide.Expedition.restore({"state":"active"})
	check(Guide.entry("Wyrobisko",{},0,contract,7).index == 1,"Przed pierwszym wejściem dziennik prowadzi do latarni.")
	contract.run = "wyprawa"
	contract.slain = ["szczur"]
	var mine := Guide.entry("Wyrobisko",{},0,contract,7)
	check(mine.index == 2 and "1/7" in mine.steps[mine.index],"Po wejściu dziennik przechodzi do rzeczywistej liczby pokonanych.")
	contract.state = "ready"
	check(Guide.entry("Wyrobisko",{},0,contract,7).status == "ready" and Guide.target_path("Wyrobisko",{},0,contract) == ^"Rynek/Strazniczka","Po oczyszczeniu cel wraca do Warty.")
	contract.state = "idle"
	contract.clears = 1
	var gated := Guide.entry("Wyrobisko",{},1,contract,7)
	var rope := Guide.target_path("Wyrobisko",{},1,contract)
	check(gated.status == "locked" and gated.index == 0 and rope == ^"ZabudowaniaTraktu/Dzwon" and world.has_node(rope),"Przy zablokowanej głębi mapa wskazuje linę dzwonu.")
	check(Guide.entry("Wyrobisko",{},2,contract,7).status == "offered","Ukończenie dzwonnicy otwiera próbę głębi.")

func run():
	var g = load("res://crypt.tscn").instantiate()
	root.add_child(g)
	await physics_frame
	g.set_physics_process(false)
	check_guide(g.get_node("PopielnyTrakt"))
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
