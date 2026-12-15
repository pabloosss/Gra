extends SceneTree

const Menu := preload("res://crypt_menu.gd")
const HEROES := [
	{"id":"a","name":"Wędrowiec","cloak":5},
	{"id":"b","name":"Bruna","model":19,"appearance":20,"oath":"ember","xp":24},
	{"id":"c","name":"Tomir","model":19},
	{"id":"d","name":"Mira","model":22},
]
var failures := PackedStringArray()
var entered := []

func _initialize(): run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func press(key: Key):
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	root.push_input(event,true)
	event.pressed = false
	root.push_input(event,true)

func click(point: Vector2):
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion,true)
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = point
		root.push_input(event,true)

func run():
	root.disable_3d = true
	root.size = Vector2i(1920,1080)
	var menu := Menu.new()
	root.add_child(menu)
	menu.setup(LineEdit.new(),LineEdit.new(),Label.new(),func(): pass)
	menu.enter_requested.connect(func(id: String): entered.append(id))
	menu.signed_in = true
	menu.home()
	check(menu.camp.stage.travellers.is_empty() and menu.selected_id.is_empty(),"Na pustym koncie nie wybieramy postaci.")
	menu.creator()
	await process_frame
	await process_frame
	var studio := menu.page.find_children("*","SubViewport",true,false).front() as SubViewport
	check(studio.size.x >= 500 and studio.size.y >= 352,"Kreator używa fizycznych pikseli w Full HD.")
	menu.roster = HEROES.duplicate(true)
	menu.selected_id = "b"
	menu.home()
	# Go back while models are still loading, then return to the same selection.
	menu.settings()
	menu.home()
	var stage := menu.camp.stage
	for i in 12: await process_frame
	check(stage.selected == "b" and stage.travellers[1].model == 20,"Obóz przywraca wybór oraz zapisany wygląd.")
	check(stage.view.size.x == 1920 and stage.view.msaa_3d != Viewport.MSAA_DISABLED,"Obóz w Full HD ma fizyczną szerokość okna i wygładzenie.")
	for scale in [0.8,1.0,1.2]:
		root.content_scale_factor = scale
		for i in 4: await process_frame
		check(stage.view.size.x == 1920,"Zmiana skali menu nie obniża rozdzielczości.")
		var previous := Rect2()
		for i in stage.travellers.size():
			var person := stage.travellers[i]
			var point := stage.local_point(stage.camera.unproject_position(person.position+Vector3.UP))
			check(stage.at_point(point) == i,"Sylwetka prowadzi do właściwej postaci.")
			var plate := stage.names[i].get_rect()
			check(Rect2(Vector2.ZERO,stage.size).encloses(plate) and not plate.intersects(previous),"Imiona są widoczne i nie zachodzą na siebie.")
			previous = plate
	var hero := stage.travellers[0]
	click(stage.local_point(stage.camera.unproject_position(hero.position+Vector3.UP)))
	check(menu.selected_id == "a" and hero.chosen,"Kliknięcie modelu wybiera też postać ze starego zapisu.")
	check(hero.actor.get_node("Motion").assigned_animation == "walk","Zaznaczony bohater robi krok.")
	var bowed := false
	var deadline := create_timer(2.0)
	while deadline.time_left > 0.0:
		await process_frame
		if hero.greeting.angle > 0.02: bowed = true
		if not hero.transition.is_running(): break
	check(bowed and hero.amount > 0.99 and hero.position.z > hero.rest.z,"Ukłon, poświata i krok do przodu.")
	check(stage.travellers[1].amount < 0.01,"Poprzednia postać przestaje świecić.")
	click(stage.names[3].get_global_rect().get_center())
	check(menu.selected_id == "d","Wybór przez imię.")
	press(KEY_RIGHT)
	check(menu.selected_id == "a","Strzałka przechodzi od ostatniej do pierwszej postaci.")
	press(KEY_LEFT)
	press(KEY_ENTER)
	check(entered == ["d"],"Do gry wchodzi tylko wybrana postać.")
	menu.confirm_deletion()
	check(menu.camp == null and menu.confirming_id == "d" and menu.frame.visible,"Potwierdzenie usunięcia dotyczy zaznaczonej postaci.")
	menu.home()
	menu.edit_appearance()
	check(menu.creating and menu.camp == null,"Zmiana wyglądu zwalnia scenę obozu.")
	menu.training = true
	menu.roster = HEROES.slice(0,1)
	menu.home()
	check(menu.selected_id == "a" and menu.camp.enter.text == "Wejdź na arenę","Osobna lista treningowa nie korzysta ze starego wyboru.")
	menu.show_loading("Test")
	check(menu.camp == null and menu.feedback.is_visible_in_tree(),"Wejście do świata zwalnia scenę i przywraca ekran ładowania.")
	menu.queue_free()
	await process_frame
	Menu.People.release()
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Obóz, jakość obrazu, animacje, mysz, klawiatura i przełączanie ekranów")
	quit(0 if failures.is_empty() else 1)
