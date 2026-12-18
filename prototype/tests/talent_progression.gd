extends SceneTree

const Talents := preload("res://talents.gd")
const Journey := preload("res://journey.gd")
const Economy := preload("res://economy.gd")
const ROOTS := {
	"barbarian":["bleed","dodge"], "knight":["block","dodge"], "mage":["twin","frost"],
	"ranger":["volley","bleed"], "rogue":["ambush","dodge"], "necromancer":["curse","bone"]
}

var failures := PackedStringArray()

func _initialize(): run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func check_paths():
	var seen := {}
	check(Talents.Classes.IDS.size() == 6 and ROOTS.has_all(Talents.Classes.IDS),"Sześć klas z przypisanymi ścieżkami.")
	for profession in ROOTS:
		var hero := {"class_id":profession,"xp":Journey.THRESHOLDS[-1],"talent_training":false,"talents":[]}
		var branches := Talents.trees(hero)
		check(branches.size() == 2,"Dwie gałęzie · " + profession)
		var paths := {}
		for branch in branches:
			check(branch.slots.size() == 6,"Sześć talentów · " + branch.title)
			for key in branch.slots:
				var label: String = profession + " · " + key
				var node := Talents.node(hero,key)
				check(not paths.has(key) and not node.is_empty(),"Unikalny talent · " + label)
				if node.is_empty(): continue
				seen[key] = true
				var tier := int(branch.slots[key].y)
				check(node.level == [2,3,5,7][tier] and node.cost == [1,1,2,2][tier],"Wymagania i cena · " + label)
				var first: bool = key in ROOTS[profession]
				check(node.requires.is_empty() == first and Talents.blocked(hero,key).is_empty() == first,
					"Tylko początkowe talenty dostępne bez rodziców · " + label)
				if first:
					paths[key] = [key]
					check(Talents.restore(hero,[key]) == [key],"Pierwszy talent · " + label)
				# Test each incoming edge in isolation, including both alternatives at a merge.
				for parent in node.requires:
					check(branch.slots.has(parent) and paths.has(parent) and branch.slots[parent].y == tier-1,
						"Rodzic z poprzedniego piętra tej samej gałęzi · " + label)
					if not paths.has(parent): continue
					var route: Array = paths[parent] + [key]
					check(Talents.restore(hero,route) == route,"Dozwolona ścieżka · " + label + " przez " + parent)
					paths[key] = route
				if not paths.has(key): continue
				hero.xp = Journey.THRESHOLDS[node.level-2]
				check(Talents.restore(hero,paths[key]) == paths[key].slice(0,-1),"Za niski poziom · " + label)
				hero.xp = Journey.THRESHOLDS[node.level-1]
				check(Talents.restore(hero,paths[key]) == paths[key],"Zakup na wymaganym poziomie · " + label)
				hero.xp = Journey.THRESHOLDS[-1]
		check(paths.size() == 12 and paths.has_all(ROOTS[profession]),"Dwanaście osiągalnych talentów · " + profession)
		for key in Talents.NODES:
			if paths.has(key): continue
			check(Talents.node(hero,key).is_empty() and not Talents.blocked(hero,key).is_empty(),
				"Cudzy talent jest niedostępny · %s · %s" % [profession,key])
	check(seen.has_all(Talents.NODES.keys()),"Każdy zdefiniowany talent jest przypisany do klasy.")
	var invalid := {"class_id":"unknown","model":20,"xp":600,"talent_training":true,"talents":[]}
	check(not Talents.blocked(invalid,"twin").is_empty() and Talents.restore(invalid,["twin","dodge"]).is_empty(),
		"Nieznana klasa nie może otrzymać talentów przez zakup ani odtworzenie zapisu.")

func run():
	check_paths()
	var game = load("res://crypt.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.save_path = OS.get_temp_dir().path_join("talents-%s.cfg" % Crypto.new().generate_random_bytes(8).hex_encode())
	var legacy := {"id":"legacy","name":"Iga","model":20,"appearance":18}
	game.lives.set_value(legacy.id,"xp",80)
	game.lives.set_value(legacy.id,"gold",17)
	game.add_player(1,legacy)
	var p: Dictionary = game.players[1]
	check(p.class_id == "mage" and p.model == 18,"Kosmetyczna zmiana wyglądu zachowuje klasę maga.")
	check(p.talents.is_empty() and Talents.available(p) == 4,"Starsza postać na poziomie 5 ma od razu cztery punkty.")
	for request in ["talent","talent/learn","talent/learn/twin/0","talent/learn/unknown","talent/learn/blast",
		"talent/learn/echo","talent/learn/bleed","talent/learn/curse","talent/learn/volley","talent/learn/ambush","talent/learn/block"]:
		game.apply_item(1,request)
		check(p.talents.is_empty(),"Odrzucenie polecenia " + request)
	for key in ["twin","twin","echo","siphon","echo","frost"]:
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
	game.apply_item(1,"talent/learn/frost")
	game.apply_item(1,"talent/reset")
	check(p.talents == ["twin","siphon","echo"],"Martwa postać nie uczy się ani nie resetuje talentów.")
	p.hp = 1
	var path: String = game.save_path
	game.save_path = path.path_join("unavailable.cfg")
	for command in ["talent/learn/frost","talent/reset"]:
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
	var old_tree := {"id":"old_tree","name":"Kora","model":20}
	game.lives.set_value(old_tree.id,"xp",Journey.THRESHOLDS[7])
	game.lives.set_value(old_tree.id,"talents",["bleed","cleave","frenzy","dodge","twin","blast"])
	game.add_player(1,old_tree)
	p = game.players[1]
	check(p.talents == ["twin","blast"] and Talents.available(p) == 5,
		"Po zmianie drzewka pozostają pasujące talenty, a pozostałe punkty są wolne.")
	game.apply_item(1,"talent/learn/frost")
	check(p.talents == ["twin","blast","frost"] and Talents.available(p) == 4,
		"Odzyskane punkty można od razu wydać w drzewku klasy.")
	game.leave_world(1)
	game.training_server = true
	game.add_player(1,{"id":"training","name":"Próba","model":21})
	p = game.players[1]
	check(p.xp == 0 and Talents.available(p) == 9,"Trening udostępnia dziewięć punktów od początku.")
	for key in ["ambush","hunt","curse"]: game.apply_item(1,"talent/learn/"+key)
	check(p.talents.is_empty(),"Trening nie znosi ograniczeń klasy ani wymagań poprzednich talentów.")
	for key in ["bleed","hunt","interrupt"]: game.apply_item(1,"talent/learn/"+key)
	p.p = Economy.CHEST + Vector2.UP * (Economy.REACH+1)
	game.apply_item(1,"talent/reset")
	check("interrupt" in p.talents and Talents.available(p) == 5,"Na treningu nie trzeba zdobywać poziomów, reset wymaga podejścia do skrzyni.")
	p.p = Vector2(0,12)
	game.apply_item(1,"talent/reset")
	check("interrupt" in p.talents,"Współrzędne azylu na mapie treningowej nie pozwalają na zwrot punktów.")
	p.p = Economy.CHEST
	game.apply_item(1,"talent/reset")
	check(p.talents.is_empty() and Talents.available(p) == 9,"Skrzynia treningowa pozwala rozdać punkty ponownie.")
	var build := ["volley","ricochet","pin","barrage","bleed","hunt","interrupt"]
	for key in build: game.apply_item(1,"talent/learn/"+key)
	game.leave_world(1)
	game.lives.clear()
	check(game.lives.load(game.save_path) == OK,"Ponowne wczytanie obu ścieżek z dysku.")
	game.add_player(1,{"id":"training","name":"Próba","model":21})
	check(game.players[1].talents == build and Talents.available(game.players[1]) == 0,
		"Serwer zachowuje wszystkie punkty rozdane na obu ścieżkach Tropiciela.")
	game.leave_world(1)
	DirAccess.remove_absolute(game.save_path)
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · 6 klas po 12 talentów, wymagania, zapisy postaci i reset")
	quit(0 if failures.is_empty() else 1)
