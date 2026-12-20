extends RefCounted

# Use the same markers, save flags and prompts as the map and HUD.
const Words := preload("res://skull_words.gd")
const L := preload("res://language.gd")
const Chart := preload("res://trakt_chart.gd")
const Cave := preload("res://cave.gd")
const Economy := preload("res://economy.gd")
const Journey := preload("res://journey.gd")
const Quests := preload("res://quests.gd")
const Town := preload("res://town.gd")
const Treasure := preload("res://treasure.gd")
const DIRECTIONS := [
	["na północ","na północny wschód","na wschód","na południowy wschód","na południe","na południowy zachód","na zachód","na północny zachód"],
	["north","northeast","east","southeast","south","southwest","west","northwest"]
]
const LANDMARKS := {
	"Mlyn":["mlyn","mill ","windmill"], "Nagrobek1":["cmentarz","groby","graveyard","cemetery"],
	"Ruina":["wypalon","wsi ","wies ","ruin","hamlet"], "Kaplica":["kaplic","chapel"],
	"ObozOrkow":["oboz","orkow","orcz","orc camp"], "Jaskinia/Wejscie":["wyrobisk","jaskin","kopalni","mine ","hollow veins","cave "],
	"Rynek/Ognisko":["osad","azyl","miast","village","town ","refuge"]
}
const SERVICES := {
	"Zielarka":["ruta ","rute ","ruty ","rucie ","zielar","herbalist","healer"],
	"Kupiec":["dobromir","kupiec","kupca","kupcem","handlarz","sklep","sklp","kram","merchant","shop","store "],
	"Strazniczka":["warta ","warte ","warty ","warcie ","straznicz","bram","gate ","gatekeeper","guard "],
	"Schowek":["schowek","schowk","depozyt","osobisty kufer","skrytka osobista","stash","vault ","storage"]
}

static func _t(pl: String, en: String) -> String:
	return en if L.english() else pl

static func _hero(game: Node) -> Dictionary:
	if not is_instance_valid(game) or game.get("panel") == null or game.get("town") == null: return {}
	var p: Dictionary = game.panel.wearer
	return p if p.has("p") else {}

static func _has(q: String, words: Array) -> bool:
	for word in words:
		if " " + word in q: return true
	return false

static func _point(game: Node, path: NodePath) -> Vector2:
	var node := game.town.get_parent().get_node_or_null(path) as Node3D
	if node == null: return Vector2.INF
	return Vector2(node.global_position.x,node.global_position.z)

static func _direction(delta: Vector2) -> String:
	var index := posmod(roundi(Vector2.UP.angle_to(delta) / (PI/4)),8)
	return DIRECTIONS[int(L.english())][index]

# Underground coordinates belong to another map. Route to the portal first
# and use the mine's path grid rather than pointing through rock.
static func _bearing(game: Node, target: Vector2, reach: float) -> String:
	var origin: Vector2 = game.panel.wearer.p
	if not target.is_finite(): return _t("Zerknij na mapę [M].","Check the map [M].")
	var prefix := ""
	if Cave.inside(origin) != Cave.inside(target):
		if Cave.inside(origin):
			prefix = _t("Najpierw wyjście z wyrobiska. ","First find the mine exit. ")
			target = game.cave.point("Powrot")
		else:
			prefix = _t("Najpierw wejście do wyrobiska. ","First find the mine entrance. ")
			target = game.cave.point("Wejscie")
		reach = Cave.EXIT_REACH
	var delta := target - origin
	if delta.length() <= reach: return prefix + _t("Jesteś na miejscu.","You're there.")
	if Cave.inside(origin) and game.cave.walkable(origin) and game.cave.walkable(target):
		var path: Array = game.cave.paths.get_id_path(Cave.cell_at(origin),Cave.cell_at(target))
		if path.size() > 1:
			var first := Vector2(path[1]-path[0])
			return prefix + _t("Wybierz korytarz %s. Zakręty sprawdź na mapie [M].",
				"Take the passage heading %s. Check [M] for turns.") % _direction(first)
	return prefix + _t("Około %d m %s w linii prostej. [M] pokaże mapę.",
		"About %d m %s as the crow flies. [M] opens the map.") % [roundi(delta.length()),_direction(delta)]

static func _interact() -> String:
	return L.Bindings.format(_t("Zamknij rozmowę [Esc], schowaj mnie [5] i użyj [E].",
		"Close chat [Esc], put me away [5] and press [E]."))

static func near_bell(game: Node) -> bool:
	var p := _hero(game)
	if p.is_empty(): return false
	var pos: Vector2 = p.p
	return pos.distance_to(game.bell_site) <= 5.0 or pos.distance_to(_point(game,"Dzwonnica")) <= 13.0

static func _tower(game: Node) -> String:
	if near_bell(game): return _t("Jesteś przy dzwonnicy, obok Kaplicy Popiołu.","You're by the bell tower, beside the Chapel of Ash.")
	return _t("Dzwonnica stoi przy Kaplicy Popiołu. ","The bell tower stands by the Chapel of Ash. ") + _bearing(game,_point(game,"Dzwonnica"),5.0)

static func bell(game: Node) -> String:
	var p := _hero(game)
	if p.is_empty(): return ""
	if p.has("trakt_step"):
		if p.trakt_step >= 74: return _t("Po tym wszystkim dzwon znów może zwyczajnie oznajmiać poranek.","After all that, the bell can finally just announce the morning.")
		return _tower(game)
	var states: Dictionary = p.get("quests",{})
	var stage := Quests.bell_stage(states,p.get("chapel",0),p.get("story_accepted",false))
	if stage < 0:
		if Quests.unlocked(Quests.STORY,states):
			return _t("Warta wie, dlaczego dzwon milczy. ","Warta knows why the bell fell silent. ") + _service(game,"Strazniczka")
		return _tower(game) + _t(" Na razie trzymaj się tropu z dziennika [J]."," For now, follow the lead in your journal [J].")
	if stage > Quests.goal(Quests.STORY):
		return _t("Dzwon już zabrzmiał, a nagroda odebrana. Jeszcze mi w zębach dźwięczy.",
			"The bell rang and you collected the reward. My teeth are still ringing.")
	if stage == Quests.goal(Quests.STORY):
		return _t("Dzwon zabrzmiał. Wróć po nagrodę. ","The bell rang. Go back for your reward. ") + _service(game,"Strazniczka")
	if stage == 3:
		return _t("Masz serce dzwonu. Podejdź do liny przed kaplicą. ",
			"You have the clapper. Approach the rope outside the chapel. ") + _bearing(game,game.bell_site,Journey.BELL_REACH) + " " + _interact()
	var target := _point(game,Quests.target_path(Quests.STORY,stage))
	var action := L.t(Quests.BELL.steps[stage])
	var before := L.Bindings.format(_t("Schowaj mnie [5]. ","Put me away [5]. "))
	return before + action + " " + _bearing(game,target,1.0)

static func here(game: Node) -> String:
	var p := _hero(game)
	if p.is_empty(): return ""
	var area := L.t(Journey.region(p.p)) + ". "
	var tower := near_bell(game)
	if p.has_all(["quests","expedition","chapel","waystones"]):
		var action: String = game.world_action(p)
		if not action.is_empty():
			if tower: area += _t("Stoisz przy dzwonnicy. ","You're by the bell tower. ")
			if action.begins_with(L.t("Pieczęć · %s") % ""):
				return area + _t("Tę skrzynię trzyma pieczęć. ","This chest is sealed. ") + _seal(game.nearby_treasure(p),p)
			return area + _interact() + " " + action + "."
	if tower:
		if p.get("story_accepted",false) or p.get("chapel",0) > 0 or Quests.unlocked(Quests.STORY,p.get("quests",{})):
			area += _t("Stoisz przy dzwonnicy. ","You're by the bell tower. ")
		return area + bell(game)
	if Cave.inside(p.p):
		return area + _t("Pod [M] sprawdzisz korytarze i wyjście z wyrobiska.","[M] shows the tunnels and the way out.")
	var closest := ""
	var distance := 14.0
	for path in Chart.PLACES:
		var d := _point(game,NodePath(path)).distance_to(p.p)
		if d >= distance: continue
		closest = L.t(Chart.PLACES[path])
		distance = d
	if not closest.is_empty() and closest != L.t(Journey.region(p.p)):
		return area + _t("W pobliżu jest %s, około %d m stąd.","Nearby is %s, about %d m from here.") % [closest,roundi(distance)]
	if Town.safe(p.p):
		return area + _t("Tu możesz odpocząć przy ogniu, uzupełnić zapasy u Dobromira albo odwiedzić Rutę. [M] pokaże osadę.",
			"Rest by the fire, restock with Dobromir or visit Ruta. [M] shows the village.")
	return area + L.Bindings.format(_t("Wybierz cel w dzienniku [J] i włącz szlak [K]. Ja mam tylko szczękę, ty masz nogi.",
		"Track a goal in [J], then turn on the trail with [K]. I've got the jaw. You've got the legs."))

static func _service(game: Node, key: String) -> String:
	var label := L.t(Chart.SERVICES[key]) if key != "Schowek" else _t("Osobisty schowek","Personal stash")
	var reach := Economy.REACH if key == "Kupiec" else Town.REACH
	var info := label + ". " + _bearing(game,game.town.point(key),reach) + " " + _interact()
	if key == "Kupiec" and not Cave.inside(game.panel.wearer.p):
		info += _t(" Wybierz „Pokaż towary”."," Choose Browse goods.")
	return info

static func _stone(game: Node, p: Dictionary, q: String) -> String:
	if Cave.inside(p.p): return L.t("Kamień podróży") + ". " + _bearing(game,game.town.point("KamienRozstajow"),Town.REACH)
	var requested := ""
	if _has(q,LANDMARKS.Mlyn): requested = "KamienMlyna"
	elif _has(q,LANDMARKS.Kaplica): requested = "KamienKaplicy"
	elif _has(q,LANDMARKS["Rynek/Ognisko"]): requested = "KamienOsady"
	elif _has(q,["rozstaj","crossroad"]): requested = "KamienRozstajow"
	var closest := ""
	var limit := INF
	for key in Town.WAYSTONES:
		if not requested.is_empty() and key != requested: continue
		var distance: float = game.town.point(key).distance_squared_to(p.p)
		if distance >= limit: continue
		limit = distance
		closest = key
	var stone := L.t(Town.PROMPTS[closest].trim_prefix("[E] ")) + ". "
	var bearing := _bearing(game,game.town.point(closest),Town.REACH)
	var known: Array = p.get("waystones",[])
	if closest not in known:
		return stone + bearing + " " + _interact() + _t(" Pierwszy dotyk go budzi. Drugi pozwala podróżować.",
			" The first touch wakes it. The next lets you travel.")
	if known.size() < 2:
		return stone + bearing + _t(" Ten już działa. Przebudź jeszcze jeden, choćby przy młynie.",
			" Already awake. Awaken a second one, for instance at the mill.")
	return stone + bearing + " " + _interact() + _t(" Działają tylko odkryte trasy. Najpierw zgub pościg.",
		" Only discovered routes work. Lose any pursuers first.")

static func _seal(key: String, p: Dictionary) -> String:
	if key == "chapel" and not p.get("story_accepted",false) and p.get("chapel",0) == 0:
		return _t("Najpierw rusz śladem z dziennika [J].","Follow the lead in your journal [J] first.")
	var seal := Treasure.seal(key,p)
	return "" if seal.is_empty() else L.t(seal) + "."

static func _chest(game: Node, p: Dictionary) -> String:
	if game.training_server:
		return L.t("Skrzynia treningowa") + ". " + _bearing(game,Economy.CHEST,Economy.REACH) + " " + _interact()
	var nearest := ""
	var best := INF
	for key in game.chests:
		if key in p.get("treasures",[]): continue
		var pos: Vector2 = Treasure.SITES[key].p
		if Cave.inside(pos) != Cave.inside(p.p): continue
		var d := pos.distance_squared_to(p.p)
		if d >= best: continue
		best = d
		nearest = key
	if nearest.is_empty(): return _t("Na tej mapie nie widzę już zamkniętej skrzyni.","No unopened chests left on this map.")
	var site: Dictionary = Treasure.SITES[nearest]
	var reply := L.t(site.title) + ". " + _bearing(game,site.p,Treasure.REACH)
	if best <= Treasure.REACH*Treasure.REACH and not game.chests[nearest].in_reach(p.p):
		return reply + _t(" Coś zasłania ci wieko. Obejdź skrzynię."," Something blocks the lid. Try the other side.")
	var seal := _seal(nearest,p)
	if not seal.is_empty(): return reply + " " + seal
	return reply + " " + _interact()

static func answer(game: Node, question: String) -> String:
	var p := _hero(game)
	if p.is_empty(): return ""
	var q := " " + Words.normalize(question) + " "
	var location := _has(q,["gdzie","gdize","gzie","gdzei","znajd","jak doj","jak dot","jak trafic","jak wroc","jak dostac","jak wejsc","jak wyjsc","zaprowadz","kierunek",
		"droga do","ktoredy","najbliz","jak daleko","daleko do","where","find ","take me","get to","reach ","exit ","leave ","way to","nearest","closest","how far"])
	if _has(q,["gdzie jestem","gdzie jestesmy","gdzie tu jestem","gdzie sto","gdzie sie znajdu","co tu jest","co tu moge","co jest tutaj","co jest w poblizu","co moge tu","co mozna tu",
			"moja lokalizacja","where am i","where are we","what is here","what s here","what can i do here","what s nearby"]):
		return here(game)
	if location and _has(q,["osada pod dzwonnic","osady pod dzwonnic","bell tower village"]):
		return L.t(Chart.PLACES["Rynek/Ognisko"]) + ". " + _bearing(game,game.hearth_site,4.0)
	if _has(q,["dzwonnic","dzwonic","dzwon ","dzwonu ","dzwonem ","bell ","tower ","lina ","line ","rope "]):
		if location and _has(q,["dzwonnic","dzwonic","tower "]): return _tower(game)
		return bell(game)
	if _has(q,["kamien","teleport","szybka podroz","szybko podroz","waystone","fast travel"]) and (location or _has(q,["podroz","dziala","uzyc","korzystac","przebudz","teleport","waystone","fast travel"])):
		return _stone(game,p,q)
	if not location: return ""
	if Cave.inside(p.p) and _has(q,["wyjsc","wrocic na trakt","wrocic z ","powierzchn","exit ","leave "]):
		return L.t("Wyjście z wyrobiska") + ". " + _bearing(game,game.cave.point("Powrot"),Cave.EXIT_REACH) + " " + _interact()
	for key in SERVICES:
		if _has(q,SERVICES[key]): return _service(game,key)
	if _has(q,["skrzyn","skarb","kufer","kufr","chest","treasure"]): return _chest(game,p)
	if _has(q,["ognisk","ognia ","ogien ","odpocz","campfire","fire ","rest "]):
		return _t("Ognisko w osadzie. ","Village fire. ") + _bearing(game,game.hearth_site,Economy.REACH) + " " + _interact()
	if _has(q,["rozstaj","crossroads"]): return _stone(game,p,q)
	for path in LANDMARKS:
		if not _has(q,LANDMARKS[path]): continue
		var title := L.t(Chart.PLACES[path]) + ". "
		if path == "Jaskinia/Wejscie":
			if Cave.inside(p.p): return here(game)
			return title + _bearing(game,game.cave.point("Wejscie"),Cave.EXIT_REACH) + " " + _interact()
		return title + _bearing(game,_point(game,NodePath(path)),4.0)
	return ""
