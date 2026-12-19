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

func click(button: Button, right := false, double := false):
	hover(button)
	var event := InputEventMouseButton.new()
	event.position = button.get_global_rect().get_center()
	event.button_index = MOUSE_BUTTON_RIGHT if right else MOUSE_BUTTON_LEFT
	var mask := MOUSE_BUTTON_MASK_RIGHT if right else MOUSE_BUTTON_MASK_LEFT
	for down in [true,false]:
		event.pressed = down
		event.double_click = double and down
		event.button_mask = mask if down else 0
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
		check(paths.size() == 3 and panel.buttons.size() == 30 and panel.reset.disabled,
			"Trzy gałęzie i trzydzieści talentów · " + role)
		for path in paths:
			check(path.slots.size() == 10 and panel.buttons.has_all(path.slots.keys()),"Widoczne talenty gałęzi · " + path.title)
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
			for branch in panel.branches.get_children():
				check(branch.total.text == "0 / 30" and not branch.heading.get_global_rect().intersects(branch.total.get_global_rect()),
					"Licznik mieści się obok nazwy gałęzi · "+branch.heading.text)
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
				await process_frame
				var context := "%s · %s, %.0f%%" % [p.class_id,id,scale*100]
				check(menu.card.get_global_rect() == before and panel.description.get_line_count() <= 2,
					"Podgląd nie przesuwa drzewka · "+context)
				check(panel.portrait.talent == id and panel.selected == id and panel.description.text == Talents.node(p,id).text,"Podgląd po najechaniu · "+context)
				var reason := Talents.blocked(p,id)
				check(panel.learn.disabled == (not reason.is_empty()),"Dostępność talentu · "+context)
				if not reason.is_empty(): check(panel.requirement.text == reason,"Wymagania talentu · "+context)
				check(root.get_visible_rect().encloses(menu.card.get_global_rect()),"Drzewko z opisem mieści się na ekranie · "+context)
				check(node.get_global_rect().encloses(node.caption.get_global_rect()),"Podpis mieści się w przycisku · "+context)
			# Long consecutive ranks must not move any clickable node either.
			p.xp = 600
			for key in paths[0].slots.keys():
				for i in 2: p.talents.append(key)
			menu.update_inventory(p)
			for id in paths[0].slots:
				hover(panel.buttons[id])
				await process_frame
				check(panel.current.visible and panel.current.text.ends_with(Talents.describe(p,id,2)),
					"Widać efekt obecnej rangi · " + id)
				check(panel.description.text.ends_with(Talents.describe(p,id,3)), "Widać efekt kolejnej rangi · " + id)
				check(menu.card.get_global_rect() == before and panel.current.get_line_count() <= 2 and panel.description.get_line_count() <= 2,
					"Porównanie rang nie przesuwa drzewka · " + id)
			p.talents.clear()
			p.xp = 80
			menu.update_inventory(p)
		var root_id: String = paths[0].slots.keys()[0]
		click(panel.buttons[root_id])
		click(panel.learn)
		check(requests == ["talent/learn/" + root_id + "/0"] and p.talents.is_empty(),"Wysłano właściwy talent klasy · " + role)
		requests.clear()
	p.class_id = "mage"
	menu.update_inventory(p)
	for i in 4: await process_frame
	var initial_points := panel.points.text
	var paths := Talents.trees(p)
	panel.buttons[paths[0].slots.keys()[-1]].grab_focus()
	var arrow := InputEventKey.new()
	arrow.keycode = KEY_RIGHT
	for down in [true,false]:
		arrow.pressed = down
		root.push_input(arrow,true)
	await process_frame
	check(panel.buttons[paths[1].slots.keys()[-1]].has_focus(),"Strzałka w prawo przechodzi między drzewkami w ostatnim rzędzie.")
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
	check(requests == ["talent/learn/twin/0"] and p.talents.is_empty(),"Przejście nad innym talentem zachowuje wybór, decyzja należy do serwera.")
	p.talents.append("twin")
	menu.update_inventory(p)
	check(not panel.learn.disabled and not panel.refund.disabled and not panel.reset.disabled and panel.points.text != initial_points,
		"Serwer potwierdził pierwszą rangę.")
	check(panel.buttons.twin.rank == 1 and panel.branches.get_child(0).total.text == "1 / 30","Ranga i licznik gałęzi.")
	click(panel.buttons.twin)
	click(panel.buttons.twin,false,true)
	check(requests == ["talent/learn/twin/0","talent/learn/twin/1"] and p.talents == ["twin"],
		"Dwuklik wysyła jedno polecenie z obecną rangą.")
	p.talents.append("twin")
	menu.update_inventory(p)
	click(panel.refund)
	check(requests.back() == "talent/refund/twin/2" and p.talents.size() == 2,"Przycisk zwraca jedną rangę na serwerze.")
	p.talents.pop_back()
	menu.update_inventory(p)
	click(panel.buttons.twin,true)
	check(requests.back() == "talent/refund/twin/1" and requests.size() == 4,"PPM zwraca dokładnie jedną rangę.")
	p.talents.append("blast")
	menu.update_inventory(p)
	click(panel.buttons.twin,true)
	check(panel.refund.disabled and requests.size() == 4,"Nie można cofnąć ostatniego wymaganego talentu.")
	p.talents = ["twin","twin","twin"]
	menu.update_inventory(p)
	click(panel.buttons.twin,false,true)
	check(panel.learn.disabled and not panel.current.visible and requests.size() == 4,"Nie można przekroczyć trzeciej rangi.")
	requests.clear()
	click(panel.reset)
	for i in 3: await process_frame
	check(panel.confirm.is_visible_in_tree() and root.get_visible_rect().encloses(menu.card.get_global_rect()),"Widoczna prośba o potwierdzenie resetu.")
	click(panel.cancel)
	check(requests.is_empty(),"Anulowanie zachowuje punkty.")
	click(panel.reset)
	for i in 3: await process_frame
	click(panel.confirm)
	check(requests == ["talent/reset"] and p.talents == ["twin","twin","twin"],"Reset wymaga potwierdzenia gracza i odpowiedzi serwera.")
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
	if failures.is_empty(): print("OK · Trzy gałęzie, rangi, podgląd, zwrot punktów i skala UI")
	quit(0 if failures.is_empty() else 1)
