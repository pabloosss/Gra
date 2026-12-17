extends SceneTree

const Talents := preload("res://talents.gd")
const Journey := preload("res://journey.gd")
const Economy := preload("res://economy.gd")
var failures := PackedStringArray()

func _initialize(): run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func check_paths():
	# Every branch has a legal purchase order under the normal nine-point cap.
	var seen := {}
	var hero := {"xp":Journey.THRESHOLDS[-1],"talent_training":false,"talents":[]}
	for route in [
		["bleed","cleave","frenzy","interrupt","shockwave","execute"],
		["bleed","leech","interrupt","execute","frost","frostbite","shatter"],
		["dodge","breath","veil","interrupt","shockwave"],
		["dodge","counter","interrupt","execute"],
		["fan","scatter","chain"],
		["twin","blast","siphon","echo","chain"]
	]:
		check(Talents.restore(hero,route) == route,"Dozwolony zestaw talentów · "+str(route))
		for id in route: seen[id] = true
	for id in Talents.NODES:
		check(seen.has(id),"Dostępny talent · "+id)
		if not Talents.NODES[id].requires.is_empty():
			check(not Talents.blocked(hero,id).is_empty(),"Brak drogi na skróty · "+id)
	hero.xp = Journey.THRESHOLDS[4]
	check(Talents.restore(hero,["fan","scatter","chain"]) == ["fan","scatter"],
		"Spopielenie wymaga poziomu 6 nawet przy wystarczającej liczbie punktów.")

func run():
	check_paths()
	var game = load("res://crypt.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.save_path = OS.get_temp_dir().path_join("talents-%s.cfg" % Crypto.new().generate_random_bytes(8).hex_encode())
	var legacy := {"id":"legacy","name":"Iga","model":18}
	game.lives.set_value(legacy.id,"xp",80)
	game.lives.set_value(legacy.id,"gold",17)
	game.add_player(1,legacy)
	var p: Dictionary = game.players[1]
	check(p.talents.is_empty() and Talents.available(p) == 4,"Starsza postać na poziomie 5 ma od razu cztery punkty.")
	for request in ["talent","talent/learn","talent/learn/twin/0","talent/learn/unknown","talent/learn/blast","talent/learn/echo"]:
		game.apply_item(1,request)
		check(p.talents.is_empty(),"Odrzucenie polecenia " + request)
	for key in ["twin","twin","echo","siphon","echo","bleed"]:
		game.apply_item(1,"talent/learn/"+key)
	check(p.talents == ["twin","siphon","echo"] and Talents.available(p) == 0,
		"Wystarcza jedna odnoga, ostatni talent kosztuje dwa punkty, powtórki i zakupy ponad limit odpadają.")
	game.leave_world(1)
	game.lives.clear()
	check(game.lives.load(game.save_path) == OK,"Ponowne wczytanie zapisu z dysku.")
	game.add_player(1,{"id":"new","name":"Olek","model":19})
	p = game.players[1]
	check(p.talents.is_empty() and Talents.available(p) == 0,"Nowa postać nie dziedziczy talentów.")
	for rank in range(1,Journey.THRESHOLDS.size()):
		Journey.gain_xp(p,Journey.THRESHOLDS[rank]-p.xp)
		check(Talents.available(p) == rank,"Punkt za awans na poziom %d." % (rank+1))
	game.leave_world(1)
	game.add_player(1,legacy)
	p = game.players[1]
	check(p.talents == ["twin","siphon","echo"] and Talents.available(p) == 0,"Wybory wracają z właściwą postacią.")
	p.p = Economy.CHEST
	game.apply_item(1,"talent/reset")
	check(p.talents.size() == 3,"Poza treningiem skrzynia nie umożliwia zwrotu punktów.")
	p.p = Economy.SHOP
	game.apply_item(1,"talent/reset/extra")
	check(p.talents.size() == 3,"Nieprawidłowe polecenie resetu nie usuwa talentów.")
	Journey.gain_xp(p,45)
	p.hp = 0
	game.apply_item(1,"talent/learn/bleed")
	game.apply_item(1,"talent/reset")
	check(p.talents == ["twin","siphon","echo"],"Martwa postać nie uczy się ani nie resetuje talentów.")
	p.hp = 1
	var path: String = game.save_path
	game.save_path = path.path_join("unavailable.cfg")
	for command in ["talent/learn/bleed","talent/reset"]:
		game.apply_item(1,command)
		check(p.talents == ["twin","siphon","echo"] and game.lives.get_value(legacy.id,"talents") == p.talents,
			"Błąd zapisu wycofuje zmianę na serwerze i w pamięci zapisu · "+command)
	game.save_path = path
	game.apply_item(1,"talent/reset")
	check(p.talents.is_empty() and Talents.available(p) == 5 and p.gold == 17,"Darmowy reset w azylu zwraca wszystkie punkty.")
	game.leave_world(1)
	var broken := {"id":"broken","name":"Gaja","model":20}
	game.lives.set_value(broken.id,"xp",24)
	game.lives.set_value(broken.id,"talents",[42,"unknown","echo","blast","twin","twin","blast","dodge"])
	game.add_player(1,broken)
	p = game.players[1]
	check(p.talents == ["twin","blast"] and Talents.available(p) == 0,"Uszkodzony zapis nie omija wymagań i limitu punktów.")
	check(Talents.restore(p,{"twin":true}).is_empty(),"Nieprawidłowy format zapisu daje pustą listę.")
	game.leave_world(1)
	game.training_server = true
	game.add_player(1,{"id":"training","name":"Próba","model":21})
	p = game.players[1]
	check(p.xp == 0 and Talents.available(p) == 9,"Trening udostępnia dziewięć punktów od początku.")
	for key in ["dodge","counter","veil"]: game.apply_item(1,"talent/learn/"+key)
	p.p = Economy.CHEST + Vector2.UP * (Economy.REACH+1)
	game.apply_item(1,"talent/reset")
	check("veil" in p.talents and Talents.available(p) == 5,"Na treningu nie trzeba zdobywać poziomów, reset wymaga podejścia do skrzyni.")
	p.p = Vector2(0,12)
	game.apply_item(1,"talent/reset")
	check("veil" in p.talents,"Współrzędne azylu na mapie treningowej nie pozwalają na zwrot punktów.")
	p.p = Economy.CHEST
	game.apply_item(1,"talent/reset")
	check(p.talents.is_empty() and Talents.available(p) == 9,"Skrzynia treningowa pozwala rozdać punkty ponownie.")
	var build := ["bleed","leech","interrupt","execute","frost","frostbite","shatter"]
	for key in build: game.apply_item(1,"talent/learn/"+key)
	game.leave_world(1)
	game.lives.clear()
	check(game.lives.load(game.save_path) == OK,"Ponowne wczytanie obu ścieżek z dysku.")
	game.add_player(1,{"id":"training","name":"Próba","model":21})
	check(game.players[1].talents == build and Talents.available(game.players[1]) == 0,
		"Serwer zachowuje wszystkie punkty rozdane pomiędzy Stal i unik oraz Żar i lód.")
	game.leave_world(1)
	DirAccess.remove_absolute(game.save_path)
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Punkty talentów, wymagania, zapisy postaci i reset")
	quit(0 if failures.is_empty() else 1)
