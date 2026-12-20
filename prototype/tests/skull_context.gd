extends SceneTree

const Context := preload("res://skull_context.gd")
const Quests := preload("res://quests.gd")
const Bindings := preload("res://bindings.gd")
const Language := preload("res://language.gd")
var failures := PackedStringArray()

func _initialize(): run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func run():
	var game = load("res://crypt.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	Language.apply("pl")
	Bindings.active = Bindings.DEFAULTS.duplicate()
	check(Context.describe(game).is_empty(),"Brak kontekstu przed wejściem do gry.")
	var p := {"p":game.hearth_site,"name":"SECRET_NAME","character_id":"SECRET_ID",
		"xp":15,"class_id":"barbarian","hp":3,"max_hp":11,"mana":3,"max_mana":7,
		"potions":2,"gold":3,"quests":{},"expedition":{},"chapel":0,"story_accepted":false,"waystones":[]}
	game.panel.wearer = p
	game.panel.sync_quests({},0,p.character_id)
	game.nearby_site = game.town.nearby(p.p)
	var description := Context.describe(game)
	check("SECRET" not in description,"Imię i identyfikator nie trafiają do modelu.")
	check("Dobromir" in description and "do przyjęcia" in description,"Pierwsza oferta zadania.")
	check("3/11" in description and "Barbarzyńca" in description,"Bieżące życie i klasa gracza.")
	check("Tu [E] Odpocznij przy ogniu" in description,"Akcja przy ognisku.")

	p.p = game.bell_site
	p.quests = {"Kupiec":5,"Zielarka":5,"Strazniczka":5,Quests.RAID:5}
	p.chapel = 1
	p.story_accepted = true
	Bindings.active.interact = KEY_R
	game.panel.sync_quests(p.quests,p.chapel,"",{},0,p.story_accepted)
	game.nearby_site = game.town.nearby(p.p)
	var foe := Node3D.new()
	game.add_child(foe)
	game.enemy_nodes[0] = foe
	foe.position = Vector3(p.p.x+3,0,p.p.y)
	foe.set_meta("species","skeleton")
	description = Context.describe(game)
	check("dzwonnica" in description and "przy linie dzwonu" in description,"Położenie względem wieży i liny.")
	check("Tu [R] Pociągnij za linę dzwonu" in description and "ognisko" not in description,
		"Nowa akcja otoczenia i aktualny klawisz interakcji.")
	check("Kościany wartownik" in description,"Żywy przeciwnik obok gracza.")
	check("Milczący dzwon" in description and "w toku" in description,"Etap zadania przed uderzeniem w dzwon.")

	foe.set_meta("dead",true)
	p.chapel = 2
	game.panel.sync_quests(p.quests,p.chapel,"",{},0,p.story_accepted)
	description = Context.describe(game)
	check("Kościany wartownik" not in description,"Pominięcie pokonanego przeciwnika.")
	check("do oddania" in description and "Pociągnij" not in description,"Po uderzeniu w dzwon pozostaje odbiór nagrody.")
	p.trakt_step = 41
	p.count = 1
	check("północno-wschodnim" in Context._objective(game.panel),"Dojście do drugiej kępy od rozwidlenia.")
	p.count = 2
	check("południowo-zachodnim" in Context._objective(game.panel),"Dojście do pierwszej kępy od strony młyna.")
	for error in failures: printerr(error)
	if failures.is_empty(): print("OK · Czaszka rozpoznaje otoczenie, akcje, zagrożenia i etap zadania")
	quit(0 if failures.is_empty() else 1)
