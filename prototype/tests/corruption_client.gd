extends SceneTree
## Client input -> dialogue -> server confirmation -> next HUD snapshot.
const Game := preload("res://crypt.gd")
const L := preload("res://language.gd")
const Keys := preload("res://bindings.gd")
const Mill := preload("res://mill_layout.gd")
var game := Game.new()
var failures := PackedStringArray()

func _initialize(): run.call_deferred()

func check(ok: bool, what: String):
	if not ok: failures.append(what)

func key(code: Key):
	var event := InputEventKey.new()
	event.keycode = code
	for pressed in [true,false]:
		event.pressed = pressed
		root.push_input(event,true)

func sync():
	game.send_view(1,game.public_players(),[])

func finish_dialogue():
	for page in 24:
		if not game.scene.visible: return
		key(KEY_R)
	check(false,"Dialogue stalled")

func run():
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	game.set_process(false)
	game.save_path = "user://test_mill_client.cfg"
	L.apply("pl")
	Keys.active = Keys.DEFAULTS.duplicate()
	Keys.active.interact = KEY_R
	Keys.active.skull = KEY_G
	game.equip_starter("mill_client","knight")
	game.add_player(1,{"name":"Iga","id":"mill_client","class_id":"knight","model":19})
	game.chapter.enter(1)
	game.panel.in_session = true
	game.panel.hide()
	var p: Dictionary = game.players[1]
	# Visiting any lectern early is optional. Rebind E, read both languages
	# and reopen after the crown. The checkpoint must never advance.
	var exhibits := 0
	var discoveries := {"gate":44,"relay":4,"orchard":43,"mill":14,"mine":53,
		"graves":51,"crossing":52,"ward":53,"chapel":70}
	for yard: Array in Game.Records.Yards.YARDS:
		var id: String = yard[3]
		if id.is_empty(): continue
		exhibits += 1
		var unlock: int = discoveries[id]
		check(Game.Records.pages(id,unlock-1).size() == 1,"Clue appeared early "+id)
		check(Game.Records.pages(id,unlock).size() == 2,"Missing discovery "+id)
		check(Game.Records.pages(id,73).size() == 2,"Victory appeared early "+id)
		p.p = Game.Records.Yards.doorstep(yard)
		p.trakt_step = 0
		sync()
		check(game.world_action(p).begins_with("Czytaj"),"Missing prompt "+id)
		key(KEY_R)
		check(game.scene.visible and game.scene.lines.size() == 1,"Late text revealed early "+id)
		key(KEY_R)
		check(not game.scene.visible and p.trakt_step == 0,"Reading changed Z01 "+id)
		L.apply("en")
		p.trakt_step = 74
		sync()
		key(KEY_R)
		check(game.scene.visible and game.scene.lines.size() == 3,"Peace entry missing "+id)
		key(KEY_R)
		key(KEY_R)
		check("After the victory" in game.scene.words.text,"Epilogue page missing "+id)
		key(KEY_ESCAPE)
		check(not game.scene.visible and p.trakt_step == 74,"Story changed on close "+id)
		L.apply("pl")
	check(exhibits == 9,"Incomplete exhibits")
	# Investigate in a different order, then leave before confirming.
	p.trakt_step = 2
	p.p = game.Chapter.Sites.SITES[2]
	sync()
	key(KEY_R)
	var board := game.scene.evidence
	key(KEY_3)
	key(KEY_3)
	check(board.seen == [2] and p.trakt_step == 2,"One clue cannot be counted twice")
	key(KEY_ESCAPE)
	check(p.trakt_step == 2 and not game.scene.visible,"No progress on cancel")
	key(KEY_R)
	check(board.seen.is_empty(),"Reopening starts with a clean inspection")
	key(KEY_3)
	key(KEY_1)
	key(KEY_2)
	key(KEY_R)
	check(p.trakt_step == 3 and not game.scene.visible,"Player can follow the bootprints")
	p.trakt_step = 32
	p.p = game.Chapter.Sites.SITES[32]
	sync()
	key(KEY_R)
	board.cards[1].pressed.emit()
	board.cards[2].pressed.emit()
	check(board.progress().contains("7 / 12"),"Two distinct stacks counted")
	board.cards[0].pressed.emit()
	check(board.progress().contains("11 / 12"),"Receipt and the three stacks")
	finish_dialogue()
	check(p.trakt_step == 33,"Missing sack leads to the oven")
	L.apply("en")
	p.trakt_step = 52
	p.p = game.Chapter.Sites.SITES[52]
	sync()
	key(KEY_R)
	key(KEY_1)
	check(board.seen.is_empty() and "Loose pieces" in game.scene.words.text,"A mistake gives a hint without consuming wax")
	key(KEY_2)
	key(KEY_3)
	key(KEY_1)
	check(board.seen.size() == 3 and p.trakt_step == 52,"Memory waits for the conversation")
	finish_dialogue()
	check(p.trakt_step == 53,"Restored seal unlocks the confession")
	L.apply("pl")
	p.p = Mill.HATCH
	p.trakt_step = 13
	sync()
	key(KEY_R)
	check(game.scene.visible and game.scene.speaker.text == "???" and not game.skull,"Whisper without a companion")
	key(KEY_G)
	check(not game.skull and not game.hud.visible,"No early shortcut")
	finish_dialogue()
	sync()
	check(p.trakt_step == 14 and not game.scene.visible,"No repeating the whisper")
	p.trakt_step = 20
	sync()
	key(KEY_R)
	game.next_scene = 0
	sync()
	check(Mill.inside(p.p) and game.scene.visible and game.cellar.relic.visible,"The hatch leads to the prisoner")
	finish_dialogue()
	sync()
	check(p.trakt_step == 21 and not game.scene.visible,"The forced order has ended")
	p.trakt_step = 23
	p.seals = 3
	p.p = Mill.ALTAR + Vector2(0,1.65)
	sync()
	key(KEY_R)
	sync()
	check(p.trakt_step == 24 and not game.hud.slots[4].visible,"Freeing him does not grant him")
	key(KEY_R)
	key(KEY_ESCAPE)
	sync()
	key(KEY_G)
	check(p.trakt_step == 24 and not game.skull and game.hud.visible,"He waits on the pedestal")
	key(KEY_R)
	finish_dialogue()
	sync()
	check(p.trakt_step == 30 and game.hud.slots[4].visible and not game.cellar.relic.visible,"One companion after the choice")
	key(KEY_G)
	key(KEY_R)
	check(game.chatting() and game.skull.listening,"Bindings reach the chat")
	var chat := game.skull_chat
	chat._finish_speaking()
	game.skull._process(0.7)
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	tap.position = game.camera.unproject_position(game.skull.head.global_position)
	root.push_input(tap,true)
	check(chat._taps == 1 and game.skull.mood == "tap" and not game.drawing,"Tap the animated mesh without attacking")
	key(KEY_ESCAPE)
	key(KEY_G)
	check(not game.skull.listening,"Releasing the mouse also releases his gaze")
	p.p = Mill.EXIT
	game.next_scene = 0
	sync()
	check(game.scene.step == 30 and not game.chatting(),"Receipt conversation without opening chat")
	finish_dialogue()
	sync()
	check(p.trakt_step == 31 and not game.scene.visible,"Automatic conversation plays once")
	game.tick += 20
	key(KEY_R)
	sync()
	check(not Mill.inside(p.p) and game.sites.visible,"The surface returns")
	p.trakt_step = 41
	p.count = 0
	p.p = game.sites.HERBS[0]
	sync()
	check(game.sites.has_node("SrebrnikSad") and game.sites.has_node("Srebrnik"),"Two active herbs")
	key(KEY_R)
	sync()
	check(p.count == 1 and game.sites.has_node("SrebrnikSad") and not game.sites.has_node("Srebrnik"),"Clicked first herb")
	check("1/2" in str(game.panel.journal_entries.Zepsucie.steps),"Journal counter")
	p.p = game.sites.HERBS[1]
	sync()
	key(KEY_R)
	sync()
	check(p.count == 0 and p.trakt_step == 42 and not game.sites.has_node("SrebrnikSad"),"Second herb and next step")
	p.trakt_step = 60
	p.p = game.town.point("Strazniczka")
	sync()
	key(KEY_R)
	game.panel.story_requested.emit()
	check(game.scene.next.text == "Jestem gotów" and game.scene.back.visible,"Readiness before siege")
	key(KEY_ESCAPE)
	check(p.trakt_step == 60 and not game.scene.visible,"Can wait")
	key(KEY_R)
	game.panel.story_requested.emit()
	key(KEY_R)
	check(not game.scene.back.visible,"Choice made before the attack")
	finish_dialogue()
	sync()
	check(p.trakt_step == 61,"Attack starts")
	game.clear_world_view()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	game.queue_free()
	await process_frame
	await create_timer(0.25).timeout
	for error in failures: printerr(error)
	if failures.is_empty(): print("OK · Szept, właz, decyzja, gest, kwit i obrona")
	quit(0 if failures.is_empty() else 1)
