extends SceneTree

const Places := preload("res://skull_places.gd")
const Quests := preload("res://quests.gd")
const Bindings := preload("res://bindings.gd")
const Language := preload("res://language.gd")
var failures := PackedStringArray()
var game: Node
var p := {"p":Vector2.ZERO,"name":"SECRET","quests":{},"expedition":{},"chapel":0,
	"story_accepted":false,"waystones":["KamienOsady"],"treasures":[],"cave_run_id":"","cave_remaining":0}

func _initialize(): run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func move(point: Vector2):
	p.p = point
	game.nearby_site = game.town.nearby(point)

func ask(question: String, includes: Array):
	var answer := Places.answer(game,question)
	for word in includes:
		check(word in answer, "%s → %s (missing %s)" % [question,answer,word])
	check("SECRET" not in answer,"Identity should never appear in directions")

func run():
	game = load("res://crypt.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	Language.apply("pl")
	Bindings.active = Bindings.DEFAULTS.duplicate()
	Bindings.active.interact = KEY_R
	Bindings.active.skull = KEY_F
	check(Places.here(game).is_empty() and not Places.near_bell(game),"First snapshot not available")
	game.panel.wearer = p
	move(game.hearth_site)
	check(not Places.near_bell(game),"Village is not the bell tower")
	ask("Gdzie jestem?",["Osada","[F]","[R]","Odpocznij przy ogniu"])
	ask("Gdzie znajdę Rutę?",["Ruta","na południe","[R]"])
	ask("Jak trafić do Dobromira?",["Dobromir","na wschód"])
	ask("Gdzie jest sklep?",["Dobromir"])
	ask("Gdzie Warta?",["Warta","brama"])
	ask("Gdzie schowek?",["schowek","[R]"])
	ask("Jak dotrzeć do młyna?",["Spalony Młyn","na północ"])
	ask("Gdzie najbliższa skrzynia?",["Zapasy karawany"])
	p.treasures = ["cart"]
	ask("Gdzie najbliższa skrzynia?",["Kufer młynarza"])
	ask("Gdzie jest kopalnia?",["Wyrobisko","[F]","[R]"])
	ask("Gdzie w osadzie znajdę Rutę?",["Ruta","na południe"])
	ask("Gdzie jest cmentarz?",["Cmentarz"])
	ask("Jak dojść do obozu orków?",["Obóz orków"])
	ask("Jak działa kamień podróży?",["Kamień osady","jeszcze jeden"])
	ask("Gdzie jest kamień młyna?",["Kamień młyna","budzi"])
	move(game.town.point("KamienMlyna"))
	ask("Co mogę tu zrobić?",["Przebudź kamień","[R]"])
	p.waystones.append("KamienMlyna")
	ask("Gdzie jestem?",["Podróż","Osada pod Dzwonnicą"])
	move(game.town.point("Zielarka"))
	ask("Gdzie jestem?",["Porozmawiaj z Rutą"])
	var chest: StaticBody3D = game.chests.chapel
	var front := chest.position + chest.basis.z*1.8
	move(Vector2(front.x,front.z))
	var seal := Places.here(game)
	check("pieczęć" in seal and "Czerwony rozkaz" not in seal,"Lock at the chapel should not give away a future quest: " + seal)
	move(game.town.point("Schowek"))
	ask("Co tu jest?",["Otwórz osobisty schowek","[F]","[R]"])
	game.training_server = true
	ask("Gdzie najbliższa skrzynia?",["Skrzynia treningowa"])
	game.training_server = false
	move(game.bell_site)
	check(Places.near_bell(game),"Rope is near tower")
	var unknown := Places.bell(game)
	for spoiler in ["Dzwonnik","Pociągnij","serce","łańcuch","płomień"]:
		check(spoiler not in unknown,"No spoilers at locked tower: "+spoiler)
	p.quests = {Quests.RAID:Quests.goal(Quests.RAID)+1}
	ask("Co z dzwonem?",["Warta"])
	p.story_accepted = true
	for step in 3:
		p.quests[Quests.STORY] = step
		ask("Co z dzwonnicą?",[Language.t(Quests.BELL.steps[step])])
		check("Pociągnij" not in Places.bell(game),"No premature rope hint")
	p.chapel = 1
	ask("Gdzie tu jestem?",["dzwonnicy","Pociągnij","[F]","[R]"])
	ask("Jak użyć liny dzwonu?",["serce","[R]"])
	p.chapel = 2
	ask("Co z dzwonem?",["nagrodę","Warta"])
	p.story_accepted = false
	ask("Co z dzwonem?",["nagroda odebrana"])
	move(game.cave.point("Powrot"))
	ask("Gdzie jest Ruta?",["Ruta","wyjście","na miejscu"])
	ask("Jak wrócić z wyrobiska?",["Wyjście z wyrobiska","[F]","[R]"])
	ask("Gdzie najbliższa skrzynia?",["Skrytka sztygara","korytarz"])
	p.treasures.append("drift")
	ask("Gdzie najbliższa skrzynia?",["Skarb Głuchych Żył","Oczyść wyrobisko"])
	for question in ["Jak się leczyć?","Jak zabić Dzwonnika?","Co jest w sklepie?","Kim jest Ruta?","Opowiedz o fabule","Pomóż z zadaniem","Kostku, co o mnie myślisz?"]:
		check(Places.answer(game,question).is_empty(),"Unexpected directions for "+question)
	Language.apply("en")
	move(game.hearth_site)
	ask("Where am I?",["Bell Tower Village","Rest by the fire","[F]","[R]"])
	ask("How do I get to the mill?",["Burnt Mill","north"])
	ask("Where is the stash?",["stash"])
	ask("Where can I find the herbalist?",["Ruta","south"])
	for failure in failures: printerr(failure)
	if failures.is_empty(): print("OK · Kostek gives directions using HUD prompts, world markers, quest stages and mine paths")
	quit(0 if failures.is_empty() else 1)
