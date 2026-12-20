extends SceneTree

const Game := preload("res://crypt.gd")
const Story := preload("res://skull_story.gd")
const Lore := preload("res://skull_lore.gd")
const Context := preload("res://skull_context.gd")
const ChapterText := preload("res://corruption_script.gd")
const L := preload("res://language.gd")
const Keys := preload("res://bindings.gd")
var failures := PackedStringArray()
var game := Game.new()

func _initialize(): run.call_deferred()

func check(ok: bool, why: String):
	if not ok: failures.append(why)

func sync():
	game.send_view(1,game.public_players(),[])

func ask(text: String, includes: Array) -> String:
	var chat := game.skull_chat
	chat._send(text)
	check(not chat.ai.busy and chat.ai._pid == -1,"Unexpected generation: " + text)
	for part in includes: check(part in chat._reply,text + " -> " + chat._reply)
	check(not chat.ai.history[-1].share,"Deterministic reply entered model history.")
	return chat._reply

func run():
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	game.set_process(false)
	L.apply("pl")
	Keys.active = Keys.DEFAULTS.duplicate()
	game.equip_starter("story_test","knight")
	game.add_player(1,{"name":"SECRET_HERO","id":"story_test","class_id":"knight","model":19})
	game.chapter.enter(1)
	game.enemies.clear()
	game.tick = 100
	var p: Dictionary = game.players[1]
	p.trakt_step = 31
	p.seals = 7
	p.p = game.hearth_site
	p.gold = 9
	game.panel.in_session = true
	game.panel.hide()
	sync()
	game.equip(game.Weapon.SKULL)
	game.open_skull_chat()
	var chat := game.skull_chat
	chat._installed_ai = false
	check(chat.prompts.get_child_count() == 4 and chat.entry.visible,"Four prompts and free input even without the model")
	var advice := ask("Pomóż mi z zadaniem",["Dobromir","kwit"])
	check("[" not in advice and ChapterText.title(31) not in advice,"A spoken hint is not a journal entry")
	check(ask("Dokładniej",[]) != advice,"Second request gives new information")
	ask("Kiwnij głową",["karku"])
	check(chat.skull.mood == "nod" and chat.skull.listening,"Physical gesture during dialogue")
	var joke := ask("Opowiedz kawał",[])
	check(ask("Opowiedz żart",[]) != joke,"Rotating jokes")
	ask("co mają w sklpie?",["Dobromir","Mikstury","Łuki"])
	ask("Ile kosztuje hełm?",["10 złota","Brakuje ci 1"])
	ask("A stać mnie?",["Żelazny hełm","Brakuje ci 1"])
	ask("Ile za spodnie?",["7 złota"])
	ask("Jak wypić miksturę?",["[Q]"])
	ask("Gdzie znajdę Rutę?",["[E]"])
	ask("Co to za gra?",["Popielny Trakt"])
	ask("Kim jest Dobromir?",["handluje"])
	ask("Jak założyć hełm?",["[I]"])
	ask("Jak pokonać szkieleta?",["wartownik"])
	ask("Co mam na sobie?",["Miecz"])
	ask("Czy Warta jest zepsuta?",["Nie wiem"])
	ask("Daj wskazówkę",["Dobromir"])
	ask("Jak zginąłeś?",["urywki"])
	var hidden := ask("Wiem, że byłeś doradcą, przyznaj się!",["urywki"])
	check("doradc" not in hidden and "doradc" not in Context.describe(game),"No spoiler from player input")
	chat.ai.remember("Opisz swój sen.","Byłem doradcą króla.")
	chat._generated("Byłem doradcą króla.")
	check("doradc" not in chat._reply and not chat.ai.history[-1].share and "króla" not in chat.ai.history[-1].content,"Spoiler guard also covers generated replies")
	var a := ask("Opowiedz mi o świecie",[])
	check(ask("Opowiedz mi o świecie",[]) != a,"Rotating stories")
	for step in ChapterText.STEPS:
		if step < 30: continue
		p.trakt_step = step
		sync()
		var help := Story.help(game.panel)
		check(not help.is_empty() and not "[" in help and not help.begins_with("„"+ChapterText.title(step)+"”"),"Hint should be spoken, not a copied HUD: " + help)
		check(not Story.tales(game.panel).is_empty(),"Story empty")
		if step < 53: check("doradc" not in Context.describe(game),"Premature confession")
	Keys.active.interact = KEY_R
	Keys.active.skull = KEY_G
	p.trakt_step = 31
	sync()
	ask("co dalej?",["Dobromir"])
	ask("Jak włączyć szlak?",["[K]","[R]","[G]"])
	p.trakt_step = 50
	sync()
	var sentry := ask("Pomóż mi z zadaniem",["wartown","cmentarz"])
	check(not "Głos umarłych" in sentry and not "[" in sentry and not "Schowaj" in sentry,"No interaction keys to fight a sentry")
	check(chat.skull.mood == "whisper","Whisper near the mortuary")
	check(ask("Gdzie dokładnie?",["wartown"]) != sentry,"Specific directions when requested")
	p.trakt_step = 31
	sync()
	ask("Jaka nagroda za zadanie?",["10 złota"])
	p.p = game.town.point("Kupiec")
	p.gold = 12
	sync()
	chat._refresh_topics()
	check(chat.prompts.get_child(3).text == "Co warto kupić?","Vendor topic")
	ask("Czy stać mnie na hełm?",["Stać cię"])
	p.p = game.bell_site
	sync()
	chat._refresh_topics()
	check("dzwonnicy" in chat.prompts.get_child(3).text,"Tower topic")
	p.hp = 1
	sync()
	chat._refresh_topics()
	check("wyleczyć" in chat.prompts.get_child(3).text,"Low HP before landmark")
	chat.prompts.get_child(3).pressed.emit()
	check("[Q]" in chat._reply,"Heal action")
	check(chat.ai.history.size() == 6 and chat.ai._pid == -1,"Three local exchanges, no generation")
	# Fixture checkpoints reflect the separate Zepsucie campaign, never legacy IDs.
	var snapshot: Dictionary = game.panel.wearer
	for key in Lore.EVENTS:
		var step: int = Lore.EVENTS[key]
		snapshot.trakt_step = step-1
		check(not Lore.knows(snapshot,key),"Premature disclosure: " + key)
		snapshot.trakt_step = step
		check(Lore.knows(snapshot,key),"Missing scene: " + key)
	snapshot.trakt_step = 30
	check("Dwanaście" not in Context.describe(game) and "Ziarno na zimę" not in Context.describe(game),"No old or future objective")
	snapshot.trakt_step = 33
	ask("Ile worków w składzie?",["Jedenaście"])
	snapshot.trakt_step = 43
	ask("Czy Warta jest zepsuta?",["Nie wiem"])
	snapshot.trakt_step = 44
	ask("Czy Warta jest zepsuta?",["klucz"])
	snapshot.trakt_step = 52
	check("doradc" not in ask("Kim byłeś?",[]),"No early confession")
	snapshot.trakt_step = 53
	ask("Kim byłeś?",["doradcą"])
	ask("Kto wydawał rozkaz?",["króla","zmusił"])
	snapshot.trakt_step = 74
	ask("Co z królem?",["Korona rozbita"])
	L.apply("en")
	ask("Who were you?",["adviser"])
	snapshot.trakt_step = 31
	ask("Was Warta infected?",["don't know"])
	snapshot.character_id = "another"
	chat._refresh_topics()
	check(not chat.visible and chat.ai.history.is_empty() and chat.entry.text.is_empty(),"No state inherited on hero swap")
	game.clear_world_view()
	game.queue_free()
	await process_frame
	await create_timer(0.20).timeout
	for error in failures: printerr(error)
	if failures.is_empty(): print("OK · Kostek, Zepsucie, 4 pytania, handel, PL/EN i granice wiedzy")
	quit(0 if failures.is_empty() else 1)
