extends SceneTree

const T := preload("res://trophies.gd")
const L := preload("res://language.gd")
const Enemy := preload("res://trakt_enemy.gd")
const HERO := {"name":"Mira","id":"trophy-hero","class_id":"mage","model":20}

class Host extends "res://crypt.gd":
	var reject := false
	func replace_character_save() -> Error:
		return ERR_FILE_CANT_WRITE if reject else super()

var game := Host.new()
var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func _initialize(): run.call_deferred()

func check_loot(p: Dictionary):
	for job in T.Classes.IDS:
		var actor := p.duplicate(true)
		actor.class_id = job
		var caster := T.Classes.stat(actor) == "spell_power"
		for cost in [6,10]:
			var options := T.offers(actor,cost)
			check(options.size() == 3,"Wybór nagród · "+job)
			for item in options:
				if item == "gold": continue
				check(T.Gear.tier(item) == (1 if cost == 6 else 2) and T.Gear.texture(item) != null,"Rzadkość i grafika · "+item)
				check(not ("edge" in item if caster else "cinder" in item),"Niewłaściwy ryt · "+job)
				actor.vault.append(item)
			for item in T.offers(actor,cost):
				check(item not in actor.vault,"Powtórka ze schowka · "+item)
	var full := p.duplicate(true)
	for i in T.Bag.SIZE: full.bag[T.Bag.bag_key(i)] = "helm"
	full.potions = 0
	check(T.prepare(full,T.request(full,3,"potion")).is_empty(),"Brak miejsca na nowy stos.")
	full.bag.bag0 = "potion"
	full.potions = 2
	var loot := T.prepare(full,T.request(full,3,"potion"))
	check(loot.potions == 4 and loot.bag.size() == T.Bag.SIZE and loot.trophies.count == 7,"Istniejący stos i reszta trofeów.")
	check(T.prepare(full,T.request(full,10,"gold")).gold == p.gold+14,"Złoto przy pełnym plecaku.")

func sync():
	game.send_view(1,game.public_players(),[])

func key(code: Key):
	var event := InputEventKey.new()
	event.keycode = code
	for down in [true,false]:
		event.pressed = down
		root.push_input(event,true)

func click(button: Button):
	var pos := button.get_global_rect().get_center()
	var hover := InputEventMouseMotion.new()
	hover.position = pos
	root.push_input(hover,true)
	var event := InputEventMouseButton.new()
	event.position = pos
	event.button_index = MOUSE_BUTTON_LEFT
	for down in [true,false]:
		event.pressed = down
		root.push_input(event,true)

func check_menu(p: Dictionary):
	var panel := game.panel
	root.size = Vector2i(960,540)
	root.content_scale_factor = 1.2
	panel.in_session = true
	panel.home()
	panel.hide()
	p.p = Vector2(0,-100)
	sync()
	key(KEY_ESCAPE)
	for i in 5: await process_frame
	click(panel.trophy_button)
	sync()
	for i in 5: await process_frame
	check(panel.trophy_page and panel.trophy_page.preview_only,"Podgląd z menu w terenie.")
	if panel.trophy_page:
		for button in panel.trophy_page.rows.get_children(): check(button.disabled,"Odbiór poza ogniskiem.")
	key(KEY_ESCAPE)
	p.p = game.hearth_site+Vector2.DOWN*1.8
	p.hp = 1
	p.armor = "arcanist_robe"
	p.owned.append(p.armor)
	sync()
	key(KEY_E)
	for i in 6: await process_frame
	var page := panel.trophy_page
	check(page and p.hp == p.max_hp and page.tier == 10,"Odpoczynek i wybór najwyższego progu.")
	if not page: return
	check(root.get_visible_rect().encloses(panel.card.get_global_rect()),"Nagrody poza ekranem przy 120%.")
	var item: String = page.rows.get_child(0).item
	check(item == "weave_legs~cinder~herb","Pierwszeństwo brakujących nogawic.")
	var request := T.request(p,10,item)
	game.reject = true
	var before := p.duplicate(true)
	click(page.rows.get_child(0))
	check(p == before and game.lives.get_value(HERO.id,"trophies").count == 10,"Błąd zapisu zużył trofea.")
	game.reject = false
	click(page.rows.get_child(0))
	sync()
	check(not panel.visible and item in p.bag.values() and p.owned.count(item) == 1 and p.trophies.count == 0,"Odbiór z widoku gry.")
	for i in 10: T.earn(p,"rat")
	game.apply_item(1,request)
	game.apply_item(1,T.request(p,3,"pyre_axe"))
	game.apply_item(1,T.request(p,2,"gold"))
	check(p.trophies.count == 10 and p.trophies.round == 1,"Stare lub sfałszowane żądanie.")
	L.apply("en")
	check(L.message("Za trofea otrzymujesz · 14 złota") == "Trophy reward · 14 gold","Angielski komunikat za złoto.")
	sync()
	key(KEY_E)
	for i in 5: await process_frame
	check(panel.heading.text == "Trail trophies","Tytuł po angielsku.")
	if panel.trophy_page:
		click(panel.trophy_page.tabs[3])
		for i in 4: await process_frame
		click(panel.trophy_page.rows.get_child(1))
		sync()
		check(p.scrolls == 1 and p.trophies.count == 7 and "portal_scroll" in p.bag.values(),"Zwój i zachowana nadwyżka.")
	L.apply("pl")

func run():
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.set_physics_process(false)
	game.save_path = "user://trophy-test-%d.cfg" % OS.get_process_id()
	L.apply("pl")
	L.Bindings.active = L.Bindings.DEFAULTS.duplicate()
	game.add_player(1,HERO)
	game.chapter.enter(1)
	var p: Dictionary = game.players[1]
	check(T.count(p) == 0,"Starszy zapis bez trofeów.")
	p.p = game.town.point("Kupiec")
	p.trakt_step = 4
	check(game.chapter.confirm(1,4) and T.count(p) == 1,"Wykonanie zadania aktu I.")
	check(not game.chapter.confirm(1,4) and T.count(p) == 1,"Ponowienie odbioru zadania.")
	p.p = game.town.point("KamienWozu")
	game.travel_stone(1,"KamienWozu")
	game.travel_stone(1,"KamienWozu")
	check(T.count(p) == 2,"Jedno przebudzenie kamienia.")
	var chest: StaticBody3D = game.chests.cart
	var front := chest.position + chest.basis.z*1.8
	p.p = Vector2(front.x,front.z)
	game.open_treasure(1)
	game.open_treasure(1)
	check(T.count(p) == 3,"Pierwsza wyprawa od wozu po kupca wystarcza na zapasy.")
	game.apply_item(1,T.request(p,3,"gold"))
	check(T.count(p) == 3,"Tylko przy ognisku.")
	game.deal_damage(1,Enemy.new("rat",p.p,true),30,"")
	check(T.count(p) == 3,"Przeciwnik treningowy.")
	game.add_player(47,{"id":"other","model":18,"name":"Dara"})
	var other: Dictionary = game.players[47]
	other.p = p.p
	var foe := Enemy.new("rat",p.p)
	foe.contributors[47] = true
	game.deal_damage(1,foe,30,"")
	game.deal_damage(1,foe,30,"")
	game.deal_damage(1,Enemy.new("skeleton",p.p),30,"")
	check(T.count(p) == 6 and T.count(other) == 1,"Zmiana celu, udział sojusznika i brak podwójnego zaliczenia.")
	check(not game.public_players()[1].has("trophies"),"Prywatny licznik.")
	p.hp = 0
	game.new_life(1)
	game.leave_world(1)
	game.lives.clear()
	check(game.lives.load(game.save_path) == OK,"Odczyt zapisu.")
	game.add_player(1,HERO)
	game.chapter.enter(1)
	p = game.players[1]
	check(T.count(p) == 6 and p.trophies.last == "skeleton","Śmierć i wylogowanie bez utraty postępu.")
	for i in 8: T.earn(p,"skeleton")
	check(T.count(p) == 10,"Limit trofeów.")
	p.owned.clear()
	p.bag.clear()
	check_loot(p)
	await check_menu(p)
	var saved := ConfigFile.new()
	check(saved.load(game.save_path) == OK and saved.get_value(HERO.id,"trophies").round == 2,"Trwały zapis obu odbiorów.")
	DirAccess.remove_absolute(game.save_path)
	game.free()
	await process_frame
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Trofea, 6 klas, 3 progi, drużyna, PL/EN, zapis i wymiana przy ogniu")
	quit(int(not failures.is_empty()))
