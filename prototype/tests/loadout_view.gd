extends SceneTree

const Menu := preload("res://crypt_menu.gd")
const Bag := preload("res://backpack.gd")
const Economy := preload("res://economy.gd")
const Emblems := preload("res://stat_emblems.gd")

var menu := Menu.new()
var failures := PackedStringArray()
var commands: Array[String] = []
var hero := {
	"name":"Ewa","model":18,"xp":80,"p":Economy.SHOP,"gold":73,"hp":5,"max_hp":8,
	"strength":3,"dexterity":5,"spell_power":4,"oath":"spring","head":"helm","legs":"","charm":"","ring":"",
	"melee_weapon":"guard_sword","offhand":"buckler","potions":2,
	"owned":["guard_sword","buckler","helm","war_bow","iron_ring~edge~herb","bellheart","iron_sample"],
	"bag":{"bag1":"potion","bag3":"war_bow","bag5":"iron_ring~edge~herb","bag6":"iron_sample","bag7":"bellheart"}
}

func _initialize(): run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func motion(point: Vector2, delta := Vector2.ZERO):
	var event := InputEventMouseMotion.new()
	event.position = point
	event.relative = delta
	event.button_mask = 0 if delta == Vector2.ZERO else MOUSE_BUTTON_MASK_LEFT
	root.push_input(event,true)

func mouse(point: Vector2, down: bool, button := MOUSE_BUTTON_LEFT, twice := false):
	var event := InputEventMouseButton.new()
	event.position = point
	event.button_index = button
	event.double_click = twice and down
	event.pressed = down
	if down: event.button_mask = MOUSE_BUTTON_MASK_LEFT if button == MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT
	root.push_input(event,true)

func click(target: Control, button := MOUSE_BUTTON_LEFT, twice := false):
	var point := target.get_global_rect().get_center()
	motion(point)
	mouse(point,true,button,twice)
	mouse(point,false,button)

func expect(command: String):
	check(commands == [command],"Jedno polecenie „%s”, otrzymano %s." % [command,commands])
	commands.clear()

func check_layout():
	var view := menu.loadout
	for scale in [0.8,0.9,1.0,1.1,1.2]:
		root.content_scale_factor = scale
		for i in 6: await process_frame
		var bounds := menu.card.get_global_rect()
		check(root.get_visible_rect().encloses(bounds),"Okno ekwipunku mieści się na ekranie przy %.0f%%." % (100*scale))
		var occupied: Array[Rect2] = []
		for cell: Button in menu.cells.values():
			var rect := cell.get_global_rect()
			if not Bag.is_bag(cell.key):
				var slot: Control = cell.get_parent()
				rect = rect.merge(slot.get_child(1).get_global_rect())
				check(view.stage.get_global_rect().encloses(rect),"Pole i podpis mieszczą się w podglądzie · "+cell.key)
			check(bounds.encloses(rect) and cell.is_visible_in_tree(),"Widoczne pole "+cell.key)
			for other in occupied: check(not rect.intersects(other),"Pola nie nachodzą na siebie · "+cell.key)
			occupied.append(rect)
		motion(menu.cells.bag3.get_global_rect().get_center())
		for i in 3: await process_frame
		check(view.selected == "bag3" and view.detail.get_child(0).table != null,"Podgląd łuku porównuje sprzęt.")
		check(view.detail.get_child(0).size.x <= view.detail.size.x,"Porównanie mieści się w kolumnie.")
		var details := view.detail.get_child(0)
		var icons := details.find_children("*","TextureRect",true,false)
		var labels := details.find_children("*","Label",true,false)
		check(icons.any(func(icon): return icon.texture == Emblems.icon("dexterity"))
			and labels.any(func(label): return label.text == "Zręczność" and label.is_visible_in_tree()),
			"Opis łuku ma ikonę i nazwę statystyki przy %.0f%%." % (100*scale))
		check(icons.any(func(icon): return icon.texture == Emblems.icon("strength")),
			"Porównanie pokazuje skalowanie zastępowanego miecza.")
		check(menu.card.get_global_rect() == bounds,"Podgląd przedmiotu nie zmienia rozmiaru okna.")

func check_outfit():
	var display = menu.loadout.stage.get_child(0)
	var camera: Camera3D = display.view.get_camera_3d()
	var rig: Skeleton3D
	for i in 60:
		var rigs: Array = display.view.find_children("*","Skeleton3D",true,false)
		if not rigs.is_empty():
			rig = rigs.front()
			break
		await process_frame
	if not rig:
		failures.append("Nie załadowano postaci w ekwipunku.")
		return
	var slot := rig.get_node_or_null("Headgear") as BoneAttachment3D
	if not slot or not slot.get_child_count():
		failures.append("Brak hełmu w podglądzie plecaka.")
		return
	var fov := camera.fov
	click(display,MOUSE_BUTTON_WHEEL_UP)
	check(camera.fov < fov,"Kółko myszy przybliża postać.")
	var look := hero.duplicate(true)
	look.head = "seer_mask~cinder"
	menu.update_inventory(look)
	check(slot.get_child_count()==1 and slot.get_child(0).scene_file_path.ends_with("SeerMask.glb") and camera.fov < fov,
		"Podmiana samego hełmu zachowuje aktora i przybliżenie.")
	look.armor = "iron_armor"
	look.gloves = "mage_gloves"
	menu.update_inventory(look)
	var plate := rig.get_node_or_null("BodyArmor") as MeshInstance3D
	var gloves := rig.get_node_or_null("Gloves") as MeshInstance3D
	check(plate and plate.visible and plate.mesh and plate.skin and gloves and gloves.visible and gloves.mesh and camera.fov < fov,
		"Zbroja i rękawice pojawiają się w przybliżonym podglądzie postaci.")
	look.head = ""
	look.armor = ""
	look.gloves = ""
	look.melee_weapon = ""
	look.offhand = ""
	menu.update_inventory(look)
	check(slot.get_child_count()==0 and not rig.get_node("Barbarian_BearHat").visible,
		"Zdjęcie maski zostawia odkrytą głowę, bez czapy z wyboru klasy.")
	check(not (plate and plate.visible) and not (gloves and gloves.visible),"Zdjęte zbroja i rękawice znikają z podglądu.")
	check(not rig.get_node("SwordHand").visible and not rig.get_node("LeftHand").visible,
		"Po odłożeniu miecza i tarczy obie dłonie w podglądzie są puste.")
	click(display,MOUSE_BUTTON_LEFT,true)
	check(is_equal_approx(camera.fov,fov) and commands.is_empty(),"Dwuklik przywraca widok bez użycia przedmiotu.")
	menu.update_inventory(hero)

func check_scaling():
	var view := menu.loadout
	check(menu.cells.bag3.attribute == "dexterity" and menu.cells.melee_weapon.attribute == "strength",
		"Łuk i miecz mają różne znaczniki skalowania.")
	check(menu.cells.offhand.attribute.is_empty() and menu.cells.bag0.attribute.is_empty(),
		"Tarcza i wolne pole nie mają znacznika skalowania.")
	var state := hero.duplicate(true)
	check(Bag.transfer(state,"bag3","melee_weapon","war_bow","guard_sword"),"Założenie łuku.")
	menu.update_inventory(state)
	check(view.attack_icon.texture == Emblems.icon("dexterity"),"Ikona obrażeń odpowiada założonemu łukowi.")
	var damage: int = view.numbers[0].text.to_int()
	state.dexterity += 1
	menu.update_inventory(state)
	check(view.numbers[0].text.to_int() == damage + 1,"Sam trening zręczności odświeża obrażenia łuku.")
	menu.update_inventory(hero)

func check_armor():
	var state := hero.duplicate(true)
	var cells := menu.cells
	var view := menu.loadout
	var items := {"bag8":"leather_armor","bag9":"leather_gloves","bag10":"iron_armor","bag11":"mage_gloves"}
	state.bag.merge(items)
	state.owned.append_array(items.values())
	menu.update_inventory(state)
	view.inspect("bag9")
	var tags := view.detail.get_child(0).find_children("*","Label",true,false)
	check(tags.any(func(label): return label.text == "Walka wręcz") and tags.any(func(label): return label.text == "Zręczność"),
		"Premię fizyczną rękawic oznaczono dla obu stylów.")
	view.inspect("bag11")
	tags = view.detail.get_child(0).find_children("*","Label",true,false)
	check(tags.any(func(label): return label.text == "Magia") and not tags.any(func(label): return label.text == "Walka wręcz"),
		"Rękawice maga mają oznaczenie magii.")
	for key in items:
		var slot := "armor" if key in ["bag8","bag10"] else "gloves"
		var other := "gloves" if slot == "armor" else "armor"
		var data := {"source":key,"item":items[key]}
		var previous: String = cells[slot].item
		check(view.portrait_accepts(Vector2.ZERO,data) and not cells[other]._can_drop_data(Vector2.ZERO,data),
			"Upuszczenie na postać wybiera właściwe pole · "+items[key])
		if previous.is_empty(): click(cells[key],MOUSE_BUTTON_RIGHT)
		else: view.portrait_drop(Vector2.ZERO,data)
		expect("move/%s/%s/%s/%s" % [key,slot,items[key],previous])
		check(Bag.transfer(state,key,slot,items[key],previous),"Założenie przedmiotu · "+items[key])
		menu.update_inventory(state)
		check(cells[slot].item == items[key] and cells[slot].art != null and cells[key].item == previous,
			"Ikona założonego przedmiotu i miejsce w plecaku · "+items[key])
	check(view.numbers[1].text.to_int() == Economy.defense(hero)+2 and view.numbers[2].text.to_int() == Economy.spell_damage(hero)+1,
		"Napierśnik i rękawice maga odświeżają obronę i moc kuli ognia.")
	click(cells.armor,MOUSE_BUTTON_RIGHT)
	expect("move/armor/bag0/iron_armor/")
	click(cells.gloves,MOUSE_BUTTON_RIGHT)
	expect("move/gloves/bag0/mage_gloves/")
	menu.update_inventory(hero)

func check_set_card():
	var state := hero.duplicate(true)
	state.merge({"melee_weapon":"ash_staff","offhand":"","legs":"weave_legs","head":"",
		"owned":["ash_staff","weave_legs","arcanist_robe"],"bag":{"bag0":"arcanist_robe","bag1":"potion"}},true)
	menu.update_inventory(state)
	var view := menu.loadout
	view.inspect("bag0")
	for i in 5: await process_frame
	var card := view.detail.get_child(0)
	var labels := card.find_children("*","Label",true,false)
	check(labels.any(func(label): return "Zestaw 2/2" in label.text and "Nogawice splotu" in label.text),
		"Szata zapowiada premię z założonymi nogawicami.")
	check(view.detail.get_global_rect().grow(1).encloses(card.get_global_rect()),
		"Karta zestawu mieści się w kolumnie przy 120% skali UI.")
	menu.update_inventory(hero)

func check_scrolls_and_stats():
	var view := menu.loadout
	var state := hero.duplicate(true)
	state.merge({"scrolls":3,"mana":4,"max_mana":9,"stamina":13.6,"max_stamina":22})
	state.bag.bag2 = "portal_scroll"
	menu.update_inventory(state)
	var scroll: Button = menu.cells.bag2
	check(scroll.art != null and scroll.count == 3 and "90 s" in scroll.tooltip_text,"Zwój ma ikonę, licznik i czas powrotu.")
	click(scroll,MOUSE_BUTTON_RIGHT)
	expect("portal_scroll")
	click(scroll,MOUSE_BUTTON_LEFT,true)
	expect("portal_scroll")
	click(scroll)
	click(view.use)
	expect("portal_scroll")
	state.scrolls = 2
	menu.update_inventory(state)
	check(scroll.count == 2 and view.meters.stamina.amount.text == "13 / 22","Licznik i kondycja zmieniają się bez przenoszenia przedmiotu.")
	click(view.expand)
	for i in 4: await process_frame
	check(view.report.visible and not view.detail.visible and not scroll.embedded,"Modyfikatory zostawiają podpowiedzi po najechaniu.")
	var first := view.report.rows.get_child(0)
	state.hp -= 1
	state.mana += 1
	state.stamina = 20.25
	menu.update_inventory(state)
	check(view.meters.max_hp.amount.text == "4 / 8" and view.meters.max_mana.amount.text == "5 / 9"
		and view.meters.stamina.amount.text == "20 / 22" and view.report.rows.get_child(0) == first,
		"Regeneracja odświeża paski bez przebudowy tabeli.")
	for profession in view.report.Classes.IDS:
		state.class_id = profession
		state.melee_weapon = view.report.Classes.INFO[profession][2]
		if state.melee_weapon == "buckler": state.melee_weapon = "guard_sword"
		menu.update_inventory(state)
		var heading := view.report.rows.get_child(0)
		check(heading.get_child(2).text == str(Economy.main_damage(state)),
			"Tabela wylicza obrażenia założonej broni · "+profession)
	click(menu.cells.bag3)
	check(not view.report.visible and view.detail.visible and scroll.embedded,"Wybór przedmiotu wraca do porównania.")
	menu.update_inventory(hero)

func check_actions():
	var view := menu.loadout
	var cells := menu.cells
	var original := hero.duplicate(true)
	click(cells.bag3)
	motion(cells.bag5.get_global_rect().get_center())
	check(view.selected == "bag5" and view.pinned == "bag3" and commands.is_empty(),"Najechanie zachowuje przypięty łuk.")
	click(view.use)
	expect("move/bag3/melee_weapon/war_bow/guard_sword")
	click(cells.head,MOUSE_BUTTON_RIGHT)
	expect("move/head/bag0/helm/")
	click(cells.bag5,MOUSE_BUTTON_LEFT,true)
	expect("move/bag5/ring/iron_ring~edge~herb/")
	cells.bag5.grab_focus()
	var key := InputEventKey.new()
	key.keycode = KEY_ENTER
	for down in [true,false]:
		key.pressed = down
		root.push_input(key,true)
	expect("move/bag5/ring/iron_ring~edge~herb/")
	click(cells.bag1,MOUSE_BUTTON_RIGHT)
	expect("potion")
	click(cells.bag6,MOUSE_BUTTON_RIGHT)
	click(cells.legs,MOUSE_BUTTON_RIGHT)
	check(commands.is_empty() and hero == original,"Materiał i puste pole są nieaktywne. Klient czeka na stan serwera.")
	hero.hp = hero.max_hp
	menu.update_inventory(hero)
	click(cells.bag1,MOUSE_BUTTON_RIGHT)
	check(commands.is_empty() and view.use.disabled,"Pełne zdrowie blokuje użycie mikstury.")
	var from: Vector2 = cells.bag5.get_global_rect().get_center()
	var to: Vector2 = cells.ring.get_global_rect().get_center()
	motion(from)
	mouse(from,true)
	var step := Vector2(12,0)
	motion(from+step,step)
	await process_frame
	motion(to,to-from-step)
	await process_frame
	check(root.gui_is_dragging() and cells.ring.drop_target and not cells.head.drop_target,"Podświetlenie pasującego pola.")
	mouse(to,false)
	await process_frame
	expect("move/bag5/ring/iron_ring~edge~herb/")
	check(not cells.ring.drop_target,"Po upuszczeniu gaśnie podświetlenie.")
	click(cells.bag3)
	for button in [view.sort_rarity,view.sort_type]:
		var command := "sort/rarity" if button == view.sort_rarity else "sort/type"
		click(button)
		expect(command)
		check(Economy.trade(hero,command,false),"Sortowanie przez serwer.")
		menu.update_inventory(hero)
		check(view.selected == hero.bag.find_key("war_bow"),"Sortowanie zachowuje zaznaczony przedmiot.")
	click(view.use)
	expect("move/%s/melee_weapon/war_bow/guard_sword" % hero.bag.find_key("war_bow"))
	for item in Economy.STORE_ITEMS:
		if hero.bag.size() == Bag.SIZE: break
		if item in hero.owned or item in Bag.STACKS: continue
		hero.bag[Bag.first_free(hero.bag)] = item
		hero.owned.append(item)
	menu.update_inventory(hero)
	check(view.use.disabled and not view.use.tooltip_text.is_empty(),"Przy pełnym plecaku brakuje miejsca na broń i tarczę.")
	click(cells.head)
	check(view.use.disabled and not view.use.tooltip_text.is_empty(),"Przy pełnym plecaku nie można zdjąć hełmu.")
	click(cells.head,MOUSE_BUTTON_RIGHT)
	check(commands.is_empty(),"Zablokowane zdejmowanie nie wysyła polecenia.")

func run():
	root.disable_3d = true
	root.size = Vector2i(1920,1080)
	root.add_child(menu)
	menu.setup(LineEdit.new(),LineEdit.new(),Label.new(),func(): pass)
	menu.in_session = true
	menu.home()
	menu.item_requested.connect(func(command): commands.append(command))
	menu.inventory()
	var fresh := hero.duplicate(true)
	fresh.merge({"melee_weapon":"","offhand":"","head":"","owned":["buckler"],"bag":{"bag0":"buckler","bag1":"potion"}},true)
	menu.update_inventory(fresh)
	check(menu.loadout.selected == "bag0" and not menu.loadout.use.disabled and menu.cells.melee_weapon.art == null
		and menu.cells.melee_weapon.attribute.is_empty() and "Miecz traktu" in menu.cells.melee_weapon.get_tooltip(),
		"Nowa postać widzi w plecaku sprzęt do założenia, a opis broni podstawowej pozostaje na pustym polu.")
	menu.update_inventory(hero)
	check(menu.cells.size() == Bag.SIZE+Bag.NAMES.size(),"Wszystkie pola ekwipunku i plecaka.")
	await check_layout()
	await check_outfit()
	check_scaling()
	check_armor()
	await check_set_card()
	await check_scrolls_and_stats()
	await check_actions()
	menu.queue_free()
	await process_frame
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Ekwipunek, porównanie, sterowanie, sortowanie i skala UI")
	quit(0 if failures.is_empty() else 1)
