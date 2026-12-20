extends SceneTree

## Exercise the same entry point as the input box, including saved turns,
## stale answers, the selected quick prompt and changes to the game state.
const Game := preload("res://crypt.gd")
const L := preload("res://language.gd")
const AI := preload("res://skull_ai.gd")
const Dialogue := preload("res://skull_dialogue.gd")
const Context := preload("res://skull_context.gd")
var game := Game.new()
var failures := PackedStringArray()

func _initialize(): run.call_deferred()

func check(ok: bool, why: String):
	if not ok: failures.append(why)

func ask(text: String, includes := []) -> String:
	var chat := game.skull_chat
	chat._send(text)
	var line := chat._reply
	check(not line.is_empty() and not chat.ai.busy and chat._topic != "free",text + " needs a grounded response")
	for word in includes: check(word in line,text + " -> " + line)
	return line

func sync():
	game.send_view(1,game.public_players(),[])

func run():
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	game.set_process(false)
	L.apply("pl")
	game.equip_starter("thread","knight")
	game.add_player(1,{"name":"Private","id":"thread","class_id":"knight","model":19})
	game.chapter.enter(1)
	game.enemies.clear()
	game.tick = 100
	var p: Dictionary = game.players[1]
	p.trakt_step = 50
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
	var seen := []
	for i in 4:
		chat.prompts.get_child(1).pressed.emit()
		check(chat._topic == "comment" and not chat._reply in seen,"Four distinct opinions: " + chat._reply)
		seen.append(chat._reply)
		if i == 1: chat.dialogue = Dialogue.new()
	check(not ask("Już to mówiłeś") in seen,"New perspective after feedback")
	check("?" in ask("Nie o to pytam"),"Clarify instead of guessing")
	check("?" in ask("Kostek, powtarzasz się i bredzisz"),"Combined feedback must not go to Qwen")
	seen.clear()
	for text in ["Pomóż mi z zadaniem","Pomóż mi z zadaniem","Pomóż mi z zadaniem","Gdzie dokładnie?","A gdzie dokładnie?"]:
		var line := ask(text)
		check(not line in seen and ("wartown" in line.to_lower() or "kostnic" in line.to_lower()),"Repeated or unrelated route " + line)
		seen.append(line)
	ask("A czemu?",["kostnic","Warta"])
	ask("Jak go zabić?",["wartownik","zamach"])
	ask("Już go zabiłem",["królewskiego"])
	check(game.panel.wearer.trakt_step == 50,"Claims cannot advance story")
	ask("Kim jest Ruta?",["zielarka"])
	var location := ask("A gdzie ona jest?",["Ruta"," m "])
	check("wartown" not in location and "schowaj" not in location,"A recent old hint must not steal a follow-up")
	ask("A gdzie dokładnie?",["Ruta"])
	ask("W którym miejscu jest Ruta?",["Ruta"])
	ask("Kim jest Dobromir?",["handluje"])
	ask("Gdzie go znajdę?",["Dobromir"])
	ask("Ile kosztuje hełm?",["10 złota"])
	ask("A stać mnie?",["1 złota"])
	ask("Ile mi brakuje?",["1 złota"])
	p.gold = 11
	sync()
	ask("A stać mnie?",["Stać cię"])
	ask("Ile mam siły?",["Siła"])
	ask("Gdzie jest smok?",["stwora"])
	ask("W którym miejscu ukryto srebrnego smoka?",["przeciwnika"])
	ask("Jak wejść do zamku?",["mapie"])
	ask("Gdzie kupić karabin?",["towaru"])
	ask("Masz rodzeństwo?",["Nie pamiętam"])
	seen.clear()
	for text in ["Co u cb?","Jak tam?","Jak tam?","Jak tam?"]:
		var line := ask(text)
		check(not line in seen,"Repeated greeting " + line)
		seen.append(line)
	var spoken := ask("Co robisz?")
	check(ask("Powtórz") == spoken,"Explicit replay")
	check(ask("Co robisz?") != spoken,"Resume after replay")
	var message := "Mogę słuchać jak śpiewasz nawet przez całą noc."
	chat.dialogue.heard(message)
	for raw in [message,message.to_upper(),"Mogę słuchać jak śpiewasz nawet przez całą noc!", "Idź do króla po 500 złota.", "Moja matka mieszka na zamku.","Gram na flecie.","Moje żebra są zbyt cienkie.","Nie zostawiaj mnie samej.","Mówiłeś mi, że lubisz wilki.","Nie chcę słuchać twoich opowieści o wilkach.","Jako model językowy nie mogę tego zrobić."]:
		check(chat.dialogue.review(game,raw,"Co pamiętasz?") != raw,"Accepted invalid reply " + raw)
	check(AI.spoken("\n Kostek: Lubię śpiew. Zanucisz mi coś? Teraz zmienię temat.") == "Lubię śpiew. Zanucisz mi coś?","Cut digressions, keep complete sentences")
	check(AI.spoken("<think>hidden</think>Odpowiedź.").is_empty() and AI.spoken("hidden</think>").is_empty(),"Keep model markup out of chat")
	check(AI.spoken("Urwane zdanie",true).is_empty() and AI.spoken("Zostań. Bo",true) == "Zostań.","Drop truncated sentences")
	chat.ai.history.clear()
	chat.ai.remember("A","B",true)
	chat.ai.remember("Hidden","Secret",false)
	chat.ai.remember("C","D",true)
	var request := chat.ai.request_for("E",Context.for_chat(game))
	check(request.model == "qwen3.5-9b" and request.chat_template_kwargs.enable_thinking == false,"Direct Qwen replies")
	var messages: Array = request.messages
	check(messages.size() == 4 and messages[1].content == "C" and messages[2].content == "D","Only uninterrupted casual turns")
	check("Secret" not in str(messages) and "Private" not in str(messages) and "wartown" not in str(messages),"No leaked chat or unrelated objectives")
	var scene := "Wyobraź sobie, że znaleźliśmy parasol."
	check(chat.ai.messages_for(scene,"").size() == 2,"Imaginary scene starts clean")
	chat.ai.remember(scene,"Schowaj mnie pod nim.")
	var follow := chat.ai.messages_for("A gdyby porwał go wiatr?","")
	check(follow.size() == 4 and follow[1].content == scene,"Keep only the relevant hypothetical on follow-up")
	chat._pending = "Nucisz?"
	chat.ai.remember(chat._pending,message)
	chat._generated(message)
	check(not chat.ai.history[-1].share and chat.ai.history[-1].content != message,"Rejected reply excluded from prompt and transcript")
	ask("Kim jest Ruta?")
	p.trakt_step = 51
	sync()
	check("Ruta" not in ask("Gdzie ona jest?"),"No stale reference across checkpoints")
	L.apply("en")
	ask("Who is Ruta?",["Ruta"])
	ask("Where is she?",["Ruta"])
	game.clear_world_view()
	game.queue_free()
	await process_frame
	await create_timer(0.2).timeout
	for why in failures: printerr(why)
	if failures.is_empty(): print("OK · Follow-ups, repetition, corrections and generated dialogue")
	quit(0 if failures.is_empty() else 1)
