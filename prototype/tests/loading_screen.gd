extends SceneTree

const Loading := preload("res://loading_screen.gd")
const L := preload("res://language.gd")
const Menu := preload("res://crypt_menu.gd")

var failures := PackedStringArray()

func _initialize(): run.call_deferred()

func check(ok: bool, issue: String):
	if not ok and issue not in failures: failures.append(issue)

func check_deck():
	var previous := -1
	for cycle in 5:
		var seen := {}
		for i in Loading.SCENES.size():
			var index := Loading.next_scene()
			check(index != previous and not seen.has(index),"Powtórzona ilustracja")
			previous = index
			seen[index] = true

func check_progress(screen: Loading):
	var bar := screen.progress
	bar.set_process(false)
	var before := 0.0
	for part in [0,5,39,40,65,86,88,92,98,99]:
		bar.value = part
		for i in 4:
			bar._process(0.016)
			check(bar.displayed >= before and bar.displayed <= part,"Pasek wyprzedza ładowanie albo się cofa")
			check(screen.percent.text == "%d%%" % floori(bar.displayed),"Licznik i pasek są niespójne")
			before = bar.displayed
	bar.finish()
	check(bar.displayed == 100 and screen.percent.text == "100%","Pasek nie doszedł do końca")

func check_layout(screen: Loading):
	var box := screen.get_global_rect().grow(1)
	for label in [screen.title,screen.tip,screen.stage,screen.percent]:
		check(box.encloses(label.get_global_rect()),"Tekst poza oknem · "+label.text)
	check(screen.title.get_global_rect().end.y <= screen.tip.global_position.y,"Tytuł zasłania podpowiedź")
	check(screen.tip.get_global_rect().end.y <= screen.progress.global_position.y+2,"Podpowiedź zasłania pasek")
	check(screen.stage.get_global_rect().end.x < screen.percent.global_position.x,"Wartość nachodzi na etap")
	check(screen.tip.get_line_count() <= 2,"Za długa podpowiedź")

func check_art():
	var screen := Loading.new()
	root.add_child(screen)
	screen.begin(Label.new(),false,0)
	check_progress(screen)
	var images := {}
	for lang in ["pl","en"]:
		L.apply(lang)
		screen.stage.text = L.t("Przygotowywanie grafiki osady i kopalni…")
		for i in Loading.SCENES.size():
			screen.set_plate(i)
			check(screen.art != null and screen.art.get_width() >= 1600,"Brak ilustracji w wysokiej rozdzielczości")
			images[screen.art.resource_path] = true
			var plate: Array = Loading.SCENES[i]
			if lang == "en": check(screen.title.text != plate[1] and screen.tip.text != plate[2],"Brak tłumaczenia")
			for scale in [0.8,1.0,1.2]:
				root.content_scale_factor = scale
				await process_frame
				await process_frame
				check_layout(screen)
	check(images.size() == 4,"Oczekiwano czterech różnych ilustracji")
	screen.show_error()
	await process_frame
	check(screen.retry.is_visible_in_tree() and not screen.progress.visible and not screen.percent.visible,"Brak przycisku ponownej próby")
	check(screen.get_global_rect().grow(1).encloses(screen.retry.get_global_rect()),"Przycisk ponownej próby poza ekranem")
	screen.queue_free()
	await process_frame

func check_menu():
	L.apply("pl")
	var menu := Menu.new()
	root.add_child(menu)
	menu.setup(LineEdit.new(),LineEdit.new(),Label.new(),func(): pass)
	var parent := menu.feedback.get_parent()
	menu.show_loading("Łączenie z serwerem…")
	var first := menu.loading
	check(first.progress.indeterminate and not first.percent.visible,"Łączenie nie ma mierzalnego procentu")
	menu.show_loading("Uruchamianie lokalnego serwera…")
	check(menu.loading == first and menu.feedback.is_visible_in_tree(),"Zmiana planszy przy ponowieniu połączenia")
	menu.home()
	check(not menu.loading and menu.frame.visible and menu.feedback.get_parent() == parent,"Połączenie nie oddało kontrolek")
	menu.settings()
	var open := menu.page.find_child("Gallery",true,false) as Button
	open.pressed.emit()
	await process_frame
	check(menu.loading.preview and not menu.frame.visible,"Brak galerii")
	menu.loading.controls.get_child(0).pressed.emit()
	check(menu.loading.scene_index == Loading.SCENES.size()-1,"Przewinięcie wstecz")
	menu.loading.controls.get_child(1).pressed.emit()
	check(menu.loading.scene_index == 0,"Przewinięcie do przodu")
	menu.loading.controls.get_child(2).pressed.emit()
	await process_frame
	check(not menu.loading and menu.frame.visible and menu.settings_open and open.has_focus(),"Powrót do ustawień")
	menu.queue_free()
	await process_frame
	await process_frame

func run():
	check_deck()
	await check_art()
	await check_menu()
	for issue in failures: printerr(issue)
	if failures.is_empty(): print("OK · Cztery ilustracje, postęp, PL/EN, skala 80–120%, błąd, sieć i galeria")
	quit(0 if failures.is_empty() else 1)
