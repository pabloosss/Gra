extends SceneTree

const Menu := preload("res://crypt_menu.gd")
const Stage := preload("res://camp_stage.gd")
const HEROES := [
	{"id":"a","name":"Wędrowiec","cloak":5},
	{"id":"b","name":"Bruna","model":19,"class_id":"knight","appearance":20,"head":"helm~edge","armor":"iron_armor~edge","gloves":"mage_gloves~cinder","legs":"runner_legs~herb","charm":"magic~cinder","melee_weapon":"ash_staff~cinder","oath":"ember","xp":24},
	{"id":"c","name":"Władysław Wielkooki","model":23,"class_id":"necromancer","head":"seer_mask","armor":"leather_armor","gloves":"leather_gloves","legs":"pants","charm":"bellheart","offhand":"buckler"},
	{"id":"d","name":"Mira","model":22,"oath":"","melee_weapon":"","offhand":""},
]
var failures := PackedStringArray()
var entered := []
var created := []

func _initialize(): run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func press(key: Key, unicode := 0):
	var event := InputEventKey.new()
	event.keycode = key
	event.unicode = unicode
	event.pressed = true
	root.push_input(event,true)
	event.pressed = false
	root.push_input(event,true)

func type_text(value: String):
	for letter in value:
		press(letter.to_upper().unicode_at(0),letter.unicode_at(0))

func click(point: Vector2, drag := Vector2.ZERO):
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion,true)
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		event.pressed = down
		event.position = point
		root.push_input(event,true)
		if down and not drag.is_zero_approx():
			point += drag
			motion = InputEventMouseMotion.new()
			motion.position = point
			motion.relative = drag
			motion.button_mask = MOUSE_BUTTON_MASK_LEFT
			root.push_input(motion,true)

func model_point(stage: Stage, index: int) -> Vector2:
	var local := stage.local_point(stage.camera.unproject_position(stage.travellers[index].position+Vector3.UP))
	return stage.get_global_transform() * local

func check_stage(menu: Menu):
	var builder := menu.builder
	var stage: Stage = builder.stage if builder else menu.camp.stage
	for i in 12: await process_frame
	check(stage.clearing.fire.is_visible_in_tree(),"Ognisko pozostaje widoczne na obu ekranach.")
	var outpost := stage.clearing.outpost
	if builder:
		check(outpost == null,"Nowe postacie stoją na leśnej polanie.")
	else:
		check(outpost != null and outpost.is_visible_in_tree() and outpost.get_child_count() > 0,"Zapisane postacie stoją w zabudowanym obozie.")
	for scale in [0.8,1.0,1.2]:
		root.content_scale_factor = scale
		for i in 4: await process_frame
		check(stage.view.size.x == 1920 and stage.view.msaa_3d != Viewport.MSAA_DISABLED,"Zmiana skali menu zachowuje fizyczną szerokość Full HD i wygładzanie.")
		var plates: Array[Rect2] = []
		for i in stage.travellers.size():
			var person := stage.travellers[i]
			var button := stage.names[i]
			var context := "%s (%.0f%%)" % [button.text,scale*100]
			var point := stage.local_point(stage.camera.unproject_position(person.position+Vector3.UP))
			check(person.actor != null and stage.at_point(point) == i,"Trafienie w sylwetkę · " + context)
			var plate := button.get_rect()
			check(button.is_visible_in_tree() and Rect2(Vector2.ZERO,stage.size).encloses(plate),"Podpis w granicach sceny · " + context)
			for previous in plates:
				check(not plate.intersects(previous),"Rozłączne podpisy · " + context)
			plates.append(plate)
			var text_width := button.get_theme_font("font").get_string_size(button.text,HORIZONTAL_ALIGNMENT_LEFT,-1,button.get_theme_font_size("font_size")).x
			check(text_width + button.get_theme_stylebox("normal").get_minimum_size().x <= plate.size.x,"Pełny podpis · " + context)
			if not person.actor: continue
			check(person.actor.get_meta("class_showcase",false) == (builder != null),"Tylko wybór klasy pokazuje strój pokazowy · "+context)
			if person.model >= Menu.People.FIRST_HERO:
				check(person.actor.get_meta("rig").has_node("Linen") == (builder == null),"Poza wyborem klasy bohater nosi bazowy strój · "+context)
			if not builder:
				var loadout: Dictionary = menu.roster[i]
				var equipped: bool = loadout.get("melee_weapon","") != "" or loadout.get("offhand","") != ""
				check(person.actor.get_meta("weapon_drawn",false) == equipped,"Broń w obozie tylko po założeniu · "+context)
				check(person.actor.get_meta("offhand_id","") == loadout.get("offhand",""),"Tarcza w obozie tylko po założeniu · "+context)
				if loadout.get("melee_weapon","").is_empty():
					var rig: Skeleton3D = person.actor.get_meta("rig")
					check(not rig.has_node("SwordHand") or not rig.get_node("SwordHand").visible,"Prawa dłoń bez zapasowego miecza · "+context)
			for slot in ["head","armor","gloves","legs","charm"]:
				var expected := "" if builder else Menu.Gear.base(menu.roster[i].get(slot,""))
				check(person.actor.get_meta(slot+"_id","") == expected,"Strój zgadza się z zapisem · %s · %s" % [slot,context])
			for mesh: MeshInstance3D in person.actor.find_children("*","MeshInstance3D",true,false):
				check(mesh.material_overlay == person.rim,"Podświetlenie uwzględnia ekwipunek · " + context)
			if builder:
				var model := Menu.People.FIRST_HERO+i
				check(person.actor != null and person.actor.get_child(0).scene_file_path == Menu.People.path_for(model),"Właściwa sylwetka · " + context)
				click(stage.get_global_transform() * point)
				check(person.chosen and button.button_pressed and builder.model == model,"Wybór właściwego modelu · " + context)
				var entry := {"model":model}
				check(Menu.Classes.title(entry) in builder.heading.text and builder.specialty.text == Menu.Classes.specialty(entry)
					and builder.description.text == Menu.Classes.description(entry) and builder.emblem.texture == Menu.CryptTheme.Emblems.icon(Menu.Classes.stat(entry)),
					"Wybór klasy aktualizuje styl walki i ikonę statystyki · " + context)
				var item: String = Menu.Classes.INFO[Menu.Classes.id(entry)][2]
				check(Menu.Gear.title(item) in builder.starter.text and builder.starter_icon.texture != null,"Przedmiot startowy odpowiada klasie · "+context)
		if builder:
			await process_frame
			var bounds := root.get_visible_rect()
			check(bounds.encloses(builder.choose_class.get_global_rect()) and builder.class_bar.visible and not builder.info.visible,"Najpierw wybieramy klasę.")
			click(builder.choose_class.get_global_rect().get_center())
			for i in 4: await process_frame
			check(builder.info.visible and not builder.class_bar.visible and builder.name_input.has_focus(),"Drugim krokiem są imię i statystyki.")
			check(stage.preview and stage.preview.actor and stage.preview.model == builder.model and stage.preview.actor.get_meta("rig").has_node("Linen")
				and not stage.preview.actor.get_meta("class_showcase",false) and not stage.preview.actor.get_meta("weapon_drawn",false),"Podgląd startowy jest bez wyposażenia.")
			for person in stage.travellers: check(not person.visible,"Pozostałe stroje znikają na etapie tworzenia postaci.")
			check(bounds.encloses(builder.submit.get_global_rect()) and bounds.encloses(builder.name_input.get_global_rect()),"Imię i zatwierdzenie mieszczą się na ekranie.")
			check(builder.stage.get_global_rect().end.y <= builder.footer.get_global_rect().position.y+1,"Punkty nie zasłaniają modeli.")
			for row in builder.rows.values():
				check(bounds.encloses(row.minus.get_global_rect()) and bounds.encloses(row.plus.get_global_rect()),"Przyciski statystyk są widoczne.")
				check(not row.minus.get_global_rect().intersects(row.value.get_global_rect()),"Wartości nie nachodzą na przyciski.")
			check(not builder.specialty.get_global_rect().intersects(builder.change_class.get_global_rect()),"Specjalizacja nie nachodzi na powrót do klas.")
			check(builder.description.get_global_rect().end.y <= menu.feedback.get_global_rect().position.y,"Komunikat o imieniu ma własny wiersz.")
			click(builder.change_class.get_global_rect().get_center())
			for i in 3: await process_frame
			check(not stage.preview and stage.names[5].visible and builder.back.visible,"Można wrócić do wyboru klasy.")
			for i in stage.names.size():
				click(stage.names[i].get_global_rect().get_center())
				check(builder.model == Menu.People.FIRST_HERO+i,"Wybór przez podpis · " + stage.names[i].text)

func check_greeting(hero: Stage.Traveller):
	check(hero.actor.get_node("Motion").assigned_animation == "walk","Zaznaczony bohater robi krok.")
	var bowed := false
	var deadline := create_timer(2.0)
	while deadline.time_left > 0.0:
		await process_frame
		if hero.greeting.angle > 0.02: bowed = true
		if not hero.transition.is_running(): break
	check(bowed and hero.amount > 0.99 and hero.position.z > hero.rest.z,"Ukłon, poświata i krok do przodu.")

func check_creator(menu: Menu):
	menu.creator()
	var builder := menu.builder
	var stage := builder.stage
	check(menu.creating and menu.camp == null and not menu.frame.visible,"Kreator zastępuje obóz i zajmuje pełny ekran.")
	check(stage.travellers.size() == 6 and stage.names.size() == 6,"Wybór spośród sześciu bohaterów przy ognisku.")
	check(stage.names[4].text == "Łotrzyk" and stage.names[5].text == "Nekromanta","Odrębne klasy Łotrzyka i Nekromanty.")
	await check_stage(menu)
	click(stage.names[3].get_global_rect().get_center())
	await check_greeting(stage.travellers[3])
	var start := model_point(stage,3)
	var actor := stage.travellers[3].actor
	var angle := actor.rotation.y
	click(start,model_point(stage,4)-start)
	check(not is_equal_approx(actor.rotation.y,angle),"Przeciągnięcie obraca model przy ognisku.")
	check(builder.model == Menu.People.FIRST_HERO+3 and stage.names[3].has_focus(),"Przeciągnięcie nad sąsiednią postacią zachowuje wybór i fokus klawiatury.")
	click(stage.names[0].get_global_rect().get_center())
	check(builder.model == Menu.People.FIRST_HERO,"Podpis wybiera odpowiadający mu model.")
	press(KEY_LEFT)
	check(builder.model == Menu.People.FIRST_HERO+5,"Strzałka w lewo wraca do ostatniego modelu.")
	press(KEY_RIGHT)
	check(builder.model == Menu.People.FIRST_HERO,"Strzałka w prawo wybiera pierwszy model.")
	press(KEY_ENTER)
	for i in 4: await process_frame
	check(stage.preview and stage.preview.model == Menu.People.FIRST_HERO,"Enter otwiera podgląd wybranej klasy.")
	var body := stage.preview.actor
	var facing := body.rotation.y
	click(stage.get_global_rect().get_center(),Vector2(75,0))
	check(not is_equal_approx(facing,body.rotation.y) and builder.model == Menu.People.FIRST_HERO,"Obrót nowej postaci zachowuje klasę.")
	var edit := builder.name_input
	click(edit.get_global_rect().get_center())
	type_text(" E")
	await process_frame
	check(builder.submit.disabled,"Jedna litera ze spacją nie wystarcza do utworzenia postaci.")
	type_text("wa/")
	await process_frame
	check(builder.submit.disabled and menu.feedback.is_visible_in_tree() and not menu.feedback.text.is_empty(),"Niedozwolony znak blokuje utworzenie postaci i wyświetla podpowiedź.")
	press(KEY_BACKSPACE)
	await process_frame
	check(menu.feedback.text.is_empty(),"Poprawienie imienia usuwa komunikat.")
	press(KEY_LEFT)
	check(edit.has_focus() and edit.caret_column == 3 and builder.model == Menu.People.FIRST_HERO,"Strzałka w polu imienia przesuwa tylko kursor.")
	press(KEY_RIGHT)
	check(edit.caret_column == 4 and builder.model == Menu.People.FIRST_HERO,"Strzałka w prawo w polu imienia nie zmienia modelu.")
	press(KEY_ENTER)
	check(builder.submit.disabled and builder.left == 4,"Imię bez rozdanych punktów nie wystarcza.")
	check(builder.rows.dexterity.minus.disabled and builder.rows.dexterity.value.text == "2","Początkowa wartość zręczności.")
	for key in ["dexterity","max_hp","dexterity","max_stamina"]:
		click(builder.rows[key].plus.get_global_rect().get_center())
	check(builder.left == 0 and not builder.submit.disabled,"Można przydzielić cztery punkty.")
	check(builder.rows.dexterity.value.text == "4" and builder.rows.max_hp.value.text == "7" and builder.rows.max_stamina.value.text == "22","Życie i kondycja rosną o dwa, a atrybuty o jeden.")
	for row in builder.rows.values(): check(row.plus.disabled,"Brak piątego punktu.")
	click(builder.rows.max_hp.minus.get_global_rect().get_center())
	check(builder.left == 1 and builder.submit.disabled,"Cofnięcie zwraca punkt i blokuje zapis.")
	click(builder.rows.max_mana.plus.get_global_rect().get_center())
	press(KEY_ESCAPE)
	for i in 4: await process_frame
	click(stage.names[3].get_global_rect().get_center())
	press(KEY_ENTER)
	for i in 4: await process_frame
	check(created.is_empty() and entered.is_empty() and not builder.submit.disabled and stage.preview.model == Menu.People.FIRST_HERO+3,"Zmiana klasy nie tworzy bohatera.")
	click(builder.submit.get_global_rect().get_center())
	var distribution := {"strength":0,"dexterity":2,"spell_power":0,"max_hp":0,"max_mana":1,"max_stamina":1}
	check(created == [["Ewa",Menu.People.FIRST_HERO+3,distribution]],"Wysłano raz imię bez spacji, wybrany model i punkty.")

func check_cancel(menu: Menu):
	created.clear()
	menu.roster = HEROES.slice(0,2)
	menu.selected_id = "b"
	menu.home()
	for i in 4: await process_frame
	click(menu.camp.enter_actions.get_child(0).get_global_rect().get_center())
	for i in 4: await process_frame
	var builder := menu.builder
	check(builder.left == 4,"Nowa postać ma własną pulę punktów.")
	click(builder.choose_class.get_global_rect().get_center())
	for i in 3: await process_frame
	for i in 4: click(builder.rows.strength.plus.get_global_rect().get_center())
	click(builder.name_input.get_global_rect().get_center())
	type_text("Lena")
	await process_frame
	click(builder.change_class.get_global_rect().get_center())
	for i in 3: await process_frame
	click(builder.stage.names[4].get_global_rect().get_center())
	check(builder.points.strength == 4 and not builder.submit.disabled,"Można rozdać punkty przed wpisaniem imienia.")
	click(builder.back.get_global_rect().get_center())
	await process_frame
	check(created.is_empty() and entered.is_empty(),"Powrót z kreatora nie tworzy ani nie uruchamia postaci.")
	check(menu.builder == null and menu.camp != null and menu.camp.stage.selected == "b" and menu.selected_id == "b","Po powrocie do obozu pozostaje poprzedni wybór.")

func check_public_armor():
	var game := preload("res://crypt.gd").new()
	var old := {}
	game.lives.set_value("old","charm","power")
	game.lives.set_value("old","head","helm")
	game.load_outfit("old",old)
	check(old.charm == "power" and old.head.is_empty() and old.legs.is_empty(),"Stary zapis zachowuje amulet i pomija nienależący do gracza hełm.")
	check(old.armor.is_empty() and old.gloves.is_empty(),"W starszym zapisie zbroja i rękawice zaczynają z pustymi polami.")
	game.lives.set_value("invalid","owned",["leather_gloves","iron_armor~edge"])
	game.lives.set_value("invalid","armor","leather_gloves")
	game.lives.set_value("invalid","gloves","mage_gloves")
	var invalid := {}
	game.load_outfit("invalid",invalid)
	check(invalid.armor.is_empty() and invalid.gloves.is_empty(),"Obóz odrzuca zły typ zbroi i rękawice spoza ekwipunku.")
	var peer := {"p":Vector2.ZERO,"model":20,"hp":5,"max_hp":5,"name":"Bruna","facing":0.0,
		"gesture_until":0,"motion":&"idle","attack_serial":0,"fireball_in_hand":false,
		"bag":{"bag0":"seer_mask"}}
	var inventory := {"head":"helm~edge","armor":"iron_armor~edge","gloves":"mage_gloves~cinder","legs":"runner_legs~herb","charm":"magic~cinder"}
	for slot in inventory: game.lives.set_value("peer",slot,inventory[slot])
	game.lives.set_value("peer","owned",inventory.values())
	game.load_outfit("peer",peer)
	game.players[2] = peer
	var view: Dictionary = game.public_players()[2]
	check(not view.has("bag"),"Zawartość plecaka pozostaje prywatna.")
	for slot in inventory:
		check(view[slot] == Menu.Gear.base(inventory[slot]),"Inni gracze widzą wyposażenie bez rytów · " + slot)
		check(peer[slot] == inventory[slot],"Widok publiczny zachowuje ryty właściciela · " + slot)
		peer[slot] = ""
	view = game.public_players()[2]
	for slot in inventory:
		check(view[slot].is_empty(),"Zdjęcie wyposażenia jest widoczne u innych graczy · " + slot)
	game.free()

func run():
	check_public_armor()
	root.disable_3d = true
	root.size = Vector2i(1920,1080)
	var menu := Menu.new()
	root.add_child(menu)
	menu.setup(LineEdit.new(),LineEdit.new(),Label.new(),func(): pass)
	menu.enter_requested.connect(func(id: String): entered.append(id))
	menu.create_requested.connect(func(hero_name: String,model: int,points: Dictionary): created.append([hero_name,model,points]))
	menu.signed_in = true
	menu.home()
	check(menu.camp.stage.travellers.is_empty() and menu.selected_id.is_empty(),"Na pustym koncie nie wybieramy postaci.")
	await check_creator(menu)
	await check_cancel(menu)
	menu.roster = HEROES.duplicate(true)
	menu.home()
	# Go back while models are still loading, then return to the same selection.
	menu.settings()
	menu.home()
	var stage := menu.camp.stage
	check(stage.selected == "b" and stage.travellers[1].model == 20,"Obóz przywraca wybór oraz zapisany wygląd.")
	check("Rycerz" in menu.camp.identity.text and menu.camp.appearance.visible and "Mag" in menu.camp.appearance.text,
		"Obóz odróżnia klasę od zmienionego wyglądu.")
	check("Rycerz" in stage.names[1].tooltip_text and "Mag" in stage.names[1].tooltip_text,"Podpowiedź wskazuje klasę i wygląd.")
	await check_stage(menu)
	var hero := stage.travellers[0]
	click(model_point(stage,0))
	check(menu.selected_id == "a" and hero.chosen,"Kliknięcie modelu wybiera też postać ze starego zapisu.")
	await check_greeting(hero)
	check(stage.travellers[1].amount < 0.01,"Poprzednia postać przestaje świecić.")
	click(stage.names[3].get_global_rect().get_center())
	check(menu.selected_id == "d","Wybór przez imię.")
	check(menu.camp.oath.text == Menu.Classes.specialty(HEROES[3]) and menu.camp.effect.text == Menu.Classes.description(HEROES[3]),"W obozie brak przysięgi dla nowych postaci.")
	press(KEY_RIGHT)
	check(menu.selected_id == "a","Strzałka przechodzi od ostatniej do pierwszej postaci.")
	press(KEY_LEFT)
	press(KEY_ENTER)
	check(entered == ["d"],"Do gry wchodzi tylko wybrana postać.")
	menu.confirm_deletion()
	check(menu.camp == null and menu.confirming_id == "d" and menu.frame.visible,"Potwierdzenie usunięcia dotyczy zaznaczonej postaci.")
	menu.home()
	menu.edit_appearance()
	check(menu.creating and menu.camp == null and menu.builder == null,"Zmiana wyglądu zwalnia scenę obozu.")
	var look := menu.page.find_children("*","OptionButton",true,false).front() as OptionButton
	look.select(look.get_item_index(23))
	look.item_selected.emit(look.selected)
	var title := menu.page.get_child(0) as Label
	check(look.get_item_text(look.selected) == "Nekromanta" and "Łotrzyk" in title.text,"Podgląd modelu nie zmienia klasy postaci.")
	await process_frame
	await process_frame
	var studio := menu.page.find_children("*","SubViewport",true,false).front() as SubViewport
	check(studio.size.x >= 500 and studio.size.y >= 352,"Edycja wyglądu używa fizycznych pikseli w Full HD.")
	var portrait := studio.find_child("Motion",true,false).get_parent()
	check(portrait.get_meta("rig").has_node("Linen") and not portrait.get_meta("weapon_drawn",true),"Zmiana wyglądu nie dodaje ekwipunku postaci z pustymi slotami.")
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
	if failures.is_empty(): print("OK · Kreator przy ognisku, obóz, jakość obrazu, animacje, mysz, klawiatura i przełączanie ekranów")
	quit(0 if failures.is_empty() else 1)
