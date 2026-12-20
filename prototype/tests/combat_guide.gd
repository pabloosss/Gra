extends SceneTree

const Menu := preload("res://crypt_menu.gd")
const L := preload("res://language.gd")
const Combat := preload("res://combat_style.gd")
const Classes := preload("res://hero_classes.gd")
var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func _initialize(): run.call_deferred()

func check_layout(menu: Menu):
	for frame in 5: await process_frame
	var bounds := menu.card.get_global_rect()
	check(root.get_visible_rect().grow(1).encloses(bounds),"Ramka poza ekranem · %s" % bounds)
	for control: Control in menu.page.find_children("*","Control",true,false):
		if not control.is_visible_in_tree(): continue
		check(bounds.grow(1).encloses(control.get_global_rect()),"Element poza ramką · %s" % control.name)
		if control is Label:
			check(control.get_visible_line_count() >= control.get_line_count(),"Ucięty opis · "+control.text)

func has_text(parent: Control, expected: String) -> bool:
	for label: Label in parent.find_children("*","Label",true,false):
		if expected in label.text: return true
	return false

func press(parent: Control, caption: String):
	for button: Button in parent.find_children("*","Button",true,false):
		if button.tr(button.text) == L.t(caption):
			button.pressed.emit()
			return
	failures.append("Brak przycisku "+caption)

func run():
	var menu := Menu.new()
	root.add_child(menu)
	menu.setup(LineEdit.new(),LineEdit.new(),Label.new(),func(): pass)
	var custom := ConfigFile.new()
	custom.set_value("bindings","skill",KEY_F12)
	custom.set_value("bindings","weapon",KEY_F11)
	L.Bindings.apply(custom)
	for locale in ["pl","en"]:
		L.apply(locale)
		for session in [false,true]:
			root.size = Vector2i(1280,720) if session else Vector2i(1920,1080)
			root.content_scale_factor = 1.2
			menu.in_session = session
			menu.wearer = {"class_id":"necromancer"} if session else {}
			menu.home()
			menu.show_guide()
			await check_layout(menu)
			check(has_text(menu.page,"[F11]") and has_text(menu.page,"[F12]"),"Skróty broni i klasy w pomocy")
			press(menu.page,"Walka")
			var guide := menu.page.get_child(0) as Menu.CombatGuide
			if not guide:
				failures.append("Brak przewodnika")
				continue
			await check_layout(menu)
			check(has_text(guide,"F12"),"Skrót na karcie klasy")
			var active := Classes.id(menu.wearer)
			check(guide.tabs.get_node(active).button_pressed and guide.tabs.get_node(active).has_focus(),"Wybrana klasa "+active)
			for id: String in Classes.IDS:
				var entry := {"class_id":id}
				var button: Button = guide.tabs.get_node(id)
				button.button_pressed = true
				button.pressed.emit()
				await check_layout(menu)
				check(guide.specialty.text == Classes.specialty(entry),"Specjalizacja "+id)
				check(guide.titles[0].text == Combat.power_name(id) and guide.tips[0].text == Combat.power_tip(id),"Technika "+id)
				check(guide.titles[1].text == Combat.defense_name(id) and guide.tips[1].text == Combat.defense_tip(id),"Obrona "+id)
				check("[F12] "+guide.tips[2].text == Classes.description(entry),"Opis zdolności "+id)
				check(guide.icons[2].texture == Menu.CryptTheme.Emblems.icon("skill_"+id),"Ikona "+id)
			check(Classes.id(menu.wearer) == active,"Podgląd zmienił klasę gracza")
			press(menu.page,"Wstecz")
			check(menu.heading.text == L.t("Jak grać"),"Powrót do przewodnika")
			press(menu.page,"Wstecz")
			check(not menu.settings_open,"Powrót do menu")
	menu.queue_free()
	await process_frame
	for error in failures: printerr(error)
	if failures.is_empty(): print("OK · Przewodnik walki, sześć klas, PL/EN i własne klawisze")
	quit(0 if failures.is_empty() else 1)
