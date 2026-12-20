extends RefCounted

# Read the same local snapshot and controls as the HUD. No server state,
# character names, private messages or future quest steps belong here.
const L := preload("res://language.gd")
const Words := preload("res://skull_words.gd")
const Bindings := preload("res://bindings.gd")
const Classes := preload("res://hero_classes.gd")
const Style := preload("res://combat_style.gd")
const Skills := preload("res://class_skills.gd")
const Talents := preload("res://talents.gd")
const Economy := preload("res://economy.gd")
const Journey := preload("res://journey.gd")
const Town := preload("res://town.gd")
const Enemy := preload("res://trakt_enemy.gd")
const ALERT_RADIUS := 10.0
# Roles are authored on the server in corruption.for_viewer(). A king and
# the training boss share a rig, but their names and counterplay differ.
const ROLES := {
	"Królewski wartownik":"skeleton", "Strażnik Młyna":"warden", "Chorąży":"skeleton", "Sługa korony":"skeleton",
	"Królewska straż":"skeleton", "Martwy Król":"warden", "Zmutowany szczur":"rat"
}
const FIRST_SEEN := {"Królewski wartownik":50, "Strażnik Młyna":22, "Chorąży":62, "Sługa korony":62, "Królewska straż":71, "Martwy Król":72, "Zmutowany szczur":11}

static func _hero(game: Node) -> Dictionary:
	if not is_instance_valid(game) or game.get("panel") == null: return {}
	return game.panel.wearer

static func _say(pl: String, en: String) -> String:
	return en if L.english() else pl

static func _key(action: String) -> String:
	return "[" + Bindings.keycap(action) + "]"

static func kind_of(foe: Node3D) -> String:
	# Never forward arbitrary node metadata or a player-provided name.
	var role: String = foe.get_meta("story_name","")
	if role in ROLES: return role
	return "overseer" if foe.get_meta("overseer",false) else foe.get_meta("species","")

static func _known(p: Dictionary, kind: String) -> bool:
	if kind == "warden": return p.get("practice_skull",false)
	if not FIRST_SEEN.has(kind): return true
	return not p.get("practice_skull",false) and p.get("trakt_step",0) >= FIRST_SEEN[kind]

static func nearest(game: Node, species := "") -> Dictionary:
	var p := _hero(game)
	if not p.has("p") or game.get("enemy_nodes") == null: return {}
	var best := {}
	var limit := ALERT_RADIUS * ALERT_RADIUS
	for foe in game.enemy_nodes.values():
		if not is_instance_valid(foe) or not foe.is_visible_in_tree() or foe.get_meta("dead",false): continue
		var kind := kind_of(foe)
		var stage: int = foe.get_meta("story_step",0)
		if stage > 0 and stage != p.get("trakt_step",0): continue
		if not _known(p,kind): continue
		if not species.is_empty() and species != kind and species != ROLES.get(kind,""): continue
		var pos := Vector2(foe.global_position.x,foe.global_position.z)
		var d := pos.distance_squared_to(p.p)
		if d > limit: continue
		limit = d
		best = {"kind":kind,"distance":roundi(sqrt(d))}
		if foe.has_meta("royal_effects"):
			var fx = foe.get_meta("royal_effects")
			if is_instance_valid(fx):
				if kind == "Martwy Król" and fx.casting: best.casting = true
				if kind == "Królewska straż" and fx.windup: best.guarding = true
		if foe.has_meta("plate"):
			var plate = foe.get_meta("plate")
			if is_instance_valid(plate) and plate.gauge.max_value > 0:
				best.hp = "%d/%d HP" % [plate.gauge.value,plate.gauge.max_value]
	return best

static func enemy_name(kind: String) -> String:
	if ROLES.has(kind): return L.t(kind)
	return L.t("Nadzorca Żyły" if kind == "overseer" else Enemy.NAMES.get(kind,_say("Wróg","Enemy")))

static func threat(game: Node) -> String:
	var nearby := nearest(game)
	return "" if nearby.is_empty() else enemy_name(nearby.kind)

static func _tactic(kind: String, nearby := {}) -> String:
	var species: String = ROLES.get(kind,kind)
	var reach := Skills.decimal(Enemy.OVERSEER_REACH if kind == "overseer" else Enemy.REACH.get(species,0.0))
	match kind:
		"Martwy Król":
			if nearby.get("casting",false):
				return _say("Teraz! Uderz w kryształ korony, póki świeci. Przerwiesz wskrzeszanie i ogłuszysz go.",
					"Now! Hit the crystal while the crown glows. You'll interrupt the resurrection and stun him.")
			return _say("Gdy usłyszysz „Powstać”, uderz w kryształ korony. Przerwiesz wskrzeszanie. Przy zamachu cofnij się poza %s m.",
				"When he calls “Rise”, strike the crown crystal to stop the resurrection. Retreat beyond %s m when he swings.") % reach
		"Królewski wartownik":
			return _say("Poczekaj, aż weźmie zamach. Zrób krok w bok i tnij, zanim znów podniesie miecz.",
				"Wait for his swing. Step aside and strike before he lifts his sword again.")
		"Królewska straż":
			if nearby.get("guarding",false):
				return _say("Tarcza w górze! Zajdź go od tyłu. Z przodu ledwie go draśniesz.",
					"Shield up! Get behind him. You’ll barely scratch him from the front.")
			return _say("Na rozkaz „Osłonić” podnoszą tarcze. Zajdź ich od tyłu albo zaczekaj, aż opuszczą gardę.",
				"At “Shield me” they raise their shields. Get behind them or wait for their guard to drop.")
		"Chorąży":
			return _say("Gdy podniesie broń, zejdź mu za plecy. Oszczędź mieszkańców przy bramie.",
				"Get behind him as he raises his weapon. Spare the villagers at the gate.")
		"Strażnik Młyna":
			return _say("Ten z hakiem uderza dookoła. Trzymaj się dalej niż %s m i wróć po zamachu.",
				"The one with the hook swings in a full circle. Stay beyond %s m and move back in after the swing.") % reach
	match species:
		"warden":
			return _say("Uderza dookoła. Wycofaj się poza %s m i wróć po ciosie. Od połowy życia szybciej ponawia atak.",
				"He hits all around him. Step beyond %s m, then strike. At half health he attacks more often.") % reach
		"overseer":
			return _say("Zamach obejmuje cały krąg. Cofnij się poza %s m i uderz, gdy chybi. Za plecami też cię dosięgnie.",
				"His swing covers the entire circle. Retreat beyond %s m and hit him when he misses. Even his back is dangerous.") % reach
		"skeleton","orc":
			return _say("Gdy zacznie zamach, zajdź go od tyłu. Nie zdąży się obrócić. Albo cofnij się poza %s m.",
				"Slip behind him as he winds up. He can't turn mid-swing. Or step beyond %s m.") % reach
		"orc_archer","orc_mage":
			return _say("Zejdź z linii strzału w czasie zamachu. Pocisk leci prosto, najwyżej %s m. Mur też go zatrzyma.",
				"Sidestep during the wind-up. The shot travels straight for up to %s m. A wall stops it too.") % reach
		"zombie":
			return _say("Powolny, ale łapy ma długie. Przy zamachu cofnij się poza %s m. Po pudle masz czas na mocny cios.",
				"Slow feet, long arms. Step beyond %s m as it winds up. Charge a blow once it misses.") % reach
		"rat":
			return _say("Gryzie z %s m. Uderz szybko i odskocz. Wiem, małe toto. Kostki też masz małe.",
				"It bites within %s m. Hit fast and step back. Yes, it's small. So are your ankles.") % reach
	return _say("Patrz na pasek zamachu pod życiem wroga. PPM tuż przed trafieniem.","Watch the bar under its health. Use RMB just before impact.")

static func battle_advice(game: Node) -> String:
	return _battle_advice(game,"")

static func _battle_advice(game: Node, kind: String, health_only := false) -> String:
	var p := _hero(game)
	if kind == "Martwy Król" and p.get("trakt_step",0) == 71:
		return _say("Najpierw straż! ","His guards first! ") + _battle_advice(game,"Królewska straż")
	if not _known(p,kind):
		return _say("Nie widziałem go w walce. Mogę ci powiedzieć, co robi najbliższy wróg.",
			"I haven't seen him fight. I can tell you what the nearest enemy does.")
	if kind == "Martwy Król" and p.get("trakt_step",0) >= 73:
		if p.trakt_step == 73:
			return _say("Martwy Król już padł. Rozbij jeszcze koronę pod dzwonem.","The Dead King has fallen. Shatter the crown under the bell.")
		return _say("Martwy Król zginął. Drugi raz nas nie zaatakuje.","The Dead King is gone. He won’t attack us again.")
	var nearby := nearest(game,kind)
	if health_only and not nearby.has("hp"):
		return _say("Nie widzę paska życia. Podejdź na mniej niż %d m, wtedy spróbuję odczytać.",
			"I can't see the health bar. Get within %d m and I'll try to read it.") % ALERT_RADIUS
	if nearby.is_empty():
		if not kind.is_empty(): return enemy_name(kind) + ". " + _tactic(kind)
		return _say("W promieniu %d m nie widzę wroga. Podaj nazwę, a powiem ci, jak przeżyć.",
			"No enemies within %d m. Give me a name and I'll tell you how to survive.") % ALERT_RADIUS
	var info := "%s, %d m" % [enemy_name(nearby.kind),nearby.distance]
	if nearby.has("hp"): info += ", " + nearby.hp
	return info + ". " + _tactic(nearby.kind,nearby)

static func healing(game: Node) -> String:
	var p := _hero(game)
	if not p.has_all(["hp","max_hp","potions"]): return ""
	var health := "%d/%d HP. " % [p.hp,p.max_hp]
	if p.hp >= p.max_hp:
		if p.potions == 0:
			return health + _say("Wszystko na miejscu, choć mikstur brak. Gdy oberwiesz, odpocznij przy ogniu albo poproś Rutę o leczenie.",
				"All parts accounted for. No potions, though. When hurt, rest at the fire or ask Ruta for healing.")
		return health + _say("Wszystko na miejscu. Zapas mikstur %d. Gdy oberwiesz, wciśnij %s.",
			"All parts accounted for. You have %d potions. When hurt, press %s.") % [p.potions,_key("potion")]
	if p.potions > 0:
		var gain := mini(p.max_hp-p.hp,Economy.potion_heal(p if p.has("oath") else p.merged({"oath":""})))
		return health + _say("Zamknij rozmowę [Esc] i wypij miksturę %s. Odzyskasz %d HP. Zapas mikstur %d. Jedna czaszka w drużynie wystarczy.",
			"Close chat [Esc] and drink a potion %s for %d HP. You've got %d. One skull in this party is plenty.") % [_key("potion"),gain,p.potions]
	return health + _say("Brak mikstur. Zamknij rozmowę [Esc], schowaj mnie %s i odpocznij przy ognisku %s albo poproś Rutę o leczenie. Odzyskasz całe życie i manę.",
		"No potions. Close chat [Esc], put me away %s and rest at the fire %s or ask Ruta for healing. Either restores all health and mana.") % [_key("skull"),_key("interact")]

static func _skill(p: Dictionary) -> String:
	var spec: Dictionary = Skills.SKILLS[Classes.id(p)]
	var cost := _say("Koszt %d pkt %s.","Costs %d %s.") % [spec.cost,L.t("many" if spec.resource == "mana" else "kondycji")]
	var tip := Classes.description(p) + " " + cost + " "
	if p.has("p") and Town.safe(p.p): return tip + _say("Schowaj mnie i wyjdź poza azyl.","Put me away and leave the refuge.")
	if p.get("skill_cooldown",0) > 0:
		return tip + _say("Jeszcze %d s do odnowienia.","Ready again in %d s.") % ceili(p.skill_cooldown / 20.0)
	if p.get(spec.resource,spec.cost) < spec.cost:
		return tip + _say("Brakuje ci %d pkt.","You're %d short.") % ceili(spec.cost - p[spec.resource])
	return tip + _say("Najpierw schowaj mnie %s. Odnowienie trwa %s s.","Put me away %s first. Cooldown is %s s.") % [_key("skull"),Skills.decimal(Skills.cooldown(p)/20.0)]

static func _talents(p: Dictionary, q: String) -> String:
	if _has(q,["cofn","zreset","reset","zwroc","zwrot","refund","respec"]):
		var reason := Talents.reset_blocked(p)
		return (reason + " " if not reason.is_empty() else "") + "[T] → " + L.t("Zwróć punkty") + "."
	for tree in Talents.trees(p):
		for key in tree.slots:
			var title := L.t(Talents.info(p,key).title)
			if " " + Words.normalize(title) + " " not in q: continue
			var node := Talents.node(p,key)
			var rank := mini(node.rank+1,Talents.MAX_RANK)
			return ("[T] %s (%d/%d). %s %s" % [title,rank,Talents.MAX_RANK,node.text,Talents.blocked(p,key)]).strip_edges()
	var available := Talents.available(p)
	var start := _say("[T] Masz %d pkt talentów do wydania. ","[T] You have %d unspent talent points. ") % available
	if available == 0:
		var progress := Journey.level_xp(p.get("xp",0))
		if progress.y == 0: return start + _say("Masz już najwyższy poziom.","You're already at the highest level.")
		return start + _say("Do kolejnego poziomu brakuje %d PD.","You need %d XP for the next level.") % (progress.y-progress.x)
	# Only suggest a rank the server would actually let this hero learn.
	for tree in Talents.trees(p):
		for key in tree.slots:
			if not Talents.blocked(p,key).is_empty(): continue
			var node := Talents.node(p,key)
			return start + _say("Mój typ to „%s” w gałęzi „%s”. %s","I'd pick %s in %s. %s") % [node.title,L.t(tree.title),node.text]
	return start.strip_edges()

static func _mana(p: Dictionary) -> String:
	if not p.has_all(["mana","max_mana"]): return ""
	var amount := Economy.mana_regen(p if p.has("ring") else {"ring":""})
	var meter := _say("Mana %d/%d. Wraca %d pkt co 3 s. ","Mana %d/%d. Regenerates %d every 3 s. ") % [p.mana,p.max_mana,amount]
	if p.mana < Economy.CAST_COST and Classes.id(p) in ["mage","necromancer"]:
		return meter + _say("Zamiast kuli puścisz Iskrę za %d kondycji. Trafienie zwróci 2 many.",
			"Fireball becomes a Spark for %d stamina. A hit restores 2 mana.") % Style.SPARK_COST
	return meter + _say("Ognisko i Ruta odnowią ci całą. Oszczędź trochę na drogę powrotną.",
		"The fire and Ruta both refill it. Save some for the way back.")

static func _progress(p: Dictionary) -> String:
	var xp: int = p.get("xp",0)
	var progress := Journey.level_xp(xp)
	if progress.y == 0:
		return Journey.progress(xp) + _say(". Wyżej już tylko na dzwonnicę.",". Only the bell tower goes higher.")
	return Journey.progress(xp) + _say(". Brakuje %d PD do awansu. Zrań wroga i trzymaj się blisko do końca walki. Ostatni cios nie musi być twój.",
		". You need %d XP to level up. Hit an enemy and stay nearby until it falls. The last blow needn't be yours.") % (progress.y-progress.x)

static func _stats(p: Dictionary) -> String:
	var info := Classes.title(p) + " · " + Journey.progress(p.get("xp",0)) + ". "
	if p.has_all(["strength","dexterity","spell_power"]):
		info += _say("Siła %d, zręczność %d, moc zaklęć %d. ","Strength %d, dexterity %d, spell power %d. ") % [p.strength,p.dexterity,p.spell_power]
	return info + _say("Twoją zdolność wzmacnia %s. Szczegóły [C].",
		"Your skill scales with %s. Details [C].") % L.t(Economy.NAMES[Classes.stat(p)]).to_lower()

static func _controls(q: String) -> String:
	if _has(q,["schowac","schowaj","wyciagn","wyjac","talk to you","put you away","put away","draw the skull","pogadac z toba"]):
		return _say("[Esc] kończy rozmowę, %s chowa mnie lub wyciąga. Kiedy trzymasz mnie w dłoni, %s albo LPM budzi mnie do rozmowy.",
			"[Esc] ends our chat. %s puts me away or brings me out. With me in hand, %s or LMB starts a chat.") % [_key("skull"),_key("interact")]
	if _has(q,["klawisz","sterow","jak grac","przycisk","kontrol","controls","hotkey","how to play","which key"]) or (
			_has(q,["otwor","otwar","open "]) and _has(q,["map","dziennik","plecak","journal","bag"])):
		return _say("[Esc] kończy rozmowę. %s ruch, %s sprint, %s interakcja, [I] plecak, [C] statystyki, [T] talenty, [M] mapa, [J] dziennik, %s szlak.",
			"[Esc] ends our chat. %s move, %s sprint, %s interact, [I] bag, [C] stats, [T] talents, [M] map, [J] journal, %s route.") % [
			_key("forward")+_key("left")+_key("backward")+_key("right"),_key("sprint"),_key("interact"),_key("route")]
	return ""

# Match at word boundaries. A trailing space requests an exact word, so
# "rat" won't turn a Polish request for help ("ratuj") into a rat sighting.
static func _has(q: String, stems: Array) -> bool:
	for stem in stems:
		if (" " + stem) in q: return true
	return false

static func _species(q: String) -> String:
	if _has(q,["straznik mlyna","straznika mlyna","straznikiem mlyna","mill guardian"]): return "Strażnik Młyna"
	if _has(q,["krolewskiego wartown","krolewski wartown","krolewskim wartown","royal sentry"]): return "Królewski wartownik"
	if _has(q,["krolewska straz","krolewskiej straz","krolewscy straz","krolewskich straz","straznikow krola","straz krola","royal guard","king s guard"]): return "Królewska straż"
	if _has(q,["sluga koron","sluge koron","slugi koron","slugi krol","slug krol","crown thrall"]): return "Sługa korony"
	if _has(q,["chorazy ","chorazego","standard bearer"]): return "Chorąży"
	if _has(q,["krol ","krola ","krolem ","wskrzesz","king ","resurrect"]): return "Martwy Król"
	if _has(q,["dzwonnik","dzwonik","bellkeeper"]): return "warden"
	if _has(q,["nadzorc","overseer"]): return "overseer"
	if _has(q,["szczur","rat ","rats "]): return "rat"
	if _has(q,["kosciak","szkiel","szkel","wartowni","skeleton","bone sentry"]): return "skeleton"
	if _has(q,["zomb","popielnik","ash walker"]): return "zombie"
	if _has(q,["lucznik","archer"]): return "orc_archer"
	if _has(q,["ork","orc ","orcs "]):
		return "orc_mage" if _has(q,["mag ","maga ","magiem ","mage "]) else "orc"
	return ""

static func answer(game: Node, question: String) -> String:
	var p := _hero(game)
	if p.is_empty(): return ""
	var q := " " + Words.normalize(question) + " "
	var kind := _species(q)
	var fighting := _has(q,["pokon","pokna","zabi","ubic","rozwal","walcz","walka","walki","pobic","przerwac","zatrzymac","interrupt ","stop ","beat ","kill ","defeat","fight","atakuj","attack"])
	var ask_hp := _has(q,["ile ma hp","ile hp ma","how much hp","ile ma zycia","ile zycia ma","how much health"])
	if not kind.is_empty() and (fighting or ask_hp or _has(q,["jak na ","sposob na ","jak z ","taktyk","tactic","how to"])):
		return _battle_advice(game,kind,ask_hp)
	if _has(q,["kiedy atakowac","kiedy uderzyc","when to attack","when should i strike"]):
		return battle_advice(game)
	if _has(q,["wrog","przeciwn","zagroz","niebezpiecz","co mnie bije","kto mnie bije","kto mnie goni","potwor","enemi","enemy","threat","danger","monster",
			"pokonac go","go pokon","go pokna","go zabi","zabic go","beat him","beat it","kill it","fight him","fight it","defeat it","defeat him"]):
		return battle_advice(game)
	if _has(q,["talent","talet","talnet","drzewko","build ","rozdac punkt","wydac punkt","skill point"]):
		return _talents(p,q)
	if _has(q,["ulecz","wylecz","leczen","leczy","lecz ","mikstur","miksutr","mikstru","potka","potki","ratuj","zgine","umier","malo zycia","ile mam zycia",
			"odnowic zy","odzyskac zy","zdrow","hp ","heal","recovery","potion","dying"]):
		return healing(game)
	var id := Classes.id(p)
	if _has(q,["umiejet","umiejt","umjet","zdolno","skill","specjaln","przywol","ability","summon","cooldown",Words.normalize(L.t(Skills.SKILLS[id].name))]):
		if _has(q,["zasieg","promien","obrazen","szczegol","ilu ","range","damage","detail"]) and p.has_all(["charm","head","ring","oath","spell_power"]):
			return Skills.tooltip(p).replace("\n"," ")
		return _skill(p)
	if _has(q,["mana ","mane ","manie ","mp "]) or (" many " in q and " how many " not in q): return _mana(p)
	if _has(q,["sprint","biega","biec ","kondyc","stamin","run ","running"]):
		var meter := "%d/%d. " % [p.stamina,p.max_stamina] if p.has_all(["stamina","max_stamina"]) else ""
		return meter + _say("Sprint %s zużywa kondycję. Wyłącz go i daj nogom odpocząć. Na PPM zostaw %d pkt.",
			"Sprint %s drains stamina. Stop sprinting to recover. Keep %d for RMB.") % [_key("sprint"),Style.defense_cost(Classes.id(p))]
	if _has(q,["poziom","awans","level ","doswiadcz","exp ","xp ","pd "]): return _progress(p)
	if _has(q,["statyst","staty ","statow","stats ","atrybut","klase ","klasa ","kim jestem","jak rozwij","co rozwij","co ulepsz","class ","attribute"]):
		return _stats(p)
	if _has(q,["przysieg","oath"]) and Journey.OATHS.has(p.get("oath","")):
		var oath: Array = Journey.OATHS[p.oath]
		return L.t(oath[0]) + ". " + L.t(oath[1])
	if _has(q,["obrazen","dmg","damage","ile bije"]) and p.has_all(["charm","head","ring","oath","spell_power"]):
		return _say("Podstawowe obrażenia broni %d, kuli ognia %d. Obrona %d. Pod [C] obejrzysz liczby z bliska.",
			"Base weapon damage %d, fireball %d. Defence %d. [C] shows the details.") % [Economy.main_damage(p),Economy.spell_damage(p),Economy.defense(p)]
	if _has(q,["kula ogn","kule ogn","kuli ogn","fireball","rzucac czar","czarowac"]):
		return _say("Poza azylem wybierz kulę ognia %s, wyceluj i kliknij LPM. Koszt %d many.",
			"Outside the refuge select fireball %s, aim and click LMB. Costs %d mana.") % [_key("fireball"),Economy.CAST_COST]
	if _has(q,["blok","bronic","obron","unik","parow","sparow","kontr","ppm ","defend","dodge","block","parry","counter","rmb "]):
		return "%s – %s (%s). %s" % [_say("PPM","RMB"),Style.defense_name(id),L.t("%d kondycji") % Style.defense_cost(id),Style.defense_tip(id)]
	if _has(q,["mocny","silny cios","ciezki","ladow","naladow","heavy","power attack","charged"]):
		return _say("Przytrzymaj LPM do wypełnienia łuku i puść. %s — %s","Hold LMB until the arc fills, then release. %s — %s") % [Style.power_name(id),Style.power_tip(id)]
	if fighting or _has(q,["atak","cios","lpm ","bic ","uderz","bija","combat","lmb ","strike "]):
		return _say("Zamknij rozmowę [Esc] i dobądź broni %s. Poza azylem LPM zadaje cios. Tuż przed trafieniem użyj PPM (%s). Mnie do parowania nie używaj.",
			"Close chat [Esc] and draw your weapon %s. Outside the refuge use LMB to attack and RMB (%s) just before impact. I make a poor shield.") % [_key("weapon"),Style.defense_name(id)]
	return _controls(q)

static func facts(game: Node, question: String) -> String:
	var p := _hero(game)
	if p.is_empty(): return ""
	var q := " " + Words.normalize(question) + " "
	if not _has(q,["walk","walcz","atak","przetrw","bron ","siln","slab","potwor","wrog","przeciwn","poradzic","pokon","umiejet","skill","fight","surviv","attack","weapon","combat","foe ","enemy"]): return ""
	var id := Classes.id(p)
	var extra := _say("Mocny cios – %s. Obrona PPM – %s (%d kondycji).","Heavy attack – %s. RMB defence – %s (%d stamina).") % [Style.power_name(id),Style.defense_name(id),Style.defense_cost(id)]
	var nearby := nearest(game)
	if not nearby.is_empty(): extra += " " + enemy_name(nearby.kind) + ". " + _tactic(nearby.kind,nearby)
	return extra
