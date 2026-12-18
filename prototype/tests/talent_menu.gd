extends SceneTree

const Menu := preload("res://crypt_menu.gd")
const Talents := preload("res://talents.gd")
const Classes := preload("res://hero_classes.gd")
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
	# A cosmetic model override must not choose a different profession's talents.
	var p := {"p":Vector2(9,15),"hp":5,"xp":80,"model":22,"talents":[],"talent_training":false,"class_id":"barbarian"}
	menu.wearer = p
	menu.item_requested.connect(func(command): requests.append(command))
	menu.resume_requested.connect(func(): requests.append("resume"))
	menu.open_talents()
	menu.update_inventory(p)
	var panel := menu.tree_panel
	for role in Classes.IDS:
		p.class_id = role
		menu.update_inventory(p)
		check(panel.profession.text == Classes.title(p),"Nazwa klasy w nagłówku · " + role)
		var paths := Talents.trees(p)
		check(paths.size() == 2 and panel.buttons.size() == 12 and panel.reset.disabled,
			"Dwie gałęzie i dwanaście talentów · " + role)
		for path in paths:
			check(panel.buttons.has_all(path.slots.keys()),"Widoczne talenty gałęzi · " + path.title)
		for key in Talents.NODES:
			if not panel.buttons.has(key):
				panel.choose(key)
				panel.learn_selected()
				check(panel.selected != key and requests.is_empty(),"Nie można wybrać talentu innej klasy · " + key)
				break
		for scale in [0.8,1.0,1.2]:
			root.content_scale_factor = scale
			for i in 4: await process_frame
			var before := menu.card.get_global_rect()
			var occupied: Array[Rect2] = []
			for button: Button in panel.buttons.values():
				var rect := button.get_global_rect()
				check(panel.branches.get_global_rect().encloses(rect),"Ikona leży wewnątrz drzewka · "+button.caption.text)
				for other in occupied:
					check(not rect.intersects(other),"Przyciski nie mogą na siebie zachodzić · "+button.caption.text)
				occupied.append(rect)
			panel.notice.text = "Nie udało się zapisać talentów. Spróbuj ponownie."
			for i in 3: await process_frame
			check(menu.card.get_global_rect() == before,"Komunikat z serwera nie przesuwa drzewka.")
			panel.notice.text = ""
			for id in panel.buttons:
				var node: Button = panel.buttons[id]
				hover(node)
				menu.update_inventory(p)
				for i in 3: await process_frame
				var context := "%s · %s, %.0f%%" % [p.class_id,id,scale*100]
				check(menu.card.get_global_rect() == before and panel.description.get_line_count() <= 2,
					"Podgląd nie przesuwa drzewka · "+context)
				check(panel.portrait.talent == id and panel.selected == id and panel.description.text == Talents.node(p,id).text,"Podgląd po najechaniu · "+context)
				var reason := Talents.blocked(p,id)
				check(panel.learn.disabled == (not reason.is_empty()),"Dostępność talentu · "+context)
				if not reason.is_empty(): check(panel.requirement.text == reason,"Wymagania talentu · "+context)
				check(root.get_visible_rect().encloses(menu.card.get_global_rect()),"Drzewko z opisem mieści się na ekranie · "+context)
				check(node.get_global_rect().encloses(node.caption.get_global_rect()),"Podpis mieści się w przycisku · "+context)
		var root_id: String = paths[0].slots.keys()[0]
		click(panel.buttons[root_id])
		click(panel.learn)
		check(requests == ["talent/learn/" + root_id] and p.talents.is_empty(),"Wysłano właściwy talent klasy · " + role)
		requests.clear()
	p.class_id = "mage"
	menu.update_inventory(p)
	for i in 4: await process_frame
	var initial_points := panel.points.text
	panel.buttons.nova.grab_focus()
	var arrow := InputEventKey.new()
	arrow.keycode = KEY_RIGHT
	for down in [true,false]:
		arrow.pressed = down
		root.push_input(arrow,true)
	await process_frame
	check(panel.buttons.prism.has_focus(),"Strzałka w prawo przechodzi między drzewkami w ostatnim rzędzie.")
	panel.buttons.shatter.grab_focus()
	check(panel.description.text == Talents.node(p,"shatter").text,"Klawiatura pozwala podejrzeć też zablokowany talent.")
	panel.buttons.frost.grab_focus()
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
	hover(panel.buttons.frost)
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
	menu.home()
	await process_frame
	check(menu.header.get_child_count() == 1,"Po wyjściu z drzewka pasek talentów znika z nagłówka.")
	menu.queue_free()
	await process_frame
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Drzewko talentów, wymagania, podgląd, potwierdzenie i skala UI")
	quit(0 if failures.is_empty() else 1)
