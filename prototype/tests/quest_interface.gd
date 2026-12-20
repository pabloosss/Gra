extends SceneTree

const Menu := preload("res://crypt_menu.gd")
const Expedition := preload("res://expedition.gd")
const Quests := preload("res://quests.gd")

var menu := Menu.new()
var requests: Array[String] = []
var failures: Array[String] = []

func _initialize():
	call_deferred("run")

func button(title: String) -> Button:
	for child in menu.find_children("*","Button",true,false):
		if child.is_visible_in_tree() and child.text == title: return child
	return null

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func expect_action(title: String, request: String):
	var action := button(title)
	if action == null or action.disabled:
		failures.append("Brak dostępnej akcji: " + title)
		return
	requests.clear()
	action.pressed.emit()
	check(requests == [request],"Przycisk wysyła właściwe polecenie: " + title)

func click(control: Control):
	var point := control.get_global_rect().get_center()
	for down in [true,false]:
		var press := InputEventMouseButton.new()
		press.position = point
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = down
		root.push_input(press,true)

func check_layout():
	menu.home()
	var states := {"Kupiec":5,"Zielarka":5,"Strazniczka":5,Quests.RAID:2}
	menu.sync_quests(states,0,"layout")
	menu.journal_owner = ""
	menu.open_journal()
	root.size = Vector2i(1920,1080)
	var book := menu.page.get_child(0) as Menu.Chronicle
	check(book.selected == Quests.RAID and book.step == 3,"Po powrocie dziennik wskazuje maga.")
	var cells := {}
	for scale in [0.8,1.0,1.2]:
		root.content_scale_factor = scale
		for i in 6: await process_frame
		for id in Quests.CHAIN:
			click(book.tabs[id])
			for i in 4: await process_frame
			check(book.selected == id,"Kliknięcie w kartę aktu " + id)
			for i in 6:
				var tile := book.tiles[i]
				var art := tile.art
				var key := str(art.texture.atlas.resource_path,art.texture.region)
				cells[key] = true
				check(art.mouse_filter == Control.MOUSE_FILTER_IGNORE and tile.get_global_rect().encloses(art.get_global_rect()),
					"Ikona mieści się na przycisku i nie przechwytuje myszy.")
				click(tile)
				for frame in 4: await process_frame
				check(book.step == i and book.objective.text == book.cards[id].steps[i],"Zgodność opisu i przycisku " + id)
				check(root.get_visible_rect().encloses(menu.card.get_global_rect()),
					"Dziennik przy skali %.0f%% nie mieści się na ekranie. %s %d" % [100*scale,id,i])
			check(menu.tracked_npc == Quests.RAID and menu.quest_states == states,"Podgląd celu nie zmienia postępu ani śledzenia.")
	check(cells.size() == 30,"Każdy z 30 etapów ma własną ilustrację.")
	menu.open_briefing()
	root.content_scale_factor = 1.0
	for i in 5: await process_frame
	check(menu.header.visible and root.get_visible_rect().encloses(menu.card.get_global_rect()),"Rozmowa z Wartą wychodzi poza ekran.")

func check_orders():
	menu.home()
	menu.sync_quests({"Kupiec":5,"Zielarka":5,"Strazniczka":4},0,"orders")
	menu.journal_owner = ""
	menu.open_dialogue("Strazniczka")
	var title: String = "!   " + Quests.ORDERS.title
	check(button(title) == null,"Nowe zlecenie czeka na oddanie księgi.")
	menu.open_job("Strazniczka")
	menu.sync_quests({"Kupiec":5,"Zielarka":5,"Strazniczka":5},0,"")
	var next := button("Zapytaj o czerwony wosk")
	check(next != null,"Po rozliczeniu księgi można zapytać o następną sprawę.")
	if next == null: return
	next.pressed.emit()
	expect_action("Przyjmij zadanie","quest/accept_orders/Strazniczka")
	var states := {"Kupiec":5,"Zielarka":5,"Strazniczka":5,Quests.RAID:0}
	menu.sync_quests(states,0,"")
	check(menu.tracked_npc == Quests.RAID and button("Pokaż cel na mapie") != null,"Śledzenie torby zaczyna się po rozmowie.")
	states[Quests.RAID] = 4
	menu.sync_quests(states,0,"")
	var claim := button("Odbierz nagrodę")
	check(claim != null and claim.disabled,"Warta wymaga jawnego wyboru pierścienia.")
	if claim == null: return
	var book := menu.page.get_child(0) as Menu.QuestFolio
	var options := book.find_children("*","Button",true,false)
	check(options.size() == 2,"Przy rozliczeniu widoczne są dwa pierścienie.")
	if options.size() != 2: return
	requests.clear()
	for scale in [0.8,1.0,1.2]:
		root.content_scale_factor = scale
		for i in 5: await process_frame
		check(root.get_visible_rect().encloses(menu.card.get_global_rect()),"Wybór nagrody mieści się na ekranie.")
		for row: Button in options:
			check(not row.tooltip_text.is_empty() and row.get_global_rect().encloses(row.get_child(0).get_global_rect()),"Przedmiot ma ikonę i opis.")
	root.content_scale_factor = 1.0
	for option: Button in options:
		option.button_pressed = true
		option.pressed.emit()
	check(requests.is_empty(),"Zmiana decyzji nie wysyła żądania.")
	expect_action("Odbierz nagrodę","quest/claim_ember/Strazniczka")
	states[Quests.RAID] = 5
	menu.sync_quests(states,0,"")
	check(menu.journal_entries.is_empty() and button("Odbierz nagrodę") == null,"Po odebraniu pierścienia Warta nie rozdaje kolejnych.")

func run():
	root.add_child(menu)
	menu.setup(LineEdit.new(),LineEdit.new(),Label.new(),func(): pass)
	menu.signed_in = true
	menu.in_session = true
	menu.home()
	menu.item_requested.connect(func(item: String): requests.append(item))
	var cave := Expedition.restore({})
	# A new journal owner simulates a fresh character without saving tracking preferences.
	menu.sync_quests({},0,"offer",cave,7)
	menu.journal_owner = ""
	menu.open_journal()
	check(menu.journal_entries.is_empty() and menu.tracked_npc.is_empty(),"Nowy bohater ma pusty dziennik i brak celu.")
	var book := menu.page.get_child(0) as Menu.Chronicle
	check(book.tabs.size() == 5 and book.selected == "Kupiec" and book.step == 0,"Pierwsza wskazówka kieruje do Dobromira.")
	check(book.tiles[0].state == "offered" and book.tiles[1].state == "locked","Tylko pierwszy kafel jest dostępny.")
	book.choose("Zielarka")
	check(book.tiles[0].state == "locked" and not book.route.visible and not book.track.visible,"Nie można śledzić zablokowanego aktu.")
	menu.open_dialogue("Zielarka")
	check(button("Poproś o leczenie") != null and button("Przyjmij zadanie") == null,"Leczenie dostępne przed drugim aktem.")
	menu.open_dialogue("Strazniczka")
	check(button("!   " + Quests.STORY_TITLE) == null and button("!   " + Expedition.TITLE) == null,"Brak skrótu do ostatniego aktu.")
	menu.open_dialogue("Kupiec")
	expect_action("Przyjmij zadanie","quest/accept/Kupiec")
	# Older characters may have accepted multiple jobs at the same time.
	menu.sync_quests({"Kupiec":0,"Zielarka":0},0,"accepted",cave,7)
	menu.journal_owner = ""
	menu.open_journal()
	book = menu.page.get_child(0)
	book.choose("Zielarka")
	var other := button("Śledź na mapie")
	if other != null: other.pressed.emit()
	book.choose("Kupiec")
	var follow := button("Śledź na mapie")
	check(follow != null,"Można zmienić śledzone zadanie.")
	if follow != null: follow.pressed.emit()
	check(menu.tracked_npc == "Kupiec","Dziennik przekazuje wybrane zlecenie na mapę.")
	var stop := button("Przestań śledzić")
	if stop != null: stop.pressed.emit()
	check(menu.tracked_npc.is_empty() and menu.journal_entries.size() == 2,"Wyłączenie śledzenia zachowuje przyjęte zadania.")
	menu.open_dialogue("Kupiec")
	check(button("Przyjmij zadanie") == null,"Nie można ponownie przyjąć rozpoczętego zlecenia.")
	menu.sync_quests({"Kupiec":Quests.goal("Kupiec")},0,"return",cave,7)
	expect_action("Oddaj zadanie i odbierz nagrodę","quest/claim/Kupiec")
	menu.sync_quests({"Kupiec":Quests.goal("Kupiec")+1},0,"paid",cave,7)
	check(button("Oddaj zadanie i odbierz nagrodę") == null,"Odebrana nagroda znika z rozmowy.")
	check(button("Pokaż towary") != null,"Dobromir nadal prowadzi handel.")
	check(button("Następny trop") != null,"Dobromir kieruje do Ruty po odebraniu nagrody.")
	var paid := {"Kupiec":5,"Zielarka":5,"Strazniczka":5,Quests.RAID:5}
	menu.sync_quests(paid,0,"last")
	menu.open_dialogue("Strazniczka")
	var story := button("!   " + Quests.STORY_TITLE)
	check(story != null,"Warta oferuje zadanie dzwonu.")
	if story != null: story.pressed.emit()
	expect_action("Przyjmij zadanie","quest/accept_bell/Strazniczka")
	menu.sync_quests(paid,2,"bell-return",cave,7,true)
	expect_action("Oddaj zadanie i odbierz nagrodę","quest/claim_bell/Strazniczka")
	menu.sync_quests(paid,2,"bell-paid",cave,7,false)
	check(menu.journal_entries.is_empty(),"Odebranie amuletu usuwa zadanie z dziennika.")
	menu.open_dialogue("Strazniczka")
	var topic := button("!   " + Expedition.TITLE)
	check(topic != null,"Warta prowadzi rozmowę o wyrobisku.")
	if topic != null: topic.pressed.emit()
	expect_action("Przyjmij wyprawę","cave/accept/0")
	cave.state = "ready"
	menu.sync_quests(paid,2,"cave-return",cave,7)
	expect_action("Odbierz zapłatę","cave/claim/0")
	cave.state = "idle"
	cave.clears = 1
	menu.sync_quests({},0,"before-bell",cave,7)
	check(button("Przyjmij wyprawę") == null,"Głębia oczekuje na uruchomienie dzwonu.")
	menu.sync_quests({},2,"after-bell",cave,7)
	expect_action("Przyjmij wyprawę","cave/accept/1")

	await check_layout()
	await check_orders()
	menu.free()
	await create_timer(.15).timeout
	for detail in failures: printerr(detail)
	if failures.is_empty(): print("OK · Rozmowa, akcje zleceń i warunki prób w interfejsie")
	quit(0 if failures.is_empty() else 1)
