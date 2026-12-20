extends SceneTree

const Game := preload("res://crypt.gd")
const Bindings := preload("res://bindings.gd")
const L := preload("res://language.gd")
var game := Game.new()
var failures := PackedStringArray()

func _initialize(): run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func key(code: Key):
	var event := InputEventKey.new()
	event.keycode = code
	for down in [true,false]:
		event.pressed = down
		root.push_input(event,true)

func mouse(button: MouseButton, down: bool):
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = down
	root.push_input(event,true)

func sync():
	game.send_view(1,game.public_players(),[])

func run():
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	game.set_process(false)
	L.apply("pl")
	Bindings.active = Bindings.DEFAULTS.duplicate()
	game.equip_starter("test","knight")
	game.add_player(1,{"name":"Iga","id":"test","class_id":"knight","model":19})
	game.chapter.enter(1)
	game.enemies.clear()
	game.tick = 100
	var p: Dictionary = game.players[1]
	p.p = Vector2(0,-6)
	game.panel.prefs.set_value("game","effects",0)
	game.panel.prefs.set_value("game","skull_volume",55)
	game.panel.in_session = true
	game.panel.hide()
	sync()
	check(not game.skull and not game.skull_chat,"Bez wyjmowania czaszki nie ładujemy modelu ani rozmowy.")
	key(KEY_5)
	check(not game.skull and not game.hud.slots[4].visible,"Nowy bohater nie zna jeszcze Kostka.")
	p.trakt_step = 31
	p.seals = 7
	sync()
	mouse(MOUSE_BUTTON_LEFT,true)
	key(KEY_5)
	mouse(MOUSE_BUTTON_LEFT,false)
	sync()
	check(game.skull.visible and not game.arms.visible and not game.sword.visible and not game.held_fire.visible,"Czaszka zastępuje oba zestawy dłoni.")
	check(not game.drawing and not game.strike_pending and not game.aim.visible,"Przerwane ładowanie nie wyzwala ataku.")
	check(game.hud.belt_keys[4].text == "5" and game.hud.chosen_weapon == 4 and not game.hud.spark,"Piąte pole paska.")
	check(game.hud.prompt_text.text == "Porozmawiaj z czaszką","Podpowiedź rozmowy ma pierwszeństwo.")
	game.skull._process(0.7)
	check(game.skull.eyes.scale.y > 0.9 and game.skull.halo.albedo_color.a > 0.4,"Zapalenie oczu.")
	key(KEY_2)
	check(not game.skull.visible and game.arms.visible and game.held_fire.visible,"Bezpośredni powrót do magii.")
	game.arms.gesture(&"potion")
	key(KEY_5)
	check(not game.arms.visible and game.arms.action.is_empty(),"Mikstura nie zostaje w dłoni.")
	key(KEY_5)
	check(game.held_fire.visible and not game.skull.visible,"Powrót do poprzedniego przedmiotu.")
	key(KEY_5)
	mouse(MOUSE_BUTTON_RIGHT,true)
	check(not game.guard_down,"Czaszka nie uruchamia gardy.")
	mouse(MOUSE_BUTTON_RIGHT,false)
	mouse(MOUSE_BUTTON_LEFT,true)
	mouse(MOUSE_BUTTON_LEFT,false)
	check(game.chatting() and not game.drawing,"LPM otwiera rozmowę.")
	key(KEY_ESCAPE)
	check(not game.chatting() and game.skull.visible and not game.panel.visible,"Esc zamyka samą rozmowę.")
	p.p = game.hearth_site
	sync()
	key(KEY_E)
	check(game.chatting() and game.in_refuge and not game.hud.prompt.visible,"Rozmowa w osadzie przy ognisku.")
	var chat := game.skull_chat
	for code in [KEY_K,KEY_J,KEY_T,KEY_M,KEY_E,KEY_I,KEY_C,KEY_1,KEY_2,KEY_5]:
		key(code)
	check(game.chatting() and not game.panel.visible and game.skull.visible,"Pisanie nie włącza akcji, menu ani broni.")
	check(chat.ai._pid == -1 and not chat.ai.setup.is_installing(),"Samo otwarcie okna niczego nie pobiera ani nie uruchamia.")
	check(is_equal_approx(chat.voice.volume_linear,0.55),"Głos ma własną głośność niezależną od dźwięków walki.")
	chat._speak("Witaj. [b]Brak znaczników[/b]")
	var first := chat.voice.stream
	check(chat.voice.playing and first is AudioStreamOggVorbis and first.get_length() < 1.3,"Krótki szept rozpoczyna odpowiedź.")
	chat.voice.stop()
	chat._process(0.1)
	game.skull._process(0.15)
	check(game.skull.talking and game.skull.speech > 0 and game.skull.jaw.rotation.x > 0.05,"Ruch żuchwy podczas mowy.")
	for i in 30: chat._process(0.1)
	check(not chat.voice.playing,"Litery i przerwy między zdaniami nie ponawiają szeptu.")
	check(not game.skull.talking and "[b]" in chat.transcript.get_parsed_text(),"Zakończono mowę. Tekst modelu jest zwykłym tekstem.")
	chat._speak("Kolejna odpowiedź.")
	check(chat.voice.playing and chat.voice.stream != first,"Kolejne wypowiedzi mają różne szepty.")
	key(KEY_ESCAPE)
	check(not chat.voice.playing,"Zamknięcie rozmowy ucisza szept.")
	game.panel.prefs.set_value("game","skull_volume",0)
	key(KEY_E)
	chat._speak("Cisza.")
	check(not chat.voice.playing and game.skull.talking,"Po wyciszeniu działa sama animacja.")
	if "--test-qwen" in OS.get_cmdline_user_args():
		await test_model()
	p.hp = 0
	sync()
	check(not game.chatting() and not game.skull.visible and not game.skull.talking,"Śmierć zamyka rozmowę i chowa czaszkę.")
	game.clear_world_view()
	check(chat.ai.history.is_empty() and chat.ai._pid == -1 and chat.entry.text.is_empty(),"Wylogowanie kończy proces i czyści pamięć.")
	game.queue_free()
	await process_frame
	await create_timer(0.18).timeout
	for error in failures: printerr(error)
	if failures.is_empty(): print("OK · Czaszka, dłonie, walka, rozmowa, HUD i powrót do gry")
	quit(0 if failures.is_empty() else 1)

# Requires pre-installed files. No tests download or install anything.
func test_model():
	var chat := game.skull_chat
	if not chat.ai.setup.is_installed():
		failures.append("Brak lokalnego modelu Qwen 3.5 9B.")
		return
	chat.entry.text = "Kostku, a gdybyś mógł latać?"
	chat.entry.grab_focus()
	key(KEY_ENTER)
	check(chat.ai.busy and game.skull.thinking,"Oczekiwanie na odpowiedź Qwen 3.5 9B.")
	while chat.ai.busy: await process_frame
	check(not chat.ai.history.is_empty() and chat.ai.history[-1].share and game.skull.talking
		and chat._reply == chat.ai.history[-1].content and not chat._reply.is_empty(),
		"Swobodna odpowiedź Qwen po kontroli treści i animacja mowy.")
	print("Kostek · ",chat._reply)
	chat.entry.text = "Opowiedz coś jeszcze."
	key(KEY_ENTER)
	check(chat.ai.busy,"Enter wysyła również następne pytanie.")
	key(KEY_ESCAPE)
	check(not chat.ai.busy and chat.ai._pid == -1 and not game.skull.thinking,"Przerwanie generowania.")
	key(KEY_E)
