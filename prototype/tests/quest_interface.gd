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

func choose_journal_entry(title: String):
	var row := button(title)
	if row != null:
		row.pressed.emit()
		return
	for node in menu.find_children("*","OptionButton",true,false):
		if not node.is_visible_in_tree(): continue
		var selector: OptionButton = node
		for i in selector.item_count:
			if title in selector.get_item_text(i):
				selector.select(i)
				selector.item_selected.emit(i)
				return
	failures.append("Brak zadania w dzienniku: " + title)

func check_layout():
	var contract := Expedition.restore({})
	contract.state = "active"
	menu.home()
	menu.sync_quests({"Kupiec":2,"Zielarka":0,"Strazniczka":1},0,"layout",contract,7,true)
	menu.journal_owner = ""
	menu.select_track(Quests.STORY)
	menu.open_journal()
	root.size = Vector2i(1920,1080)
	var book := menu.page.get_child(0) as Menu.QuestFolio
	check(book.buttons.size() == 5,"Dziennik mieści pięć równoczesnych zadań.")
	for scale in [0.8,1.0,1.2]:
		root.content_scale_factor = scale
		for i in 6: await process_frame
		check(root.get_visible_rect().encloses(menu.card.get_global_rect()),
			"Dziennik przy skali %.0f%% nie mieści się na ekranie." % (100*scale))
		for row: Button in book.buttons.values():
			var portrait := row.get_child(0) as TextureRect
			check(portrait and portrait.texture and portrait.mouse_filter == Control.MOUSE_FILTER_IGNORE
				and row.get_global_rect().encloses(portrait.get_global_rect()),
				"Portret wychodzi poza przycisk lub przechwytuje mysz · " + row.text)
	menu.open_briefing()
	root.content_scale_factor = 1.0 # Previous folio has left the tree but is pending deletion.
	for i in 5: await process_frame
	check(root.get_visible_rect().encloses(menu.card.get_global_rect()),"Rozmowa z Wartą wychodzi poza ekran.")

func check_orders():
	menu.home()
	menu.sync_quests({"Strazniczka":2},0,"orders")
	menu.journal_owner = ""
	menu.open_dialogue("Strazniczka")
	var title: String = "!   " + Quests.ORDERS.title
	check(button(title) == null,"Nowe zlecenie czeka na oddanie księgi.")
	menu.open_job("Strazniczka")
	menu.sync_quests({"Strazniczka":3},0,"")
	var next := button("Zapytaj o czerwony wosk")
	check(next != null,"Po rozliczeniu księgi można zapytać o następną sprawę.")
	if next == null: return
	next.pressed.emit()
	expect_action("Przyjmij zadanie","quest/accept_orders/Strazniczka")
	var states := {"Strazniczka":3,Quests.RAID:0}
	menu.sync_quests(states,0,"")
	check(menu.tracked_npc == Quests.RAID and button("Pokaż cel na mapie") != null,"Śledzenie torby zaczyna się po rozmowie.")
	states[Quests.RAID] = 3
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
	states[Quests.RAID] = 4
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
	check(button("Ziarno na zimę") == null and button("Śledź na mapie") == null,"Oferty dostępne są u mieszkańców.")
	menu.open_dialogue("Kupiec")
	expect_action("Przyjmij zadanie","quest/accept/Kupiec")
	menu.sync_quests({"Kupiec":0,"Zielarka":0},0,"accepted",cave,7)
	menu.journal_owner = ""
	menu.open_journal()
	choose_journal_entry("Ziele z pogorzeliska")
	var other := button("Śledź na mapie")
	if other != null: other.pressed.emit()
	choose_journal_entry("Ziarno na zimę")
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
	menu.open_dialogue("Strazniczka")
	var story := button("!   " + Quests.STORY_TITLE)
	check(story != null,"Warta oferuje zadanie dzwonu.")
	if story != null: story.pressed.emit()
	expect_action("Przyjmij zadanie","quest/accept_bell/Strazniczka")
	menu.sync_quests({},2,"bell-return",cave,7,true)
	expect_action("Oddaj zadanie i odbierz nagrodę","quest/claim_bell/Strazniczka")
	menu.sync_quests({},2,"bell-paid",cave,7,false)
	check(menu.journal_entries.is_empty(),"Odebranie amuletu usuwa zadanie z dziennika.")
	menu.open_dialogue("Strazniczka")
	var topic := button("!   " + Expedition.TITLE)
	check(topic != null,"Warta prowadzi rozmowę o wyrobisku.")
	if topic != null: topic.pressed.emit()
	expect_action("Przyjmij wyprawę","cave/accept/0")
	cave.state = "ready"
	menu.sync_quests({},0,"cave-return",cave,7)
	expect_action("Odbierz zapłatę","cave/claim/0")
	cave.state = "idle"
	cave.clears = 1
	menu.sync_quests({},0,"before-bell",cave,7)
	check(button("Przyjmij wyprawę") == null,"Głębia oczekuje na uruchomienie dzwonu.")
	menu.sync_quests({},2,"after-bell",cave,7)
	expect_action("Przyjmij wyprawę","cave/accept/1")

	await check_layout()
	await check_orders()
	for detail in failures: printerr(detail)
	if failures.is_empty(): print("OK · Rozmowa, akcje zleceń i warunki prób w interfejsie")
	quit(0 if failures.is_empty() else 1)
