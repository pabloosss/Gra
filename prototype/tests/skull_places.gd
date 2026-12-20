extends SceneTree

const Places := preload("res://skull_places.gd")
const L := preload("res://language.gd")
const Treasure := preload("res://treasure.gd")
const Expedition := preload("res://expedition.gd")

var game: Node
var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func ask(question: String, expected: Array, forbidden := []):
	game.nearby_site = game.town.nearby(game.panel.wearer.p)
	var p: Dictionary = game.panel.wearer.duplicate(true)
	var answer := Places.answer(game,question)
	check(p == game.panel.wearer and "SECRET" not in answer, "Read only the local map")
	for word in expected: check(word in answer, "%s → %s (missing %s)" % [question,answer,word])
	for word in forbidden: check(word not in answer, "%s → %s (unexpected %s)" % [question,answer,word])

func _initialize():
	run.call_deferred()

func run():
	game = load("res://crypt.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	L.apply("pl")
	L.Bindings.active = L.Bindings.DEFAULTS.duplicate()
	L.Bindings.active.skull = KEY_9
	L.Bindings.active.interact = KEY_R
	check(Places.here(game).is_empty() and Places.answer(game,"Gdzie jestem?").is_empty(),"Before the map loads")
	var p := {"p":Places.Cellar.ALTAR,"character_id":"SECRET","name":"SECRET","hp":8,
		"trakt_step":30,"chapel":0,"quests":{},"expedition":Expedition.restore({}),"story_accepted":false,
		"waystones":["KamienOsady"],"treasures":[],"cave_size":7,"cave_remaining":7}
	game.panel.wearer = p
	for q in ["Co tu się wydarzyło?", "Jak się czujesz?", "Co z Rutą?", "Co stało się z Dobromirem?",
			"Jak szybciej biegać?", "Czy to ty kazałeś zamurować kopalnię?", "Who are you?", "What happened here?"]:
		check(Places.answer(game,q).is_empty(),"Handled elsewhere · " + q)
	ask("Gdzie jesteśmy?",["Piwnica","kwit","południe","[R]","[9]"],["[E]","[5]"])
	ask("Gdzie jest Ruta?",["Najpierw wyjdź z piwnicy","[R]"])
	ask("Gdzie najbliższa skrzynia?",["Schody"])
	p.trakt_step = 31
	p.p = Places.Cellar.EXIT
	ask("Jak wyjść?",["na miejscu","[R]"],["kwit"])
	p.p = game.hearth_site
	check(not Places.near_bell(game),"Village is not the bell tower")
	ask("Co widzisz w pobliżu?",["Odpocznij","[R]","[9]"])
	ask("Gdzie stoi Dobromir?",["Dobromir","handel","[R]","Pokaż towary"])
	ask("Jak trafić do Dobromira?",["Dobromir","na wschód"])
	ask("Gdzie w osadzie znajdę Rutę?",["Ruta","na południe"])
	ask("Gdzie jest sklep?",["Dobromir"])
	ask("Jak dotrzeć do młyna?",["Spalony Młyn","na północ"])
	ask("Gdzie jest cmentarz?",["Cmentarz"])
	ask("Jak dojść do obozu orków?",["Obóz orków"])
	ask("Gdzie Warta?",["Warta","brama"])
	ask("Gdzie schowek?",["Osobisty","[R]"])
	ask("Gdzie piwnica?",["Właz","nie otwiera"],["[R]"])
	for step in [32,33,41,44,51,52,61,63,70,73]:
		p.trakt_step = step
		p.p = Places.Clues.SITES[step]
		var clue: String = Places.Clues.SIGNS[step][0]
		ask("Gdzie jest " + clue + "?",[clue,"Jesteś na miejscu","[R]"])
	ask("Gdzie jest sad?",["Stary sad"])
	p.trakt_step = 41
	p.count = 1
	p.p = Places.Clues.HERBS[0]
	ask("Gdzie jest srebrnik?",["Kwitnący srebrnik","23 m"],["Jesteś na miejscu"])
	p.p = Places.Clues.HERBS[1]
	ask("Gdzie jest druga gałązka?",["Kwitnący srebrnik","Jesteś na miejscu"])
	p.count = 0
	p.trakt_step = 50
	ask("Gdzie jest kostnica?",["cmentarzu"],["[R]"])
	ask("Gdzie jest wartownik?",["wartownika","cmentarzu"])
	p.p = Places.Chapter.HUNT[50]
	var sentry := Node3D.new()
	game.add_child(sentry)
	sentry.set_meta("species","skeleton")
	sentry.position = Vector3(p.p.x,0,p.p.y + 3)
	game.enemy_nodes[0] = sentry
	ask("Co widzisz w pobliżu?",["Cmentarz","Kościany wartownik","3 m"])
	sentry.hide()
	ask("Co widzisz w pobliżu?",["Cmentarz"],["wartownik"])
	game.enemy_nodes.clear()
	sentry.free()
	check(Places.answer(game,"Gdzie jest górnik?").is_empty(),"No wounded miner yet")
	p.trakt_step = 32
	p.p = game.town.point("KamienOsady")
	ask("Ile kamieni już działa?",["1/6"])
	ask("Szybka podróż",["Przebudź jeszcze jeden","mapę podróży","[9]","[R]"],["kliknij","[M]"])
	ask("Kamień woźnicy",["Kamień woźnicy","[R]"])
	ask("Kamień wsi",["Kamień wsi","[R]"])
	ask("Kamień młyna",["Kamień młyna","Pierwszy dotyk","mapę podróży","[R]"],["[M]"])
	p.p = game.town.point("KamienMlyna")
	ask("Co mogę tu zrobić?",["Przebudź kamień","[R]"])
	p.waystones.append("KamienMlyna")
	ask("Gdzie jestem?",["Mapa podróży","[R]"],["Osada pod Dzwonnicą"])
	ask("Jak otworzyć mapę podróży?",["mapie podróży","kliknij","Osada pod Dzwonnicą"],["od razu","listy"])
	p.p = game.town.point("Zielarka")
	ask("Gdzie jestem?",["Porozmawiaj z Rutą"])
	p.p = game.town.point("Schowek")
	ask("Co tu jest?",["Otwórz osobisty schowek","[9]","[R]"])
	p.p = game.town.point("KamienOsady")
	ask("Jak użyć kamienia?",["kliknij","Spalony Młyn","[Esc] zamyka mapę","[R]"],["od razu","listy","[E]"])
	L.apply("en")
	ask("Fast travel",["waystone map","click","Burnt Mill","[R]","[Esc] closes"],["straight to","list"])
	L.apply("pl")
	p.waystones.append("KamienKaplicy")
	ask("Jak podróżować kamieniami?",["mapie podróży","kliknij","lub jego nazwę"],["od razu","listy"])
	ask("Dlaczego nie mogę użyć kamienia?",["ściga","zgub","mapie podróży"])
	ask("Najbliższy uśpiony kamień",["Kamień woźnicy"])
	p.p = Treasure.SITES.mill.p
	ask("Gdzie najbliższa skrzynia?",["Kufer młynarza","[R]"])
	p.treasures.append("mill")
	ask("Gdzie Kufer młynarza?",["już masz"])
	ask("Gdzie najbliższa skrzynia?",["Zapasy karawany"])
	ask("Ile skrzyń zostało?",["5"])
	ask("Gdzie Relikwiarz Popiołu?",["pieczęć kaplicy"],["koron","Dzwonnik","[R]"])
	var chest: StaticBody3D = game.chests.chapel
	var front := chest.position + chest.basis.z*1.8
	p.p = Vector2(front.x,front.z)
	ask("Gdzie jestem?",["pieczęć"],["[R]","Czerwony rozkaz","Dzwonnik"])
	p.trakt_step = 73
	ask("Gdzie Relikwiarz Popiołu?",["Rozbij koronę"],["[R]"])
	p.trakt_step = 74
	ask("Gdzie Relikwiarz Popiołu?",["Relikwiarz Popiołu","[R]"],["pieczęć"])
	p.p = game.cave.point("Wejscie")
	for q in ["Gdzie jestem?", "Gdzie Skrytka sztygara?", "Gdzie wyrobisko?", "Jak zdobyć próbkę rudy?", "Zlecenie Warty"]:
		ask(q,["zapieczętowane"],["[R]","Dzwonnik","górnik"])
	p.chapel = 2
	ask("Gdzie jest wejście do jaskini?",["na miejscu","[R]"])
	p.chapel = 0
	p.expedition.state = "active"
	ask("Jak wejść do wyrobiska?",["na miejscu","[R]"])
	p.expedition.state = "idle"
	p.trakt_step = 80
	p.chapel = 2
	ask("Zlecenie na wyrobisko",["12 złota","10 PD","Warta"])
	ask("Jakie zlecenie daje Warta?",["12 złota","10 PD","Warta"])
	ask("Gdzie górnik?",["Ranny górnik","bramie"])
	p.p = game.cave.point("Powrot")
	ask("Gdzie jest Dobromir?",["Najpierw wyjście z wyrobiska"])
	ask("Jak wrócić z wyrobiska?",["Wyjście z wyrobiska","[9]","[R]"])
	ask("Gdzie najbliższa skrzynia?",["Skrytka sztygara","korytarz"])
	ask("Ile jest skrzyń?",["2"])
	ask("Gdzie jest skarb Głuchych Żył?",["Oczyść wyrobisko"])
	p.expedition.state = "ready"
	p.cave_remaining = 0
	p.cave_run_id = "test-run"
	p.expedition.run = p.cave_run_id
	ask("Gdzie znajdę próbkę rudy?",["Żyła rudy","korytarz","[R]"])
	ask("Gdzie jest skarb Głuchych Żył?",["[R]"],["Oczyść"])
	p.expedition.ore_taken = true
	ask("Próbka rudy",["już zabraliśmy"])
	p.p = game.bell_site
	check(Places.near_bell(game),"Recognize the bell tower")
	ask("Dzwon",["wita swoich"],["Dzwonnik","linę"])
	L.apply("en")
	p.p = game.cave.point("Powrot")
	ask("How do I get out?",["Mine exit","[9]","[R]"])
	ask("Where's the Foreman's Cache?",["Foreman","[R]"])
	p.p = game.hearth_site
	ask("Where am I?",["Bell Tower Village","Rest by the fire","[9]","[R]"])
	ask("How do I get to the mill?",["Burnt Mill","north"])
	ask("Where is the stash?",["stash"])
	ask("Where can I find the herbalist?",["Ruta","south"])
	ask("Where is the village waystone?",["Village Waystone","waystone map","click","or its name"],["list","[M]"])
	ask("Can I use a waystone during a chase?",["pursuers","waystone map"])
	ask("How many chests?",["Unopened chests","5"])
	ask("Where is the Reliquary of Ash?",["Reliquary of Ash","[R]"])
	p.p = Places.Cellar.ALTAR
	p.trakt_step = 30
	ask("Where am I?",["Cellar","receipt","south"])
	p.p = Places.Economy.CHEST
	p.chapel = 0
	p.practice_skull = true
	game.training_server = true
	ask("Where is the chest?",["[R]","there"])
	game.queue_free()
	await process_frame
	for problem in failures: printerr(problem)
	if failures.is_empty(): print("OK · Kostek follows the active map, seals, waystones, mine contract and custom keys, PL + EN")
	quit(0 if failures.is_empty() else 1)
