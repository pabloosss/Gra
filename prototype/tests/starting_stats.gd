extends SceneTree

const Economy := preload("res://economy.gd")
const ENTRY := {"id":"start","name":"Ina","model":21,"oath":""}
var failures := PackedStringArray()

func _initialize(): run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func run():
	for bad in [null,"spring",4,[1,1,1,1],{},{"dexterity":3},{"strength":5},
				{"strength":5,"max_hp":-1},{"strength":3,"max_mana":true},{"strength":4.0},
				{"gold":4},{"hp":4},{"max_hp":4,"gold":0},{"strength":"4"},
				{"strength":9223372036854775807},{"dexterity":4,"max_hp":[]},{1:4}]:
		check(Economy.starting_stats(bad).is_empty(),"Niepoprawna pula przyjęta przez serwer · %s" % [bad])
	for key in Economy.ATTRIBUTES:
		var points := {key:4}
		var expected := Economy.BASE_STATS.duplicate()
		expected[key] += 4*Economy.training_gain(key)
		check(Economy.starting_stats(points) == expected,"Cztery punkty w jedną statystykę · "+key)
	var game = load("res://crypt.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.show_numbers = false
	game.save_path = OS.get_temp_dir().path_join("birth-%s.cfg" % Crypto.new().generate_random_bytes(8).hex_encode())
	await physics_frame
	var stats := Economy.starting_stats({"dexterity":1,"max_hp":1,"max_mana":1,"max_stamina":1})
	game.equip_starter(ENTRY.id,"ranger")
	game.set_starting_stats(ENTRY.id,stats)
	game.add_player(1,ENTRY)
	var p: Dictionary = game.players[1]
	check(p.oath == "" and Economy.potion_heal(p) == 3,"Nowa postać nie ma dawnej premii.")
	check(p.hp == 7 and p.max_hp == 7 and p.mana == 8 and p.max_mana == 8 and p.stamina == 22 and p.max_stamina == 22,"Pełne zasoby na wejściu.")
	check(p.gold == 0 and p.dexterity == 3 and p.strength == 2 and p.spell_power == 2,"Prawidłowe wartości początkowe.")
	for stat in Economy.ATTRIBUTES:
		check(Economy.training_price(p,stat) == Economy.BASE_TUITION,"Punkty startowe nie podnoszą ceny treningu.")
	p.gold = Economy.BASE_TUITION
	check(Economy.buy_training(p,"dexterity",p.gold),"Pierwszy płatny trening.")
	game.leave_world(1)
	game.lives.clear()
	check(game.lives.load(game.save_path) == OK,"Odczyt zapisu po treningu.")
	game.add_player(1,ENTRY)
	p = game.players[1]
	check(p.dexterity == 4 and p.training_ranks.dexterity == 1 and p.gold == 0 and p.max_hp == 7 and p.oath.is_empty(),"Wczytanie nie nalicza ponownie punktów.")
	game.leave_world(1)
	var old := {"id":"old","name":"Mira","model":18,"oath":"iron"}
	game.lives.set_value(old.id,"strength",3)
	game.add_player(1,old)
	p = game.players[1]
	check(p.oath == "iron" and p.strength == 3 and p.dexterity == 3 and Economy.physical_power(p,"strength") == 4,"Dawna przysięga i siła ocalały.")
	game.leave_world(1)
	game.add_player(1,{"id":"earliest","name":"Jan","model":19})
	check(Economy.potion_heal(game.players[1]) == 5,"Zapis sprzed przysiąg zachowuje efekt mikstury.")
	game.leave_world(1)
	DirAccess.remove_absolute(game.save_path)
	game.free()
	for failure in failures: printerr(failure)
	if failures.is_empty(): print("OK · Cztery punkty, odrzucanie niepoprawnych żądań, zapis, trening, stare przysięgi")
	quit(0 if failures.is_empty() else 1)
