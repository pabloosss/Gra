extends SceneTree

const Menu := preload("res://crypt_menu.gd")
const Talents := preload("res://talents.gd")
var requests: Array[String] = []
var failures := PackedStringArray()

func _initialize(): run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func hover(button: Button):
	var motion := InputEventMouseMotion.new()
	motion.position = button.get_global_rect().get_center()
	root.push_input(motion,true)

func click(button: Button):
	hover(button)
	var event := InputEventMouseButton.new()
	event.position = button.get_global_rect().get_center()
	event.button_index = MOUSE_BUTTON_LEFT
	for down in [true,false]:
		event.pressed = down
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		root.push_input(event,true)

func run():
	root.disable_3d = true
	root.size = Vector2i(1920,1080)
	var menu := Menu.new()
	root.add_child(menu)
	menu.setup(LineEdit.new(),LineEdit.new(),Label.new(),func(): pass)
	menu.in_session = true
	menu.home()
	var p := {"p":Vector2(9,15),"hp":5,"xp":80,"talents":[],"talent_training":false}
	menu.wearer = p
	menu.item_requested.connect(func(command): requests.append(command))
	menu.resume_requested.connect(func(): requests.append("resume"))
	menu.open_talents()
	menu.update_inventory(p)
	var panel := menu.tree_panel
	var initial_points := panel.points.text
	check(panel.buttons.size() == 12 and panel.reset.disabled,"Trzy gałęzie po cztery talenty, pustego drzewka nie można zresetować.")
	for scale in [0.8,1.0,1.2]:
		root.content_scale_factor = scale
		for i in 4: await process_frame
		var before := menu.card.get_global_rect()
		panel.notice.text = "Nie udało się zapisać talentów. Spróbuj ponownie."
		for i in 3: await process_frame
		check(menu.card.get_global_rect() == before,"Komunikat z serwera nie przesuwa drzewka.")
		panel.notice.text = ""
		for id in Talents.NODES:
			var node: Button = panel.buttons[id]
			hover(node)
			menu.update_inventory(p)
			for i in 3: await process_frame
			var context := "%s, %.0f%%" % [id,scale*100]
			check(panel.selected == id and panel.description.text == Talents.NODES[id].text,"Podgląd po najechaniu · "+context)
			var reason := Talents.blocked(p,id)
			check(panel.learn.disabled == (not reason.is_empty()),"Dostępność talentu · "+context)
			if not reason.is_empty(): check(panel.requirement.text == reason,"Wymagania talentu · "+context)
			check(root.get_visible_rect().encloses(menu.card.get_global_rect()),"Drzewko z opisem mieści się na ekranie · "+context)
			check(node.get_global_rect().encloses(node.caption.get_global_rect()),"Podpis mieści się w przycisku · "+context)
	panel.buttons.breath.grab_focus()
	check(panel.description.text == Talents.NODES.breath.text,"Klawiatura pozwala podejrzeć też zablokowany talent.")
	panel.buttons.dodge.grab_focus()
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	for down in [true,false]:
		enter.pressed = down
		root.push_input(enter,true)
	await process_frame
	check(panel.learn.has_focus() and requests.is_empty(),"Pierwszy Enter podświetla przycisk nauki bez wydania punktu.")
	click(panel.buttons.echo)
	click(panel.learn)
	check(requests.is_empty(),"Podgląd i zablokowany talent nie wysyłają poleceń.")
	click(panel.buttons.twin)
	hover(panel.buttons.bleed)
	click(panel.learn)
	check(requests == ["talent/learn/twin"] and p.talents.is_empty(),"Przejście nad innym talentem zachowuje wybór, decyzja należy do serwera.")
	p.talents.append("twin")
	menu.update_inventory(p)
	check(panel.learn.disabled and not panel.reset.disabled and panel.points.text != initial_points,"Serwer potwierdził przydział punktu.")
	click(panel.reset)
	for i in 3: await process_frame
	check(panel.confirm.is_visible_in_tree() and root.get_visible_rect().encloses(menu.card.get_global_rect()),"Widoczna prośba o potwierdzenie resetu.")
	click(panel.cancel)
	check(requests.size() == 1,"Anulowanie zachowuje punkty.")
	click(panel.reset)
	for i in 3: await process_frame
	click(panel.confirm)
	check(requests == ["talent/learn/twin","talent/reset"] and p.talents == ["twin"],"Reset wymaga potwierdzenia gracza i odpowiedzi serwera.")
	p.talents.clear()
	menu.update_inventory(p)
	check(panel.reset.disabled and not panel.learn.disabled and panel.points.text == initial_points,"Po resecie można ponownie wybrać pierwszy talent.")
	click(panel.back)
	check(requests.back() == "resume","Powrót do gry.")
	menu.queue_free()
	await process_frame
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Drzewko talentów, wymagania, podgląd, potwierdzenie i skala UI")
	quit(0 if failures.is_empty() else 1)
