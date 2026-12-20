extends RefCounted

# Use the same markers, save flags and prompts as the map and HUD.
const Words := preload("res://skull_words.gd")
const Field := preload("res://skull_field.gd")
const L := preload("res://language.gd")
const Chart := preload("res://trakt_chart.gd")
const Cave := preload("res://cave.gd")
const Economy := preload("res://economy.gd")
const Journey := preload("res://journey.gd")
const Cellar := preload("res://mill_layout.gd")
const Chapter := preload("res://corruption.gd")
const Expedition := preload("res://expedition.gd")
const Clues := preload("res://corruption_sites.gd")
const Town := preload("res://town.gd")
const Treasure := preload("res://treasure.gd")
const DIRECTIONS := [
	["na północ","na północny wschód","na wschód","na południowy wschód","na południe","na południowy zachód","na zachód","na północny zachód"],
	["north","northeast","east","southeast","south","southwest","west","northwest"]
]
const LANDMARKS := {
	"Sad":["sad ","sadu ","sadzie ","orchard"],
	"Mlyn":["mlyn","mill ","windmill"], "Nagrobek1":["cmentarz","groby","graveyard","cemetery"],
	"Ruina":["wypalon","wsi ","wies ","ruin","hamlet"], "Kaplica":["kaplic","chapel"],
	"ObozOrkow":["oboz","orkow","orcz","orc camp"], "Jaskinia/Wejscie":["wyrobisk","jaskin","kopalni","mine ","hollow veins","cave "],
	"Rynek/Ognisko":["osad","azyl","miast","village","town ","refuge"]
}
const CLUE_WORDS := {
	32:["sklad","worki ","workow ","storehouse","storeroom","flour store","sack"],
	33:["piec ","pieca ","piecu ","lawa ","lawy ","oven","bench "],
	41:["srebrnik","silverleaf","galazk","sprig "],
	44:["przeciwwag","krat","korb","counterweight","portcullis","crank"],
	51:["kostnic","szuflad","zapis","notatk","morgue","mortuary","drawer","notes "],
	52:["lazaret","matryc","stol medyk","surgeon","tłok","tlok","pieczec","odcisk","infirmary","matrix","seal ","impression"],
	63:["sztandar","chorag","drzewc","banner","standard","pole "],
	70:["krypt","wrot","crypt ","gate seal"],
	73:["koron","crown"]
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
	return p if p.has("p") and p.get("trakt_step",0) >= 30 else {}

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
	if Cellar.inside(origin) and not Cellar.inside(target):
		prefix = _t("Najpierw wyjdź z piwnicy. ","First leave the cellar. ")
		target = Cellar.EXIT
		reach = Chapter.REACH
	elif Cave.inside(origin) != Cave.inside(target):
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

# Use the actual target projected by the current world snapshot.
static func goal_direction(game: Node) -> String:
	var p := _hero(game)
	if p.is_empty() or p.get("practice_skull",false) or p.trakt_step >= 80: return ""
	if game.panel.tracked_npc == Expedition.TRACK or Cave.inside(p.p): return ""
	if Cellar.inside(p.p): return _cellar_exit(game)
	if p.trakt_step == 30: return ""
	var marker: Vector3 = game.goal_marker.position
	var goal := Vector2(marker.x,marker.z)
	if not goal.is_finite(): return ""
	var bearing := _bearing(game,goal,Chapter.REACH).get_slice(" [M]",0)
	if p.trakt_step == 50:
		return _t("Szukaj wartownika wśród grobów za młynem. ","Look for the sentry among the graves past the mill. ") + bearing
	return bearing

# Short reply for a pronoun follow-up. Omit the list of controls.
static func to_person(game: Node, key: String) -> String:
	var name_key: String = {"ruta":"Zielarka","warta":"Strazniczka","dobromir":"Kupiec"}.get(key,"")
	if name_key.is_empty(): return ""
	var p := _hero(game)
	if p.is_empty() or Cellar.inside(p.p) or Cave.inside(p.p): return ""
	var lead: String = {"ruta":_t("Ruta jest przy ziołach.","Ruta is by the herbs."),
		"warta":_t("Warta jest przy bramie.","Warta is by the gate."),
		"dobromir":_t("Dobromir stoi przy broni.","Dobromir is by the weapons.")}[key]
	var reach := Economy.REACH if name_key == "Kupiec" else Town.REACH
	return lead + " " + _bearing(game,game.town.point(name_key),reach).get_slice(" [M]",0)

static func landmark(key: String) -> String:
	match key:
		"ruta": return _t("Ruta ma stoisko z ziołami w osadzie, blisko schowka.","Ruta’s herb stall is near the village stash.")
		"dobromir": return _t("Wypatruj stojaka z bronią w osadzie. Tam handluje Dobromir.","Look for the weapon rack in the village. That’s where Dobromir trades.")
		"warta": return _t("Idź w stronę bramy osady. Warta pilnuje przejścia.","Make for the village gate. Warta watches the entrance.")
		"kostnica": return _t("Za młynem trzymaj się zachodniej drogi. Między grobami szukaj kraty kostnicy.","Take the western road past the mill. Look for the mortuary grate among the graves.")
		"cmentarz","wartownik": return _t("Za Spalonym Młynem skręć na zachód, w stronę nagrobków.","Past the burnt mill, turn west towards the gravestones.")
	return ""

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
	if p.get("trakt_step",0) >= 75:
		return _t("Ktoś zobaczył cię na drodze i uderzył w dzwon. Tak się tu wita swoich.",
			"Someone saw you on the road and rang the bell. That's how they welcome their own here.")
	return _tower(game) + _t(" Drogę do celu znajdziesz w dzienniku [J]."," Check your journal [J] for our next lead.")

static func _cellar_exit(game: Node) -> String:
	return _t("Schody do młyna. ","Stairs to the mill. ") + _bearing(game,Cellar.EXIT,Chapter.REACH) + " " + _interact()

static func _mine_exit(game: Node) -> String:
	return L.t("Wyjście z wyrobiska") + ". " + _bearing(game,game.cave.point("Powrot"),Cave.EXIT_REACH) + " " + _interact()

static func here(game: Node) -> String:
	var p := _hero(game)
	if p.is_empty(): return ""
	var area := L.t(Journey.region(p.p)) + ". "
	if not Field.threat(game).is_empty(): return area + Field.battle_advice(game)
	if Cellar.inside(p.p):
		if p.get("trakt_step",0) == 30: area += _t("Pokaż mi kwit przy schodach. ","Show me the receipt by the stairs. ")
		return area + _cellar_exit(game)
	if not _mine_open(p) and game.get("cave") != null and game.cave.portal(p.p) == "Wejscie":
		return area + _sealed_mine()
	if near_bell(game): area += _t("Stoisz przy dzwonnicy. ","You're by the bell tower. ")
	if p.has_all(["hp","quests","expedition","chapel","waystones"]) and game.has_method("world_action"):
		var action: String = game.world_action(p)
		if not action.is_empty():
			if action.begins_with(L.t("Pieczęć · %s") % ""):
				return area + _seal(game.nearby_treasure(p),p)
			return area + _interact() + " " + action + "."
	if Cave.inside(p.p):
		if p.get("cave_remaining",-1) == 0: return area + _mine_exit(game)
		if p.has("cave_remaining"): area += _t("Pozostali wrogowie · %d. ","Enemies left · %d. ") % p.cave_remaining
		return area + _t("Pod [M] sprawdzisz korytarze i wyjście z wyrobiska.","[M] shows the tunnels and the way out.")
	var step: int = p.get("trakt_step",0)
	if Clues.SITES.has(step) and p.p.distance_to(Clues.target(step,p.p,p.get("count",0))) <= 10.0:
		return area + _clue(game,step)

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

static func _clue(game: Node, step: int) -> String:
	var title: String = Clues.SIGNS[step][int(L.english())]
	var p: Dictionary = game.panel.wearer
	var target := Clues.target(step,p.p,p.get("count",0))
	return title + ". " + _bearing(game,target,Chapter.REACH) + " " + _interact()

static func _service(game: Node, key: String) -> String:
	var label := L.t(Chart.SERVICES[key]) if key != "Schowek" else _t("Osobisty schowek","Personal stash")
	var reach := Economy.REACH if key == "Kupiec" else Town.REACH
	var info := label + ". " + _bearing(game,game.town.point(key),reach) + " " + _interact()
	var pos: Vector2 = game.panel.wearer.p
	if key == "Kupiec" and not Cave.inside(pos) and not Cellar.inside(pos):
		info += _t(" Wybierz „Pokaż towary”."," Choose Browse goods.")
	return info

static func _stone(game: Node, p: Dictionary, q: String) -> String:
	var known: Array = p.get("waystones",[])
	if _has(q,["ile ","odkryl","odkryte","przebudzilem","aktywne","how many","discovered","unlocked","known ","active "]):
		var names := PackedStringArray()
		for key in Town.WAYSTONES:
			if key in known: names.append(L.t(Town.WAYSTONES[key]))
		return _t("Odblokowane kamienie · %d/%d. ","Awakened waystones · %d/%d. ") % [names.size(),Town.WAYSTONES.size()] + ", ".join(names) + "."
	if Cellar.inside(p.p): return _cellar_exit(game)
	if Cave.inside(p.p): return _mine_exit(game)
	var requested := ""
	if _has(q,LANDMARKS.Mlyn): requested = "KamienMlyna"
	elif _has(q,LANDMARKS.Kaplica): requested = "KamienKaplicy"
	elif _has(q,["woznic","wozu","carter","cart "]): requested = "KamienWozu"
	elif _has(q,LANDMARKS.Ruina): requested = "KamienWsi"
	elif _has(q,LANDMARKS["Rynek/Ognisko"]): requested = "KamienOsady"
	elif _has(q,["rozstaj","crossroad"]): requested = "KamienRozstajow"
	var dormant := _has(q,["uspion","nieodkryt","obudzic","przebudzic","dormant","undiscovered","asleep"])
	var closest := ""
	var limit := INF
	for key in Town.WAYSTONES:
		if not requested.is_empty() and key != requested: continue
		if requested.is_empty() and dormant and key in known: continue
		var distance: float = game.town.point(key).distance_squared_to(p.p)
		if distance >= limit: continue
		limit = distance
		closest = key
	if closest.is_empty(): return _t("Wszystkie kamienie już działają.","All the waystones are awake.")
	var lead := L.t(Town.PROMPTS[closest].trim_prefix("[E] ")) + ". "
	# [M] opens the ordinary atlas. Only interacting at the stone offers travel.
	if limit > Town.REACH * Town.REACH:
		lead += _bearing(game,game.town.point(closest),Town.REACH).get_slice(" [M]",0) + " "
	if not Field.threat(game).is_empty() or _has(q,["sciga","poscig","nie dziala","nie moge","pursu","chase","not work","can t"]):
		lead += _t("Jeśli ktoś cię ściga, najpierw go zgub. ","Lose any pursuers first. ")
	lead += _interact()
	if closest not in known:
		return lead + _t(" Pierwszy dotyk budzi kamień, drugi otwiera mapę podróży.",
			" The first touch wakes the stone. The next opens the waystone map.")
	if known.size() < 2:
		return lead + _t(" Zobaczysz mapę podróży. Przebudź jeszcze jeden kamień, choćby przy młynie.",
			" You'll see the waystone map. Awaken a second stone, for instance at the mill.")
	var choice := _t(" Na mapie podróży kliknij inny aktywny kamień lub jego nazwę.",
		" On the waystone map, click another active stone or its name.")
	if known.size() == 2:
		var other: String = known[1] if closest == known[0] else known[0]
		choice = _t(" Na mapie podróży kliknij „%s”."," On the waystone map, click “%s”.") % L.t(Town.WAYSTONES[other])
	return lead + choice + _t(" [Esc] zamyka mapę."," [Esc] closes the map.")

static func _seal(key: String, p: Dictionary) -> String:
	if key == "chapel":
		if p.get("trakt_step",0) == 73:
			return _t("Rozbij koronę pod dzwonem przy kaplicy.","Shatter the crown under the bell by the chapel.")
		return _t("Strzeże jej pieczęć kaplicy. Trzymaj się tropu z dziennika [J].","The chapel seal still holds. Follow the lead in your journal [J].")
	return L.t(Treasure.seal(key,p)) + "."

static func _chest(game: Node, p: Dictionary, q: String) -> String:
	if Cellar.inside(p.p): return _cellar_exit(game)
	if game.training_server:
		return L.t("Skrzynia treningowa") + ". " + _bearing(game,Economy.CHEST,Economy.REACH) + " " + _interact()
	var nearest := ""
	var best := INF
	var specific := ""
	var opened: Array = p.get("treasures",[])
	for key in game.chests:
		var item: Dictionary = Treasure.SITES[key]
		if _has(q,[Words.normalize(item.title),Words.normalize(L.t(item.title))]):
			specific = key
			break
	if specific in opened: return _t("Ten skarb już masz. Poszukajmy następnego.","You already claimed this one. Let's look for another.")
	if specific.is_empty() and _has(q,["ile ","how many"]):
		var available := 0
		for key in game.chests:
			if key not in opened and Cave.inside(Treasure.SITES[key].p) == Cave.inside(p.p): available += 1
		return _t("Na tej mapie zostało do otwarcia skrzyń · %d. Każdą otworzysz raz.","Unopened chests on this map · %d. Each can be opened once.") % available
	for key in game.chests:
		if not specific.is_empty() and key != specific: continue
		if key in opened: continue
		var pos: Vector2 = Treasure.SITES[key].p
		if specific.is_empty() and Cave.inside(pos) != Cave.inside(p.p): continue
		var d := pos.distance_squared_to(p.p)
		if d >= best: continue
		best = d
		nearest = key
	if nearest.is_empty(): return _t("Na tej mapie nie widzę już zamkniętej skrzyni.","No unopened chests left on this map.")
	var site: Dictionary = Treasure.SITES[nearest]
	if Cave.inside(site.p) and not _mine_open(p): return _sealed_mine()
	var reply := L.t(site.title) + ". " + _bearing(game,site.p,Treasure.REACH)
	if best <= Treasure.REACH*Treasure.REACH and not game.chests[nearest].in_reach(p.p):
		return reply + _t(" Coś zasłania ci wieko. Obejdź skrzynię."," Something blocks the lid. Try the other side.")
	if not Treasure.seal(nearest,p).is_empty(): return reply + " " + _seal(nearest,p)
	return reply + " " + _interact()

static func _mine_open(p: Dictionary) -> bool:
	return p.get("trakt_step",0) >= 80 or p.get("chapel",0) == 2 or p.get("practice_skull",false) or p.get("expedition",{}).get("state","idle") != "idle"

static func _sealed_mine() -> String:
	return _t("Wejście do wyrobiska jest zapieczętowane. Zostaw kilof. W dzienniku [J] mamy inny trop.",
		"The mine entrance is sealed. Put down the pickaxe. There's another lead in the journal [J].")

static func _mine(game: Node, p: Dictionary, q: String, location: bool) -> String:
	if not _mine_open(p): return _sealed_mine()
	if Cellar.inside(p.p): return _cellar_exit(game)
	var contract := Expedition.restore(p.get("expedition",{}))
	var underground := Cave.inside(p.p)
	if _has(q,["rude ","ruda ","rudy ","probke ","probka ","ore ","sample "]):
		if "iron_sample" in p.get("owned",[]): return _t("Próbkę masz w plecaku. Dobromir ją odkupi.","You have a sample in your bag. Dobromir will buy it.")
		if Expedition.sample_available(contract,p.get("cave_run_id","")):
			return _t("Żyła rudy. ","Ore vein. ") + _bearing(game,game.cave.point(Cave.ORE_SITE),Cave.ORE_REACH) + " " + _interact()
		if contract.ore_taken: return _t("Z tej wyprawy próbkę już zabraliśmy.","We took a sample on this run already.")
		return _t("Weź zlecenie u Warty i oczyść wyrobisko. Zabierz próbkę przy żyle, zanim odbierzesz zapłatę.",
			"Take Warta's contract and clear the mine. Collect a sample at the vein before claiming payment.")
	if _has(q,["zlecen","kontrakt","nagrod","zaplata","wypraw","contract","reward","payment","expedition"]) or not location:
		if contract.state == "idle" and p.get("practice_skull",false) and p.get("chapel",0) != 2:
			return _t("Na treningu możesz wejść do wyrobiska bez zlecenia.","In training you can enter the mine without a contract.")
		var terms := _t("Zapłata · ","Reward · ") + Expedition.terms(contract) + ". "
		if contract.state == "idle": return terms + _t("Zapytaj o zlecenie. ","Ask for a contract. ") + _service(game,"Strazniczka")
		return terms + Expedition.objective(contract,p.get("cave_size",0),p.get("chapel",0))
	if underground: return here(game)
	return L.t(Cave.TITLE) + ". " + _bearing(game,game.cave.point("Wejscie"),Cave.EXIT_REACH) + " " + _interact()

static func asking_where(q: String) -> bool:
	return Words.contains_any(q,["gdzie","w ktorym miejscu","w jakim miejscu","w jakiej okolicy","w ktorej czesci","znajde","jak dojsc","ktoredy","jak trafic","jak sie dostac","jak dotrzec","where","how to get","how do i get"])

static func answer(game: Node, question: String) -> String:
	var p := _hero(game)
	if p.is_empty(): return ""
	var step: int = p.get("trakt_step",0)
	var q := " " + Words.normalize(question) + " "
	var location := asking_where(q) or _has(q,["gdize","gzie","gdzei","znajd","jak doj","jak dot","jak wroc","jak dostac","jak wejsc","jak wyjsc","zaprowadz","kierunek",
		"droga do","najbliz","jak daleko","daleko do","find ","take me","get to","reach ","exit ","way to","nearest","closest","how far","how to enter","how do i enter"])
	if _has(q,["gdzie jestem","gdzie jestesmy","gdzie tu jestem","gdzie stoje ","gdzie stoimy","gdzie sie znajdu","co tu jest","co tu moge","co jest tutaj","co jest w poblizu","co widzisz w poblizu","co moge tu","co mozna tu",
			"moja lokalizacja","where am i","where are we","what is here","what s here","what can i do here","what s nearby","what do you see nearby"]):
		return here(game)
	if _has(q,["wyjsc","wrocic na trakt","wrocic z ","powierzchn","exit ","leave ","way out","get out","schod","stairs "]):
		if Cellar.inside(p.p): return _cellar_exit(game)
		if Cave.inside(p.p): return _mine_exit(game)
	if (location or _has(q,["otworzyc","zejsc","open "])) and _has(q,["piwnic","wlaz","klap","cellar","hatch ","basement"]):
		if Cellar.inside(p.p): return here(game)
		return _t("Właz jest pod młynem. Po naszym wyjściu już się nie otwiera. ","The hatch is under the mill. It won't open again now that we're out. ") + _bearing(game,Cellar.HATCH,Chapter.REACH)
	if _has(q,["kamien","teleport","szybka podroz","szybko podroz","mapa podroz","mape podroz","mapy podroz","waystone","fast travel"]) and not _has(q,["pieczec","gornik","wounded miner","your seal"]):
		return _stone(game,p,q)
	if location and _has(q,SERVICES.Schowek): return _service(game,"Schowek")
	if _has(q,["skrzyn","skarb","kufer","kufr","zapasy karawany","lup wodza","skrytka sztygara","relikwiarz","chest","treasure","caravan supplies","hoard ","spoils ","foreman","reliquary"]):
		return _chest(game,p,q)
	var clue_step := 44 if step == 61 else step
	if location and CLUE_WORDS.has(clue_step) and _has(q,CLUE_WORDS[clue_step]): return _clue(game,step)
	if location and step >= 80 and _has(q,["gornik","miner "]):
		return _t("Ranny górnik jest przy bramie osady. ","The wounded miner is by the village gate. ") + _bearing(game,Clues.MINER,Chapter.REACH)
	if location and step >= 50 and _has(q,["kostnic","mortuary","morgue"]):
		return _t("Kostnica jest na cmentarzu przy rozstajach. ","The mortuary is in the crossroads cemetery. ") + _bearing(game,Clues.SITES[51],Chapter.REACH)
	if step == 50 and ((location and _has(q,["wartowni","sentry "])) or _has(q,["co robic na cmentarzu","what to do at the cemetery"])):
		return _t("Szukamy królewskiego wartownika na cmentarzu. ","Look for a royal sentry in the cemetery. ") + _bearing(game,Chapter.HUNT[50],Chapter.REACH)
	if location and _has(q,["osada pod dzwonnic","osady pod dzwonnic","bell tower village"]):
		return L.t(Chart.PLACES["Rynek/Ognisko"]) + ". " + _bearing(game,game.hearth_site,4.0)
	if _has(q,["dzwonnic","dzwonic","dzwon ","dzwonu ","dzwonem ","bell ","tower "]):
		if location: return _tower(game)
		return bell(game)
	var contract := _has(q,["zlecen","kontrakt","wypraw","contract","expedition"]) and _has(q,SERVICES.Strazniczka)
	if contract or _has(q,LANDMARKS["Jaskinia/Wejscie"]) or _has(q,["probka rudy","probke rudy","ore sample","mine contract"]):
		if not _has(q,["gornik","zamurow","twoja pieczec","walled","sealed the mine","miner ","your seal","co wiesz","opowiedz","co pamietasz","twoj rozkaz","what do you know","tell me about","remember","your order"]):
			return _mine(game,p,q,location)
	if not location: return ""
	for key in SERVICES:
		if _has(q,SERVICES[key]): return _service(game,key)
	if _has(q,["ognisk","ognia ","ogien ","odpocz","campfire","fire ","rest "]) or (step >= 75 and _has(q,["uczt","feast "])):
		return _t("Ognisko w osadzie. ","Village fire. ") + _bearing(game,game.hearth_site,Economy.REACH) + " " + _interact()
	if _has(q,["rozstaj","crossroads"]): return _stone(game,p,q)
	for path in LANDMARKS:
		if path == "Jaskinia/Wejscie" or not _has(q,LANDMARKS[path]): continue
		return L.t(Chart.PLACES[path]) + ". " + _bearing(game,_point(game,NodePath(path)),4.0)
	return ""
