extends SceneTree

const Talents := preload("res://talents.gd")
const Journey := preload("res://journey.gd")
const Economy := preload("res://economy.gd")
const ROOTS := {
	"barbarian":["bleed","dodge","spin_wide"], "knight":["block","dodge","ward_hold"],
	"mage":["twin","frost","bolt_extra"], "ranger":["volley","bleed","rain_wide"],
	"rogue":["ambush","dodge","step_reach"], "necromancer":["curse","bone","army_bind"]
}
const BUDGET := [0,4,10,16,22,29,36,44,52,60]
const LEVELS := [2,2,3,4,5,6,7]
const REQUIRED := [0,1,2,3,6,10,14]

var failures := PackedStringArray()

func _initialize(): run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

# Try each possible parent on its own. Add ranks to earlier tiers only
# until the exact threshold for this row is reached.
func check_edge(hero: Dictionary, key: String, path: Array, tier: int):
	var label: String = hero.class_id + " · " + key + " · " + str(path)
	var route := path.duplicate()
	for step in path:
		while route.size() < REQUIRED[tier] and route.count(step) < 3: route.insert(route.find(step),step)
	check(route.size() == REQUIRED[tier],"Minimalna ścieżka · " + label)
	if route.size() > tier:
		var short := route.slice(1)
		check(Talents.restore(hero,short+[key]) == short,"Próg punktów w wyższych rzędach · " + label)
	hero.xp = Journey.THRESHOLDS[LEVELS[tier]-2]
	check(Talents.restore(hero,route+[key]) == Talents.restore(hero,route),"Za niski poziom · " + label)
	hero.xp = Journey.THRESHOLDS[LEVELS[tier]-1]
	check(Talents.restore(hero,route+[key]) == route+[key],"Odblokowanie na wymaganym poziomie · " + label)
	hero.xp = Journey.THRESHOLDS[-1]

func check_paths():
	var seen := {}
	check(Talents.Classes.IDS.size() == 6 and ROOTS.has_all(Talents.Classes.IDS),"Sześć klas z przypisanymi ścieżkami.")
	for profession in ROOTS:
		var hero := {"class_id":profession,"xp":Journey.THRESHOLDS[-1],"talent_training":false,"talents":[]}
		var branches := Talents.trees(hero)
		check(branches.size() == 3,"Trzy gałęzie · " + profession)
		var paths := {}
		var all := []
		for index in branches.size():
			var branch: Dictionary = branches[index]
			check(branch.slots.size() == 10,"Dziesięć talentów · " + branch.title)
			hero.talents = []
			for key in branch.slots:
				var label: String = profession + " · " + key
				var node := Talents.node(hero,key)
				check(not paths.has(key) and not node.is_empty(),"Unikalny talent · " + label)
				if node.is_empty(): continue
				seen[key] = true
				var tier := int(branch.slots[key].y)
				check(node.branch == index and node.tier == tier and node.level == LEVELS[tier]
					and node.cost == 1 and node.max_rank == 3,"Rząd, poziom, koszt i limit · " + label)
				check(node.requires.is_empty() == (key == ROOTS[profession][index]) and (tier == 0) == node.requires.is_empty(),
					"Korzeń gałęzi · " + label)
				if tier == 0:
					check_edge(hero,key,[],tier)
					paths[key] = [key]
				for parent in node.requires:
					check(branch.slots.has(parent) and paths.has(parent) and branch.slots[parent].y == tier-1,
						"Rodzic z poprzedniego piętra tej samej gałęzi · " + label)
					if not paths.has(parent): continue
					check_edge(hero,key,paths[parent],tier)
					paths[key] = paths[parent]+[key]
				var descriptions := []
				for rank in range(1,4):
					var description := Talents.describe(hero,key,rank)
					node = Talents.node(hero,key)
					check(not node.title.strip_edges().is_empty() and not description.strip_edges().is_empty()
						and "%s" not in description and description not in descriptions,"Opis rangi %d · " % rank + label)
					check(node.rank == rank-1 and node.text == description and Talents.blocked(hero,key).is_empty(),
						"Podgląd i zakup kolejnej rangi · " + label)
					descriptions.append(description)
					hero.talents.append(key)
				check(Talents.rank(hero,key) == 3 and not Talents.blocked(hero,key).is_empty()
					and Talents.node(hero,key).text == descriptions[2] and Talents.describe(hero,key,4).is_empty(),
					"Po trzeciej randze zostaje opis bieżącej rangi · " + label)
			check(Talents.spent(hero,index) == 30 and Talents.restore(hero,hero.talents) == hero.talents,
				"Pełne 30 punktów w gałęzi · " + branch.title)
			all.append_array(hero.talents)
		hero.talents = Talents.restore(hero,all)
		check(hero.talents == all.slice(0,60) and Talents.available(hero) == 0 and Talents.spent(hero,2) == 0,
			"Zapis z 90 punktami zatrzymuje się na 60 · " + profession)
		check(paths.size() == 30 and paths.has_all(ROOTS[profession]),"Trzydzieści osiągalnych talentów · " + profession)
		for key in Talents.NODES:
			if paths.has(key): continue
			check(Talents.node(hero,key).is_empty() and Talents.describe(hero,key,1).is_empty()
				and not Talents.blocked(hero,key).is_empty(),"Cudzy talent · %s · %s" % [profession,key])
	check(seen.has_all(Talents.NODES.keys()),"Każdy zdefiniowany talent jest przypisany do klasy.")
	var invalid := {"class_id":"unknown","model":20,"xp":600,"talent_training":true,"talents":[]}
	check(not Talents.blocked(invalid,"twin").is_empty() and Talents.restore(invalid,["twin","dodge"]).is_empty(),
		"Nieznana klasa nie może kupować ani odzyskiwać talentów.")

func reject(game, commands: Array):
	var p: Dictionary = game.players[1]
	var before: Array = p.talents.duplicate()
	for command in commands:
		game.apply_item(1,command)
		check(p.talents == before,"Odrzucenie polecenia " + command)

func learn(game, keys: Array):
	var p: Dictionary = game.players[1]
	for key in keys:
		var rank := Talents.rank(p,key)
		game.apply_item(1,"talent/learn/%s/%d" % [key,rank])
		check(Talents.rank(p,key) == rank+1,"Zakup rangi %d · %s" % [rank+1,key])

func check_world(game):
	var legacy := {"id":"legacy","name":"Iga","model":20,"appearance":18}
	game.lives.set_value(legacy.id,"xp",80)
	game.lives.set_value(legacy.id,"gold",17)
	game.add_player(1,legacy)
	var p: Dictionary = game.players[1]
	check(p.class_id == "mage" and p.model == 18,"Kosmetyczna zmiana wyglądu zachowuje klasę maga.")
	check(p.talents.is_empty() and Talents.available(p) == 22,"Starsza postać na poziomie 5 ma od razu 22 punkty.")
	reject(game,["talent","talent/learn","talent/learn/twin","talent/learn/twin/","talent/learn//0",
		"talent/learn/twin/0/extra","talent/learn/twin/00","talent/learn/twin/+0","talent/learn/twin/a",
		"talent/learn/twin/1","talent/learn/unknown/0","talent/learn/blast/0","talent/learn/bleed/0",
		"talent/learn/army_bind/0","talent/refund/twin/0","talent/buy/twin/0"])
	learn(game,["twin"])
	reject(game,["talent/learn/twin/0","talent/refund/twin/0","talent/refund/twin/1/extra"])
	var build := ["twin","blast","echo","chain","twin","twin","flashfire","frost","fan"]
	learn(game,build.slice(1))
	p.p = Economy.SHOP
	reject(game,["talent/learn/twin/3","talent/learn/shatter/0","talent/refund/blast/1","talent/refund/twin/3"])
	check(p.talents == build and Talents.available(p) == 13,"Ani druga gałąź, ani inny rodzic nie zastępują wymagań.")
	game.leave_world(1)
	game.lives.clear()
	check(game.lives.load(game.save_path) == OK and game.lives.get_value(legacy.id,"talent_schema",0) == 2,
		"Rangi trafiają na dysk w nowym formacie.")
	game.add_player(1,{"id":"new","name":"Olek","model":19})
	p = game.players[1]
	check(p.talents.is_empty() and Talents.available(p) == 0,"Nowa postać nie dziedziczy talentów.")
	for rank in range(1,Journey.THRESHOLDS.size()):
		Journey.gain_xp(p,Journey.THRESHOLDS[rank]-p.xp)
		check(Talents.available(p) == BUDGET[rank],"Pula punktów na poziomie %d." % (rank+1))
	game.leave_world(1)
	game.add_player(1,legacy)
	p = game.players[1]
	check(p.talents == build and Talents.rank(p,"twin") == 3,"Wszystkie rangi wracają z właściwą postacią.")
	p.p = Economy.CHEST
	reject(game,["talent/refund/fan/1","talent/reset"])
	p.p = Economy.SHOP
	reject(game,["talent/reset/extra","talent/refund/fan","talent/refund/fan/2"])
	p.hp = 0
	reject(game,["talent/learn/frost/1","talent/refund/fan/1","talent/reset"])
	p.hp = 1
	var path: String = game.save_path
	game.save_path = path.path_join("unavailable.cfg")
	for command in ["talent/learn/frost/1","talent/refund/fan/1","talent/reset"]:
		game.apply_item(1,command)
		check(p.talents == build and game.lives.get_value(legacy.id,"talents") == build,
			"Błąd zapisu wycofuje zmianę na serwerze i w pamięci zapisu · " + command)
	game.save_path = path
	# A second parent bought after the child can carry it through a refund.
	learn(game,["siphon"])
	game.apply_item(1,"talent/refund/blast/1")
	check("blast" not in p.talents and "echo" in p.talents and Talents.available(p) == 13
		and Talents.restore(p,p.talents) == p.talents,"Alternatywna ścieżka po zwrocie zachowuje dalsze talenty.")
	game.apply_item(1,"talent/reset")
	check(p.talents.is_empty() and Talents.available(p) == 22 and p.gold == 17,"Darmowy reset w azylu zwraca wszystkie punkty.")
	game.leave_world(1)

func check_saves(game):
	var broken := {"id":"broken","name":"Gaja","model":20}
	game.lives.set_value(broken.id,"xp",8)
	game.lives.set_value(broken.id,"talent_schema",2)
	game.lives.set_value(broken.id,"talents",[42,{},"unknown","echo","blast","twin","twin","twin","twin","dodge","blast","frost"])
	game.add_player(1,broken)
	var p: Dictionary = game.players[1]
	check(p.talents == ["twin","twin","twin","blast"] and Talents.available(p) == 0,
		"Uszkodzony zapis nie omija wymagań, trzech rang ani limitu punktów.")
	check(Talents.restore(p,{"twin":true}).is_empty(),"Nieprawidłowy format zapisu daje pustą listę.")
	game.leave_world(1)
	var old := {"id":"old_tree","name":"Kora","model":20}
	game.lives.set_value(old.id,"xp",Journey.THRESHOLDS[7])
	game.lives.set_value(old.id,"talents",["bleed","cleave","twin","twin","blast","echo","frost","echo"])
	game.add_player(1,old)
	p = game.players[1]
	check(p.talents == ["twin","blast","echo","frost"] and Talents.available(p) == 40,
		"Stare talenty kosztują po punkcie, bez duplikatów i obcych klas.")
	learn(game,["twin"])
	game.leave_world(1)
	game.lives.clear()
	check(game.lives.load(game.save_path) == OK,"Ponowne wczytanie po migracji.")
	game.add_player(1,old)
	check(Talents.rank(game.players[1],"twin") == 2,"Migracja starszego zapisu działa tylko raz.")
	game.leave_world(1)

func check_training(game):
	var entry := {"id":"training","name":"Próba","model":21}
	game.training_server = true
	game.add_player(1,entry)
	var p: Dictionary = game.players[1]
	check(p.xp == 0 and Talents.available(p) == 60,"Trening udostępnia 60 punktów od początku.")
	reject(game,["talent/learn/ambush/0","talent/learn/hunt/0","talent/learn/rain_echo/0"])
	var build := []
	for branch in Talents.trees(p):
		for key in branch.slots: build.append_array([key,key])
	learn(game,build)
	reject(game,["talent/learn/volley/2"])
	p.p = Economy.CHEST + Vector2.UP * (Economy.REACH+1)
	reject(game,["talent/reset","talent/refund/volley/2"])
	p.p = Vector2(0,12)
	reject(game,["talent/reset","talent/refund/volley/2"])
	game.leave_world(1)
	game.lives.clear()
	check(game.lives.load(game.save_path) == OK,"Ponowne wczytanie trzech ścieżek z dysku.")
	game.add_player(1,entry)
	p = game.players[1]
	check(p.talents == build and Talents.available(p) == 0,"Serwer zachowuje po 20 punktów na każdej ścieżce.")
	p.p = Economy.CHEST
	game.apply_item(1,"talent/refund/volley/2")
	reject(game,["talent/refund/volley/2"])
	check(Talents.rank(p,"volley") == 1 and Talents.available(p) == 1,"Podwójne kliknięcie cofa tylko jedną rangę.")
	learn(game,["rain_echo"])
	game.apply_item(1,"talent/reset")
	check(p.talents.is_empty() and Talents.available(p) == 60,"Skrzynia treningowa pozwala rozdać punkty ponownie.")
	game.leave_world(1)

func run():
	check_paths()
	var game = load("res://crypt.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	if not game.get("lives") or not game.get("hud") or not game.get("skills"):
		printerr("Nie udało się uruchomić gry do testów zapisu talentów.")
		quit(1)
		return
	game.save_path = OS.get_temp_dir().path_join("talents-%s.cfg" % Crypto.new().generate_random_bytes(8).hex_encode())
	check_world(game)
	check_saves(game)
	check_training(game)
	DirAccess.remove_absolute(game.save_path)
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · 6 klas po 30 talentów, 3 rangi, 60 punktów, zapisy i zwroty")
	quit(0 if failures.is_empty() else 1)
