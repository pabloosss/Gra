extends SceneTree

const Guide := preload("res://quest_guide.gd")
const Enemy := preload("res://trakt_enemy.gd")
const Quests := preload("res://quests.gd")
var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func _initialize(): call_deferred("run")

func check_guide(world: Node3D):
	var market = world.get_node("Rynek")
	market.show_jobs({})
	for npc in Quests.JOBS:
		var icon: Label3D = market.get_node(npc + "/Zadanie")
		check(icon.visible and icon.text == "!","Nowa postać widzi ofertę nad głową NPC " + npc)
	market.show_jobs({"Zielarka":0,"Strazniczka":0},{"state":"active"},0,true)
	check(market.job_markers.Zielarka == "active" and market.job_markers.Strazniczka == "active","Bez kolejnej oferty pozostaje szary pytajnik.")
	market.show_jobs({"Zielarka":1,"Strazniczka":0})
	check(market.job_markers.Zielarka == "?" and market.job_markers.Strazniczka == "!","Warta ma jeszcze ofertę, a Ruta czeka z nagrodą.")
	market.show_jobs({"Zielarka":2})
	check(not market.get_node("Zielarka/Zadanie").visible,"Po rozliczeniu bez kolejnego zadania znak znika.")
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
	p = g.players[1]
	check(not p.story_accepted and Guide.journal(p.quests,0,p.expedition,7,false).is_empty(),"Brak automatycznej fabuły.")
	check(Guide.target_path("",{},0,p.expedition).is_empty(),"Pusty dziennik nie wskazuje bossa.")
	g.apply_item(1,"quest/accept_bell/Strazniczka")
	check(not p.story_accepted,"Zadanie dzwonu wymaga obecności przy Warcie.")
	var boss := Enemy.new("warden",Vector2(0,-95))
	g.deal_damage(1,boss,boss.hp)
	check(p.chapel == 0,"Zabicie Dzwonnika przed rozmową nie zalicza celu.")
	p.p = g.town.point("Strazniczka")
	g.apply_item(1,"quest/accept_bell/Strazniczka")
	check(p.story_accepted,"Zlecenie dzwonu dostępne przy bramie.")
	boss = Enemy.new("warden",Vector2(0,-95))
	g.deal_damage(1,boss,boss.hp)
	check(p.chapel == 1,"Dopiero zlecony Dzwonnik daje serce.")
	p.p = g.bell_site
	g.ring_chapel_bell(1)
	g.bell_audio.stop()
	check(p.chapel == 2 and p.gold == 0 and not "bellheart" in p.owned,"Dzwon odsyła do zleceniodawcy.")
	g.apply_item(1,"quest/claim_bell/Strazniczka")
	check(p.gold == 0,"Zdalny odbiór jest odrzucony.")
	g.leave_world(1)
	g.lives.clear()
	g.lives.load(g.save_path)
	g.add_player(1,{"id":"second","name":"Tomir","model":1})
	p = g.players[1]
	check(Quests.marker("Strazniczka",p.quests,p.expedition,p.chapel,p.story_accepted) == "?","Nagroda ma pierwszeństwo nad ofertami po ponownym logowaniu.")
	p.p = g.town.point("Strazniczka")
	var saved_bag: Dictionary = p.bag.duplicate()
	for i in g.Bag.SIZE: p.bag[g.Bag.bag_key(i)] = "helm"
	g.panel.in_session = true
	g.panel.dialog_npc = "Strazniczka"
	g.apply_item(1,"quest/claim_bell/Strazniczka")
	check(p.gold == 0 and p.story_accepted and "bellheart" not in p.owned,"Pełny plecak nie powoduje utraty zapłaty.")
	check(g.panel.feedback.visible and "Zwolnij" in g.panel.feedback.text,"W rozmowie widać komunikat o braku miejsca.")
	g.panel.dialog_npc = ""
	g.panel.in_session = false
	p.bag = saved_bag
	g.apply_item(1,"quest/claim_bell/Strazniczka")
	g.apply_item(1,"quest/claim_bell/Strazniczka")
	check(p.gold == 15 and p.owned.count("bellheart") == 1 and not p.story_accepted,"Nagroda Warty jest jednorazowa.")
	g.leave_world(1)
	g.lives.set_value("heart","chapel",1)
	g.add_player(1,{"id":"heart","name":"Starsza","model":1})
	check(g.players[1].story_accepted and g.players[1].chapel == 1,"Stara postać z sercem dzwonu kontynuuje zadanie.")
	g.leave_world(1)
	g.lives.set_value("legacy","chapel",2)
	g.add_player(1,{"id":"legacy","name":"Dawny","model":1})
	p = g.players[1]
	p.p = g.town.point("Strazniczka")
	g.apply_item(1,"quest/claim_bell/Strazniczka")
	check(p.gold == 0 and not p.story_accepted,"Stara postać z ukończonym dzwonem nie pobiera ponownej nagrody.")
	g.leave_world(1)
	DirAccess.remove_absolute(g.save_path)
	g.queue_free()
	# Let the audio mixer release the bell stream before shutting down the test.
	await create_timer(0.15).timeout
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Znaczniki, trzy zlecenia, dzwonnica, starsze zapisy i jednorazowe nagrody")
	quit(0 if failures.is_empty() else 1)
