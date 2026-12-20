extends SceneTree
## The actual chat pipeline, a new object for each session, and real user:// files.
const Game := preload("res://crypt.gd")
const Memory := preload("res://skull_memory.gd")
const L := preload("res://language.gd")
const SERVER := "ws://localhost:9080"
const ACCOUNT := "fake-account-for-test"
const HERO := "local-memory-hero"
var game := Game.new()
var failures := PackedStringArray()

func _initialize(): run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func begin(step := 50):
	var p: Dictionary = game.players[1]
	p.trakt_step = step
	p.p = game.hearth_site
	game.panel.hide()
	game.panel.in_session = false
	game.entering_character = HERO
	game.send_view(1,game.public_players(),[])
	game.equip(Game.Weapon.SKULL)
	game.open_skull_chat()
	game.skull_chat._installed_ai = false
	check(game.chatting(),"Chat is open")

func ask(text: String) -> String:
	game.skull_chat._send(text)
	check(not game.skull_chat.ai.busy and not game.skull_chat._reply.is_empty(),"No offline reply to "+text)
	return game.skull_chat._reply

func run():
	Memory.remove_character(SERVER,ACCOUNT,HERO,false)
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	game.set_process(false)
	L.apply("pl")
	game.endpoint = SERVER
	game.account.text = ACCOUNT
	game.equip_starter(HERO,"knight")
	game.add_player(1,{"name":"Iga","id":HERO,"class_id":"knight","model":19})
	game.chapter.enter(1)
	game.enemies.clear()
	game.tick = 100
	begin()
	var memory := game.skull_memory
	var chat := game.skull_chat
	check("Paweł" in ask("Mów mi Paweł"),"Nickname")
	check("Łuki" in ask("Zapamiętaj, że lubię łuki.") and memory.notes() == ["lubię łuki"],"Explicit note")
	check("lubię łuki" in ask("Pamiętasz, co pisałem?"),"Recall a preference as a message")
	check("lubię łuki" in ask("Co ci ostatnio napisałem?"),"Skip repeated recall requests")
	ask("Mów krótko")
	check(memory.style() == "short","Hint preference")
	ask("Bez żartów")
	check(not memory.likes_jokes(),"Serious tone")
	var short := ask("Co dalej?")
	check("[" not in short and "wartown" in short and short.length() < 90,"Short hint " + short)
	ask("Ile kosztuje hełm?")
	var path := Memory._path(SERVER,ACCOUNT,HERO,false)
	var disk := FileAccess.get_file_as_string(path)
	check(not ACCOUNT in disk and not HERO in disk and not SERVER in disk,"No credentials or raw identity")
	check(not "Paweł" in str(game.public_players()) and not "łuki" in str(game.players[1]),"Memory never enters a player snapshot")
	game.clear_world_view()
	check(memory.history().is_empty() and chat.ai.history.is_empty(),"No dangling window history")
	for params in [[SERVER,ACCOUNT,"another",false],["ws://another",ACCOUNT,HERO,false],[SERVER,"other",HERO,false],[SERVER,ACCOUNT,HERO,true]]:
		var other := Memory.new()
		other.bind(params[0],params[1],params[2],params[3],50)
		check(other.nickname().is_empty() and other.notes().is_empty() and other.history().is_empty() and other.likes_jokes(),"Isolation")
	game.skull_memory = Memory.new()
	memory = game.skull_memory
	begin()
	check(chat.ai.history.size() == 6 and "Paweł" in chat._reply,"Restored greeting and 3 recent pairs")
	check("hełm" in ask("Co ostatnio pisałem?"),"History after returning")
	check("Paweł" in ask("Jak mam na imię?"),"Nickname after returning")
	check("łuki" in ask("Co lubię?"),"Explicit recall")
	check("lubię łuki" in ask("Co pisałem o łukach?"),"Find earlier topic")
	game.players[1].gold = 21
	game.send_view(1,game.public_players(),[])
	var shop := ask("Co warto kupić?")
	check("łuk" in shop.to_lower() and "18 złota" in shop and "3 złota" in shop,"Personalised live shop quote " + shop)
	check(memory.style() == "short" and not memory.likes_jokes(),"Persisted preferences")
	check("łuki" not in memory.guidance() and "Paweł" not in memory.guidance(),"Preferences contain no quotes")
	chat.memory_button.pressed.emit()
	check(chat.memories.visible and not chat.input_row.visible,"Panel replaces chat")
	chat.memories.changed.emit("enabled",false)
	check(not memory.enabled() and memory.history().is_empty() and chat.ai.history.is_empty(),"Disabling hides existing data")
	chat.toggle_memory()
	ask("Mów mi Ktoś")
	ask("Zapamiętaj, że lubię miecze")
	game.clear_world_view()
	begin()
	check(not memory.enabled() and not "Paweł" in chat._reply,"Disabled on disk")
	chat.toggle_memory()
	chat.memories.changed.emit("enabled",true)
	check(memory.nickname() == "Paweł" and memory.notes() == ["lubię łuki"],"No writes while disabled")
	chat.memories.changed.emit("forget",0)
	check(memory.weapon().is_empty(),"Forgot the shopping preference")
	chat.toggle_memory()
	ask("Zapamiętaj, że mój pies ma na imię Burek.")
	ask("Zapamiętaj, że mój ulubiony kolor to zielony.")
	for i in 12: ask("Kiwnij głową")
	game.clear_world_view()
	begin()
	check(not "Burek" in str(memory.history()),"Old message has expired")
	check("Burek" in ask("Jak się nazywa mój pies?"),"Longer-lived personal note")
	check("zielony" in ask("Jaki jest mój ulubiony kolor?"),"Lookup a different note")
	check("Burek" not in ask("Jak ma na imię mój kot?"),"No unrelated facts")
	chat.toggle_memory()
	chat.memories.changed.emit("clear",true)
	check(chat.ai.history.is_empty() and memory.history().is_empty() and memory.nickname().is_empty(),"Reset profile and visible transcript")
	chat.toggle_memory()
	check("Paweł" not in chat.transcript.get_parsed_text(),"No previous identity after reset")
	game.clear_world_view()
	var standalone := Memory.new()
	standalone.bind(SERVER,ACCOUNT,HERO,false,50)
	check(standalone.history().is_empty() and standalone.style() == "normal" and standalone.likes_jokes(),"Reset survives reload")
	for i in 16:
		standalone.remember("Question %d" % i,"Reply",50,false,"help")
		standalone.add_note("Note %d" % i)
	standalone.remember("Who were you?","secret",53,false,"lore")
	check(standalone.history().size() == 12 and standalone.notes().size() == 6,"Bounded history")
	standalone.bind(SERVER,ACCOUNT,HERO,false,50)
	check("secret" not in str(standalone.history()) and standalone.recent("help",50) > 0,"Earlier save cannot relive a future scene")
	Memory.remove_character(SERVER,ACCOUNT,HERO,false)
	check(not FileAccess.file_exists(path),"Remove local data with hero")
	game.queue_free()
	await process_frame
	await create_timer(0.25).timeout
	for failure in failures: printerr(failure)
	if failures.is_empty(): print("OK · Pamięć lokalna, powrót, historia, podpowiedzi i prywatność")
	quit(0 if failures.is_empty() else 1)
