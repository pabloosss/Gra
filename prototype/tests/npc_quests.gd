extends SceneTree

const Guide := preload("res://quest_guide.gd")
const Enemy := preload("res://trakt_enemy.gd")
const Quests := preload("res://quests.gd")
const HERO := {"id":"first","name":"Bruna","model":0}
const ROUTES := {
	"Kupiec":["SzczurPrzyMlynie","SzczurZaMlynem","Worek","Bochen"],
	"Zielarka":["Bandaz","ZombieNaPolu","Srebrnik","Kociol"],
	"Strazniczka":["SzkieletNaCmentarzu","Ksiega","Znicz","Pieczec"],
	Quests.RAID:["Torba","Rog","OrczyMag","Rozkaz"],
	Quests.STORY:["Oltarz","Lancuch","DzwonnikPrzyKaplicy","Dzwon"]
}
var failures := PackedStringArray()
var game
var world: Node3D
var p: Dictionary

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func _initialize(): call_deferred("run")

func giver(id: String) -> String:
	return "Strazniczka" if id in [Quests.RAID,Quests.STORY] else id

func request(id: String, claim := false):
	var action := "claim" if claim else "accept"
	if id == Quests.RAID: action = "claim_steel" if claim else "accept_orders"
	if id == Quests.STORY: action += "_bell"
	game.apply_item(1,"quest/%s/%s" % [action,giver(id)])

func progress(id: String) -> int:
	if id == Quests.STORY: return Quests.bell_stage(p.quests,p.chapel,p.story_accepted)
	return Quests.progress(p.quests,id)

func journal_entry(id: String) -> Dictionary:
	return Guide.entry(id,p.quests,p.chapel,p.expedition,p.cave_size,p.story_accepted)

func reload_player(entry: Dictionary):
	game.leave_world(1)
	game.lives.clear()
	check(game.lives.load(game.save_path) == OK,"Odczyt zapisu postaci.")
	check(game.lives.get_value(entry.id,"quest_schema",0) == 2,"Wersja zapisu dziennika.")
	game.add_player(1,entry)
	p = game.players[1]

func check_mine():
	var contract := Guide.Expedition.restore({})
	check(Guide.entry("Wyrobisko",{},0,contract,7).status == "locked","Wyrobisko czeka na finał kampanii.")
	check(Guide.entry("Wyrobisko",{},2,contract,7,true).status == "locked","Warta najpierw musi wręczyć amulet.")
	contract.state = "active"
	check(Guide.entry("Wyrobisko",{},0,contract,7).index == 1,"Wcześniejsza wyprawa nadal prowadzi do latarni.")
	contract.run = "wyprawa"
	contract.slain = ["szczur"]
	var mine := Guide.entry("Wyrobisko",{},0,contract,7)
	check(mine.index == 2 and "1/7" in mine.steps[mine.index],"Po wejściu dziennik pokazuje liczbę pokonanych.")
	contract.state = "ready"
	check(Guide.entry("Wyrobisko",{},0,contract,7).status == "ready" and Guide.target_path("Wyrobisko",{},0,contract) == ^"Rynek/Strazniczka","Po oczyszczeniu cel wraca do Warty.")
	contract.state = "idle"
	contract.clears = 1
	var gated := Guide.entry("Wyrobisko",{},1,contract,7,true)
	var rope := Guide.target_path("Wyrobisko",{},1,contract,true)
	check(gated.status == "locked" and gated.index == 0 and rope == ^"ZabudowaniaTraktu/Dzwon" and world.has_node(rope),"Przy zablokowanej głębi mapa wskazuje linę dzwonu.")
	check(Guide.entry("Wyrobisko",{},2,contract,7).status == "offered","Ukończenie dzwonnicy otwiera próbę głębi.")

func check_stage(id: String, stage: int):
	var row := journal_entry(id)
	var path := Guide.target_path(id,p.quests,p.chapel,p.expedition,p.story_accepted)
	var label := "%s · etap %d" % [id,stage]
	var status := "active"
	match stage:
		-1: status = "offered"
		4: status = "ready"
		5: status = "done"
	check(progress(id) == stage and row.status == status and row.index == stage+1,"Stan i wskazanie w dzienniku · "+label)
	check(row.steps.size() == 6 and row.names.size() == 6 and row.hints.size() == 6,"Sześć opisanych pól · "+label)
	var journal := Guide.journal(p.quests,p.chapel,p.expedition,p.cave_size,p.story_accepted)
	check(journal.keys() == ([id] if status in ["active","ready"] else []),"Dziennik aktywnych zleceń · "+label)
	if stage == 5:
		check(path.is_empty(),"Odebrane zlecenie znika z mapy · "+label)
		return
	var npc := giver(id)
	game.town.show_jobs(p.quests,p.expedition,p.chapel,p.story_accepted)
	var expected := "!" if stage < 0 else ("?" if stage == 4 else "active")
	for key in Quests.JOBS:
		var marker: Label3D = game.town.get_node(key+"/Zadanie")
		check(marker.visible == (npc == key),"Znacznik nad właściwym NPC · "+key+" · "+label)
	check(game.town.job_markers[npc] == expected,"Stan znacznika u zleceniodawcy · "+label)
	var target: String = npc if stage in [-1,4] else ROUTES[id][stage]
	var node := world.get_node_or_null(path)
	check(node and node.name == target,"Cel na mapie · "+target)
	if id == "Kupiec" and stage == 1: check("1/2" in row.steps[row.index],"Licznik szczurów.")
	if id == Quests.RAID and stage >= 0:
		check(row.steps[row.index] == Quests.objective(id,stage),"Opis bieżącego celu i mapa wskazują ten sam ślad.")

func check_locks(current: String):
	# A ready quest still blocks the next offer until the reward has been claimed.
	for i in range(Quests.CHAIN.find(current)+1,Quests.CHAIN.size()):
		var id: String = Quests.CHAIN[i]
		p.p = game.town.point(giver(id))
		request(id)
		request(id,true)
		check(progress(id) == -1 and journal_entry(id).status == "locked","Nie można ominąć poprzedniego aktu · "+id)
	p.p = game.town.point("Strazniczka")
	game.apply_item(1,"cave/accept/0")
	check(p.expedition.state == "idle","Wyrobisko zablokowane do oddania dzwonu · "+current)

func check_relic(id: String, stage: int, relic: String):
	var at: Vector3 = game.quest_sites.get_node(relic).global_position
	game.quest_sites.display(p.quests)
	check(game.quest_sites.get_node(relic).visible,"Widoczne znalezisko · "+relic)
	p.p = Vector2(at.x,at.z)
	check(game.quest_sites.nearby(p.quests,p.p + Vector2.UP * (game.QuestSites.REACH+0.1)).is_empty(),
		"Nie można sięgnąć z daleka · "+relic)
	check(game.quest_sites.nearby(p.quests,p.p) == id and game.world_action(p) == game.QuestSites.prompt(id,p.quests),"Podpowiedź wskazuje bieżący obiekt · "+relic)
	if stage == 0:
		var path: String = game.save_path
		game.save_path = path.path_join("unavailable.cfg")
		game.activate_station(1)
		game.save_path = path
		check(progress(id) == stage,"Nieudany zapis cofa znalezienie · "+relic)
	game.activate_station(1)
	game.activate_station(1)
	game.quest_sites.display(p.quests)
	check(progress(id) == stage+1 and not game.quest_sites.get_node(relic).visible,"Interakcja jednokrotna · "+relic)

func check_action(id: String, stage: int):
	var target: String = ROUTES[id][stage]
	if game.quest_sites.has_node(target):
		check_relic(id,stage,target)
	elif target == "Dzwon":
		p.p = Vector2.ZERO
		game.ring_chapel_bell(1)
		check(p.chapel == 1,"Dzwon wymaga podejścia do liny.")
		p.p = game.bell_site
		game.activate_station(1)
		game.bell_audio.stop()
		check(p.chapel == 2 and p.story_accepted and "bellheart" not in p.owned,"Dzwon odsyła do Warty po nagrodę.")
	else:
		var marker = world.get_node("PunktyStartowe/Potwory/"+target)
		var home := Vector2(marker.global_position.x,marker.global_position.z)
		var kind: String = marker.species
		p.p = home
		var fake := Enemy.new(kind,home,true)
		game.deal_damage(1,fake,fake.hp)
		check(progress(id) == stage,"Trening nie może zaliczyć zadania · "+id)
		if id != Quests.STORY:
			Quests.record_kill(p.quests,"orc",home)
			Quests.record_kill(p.quests,kind,Vector2.ZERO)
			check(progress(id) == stage,"Zalicza się tylko właściwy gatunek w regionie · "+id)
		var foe := Enemy.new(kind,home)
		game.deal_damage(1,foe,foe.hp)

func check_inventory(id: String):
	var saved: Dictionary = p.bag.duplicate()
	for i in game.Bag.SIZE: p.bag[game.Bag.bag_key(i)] = "helm"
	var gold: int = p.gold
	var xp: int = p.xp
	game.panel.in_session = true
	game.panel.dialog_npc = "Strazniczka"
	request(id,true)
	check(progress(id) == 4 and p.gold == gold and p.xp == xp,"Pełny plecak zachowuje całą nagrodę · "+id)
	check(game.panel.feedback.visible and "Zwolnij" in game.panel.feedback.text,"W rozmowie widać komunikat o braku miejsca.")
	game.panel.dialog_npc = ""
	game.panel.in_session = false
	p.bag = saved
	if id == Quests.RAID:
		var other := p.duplicate(true)
		var ring: String = Quests.RINGS.claim_ember
		other.owned.append(ring)
		var value: int = game.Economy.sell_price(ring)
		check(Quests.speak(other,"Strazniczka","claim_ember",value) and other.gold == gold+14+value and other.owned.count(ring) == 1,"Duplikat zastępuje równowartość w złocie.")
		game.apply_item(1,"quest/claim_other/Strazniczka")
		check(progress(id) == 4,"Nieznany wybór pierścienia nie rozlicza zlecenia.")

func complete_act(id: String):
	var npc := giver(id)
	check_stage(id,-1)
	check_locks(id)
	p.p = Vector2.ZERO
	request(id)
	check(progress(id) == -1,"Przyjęcie zlecenia wymaga rozmowy na miejscu · "+id)
	if id == Quests.RAID:
		p.p = game.town.point("Kupiec")
		game.apply_item(1,"quest/accept_orders/Kupiec")
		check(progress(id) == -1,"Wyłącznie Warta może zlecić wyprawę do obozu.")
	p.p = game.town.point(npc)
	request(id)
	request(id,true)
	check_stage(id,0)
	# Try the final relic and a future kill before undertaking the first task.
	var last: String = ROUTES[id][1 if id == Quests.STORY else 3]
	var point: Vector3 = game.quest_sites.get_node(last).global_position
	p.p = Vector2(point.x,point.z)
	game.activate_station(1)
	if id == Quests.RAID: Quests.record_kill(p.quests,"orc_mage",Vector2(40,-82))
	if id == Quests.STORY:
		var early := Enemy.new("warden",Vector2(0,-95))
		game.deal_damage(1,early,early.hp)
	check(progress(id) == 0,"Późniejsze cele czekają na wykonanie wcześniejszych · "+id)
	for stage in ROUTES[id].size():
		p.p = game.town.point(npc)
		request(id)
		check(progress(id) == stage,"Ponowne przyjęcie nie zeruje stanu · "+id)
		check_action(id,stage)
		if stage == 1 or stage == 3: reload_player(HERO)
		check_stage(id,stage+1)
	check_locks(id)
	p.p = Vector2.ZERO
	request(id,true)
	check(progress(id) == 4,"Odbiór wymaga podejścia do zleceniodawcy · "+id)
	p.p = game.town.point(npc)
	if id in [Quests.RAID,Quests.STORY]: check_inventory(id)
	var gold: int = p.gold
	var xp: int = p.xp
	var mana: int = p.max_mana
	var path: String = game.save_path
	game.save_path = path.path_join("unavailable.cfg")
	request(id,true)
	game.save_path = path
	p = game.players[1]
	check(progress(id) == 4 and p.gold == gold and p.xp == xp and p.max_mana == mana,
		"Nieudany zapis nie wypłaca nagrody ani nie zamyka zadania · "+id)
	if id == Quests.RAID: check(Quests.RINGS.claim_steel not in p.owned,"Błąd zapisu cofa przyznanie pierścienia.")
	if id == Quests.STORY: check("bellheart" not in p.owned,"Błąd zapisu cofa przyznanie amuletu.")
	check_locks(id)
	p.p = game.town.point(npc)
	request(id,true)
	request(id,true)
	if id == Quests.RAID: game.apply_item(1,"quest/claim_ember/Strazniczka")
	reload_player(HERO)
	p.p = game.town.point(npc)
	request(id,true)
	check_stage(id,5)
	if id == Quests.STORY:
		check(p.gold == gold+15 and p.owned.count("bellheart") == 1 and not p.story_accepted,"Amulet i zapłata Warty tylko raz.")
	else:
		var job := Quests.job_for(id)
		check(p.gold == gold+job.gold and p.xp == xp+job.xp,"Jednorazowa zapłata i PD · "+id)
		if id == "Zielarka":
			check(p.max_mana == mana + game.Journey.level(p.xp)-game.Journey.level(xp) + 2,"Stała premia Ruty tylko raz.")
		if id == Quests.RAID:
			check(p.owned.count(Quests.RINGS.claim_steel) == 1 and Quests.RINGS.claim_steel in p.bag.values() and Quests.RINGS.claim_ember not in p.owned,"W plecaku zostaje tylko wybrany sygnet.")

func check_legacy():
	var entry := {"id":"legacy","name":"Mira","model":1}
	var old := {"Kupiec":3,"Zielarka":2,"Strazniczka":3,Quests.RAID:2}
	game.lives.set_value(entry.id,"quests",old.duplicate())
	game.load_quests(entry.id,false)
	check(game.lives.get_value(entry.id,"quests") == old,"Podgląd na liście postaci nie zmienia starego zapisu.")
	game.add_player(1,entry)
	p = game.players[1]
	for id in Quests.JOBS:
		p.p = game.town.point(id)
		request(id,true)
		check(progress(id) == 5 and p.gold == 0 and p.xp == 0,"Starszy zapis nie powiela zapłaty · "+id)
	check(progress(Quests.RAID) == 3,"Po pokonaniu maga w starym zapisie został tylko rozkaz.")
	reload_player(entry)
	check(progress(Quests.RAID) == 3,"Ponowne wczytanie nie migruje tego samego postępu dwa razy.")
	game.leave_world(1)
	entry.id = "started"
	game.lives.set_value(entry.id,"quests",{"Kupiec":1,"Zielarka":0,"Strazniczka":1,Quests.RAID:1})
	game.lives.set_value(entry.id,"story_accepted",true)
	game.add_player(1,entry)
	p = game.players[1]
	check(progress("Kupiec") == 1 and progress("Zielarka") == 2 and progress("Strazniczka") == 1
		and progress(Quests.RAID) == 2 and progress(Quests.STORY) == 2,"Równoległe zlecenia zachowują aktualne cele po migracji.")
	check(Guide.journal(p.quests,p.chapel,p.expedition,p.cave_size,p.story_accepted).size() == 5,
		"Wszystkie aktywne zlecenia starej postaci pozostają w dzienniku.")
	game.leave_world(1)
	entry.id = "unpaid"
	game.lives.set_value(entry.id,"quests",{"Zielarka":1})
	game.add_player(1,entry)
	p = game.players[1]
	p.p = game.town.point("Zielarka")
	check(progress("Zielarka") == 4,"Gotowe zlecenie Ruty pozostaje gotowe do odbioru.")
	request("Zielarka",true)
	check(progress("Zielarka") == 5 and p.gold == Quests.JOBS.Zielarka.gold,"Odbiór starszej wypłaty bez powtarzania poprzedniego aktu.")
	game.leave_world(1)
	for stage in [1,2]:
		entry.id = "heart%d" % stage
		game.lives.set_value(entry.id,"chapel",stage)
		game.add_player(1,entry)
		p = game.players[1]
		if stage == 1: check(p.story_accepted and progress(Quests.STORY) == 3,"Stara postać z sercem kontynuuje zadanie przy linie.")
		else:
			p.p = game.town.point("Strazniczka")
			request(Quests.STORY,true)
			check(p.gold == 0 and not p.story_accepted,"Stara postać z ukończonym dzwonem nie pobiera ponownej nagrody.")
		game.leave_world(1)

func run():
	game = load("res://crypt.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	game.set_physics_process(false)
	game.save_path = OS.get_temp_dir().path_join("quests-%s.cfg" % Crypto.new().generate_random_bytes(8).hex_encode())
	world = game.get_node("PopielnyTrakt")
	check_mine()
	game.add_player(1,HERO)
	p = game.players[1]
	check(Quests.CHAIN == ROUTES.keys(),"Kolejność pięciu aktów.")
	check(p.quests.is_empty() and not p.story_accepted,"Nowa postać nie ma automatycznie przyjętych zadań.")
	check(Guide.target_path("",{},0,p.expedition).is_empty(),"Pusty dziennik nie wskazuje bossa.")
	var early := Enemy.new("warden",Vector2(0,-95))
	game.deal_damage(1,early,early.hp)
	check(p.chapel == 0,"Zabicie Dzwonnika przed rozmową nie zalicza celu.")
	for id in Quests.CHAIN: complete_act(id)
	game.apply_item(1,"cave/accept/0")
	check(p.expedition.state == "active","Odbiór amuletu odblokowuje wyprawy.")
	game.leave_world(1)
	game.add_player(1,{"id":"second","name":"Tomir","model":1})
	check(game.players[1].quests.is_empty(),"Druga postać ma własny dziennik.")
	game.leave_world(1)
	check_legacy()
	DirAccess.remove_absolute(game.save_path)
	game.queue_free()
	await create_timer(0.15).timeout
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Pięć aktów, znaczniki, cele, rozmowy, nagrody, zapisy i migracja")
	quit(0 if failures.is_empty() else 1)
