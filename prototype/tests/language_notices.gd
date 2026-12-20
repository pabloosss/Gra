extends SceneTree

const L := preload("res://language.gd")
const Catalog := preload("res://en_network.gd")
const Gear := preload("res://gear.gd")
const Quests := preload("res://quests.gd")
const Journey := preload("res://journey.gd")
const Expedition := preload("res://expedition.gd")
const Bindings := preload("res://bindings.gd")

var failures := PackedStringArray()

func _initialize(): run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func check_messages():
	# Capture the same Polish data a server would send, then change only
	# the receiving client. Some rewards themselves contain separators.
	L.apply("pl")
	var quests := [[Quests.STORY_TITLE,Journey.REWARD_TEXT]]
	for id in [Quests.RAID,"Kupiec","Zielarka","Strazniczka"]:
		quests.append([Quests.job_for(id).title,Quests.reward_text(id)])
	var gear := {}
	for item in ["iron_ring~edge~herb","miners_knot","slag_ring","ember_ring~cinder","helm~herb","potion"]:
		gear[item] = Gear.title(item)
	L.apply("en")
	for key: String in Catalog.TEXT:
		var source := key.replace("%s","test").replace("%d","42")
		var expected: String = Catalog.TEXT[key].replace("%s","test").replace("%d","42")
		check(L.message(source) == expected,"Komunikat · "+key)
	for quest in quests:
		var title := L.message("Przyjęto zadanie · "+quest[0])
		var reward := L.message("Odebrano nagrodę · "+quest[1])
		check(title == "Quest accepted · "+L.t(quest[0]) and L.t(quest[0]) != quest[0],title)
		check(reward == "Reward claimed · "+L.t(quest[1]) and L.t(quest[1]) != quest[1],reward)
	for item in gear:
		var title := Gear.title(item)
		check(gear[item] != title and L.message("Do plecaka: "+gear[item]) == "Added to bag · "+title,title)
		check(L.message("Odebrano · 14 złota · 12 PD · "+gear[item]) == "Claimed · 14 gold · 12 XP · "+title,title)
		check(L.message("Zapłata Warty: 28 złota · 11 PD · "+gear[item]) == "Warta’s reward · 28 gold · 11 XP · "+title,title)
		check(L.message("Powtórzony łup: %s   ·   +33 złota" % gear[item]) == "Duplicate loot · %s   ·   +33 gold" % title,title)
	check(L.message("Unik!  ·  Zasłona na 2,5 s") == "Dodged!  ·  Veil for 2.5 s","Ułamki sekund")
	check(L.message("Zapłata Warty: 60 złota · 30 PD · +8 złota za duplikat") ==
		"Warta’s reward · 60 gold · 30 XP · +8 gold for the duplicate","Duplikat nagrody Warty")

func check_client(game):
	# Keep the client in a session without entering the login/save flow.
	Bindings.active = Bindings.DEFAULTS.duplicate()
	L.apply("pl")
	game.apply_settings(false)
	game.drops = {1:{"item":"iron_ring~edge~herb","p":Vector2.ZERO},2:{"value":5,"p":Vector2.ZERO}}
	game.sync_drops(game.drops,false)
	var label: Label3D = game.drop_nodes[1].get_node("ItemName")
	var polish := label.text
	L.apply("en")
	Bindings.active.interact = KEY_3
	Bindings.active.skill = KEY_E
	game.apply_settings(false)
	check(game.chest_sign.text == "[3] Training Chest","Zmieniony klawisz skrzyni")
	check(label.text == Gear.title("iron_ring~edge~herb") and polish != label.text,"Nazwa łupu po zmianie języka")
	game.show_error("Masz już postać o tym imieniu.")
	check(game.status.text == "You already have a character with that name.",game.status.text)
	game.receive_notice("Odebrano · 14 złota · 12 PD · 20 złota za duplikat")
	check(game.notice.text == "Claimed · 14 gold · 12 XP · 20 gold for the duplicate",game.notice.text)
	var report := "Warta zaznacza wejście do wyrobiska przy rozstajach."
	game.receive_notice(report)
	check(game.notice.text.contains("Warta marks the mine entrance at the crossroads."),game.notice.text)
	game.panel.in_session = true
	game.add_player(1,{"class_id":"mage","model":20,"id":"locale_test","name":"Talenty"})
	var p: Dictionary = game.players[1]
	Expedition.accept(p.expedition,0)
	game.send_view(1,game.public_players(),[])
	check(game.panel.tracked_npc == Expedition.TRACK and "[3]" in game.hud.objective.text,"Klawisz celu wyprawy · "+game.hud.objective.text)
	check(game.hud.quest_title.text == "The Hollow Veins",game.hud.quest_title.text)
	L.apply("pl")
	game.apply_settings(false)
	game.send_view(1,game.public_players(),[])
	check(game.hud.quest_title.text == Expedition.TITLE and "[3]" in game.hud.objective.text,"Powrót do polskiego celu")
	check(label.text == polish,"Przywrócenie polskiej nazwy łupu")
	check(game.chest_sign.text == "[3] Skrzynia treningowa","Przypisanie klawisza po powrocie do polskiego")
	game.notice_until = 0
	game.receive_notice(report)
	check(game.notice.text == report,"Polski komunikat po zmianie języka")

func run():
	var original := L.selected
	var bindings := Bindings.active.duplicate()
	Bindings.active = Bindings.DEFAULTS.duplicate()
	check_messages()
	var game = load("res://crypt.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	if game.get("hud") and game.get("panel"): check_client(game)
	else: failures.append("Nie udało się uruchomić klienta.")
	game.free()
	Bindings.active = bindings
	L.apply(original)
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Komunikaty serwera, zadania, łupy i zmiana języka w świecie")
	quit(int(not failures.is_empty()))
