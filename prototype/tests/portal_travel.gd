extends SceneTree
## Personal return tickets, hero saves and campaign checkpoints.
const Act := preload("res://corruption.gd")
const Session := preload("res://portal_travel.gd")
const Mill := preload("res://mill_layout.gd")
const Portal := preload("res://town_portal.gd")
const ENTRY := {"id":"act_session","name":"Ina","model":18}
var game
var p: Dictionary
var failures := PackedStringArray()

func _initialize(): call_deferred("run")

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func login():
	game.add_player(1,ENTRY)
	game.chapter.enter(1)
	p = game.players[1]

func reload():
	game.leave_world(1)
	game.lives.clear()
	check(game.lives.load(game.save_path) == OK,"Odczyt zapisu")
	login()

func outer_valley():
	# Both new banks cross the former cutoffs for the underground scenes.
	for point in [Vector2(-111,-245),Vector2(111,-245),Vector2(0,-401)]:
		check(not Mill.inside(point) and not Session.Cave.inside(point),"Skraj doliny zaklasyfikowany jako podziemie")
		check(game.projectile_in_world(Vector3(point.x,1.5,point.y)),"Pocisk znika na skraju doliny")
	for point in [Vector3(-124,1,-245),Vector3(124,1,-245),Vector3(0,1,-430)]:
		check(not game.projectile_in_world(point),"Pocisk poza urwiskiem")

func portals():
	game.lives.clear()
	game.lives.set_value(ENTRY.id,"scrolls",2)
	login()
	game.apply_item(1,"portal_scroll")
	check(p.scrolls == 2,"Zakaz wydawania zwojów w osadzie")
	var where := Vector2(111,-245)
	p.p = where
	game.apply_item(1,"portal_scroll")
	var view := {}
	game.portals.snapshot(1,view)
	check(p.scrolls == 1 and p.p == Portal.LANDING and view.get("return_seconds") == 90,"Zużycie i portal")
	var other := {}
	game.portals.snapshot(2,other)
	check(other.is_empty(),"Portal widoczny dla właściciela")
	game.activate_station(1)
	check(p.p == Portal.LANDING,"Ochrona przed podwójnym E")
	game.tick += 15
	game.activate_station(1)
	check(p.p == where and not game.portals.tickets.has(1),"Jednorazowy powrót")
	game.tick += 15
	game.apply_item(1,"portal_scroll")
	game.tick += Session.RETURN_TICKS
	check(game.portals.return_trip(1) and p.p == Portal.LANDING,"Wygaśnięcie powrotu")
	reload()
	check(p.scrolls == 0 and not p.bag.values().has("portal_scroll"),"Zapis zużycia ostatniego zwoju")

func from_mine():
	game.leave_world(1)
	game.lives.set_value(ENTRY.id,"scrolls",2)
	login()
	var mine: Vector2 = game.cave.point("Powrot")
	p.cave_run_id = "mine_a"
	game.cave_run = {"id":"mine_a"}
	p.p = mine
	game.apply_item(1,"portal_scroll")
	game.tick += 13
	game.activate_station(1)
	check(p.p == mine and p.scrolls == 1,"Powrót do tej samej wyprawy")
	game.tick += 13
	game.apply_item(1,"portal_scroll")
	game.tick += 13
	game.cave_run = {"id":"mine_b"}
	game.activate_station(1)
	check(p.p == Portal.LANDING and not game.portals.tickets.has(1),"Zmiana wyprawy zamyka wejście")
	game.cave_run = {}

func from_cellar():
	game.leave_world(1)
	game.lives.set_value(ENTRY.id,"zepsucie",{"trakt_step":23,"seals":1})
	game.lives.set_value(ENTRY.id,"scrolls",2)
	login()
	p.p = Mill.CENTER
	var valid: String = game.save_path
	game.save_path = valid.path_join("unavailable.cfg")
	game.apply_item(1,"portal_scroll")
	check(p.scrolls == 2 and p.p == Mill.CENTER and not game.portals.tickets.has(1),"Błąd zapisu zabrał zwój")
	game.save_path = valid
	game.apply_item(1,"portal_scroll")
	check(p.p == Portal.LANDING and game.chapter.goal(p,[]) == Mill.HATCH,"Powrót do osady w czasie zadania")
	game.tick += 13
	game.activate_station(1)
	check(p.p == Mill.CENTER and p.trakt_step == 23 and p.seals == 1,"Zachowanie pieczęci w piwnicy")
	game.tick += 13
	p.trakt_step = 30
	p.seals = 7
	game.apply_item(1,"portal_scroll")
	check(Act.can_read_receipt(p),"Scena po zabraniu Kostka przy użyciu zwoju")
	reload()
	check(not game.portals.tickets.has(1) and p.scrolls == 0 and p.trakt_step == 30,"Bilet nie przechodzi między sesjami")

func run():
	game = load("res://crypt.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.show_numbers = false
	game.save_path = OS.get_temp_dir().path_join("act-%s.cfg" % Crypto.new().generate_random_bytes(8).hex_encode())
	await physics_frame
	outer_valley()
	portals()
	from_mine()
	from_cellar()
	game.leave_world(1)
	DirAccess.remove_absolute(game.save_path)
	game.free()
	for failure in failures: printerr(failure)
	if failures.is_empty(): print("OK · Zwój, powrót z osady, piwnica, uprawnienia i zapis")
	quit(0 if failures.is_empty() else 1)
