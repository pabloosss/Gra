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
	choose_journal_entry("Ziarno na zimę")
	var follow := button("Śledź na mapie")
	check(follow != null,"Można śledzić zlecenie przed rozmową.")
	if follow != null: follow.pressed.emit()
	check(menu.tracked_npc == "Kupiec","Dziennik przekazuje wybrane zlecenie na mapę.")
	menu.open_dialogue("Kupiec")
	expect_action("Przyjmij zadanie","quest/accept/Kupiec")
	menu.sync_quests({"Kupiec":Quests.goal("Kupiec")},0,"return",cave,7)
	expect_action("Oddaj zadanie i odbierz nagrodę","quest/claim/Kupiec")
	menu.sync_quests({"Kupiec":Quests.goal("Kupiec")+1},0,"paid",cave,7)
	check(button("Oddaj zadanie i odbierz nagrodę") == null,"Odebrana nagroda znika z rozmowy.")
	check(button("Pokaż towary") != null,"Dobromir nadal prowadzi handel.")
	menu.open_dialogue("Strazniczka")
	var topic := button("Jaskinia pod Traktem")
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

	for detail in failures: printerr(detail)
	if failures.is_empty(): print("OK · Rozmowa, akcje zleceń i warunki prób w interfejsie")
	quit(0 if failures.is_empty() else 1)
