extends SceneTree

const Game := preload("res://crypt.gd")
var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func contents(config: ConfigFile) -> Dictionary:
	var result := {}
	for section in config.get_sections():
		var values := {}
		for key in config.get_section_keys(section):
			values[key] = config.get_value(section,key)
		result[section] = values
	return result.duplicate(true)

func from_disk(path: String) -> Dictionary:
	var config := ConfigFile.new()
	check(config.load(path) == OK,"Plik zapisu jest czytelny po ponownym otwarciu.")
	return contents(config)

func _initialize(): call_deferred("run")

func run():
	var game := Game.new()
	var path := OS.get_temp_dir().path_join("trakt-usuwanie-%s.cfg" % Crypto.new().generate_random_bytes(8).hex_encode())
	game.save_path = path
	var raw_key := "ab".repeat(24)
	var owner := "account_" + raw_key.sha256_text()
	var neighbor := "account_" + "cd".repeat(24).sha256_text()
	var old := {"id":"1".repeat(32),"name":"Wędrowiec","cloak":0}
	var keeper := {"id":"2".repeat(32),"name":"Mira","model":22,"appearance":18}
	var empty := {"id":"3".repeat(32),"name":"Nowicjusz","cloak":2}
	var foreign := {"id":"4".repeat(32),"name":"Tola","model":19}
	var cfg: ConfigFile = game.lives
	cfg.set_value(raw_key,"hp",4)
	cfg.set_value(owner,"roster",[old,keeper,empty])
	cfg.set_value(neighbor,"roster",[foreign])
	cfg.set_value(old.id,"bag",{"bag2":"guard_shield~cinder"})
	cfg.set_value(old.id,"expedition",{"run":"w1","slain":["wartownik"]})
	cfg.set_value(old.id,"nieznane_pole",["przed aktualizacją",3])
	cfg.set_value(keeper.id,"gold",73)
	cfg.set_value(foreign.id,"mana",11)
	cfg.set_value("world","excavation",{"id":"w1","tier":3})
	check(cfg.save(path) == OK,"Utworzenie przykładowego zapisu.")
	var expected := contents(cfg)
	var digest := FileAccess.get_sha256(path)
	# Both states may survive a Windows server shutdown during file replacement.
	var backup := path + ".before-delete"
	var temp := path + ".tmp"
	check(DirAccess.rename_absolute(path,backup) == OK,"Przygotowanie przerwanej podmiany zapisu.")
	check(game.recover_character_save() == OK and FileAccess.get_sha256(path) == digest,"Odzyskanie poprzedniego zapisu, gdy brakuje docelowego pliku.")
	var old_save := ConfigFile.new()
	old_save.set_value("poprzedni","gold",1)
	check(old_save.save(backup) == OK,"Przygotowanie kopii sprzed zakończonej podmiany.")
	check(game.recover_character_save() == OK and not FileAccess.file_exists(backup) and FileAccess.get_sha256(path) == digest,"Przy istniejącym docelowym pliku usuwana jest wyłącznie poprzednia kopia.")
	check(game.replace_save_with_backup(temp) != OK and not FileAccess.file_exists(backup) and FileAccess.get_sha256(path) == digest,"Nieudana druga operacja przeniesienia przywraca oryginał.")
	var candidate := ConfigFile.new()
	check(candidate.load(path) == OK,"Odczyt zapisu do próby podmiany.")
	candidate.set_value("world","excavation",{"id":"w2","tier":4})
	check(candidate.save(temp) == OK,"Przygotowanie nowego kompletnego pliku.")
	check(game.replace_save_with_backup(temp) == OK and from_disk(path) == contents(candidate) and not FileAccess.file_exists(backup) and not FileAccess.file_exists(temp),"Podmiana przez kopię instaluje cały przygotowany plik.")
	check(cfg.save(path) == OK,"Przywrócenie początkowych danych do próby usuwania.")
	for target: String in [foreign.id,"world"]:
		check(game.remove_roster_character(owner,target) == ERR_DOES_NOT_EXIST,"Odmowa usunięcia spoza własnej listy.")
	check(contents(cfg) == expected and FileAccess.get_sha256(path) == digest,"Odrzucone żądania zachowują pamięć i plik.")

	# A directory at the temporary filename forces a write error, including on Windows.
	check(DirAccess.make_dir_absolute(temp) == OK,"Przygotowanie niedostępnego pliku tymczasowego.")
	var marker := temp.path_join("zajete")
	var file := FileAccess.open(marker,FileAccess.WRITE)
	file.store_line("próba nieudanego zapisu")
	file.close()
	check(game.remove_roster_character(owner,old.id) != OK,"Usuwanie ma zgłosić nieudany zapis.")
	check(contents(cfg) == expected and FileAccess.get_sha256(path) == digest,"Awaria zachowuje cały zapis łącznie z nieznanymi polami i listą postaci.")
	DirAccess.remove_absolute(marker)
	DirAccess.remove_absolute(temp)

	for entry: Dictionary in [old,empty,keeper]:
		check(game.remove_roster_character(owner,entry.id) == OK,"Usunięcie własnej postaci: " + entry.name)
		expected[owner].roster.erase(entry)
		expected.erase(entry.id)
		check(contents(cfg) == expected and from_disk(path) == expected,"Po usunięciu zmieniły się tylko wskazana postać i lista jej konta.")
		check(not FileAccess.file_exists(temp),"Podmiana pliku nie pozostawia kopii tymczasowej.")
	check(cfg.has_section(raw_key) and cfg.has_section(owner) and cfg.get_value(owner,"roster") == [],"Puste konto po migracji chroni przed ponownym utworzeniem Wędrowca.")
	check(game.remove_roster_character(owner,old.id) == ERR_DOES_NOT_EXIST,"Ponowienie usunięcia nie modyfikuje innych danych.")
	game.free()
	DirAccess.remove_absolute(path)
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Usuwanie postaci: własność, migracja, całość zapisu i nieudana podmiana")
	quit(0 if failures.is_empty() else 1)
