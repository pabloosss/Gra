extends SceneTree

const Menu := preload("res://crypt_menu.gd")
const Journey := preload("res://journey.gd")
const Economy := preload("res://economy.gd")

var menu := Menu.new()
var failures := PackedStringArray()
var commands: Array[String] = []
var hero := {
	"name":"Wielisława","model":18,"p":Vector2.ZERO,"xp":80,"oath":"iron",
	"talents":[],"talent_training":false,"strength":4,"dexterity":6,"spell_power":3,
	"hp":7,"max_hp":9,"mana":3,"max_mana":10,"stamina":11.75,"max_stamina":24,"gold":73,
	"training_ranks":{"strength":2,"dexterity":4,"spell_power":1,"max_stamina":2},"kills":5,
	"head":"helm","legs":"","charm":"","ring":"well_ring","melee_weapon":"guard_sword","offhand":"buckler",
	"owned":["helm","guard_sword","buckler","well_ring"],"bag":{"bag0":"potion"},"potions":2
}

func _initialize(): run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func click(button: Button):
	var motion := InputEventMouseMotion.new()
	motion.position = button.get_global_rect().get_center()
	root.push_input(motion,true)
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = motion.position
	for down in [true,false]:
		event.pressed = down
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		root.push_input(event,true)

func check_layout():
	for scale in [0.8,1.0,1.2]:
		root.content_scale_factor = scale
		for i in 6: await process_frame
		var bounds := menu.card.get_global_rect()
		var context := " przy %.0f%%" % (100*scale)
		check(root.get_visible_rect().encloses(bounds),"Karta postaci poza ekranem"+context)
		var panel := menu.stats_panel
		var text_width := panel.skill_name.get_theme_font("font").get_string_size(panel.skill_name.text,HORIZONTAL_ALIGNMENT_LEFT,-1,panel.skill_name.get_theme_font_size("font_size")).x
		check(panel.skill_name.size.x >= text_width and panel.stage.get_global_rect().encloses(panel.skill_strip.get_global_rect()),
			"Widoczna nazwa zdolności pod postacią"+context)
		var occupied: Array[Rect2] = []
		for key in Economy.ATTRIBUTES:
			var button: Button = menu.offers[key]
			var rect := button.get_global_rect()
			check(rect.has_area() and bounds.encloses(rect) and button.is_visible_in_tree(),"Niewidoczny trening "+key+context)
			for other in occupied:
				check(not rect.intersects(other),"Nachodzące przyciski treningu "+key+context)
			occupied.append(rect)
			var price := Economy.training_price(hero,key)
			check(button.get_meta("price",-1) == price and not button.disabled,"Nieaktualna oferta "+key+context)
			click(button)
			check(commands == ["train/%s/%d" % [key,price]],"Kliknięcie nie przekazało jednej aktualnej oferty "+key+context)
			commands.clear()

func check_preview():
	var panel := menu.stats_panel
	for key in Economy.ATTRIBUTES:
		var price := Economy.training_price(hero,key)
		var trained := hero.duplicate(true)
		check(Economy.buy_training(trained,key,price),"Trening dostępny na serwerze · "+key)
		check(panel.values[key].text == str(hero[key]) and panel.future[key].text == str(trained[key]),
			"Podgląd treningu musi zgadzać się z wynikiem zakupu · "+key)
	var state := hero.duplicate(true)
	state.class_id = "ranger"
	menu.update_inventory(state)
	check("Tropiciel" in panel.oath.text and "Zręczność" in panel.oath.tooltip_text,
		"Klasa widoczna na karcie nie może zależeć od kosmetycznego wyglądu.")
	check(panel.skill_name.text == "[3] Grad strzał" and panel.skill_icon.texture != null and "Zręczność" in panel.skill_strip.tooltip_text
		and "8 s" in panel.skill_strip.tooltip_text,"Karta klasy pokazuje aktywną umiejętność, koszt i odnowienie.")
	state.oath = ""
	menu.update_inventory(state)
	check(panel.oath.text == "Tropiciel" and not "Przysięga" in panel.oath.tooltip_text,"Karta bez dawnej przysięgi.")
	state.hp = 1
	state.mana = 0
	state.stamina = 2.75
	menu.update_inventory(state)
	check(is_equal_approx(panel.meters.max_hp.fraction,1.0/state.max_hp) and panel.meters.max_mana.fraction == 0.0
		and is_equal_approx(panel.meters.stamina.fraction,state.stamina/state.max_stamina),"Zmiana samych zasobów aktualizuje paski.")
	check(panel.meters.stamina.amount.text == "2 / 24" and panel.values.max_stamina.text == "24"
		and panel.future.max_stamina.text == "26","Trening podnosi limit kondycji niezależnie od zmęczenia.")
	state.xp = 91
	menu.update_inventory(state)
	var rank := Journey.level(state.xp)
	var start: int = Journey.THRESHOLDS[rank-1]
	var needed: int = Journey.THRESHOLDS[rank]-start
	var earned: int = state.xp-start
	var amount := panel.xp.amount.text
	check(is_equal_approx(panel.xp.fraction,float(earned)/needed)
		and amount.get_slice("/",0).to_int() == earned and amount.get_slice("/",1).to_int() == needed,
		"Pasek i licznik PD powinny pokazywać ten sam postęp w bieżącym poziomie.")
	check(str(state.xp) in panel.xp.tooltip_text,"Łączne doświadczenie widoczne po najechaniu na pasek.")
	state.xp = Journey.THRESHOLDS.back()
	state.oath = "spring"
	var weapons := {"":"strength","ember_staff":"spell_power","guard_sword":"strength",
		"war_bow":"dexterity","hunting_bow~edge":"dexterity","hooked_dagger":"dexterity","scout_dagger":"dexterity"}
	for weapon in weapons:
		state.melee_weapon = weapon
		state.offhand = "buckler" if weapon in ["guard_sword","scout_dagger"] else ""
		menu.update_inventory(state)
		check(panel.xp.fraction == 1.0,"Pełny pasek doświadczenia na najwyższym poziomie.")
		var stat: String = weapons[weapon]
		check(panel.attack_icon.texture != null and panel.attack_icon.texture == panel.Emblems.icon(stat)
			and Economy.NAMES[stat] in panel.scaling.text and Economy.DETAILS[stat] in panel.attack_group.tooltip_text,
			"Broń i jej cecha powinny mieć pasującą ikonę i opis · "+weapon)
		var damage := Economy.main_damage(state)
		check(("%d → %d" % [damage,damage+1]) in panel.offers[stat].tooltip_text,
			"Podpowiedź treningu zawiera zmianę obrażeń noszonej broni · "+weapon)
		check(panel.totals.attack.text == str(damage)
			and panel.totals.fireball.text == str(Economy.spell_damage(state))
			and panel.totals.defense.text == str(Economy.defense(state))
			and panel.totals.potion.text.to_int() == Economy.potion_heal(state),
			"Wartości bojowe uwzględniają wyposażenie i przysięgę · "+weapon)
	var attack := int(panel.totals.attack.text)
	state.dexterity += 1
	menu.update_inventory(state)
	check(panel.values.dexterity.text == str(state.dexterity) and panel.totals.attack.text == str(attack+1),
		"Sama zmiana zręczności powinna odświeżyć atak sztyletem.")
	menu.update_inventory(hero)

func check_updates():
	var controls := menu.stats_panel.find_children("*","Control",true,false)
	for i in 20: menu.update_inventory(hero.duplicate(true))
	check(controls == menu.stats_panel.find_children("*","Control",true,false),"Powtarzane dane wymieniają kontrolki.")
	# Crossing the third training rank changes the quote by more than the usual step.
	var price := Economy.training_price(hero,"strength")
	check(Economy.buy_training(hero,"strength",price),"Zakup treningu siły.")
	var next := Economy.training_price(hero,"strength")
	hero.gold = next-1
	menu.update_inventory(hero)
	check(menu.offers.strength.get_meta("price",-1) == next and menu.offers.strength.disabled,
		"Po treningu cena rośnie i brakuje złota na następny poziom siły.")
	check(not menu.offers.spell_power.disabled,"Tańszy trening powinien pozostać dostępny.")
	click(menu.offers.strength)
	check(commands.is_empty(),"Brak złota powinien blokować polecenie treningu.")
	hero.gold = next
	menu.update_inventory(hero)
	check(not menu.offers.strength.disabled,"Dokładna kwota wystarcza do treningu.")
	click(menu.offers.strength)
	check(commands == ["train/strength/%d" % next],"Po zakupie przycisk wysyła nową cenę.")
	commands.clear()
	hero.hp = 0
	menu.update_inventory(hero)
	for button: Button in menu.offers.values():
		check(button.disabled,"Trening jest zablokowany po śmierci.")
		click(button)
	check(commands.is_empty(),"Martwa postać wysłała polecenie treningu.")

func check_pause_shortcuts():
	var game = load("res://crypt.tscn").instantiate()
	root.add_child(game)
	game.panel.in_session = true
	game.alive = true
	for key in [KEY_C,KEY_I]:
		game.panel.home()
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = true
		root.push_input(event,true)
		event.pressed = false
		root.push_input(event,true)
		check(game.panel.inventory_open and game.panel.stats_open == (key == KEY_C),
			"Skrót widoczny w menu pauzy powinien otworzyć odpowiednią kartę · " + OS.get_keycode_string(key))
	game.queue_free()
	await process_frame

func run():
	root.disable_3d = true
	root.size = Vector2i(1920,1080)
	root.add_child(menu)
	menu.setup(LineEdit.new(),LineEdit.new(),Label.new(),func(): pass)
	menu.in_session = true
	menu.home()
	menu.item_requested.connect(func(command): commands.append(command))
	menu.wearer = hero
	menu.inventory(false,true)
	if not menu.stats_panel or menu.offers.size() != Economy.ATTRIBUTES.size() or not menu.offers.has_all(Economy.ATTRIBUTES):
		printerr("Brak pełnej listy treningów po otwarciu karty postaci.")
		quit(1)
		return
	var before := hero.duplicate(true)
	await check_layout()
	check(hero == before,"Klient zmienił statystyki przed odpowiedzią serwera.")
	for page in [menu.inventory,menu.open_talents]:
		var old: WeakRef = weakref(menu.stats_panel)
		page.call()
		var target: Control = menu.loadout if page == menu.inventory else menu.tree_panel
		check(target and target.is_visible_in_tree(),"Nie udało się przejść do ekwipunku lub talentów.")
		menu.update_inventory(hero)
		await process_frame
		check(not old.get_ref(),"Po opuszczeniu karty poprzedni widok nadal istnieje.")
		menu.inventory(false,true)
		for i in 6: await process_frame
		check(menu.stats_panel.is_visible_in_tree() and menu.offers.has_all(Economy.ATTRIBUTES),
			"Powrót do statystyk przywraca trening.")
	check_preview()
	check_updates()
	menu.queue_free()
	await process_frame
	await check_pause_shortcuts()
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Karta postaci, ceny treningu, skala i zmiana widoku")
	quit(0 if failures.is_empty() else 1)
