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
		best = {"kind":kind,"distance":roundi(sqrt(d)),"stage":stage,
			"tier":foe.get_meta("tier",0),"species":foe.get_meta("species","")}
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
	if health_only: return info + "."
	return info + ". " + _tactic(nearby.kind,nearby)

static func healing(game: Node) -> String:
	var p := _hero(game)
	if not p.has_all(["hp","max_hp","potions"]): return ""
	var health := "%d/%d HP. " % [p.hp,p.max_hp]
	if p.hp >= p.max_hp:
		if p.potions == 0:
			return health + _say("Wszystko na miejscu, choć mikstur brak. Gdy oberwiesz, odpocznij przy ogniu albo poproś Rutę o leczenie.",
				"All parts accounted for. No potions, though. When hurt, rest at the fire or ask Ruta for healing.")
		return health + _say("Wszystko na miejscu. Gdy oberwiesz, zamknij rozmowę i wciśnij %s.",
			"All parts accounted for. If you get hurt, close our chat and press %s.") % _key("potion")
	if p.potions > 0:
		var gain := mini(p.max_hp-p.hp,Economy.potion_heal(p.merged({"oath":""})))
		var urgency := _say("Nie czekaj. ","Don’t wait. ") if p.hp * 3 <= p.max_hp else ""
		return health + urgency + _say("Zamknij rozmowę [Esc] i wypij miksturę %s. Odzyskasz %d HP.",
			"Close chat [Esc] and drink a potion %s. You’ll get %d HP back.") % [_key("potion"),gain]
	return health + _say("Nie masz mikstur. Zamknij rozmowę [Esc], schowaj mnie %s i odpocznij przy ognisku %s albo poproś Rutę o leczenie.",
		"No potions. Close chat [Esc], put me away %s and rest at the fire %s or ask Ruta for healing.") % [_key("skull"),_key("interact")]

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
			if _has(q,["jaka mam","jaki mam","mam juz","moj talent","ktora rang","na jakim poziomie","my rank","have i","current rank"]):
				var current := Talents.describe(p,key,node.rank)
				return ("%s (%d/%d). %s" % [title,node.rank,Talents.MAX_RANK,current]).strip_edges()
			var label := _say("Następna ranga","Next rank") if node.rank < Talents.MAX_RANK else _say("Pełna ranga","Max rank")
			return ("%s. %s (%d/%d). %s %s" % [title,label,rank,Talents.MAX_RANK,node.text,Talents.blocked(p,key)]).strip_edges()
	var available := Talents.available(p)
	if _has(q,["jakie mam","jakie sa moje","jaki mam","jakie wybral","jakie posiadam","mam talenty","jakie talenty mam","ktore mam","moje talenty","my talents","talents do i have","learned talents"]):
		var learned := PackedStringArray()
		for tree in Talents.trees(p):
			for key in tree.slots:
				var rank := Talents.rank(p,key)
				if rank: learned.append("%s (%d/%d)" % [L.t(Talents.info(p,key).title),rank,Talents.MAX_RANK])
		if learned.is_empty():
			return _say("Jeszcze nie masz żadnego talentu. Do wydania masz %d pkt.","No talents learned yet. You have %d points to spend.") % available
		var extra := learned.size() - 3
		var more := _say(" i jeszcze %d"," and %d more") % extra if extra > 0 else ""
		return _say("Masz %s%s. Całe drzewko znajdziesz pod [T].","You have %s%s. See the full tree with [T].") % [", ".join(learned.slice(0,3)),more]
	if _has(q,["ile ","how many","punktow mam","punktow mi"]) and _has(q,["punkt","pkt ","point"]):
		return _say("Do wydania zostało ci %d z %d pkt. Otwórz drzewko talentów [T].","You have %d of %d points left to spend in the talent tree [T].") % [available,Talents.budget(p)]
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
	var meter := _say("Masz %d/%d many. Odzyskujesz %d pkt co 3 s. ","You have %d/%d mana. You recover %d every 3 s. ") % [p.mana,p.max_mana,amount]
	if p.mana < Economy.CAST_COST and Classes.id(p) in ["mage","necromancer"]:
		return meter + _say("Zamiast kuli puścisz Iskrę za %d kondycji. Trafienie zwróci 2 many.",
			"Fireball becomes a Spark for %d stamina. A hit restores 2 mana.") % Style.SPARK_COST
	if p.mana >= p.max_mana: return meter.strip_edges()
	return meter + _say("Przy ognisku albo u Ruty uzupełnisz cały zapas.",
		"The fire and Ruta both refill it.")

static func _progress(p: Dictionary) -> String:
	var xp: int = p.get("xp",0)
	var progress := Journey.level_xp(xp)
	if progress.y == 0:
		return Journey.progress(xp) + _say(". Wyżej już tylko na dzwonnicę.",". Only the bell tower goes higher.")
	return _say("Poziom %d. Masz %d z %d PD na tym poziomie. Do awansu brakuje %d PD.",
		"Level %d. You have %d of %d XP this level. You need %d XP to level up.") % [
		Journey.level(xp),progress.x,progress.y,progress.y-progress.x]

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

# Answers which are safe before the merchant and story matchers. A shop item,
# an NPC or an enemy in the question must never inherit the hero's numbers.
static func status(game: Node, question: String) -> String:
	var p := _hero(game)
	if p.is_empty(): return ""
	return _status(p," " + Words.normalize(question) + " ")

static func _status(p: Dictionary, q: String) -> String:
	if _has(q,["kup","sprzed","ile za ","sklep","plecak","schow","na sobie","trade ","buy ","sell ","shop ","bag ","vault ",
			"wrog","przeciwn","potwor","enemy","monster","dobromir","ruta ","ruty ","warta ","warty ","kostka ","twoj","ty masz","masz ","your ","do you ","nagrod","zadani","quest ","reward "]): return ""
	if not _species(q).is_empty(): return ""
	var own := _has(q,["mam ","moj ","moja ","moje ","mojej ","moich ","mojego ","zostalo mi","zostalo nam","zostaly mi",
		"mi zostal","my ","i have","i got","i do ","am i ","do i ","brakuje mi","mi brak","mi brakuje"])
	var training := _has(q,["trenuj","trening","trenow","wytren","zwieksz","podnie","podbi","ulepsz","rozwij","rozwin",
		"dodac","w co isc","w co dawac","w co inwest","co pakowac","improve ","increase ","training ","upgrade "])
	if _has(q,["cena ","koszt","price ","cost "]) and not training: return ""
	if _has(q,["umiejet","umiejt","umjet","zdolno","skill ","skills ","talent","talet","talnet","drzewko","czar ","fireball","kula ","kuli ","kule ","uderzen","mocny cios"]): return ""
	if _has(q,["ma ","stats does ","daje helm","daje zbroj","ile daje","daje miecz","daje luk","moj helm","moj miecz","moja zbroja","moj luk","mojej broni","my weapon","my helmet","my bow","my sword"]): return ""
	if _has(q,["jaka gram klasa","jaka klasa gram","jaka jestem klasa","ktora klasa gram","kim gram","kim jestem","czym gram","moja profesja","my class","what class am i"]) or (own and _has(q,["klas","profesj","class ","profession "])):
		return _say("Twoja klasa to %s. %s","Your class is %s. %s") % [Classes.title(p),Classes.description(p)]
	if _has(q,["statystyk","staty ","statow","stats ","atrybut"]) and (own or _has(q,["pokaz stat","podaj stat","wyswietl stat","show stats"])):
		return _stats(p)
	if _has(q,["poziom","poizom","awans","level ","lvl ","lv ","lewel","levelu","doswiadcz","expa ","exp ","ekspa ","xp ","pd "]) and p.has("xp"):
		if own or _has(q,["do lvl","do level","do poziom","do awans","do nastep","do kolej","ile jeszcze pd","kiedy awans","ktory poziom","ktory lvl","next level","level up"]):
			if _has(q,["lacznie","razem","total "]): return L.t("Łącznie %d PD") % p.xp
			return _progress(p)
	var stat := _attribute(q)
	var hit := _has(q,["dmg","damage","obrazen","obraze ","obrazn","ile bije ","ile wale ","ile uderzam ","mocniej bic","mocniej uderza","wiekszy atak","jak mocno bije ","how hard do i hit"])
	if training and hit and stat.is_empty() and p.has("melee_weapon"):
		stat = Economy.WeaponData.scaling(p.melee_weapon)
	if training and stat.is_empty() and _has(q,["co rozwij","w co isc","w co dawac","w co inwest","co pakowac","co trenow","co ulepszac","what should i train"]):
		stat = Classes.stat(p)
	var definition := _has(q,["co daje","za co odpowiada","do czego sluzy","po co mi","what does"])
	if not stat.is_empty() and p.has(stat) and (training or own or definition):
		if training or definition or stat in ["strength","spell_power","dexterity"]:
			return _attribute_reply(p,stat,training)
	var potion := _has(q,["mikstur","miksutr","mikstru","potka ","potke ","potek ","potki ","potkow ","poty ","potion"])
	if potion and p.has("potions") and _has(q,["ile leczy","ile uleczy","ile hp daje","ile odnawia","ile przywraca","how much does","how much hp"]):
		return _say("Jedna mikstura przywraca do %d HP. Powyżej pełnego zdrowia nie skoczymy.",
			"A potion restores up to %d HP. It won’t take you over full health.") % Economy.potion_heal(p.merged({"oath":""}))
	if not own and not _has(q,["ile hp ","ile many ","ile staminy ","ile kondycji ","ile zycia ","ile potek ","ile mikstur ",
			"ile bije ","ile wale ","zadaje ","jak mocno bije ","how hard do i hit"]): return ""
	if hit and p.has_all(["charm","head","ring","oath","spell_power"]): return _damage(p)
	if _has(q,["obrony","obrona ","pancerza","pancerz ","armoru ","defa ","defense ","defence ","armor ","armour "]) and _has(q,["ile ","moja obrona","moj pancerz","what ","how much ","my defen"]):
		return _say("Masz %d pkt obrony. Sam pancerz nie zatrzyma całego ciosu.","You have %d defence. Armour alone won’t stop every last point of damage.") % Economy.defense(p)
	if not _has(q,["ile ","how much ","how many ","zostal","mi brak","my hp","my mana","my health"]): return ""
	return _meters(p,q,potion)

static func _potion_count(count: int) -> String:
	if count == 0: return _say("Nie masz już mikstur.","You’re out of potions.")
	if count == 1: return _say("Została ci jedna mikstura.","You have one potion left.")
	if count % 10 in [2,3,4] and count % 100 not in [12,13,14]:
		return _say("Masz jeszcze %d mikstury.","You have %d potions left.") % count
	return _say("Masz jeszcze %d mikstur.","You have %d potions left.") % count

static func _meters(p: Dictionary, q: String, potion: bool) -> String:
	var meters := PackedStringArray()
	if p.has_all(["hp","max_hp"]) and _has(q,["hp ","zycia ","zdrowia ","health ","life "]): meters.append("%d/%d HP" % [p.hp,p.max_hp])
	var mana := p.has_all(["mana","max_mana"]) and (_has(q,["mana ","mp "]) or (" many " in q and " how many " not in q))
	if mana: meters.append(_say("%d/%d many","%d/%d mana") % [p.mana,p.max_mana])
	if p.has_all(["stamina","max_stamina"]) and _has(q,["stamin","kondyc"]):
		meters.append(_say("%d/%d kondycji","%d/%d stamina") % [p.stamina,p.max_stamina])
	var supply := _potion_count(p.potions) if potion and p.has("potions") else ""
	if meters.is_empty(): return supply
	if meters.size() == 1 and mana and supply.is_empty(): return _mana(p)
	var last := meters[meters.size()-1]
	meters.resize(meters.size()-1)
	var values := last if meters.is_empty() else ", ".join(meters) + _say(" i "," and ") + last
	return (_say("Masz %s. ","You have %s. ") % values + supply).strip_edges()

static func _attribute(q: String) -> String:
	if _has(q,["sily ","sila ","sile ","silu ","silke ","strength ","str "]): return "strength"
	if _has(q,["zreczn","zrecz ","zrczn","dex ","dexterity "]): return "dexterity"
	if _has(q,["moc zaklec","mocy zaklec","moc magi","mocy magi","spell power","spellpower"]): return "spell_power"
	if _has(q,["hp ","zdrowi","zyci","health ","life "]): return "max_hp"
	if _has(q,["mana ","mane ","mp "]) or (" many " in q and " how many " not in q): return "max_mana"
	if _has(q,["stamin","kondyc"]): return "max_stamina"
	return ""

static func _attribute_reply(p: Dictionary, stat: String, training: bool) -> String:
	var name := L.t(Economy.NAMES[stat])
	if training and p.has("training_ranks"):
		var price := Economy.training_price(p,stat)
		var total := int(p[stat])+Economy.training_gain(stat)
		var offer := _say("W statystykach [C] wybierz „%s”. Za %d złota podniesiesz tę cechę z %d do %d.",
			"In stats [C], choose %s. For %d gold, you can raise it from %d to %d.") % [name,price,p[stat],total]
		if p.has("gold") and price > p.gold:
			offer += _say(" Brakuje ci %d złota."," You need %d more gold.") % (price-p.gold)
		return offer
	if stat == "max_mana" and p.has("mana"): return _mana(p)
	return "%s %d. %s" % [name,p[stat],L.t(Economy.DETAILS[stat])]

static func _damage(p: Dictionary) -> String:
	return _say("Podstawowe obrażenia broni to %d, a kuli ognia %d. Obrona wynosi %d.",
		"Base weapon damage is %d and fireball damage is %d. Defence is %d.") % [Economy.main_damage(p),Economy.spell_damage(p),Economy.defense(p)]

# The server applies armour before a possible parry, dodge or ward.
# Use the tier and story role on a visible target, never the player's damage.
static func _incoming(game: Node, kind: String) -> String:
	var p := _hero(game)
	if not _known(p,kind): return _battle_advice(game,kind)
	var target := nearest(game,kind)
	if target.is_empty() or not Enemy.DAMAGE.has(target.species):
		return _say("Nie widzę go w pobliżu, więc nie ocenię siły ciosu. Zapytaj, gdy podejdzie bliżej.",
			"I can’t see him nearby, so I can’t judge the blow. Ask again once we get closer.")
	var raw := int(Enemy.DAMAGE[target.species]) + ceili(target.tier*0.5)
	if target.stage == 22: raw = 2
	if target.stage == 21: raw = 1
	return _say("%s zadaje %d pkt obrażeń. Po uwzględnieniu twojej obrony zostaje %d, jeśli ciosu nie unikniesz ani nie zablokujesz.",
		"%s deals %d damage. After your defence that leaves %d if you don’t dodge or block.") % [
		enemy_name(target.kind),raw,maxi(1,raw-Economy.defense(p))]

static func answer(game: Node, question: String) -> String:
	var p := _hero(game)
	if p.is_empty(): return ""
	var q := " " + Words.normalize(question) + " "
	var direct := _status(p,q)
	if not direct.is_empty(): return direct
	var kind := _species(q)
	var fighting := _has(q,["pokon","pokna","pokoanc","zabic ","zabije ","ubit","ubic ","rozwal","walcz","walka ","walki ","pobic ","przerwac atak","przerwac wskrzesz","interrupt ","beat ","kill ","defeat","fight","atakuj","attack"])
	var health := _has(q,["hp ","zycia ","zdrowia ","health "])
	var ask_hp := health and _has(q,["ile ","how much ","how many ","zostalo "])
	var enemy := not kind.is_empty() or _has(q,["wrog","przeciwn","potwor","enemy","monster","mu zostalo","zostalo mu","on ma ","ma on ","on bije ","does he "])
	if enemy and _has(q,["ile bije ","ile wali ","jak mocno bije","obrazen","dmg","damage","how hard","ile hp zabier","ile zycia zabier"]):
		if _has(q,["ja zadaje","mu zadam","i deal","i hit","i do to "]): return ""
		return _incoming(game,kind)
	if enemy and ask_hp: return _battle_advice(game,kind,true)
	# "Ile życia ma smok?" must not turn into healing advice for the player.
	if _has(q,["ma ","masz ","twoje ","twoja ","twoj ","your ","do you ","does ","stats of ","staty ma "]) and _has(q,[
			"statyst","staty ","stats ","klas","level ","poziom","obrazen","dmg","damage","mana ","many ","hp ",
			"zdrowi","zycia ","potek ","potion","health ","talent"]): return ""
	if not kind.is_empty() and (fighting or _has(q,["jak na ","sposob na ","jak z ","taktyk","tactic","how to","jak poradzic","co robic z "])):
		return _battle_advice(game,kind)
	if _has(q,["kiedy atakowac","kiedy uderzyc","when to attack","when should i strike"]):
		return battle_advice(game)
	if _has(q,["co mnie bije","kto mnie bije","kto mnie goni","who is hitting me","what is attacking me"]):
		var tip := battle_advice(game)
		if nearest(game).is_empty(): return tip
		return _say("Najbliżej jest ","Closest to us is ") + tip
	if _has(q,["wrog","przeciwn","zagroz","niebezpiecz","potwor","enemi","enemy","threat","danger","monster",
			"pokonac go","go pokon","go pokna","go zabic","zabic go","beat him","beat it","kill it","fight him","fight it","defeat it","defeat him"]):
		return battle_advice(game)
	if _has(q,["talent","talet","talnet","drzewko","build ","rozdac punkt","wydac punkt","skill point"]):
		return _talents(p,q)
	if _has(q,["co daje ","jak dziala ","co robi ","what does ","how does "]):
		for tree in Talents.trees(p):
			for key in tree.slots:
				var name := Words.normalize(L.t(Talents.info(p,key).title))
				if q.ends_with(" " + name + " "): return _talents(p,q)
	if _has(q,["ulecz","wylecz","leczen","leczy","lecz ","mikstur","miksutr","mikstru","potka ","potki ","potke ","potek ","ratuj","zgine ","umieram","malo zycia","ile mam zycia",
			"odnowic zy","odzyskac zy","zdrowia ","zdrowie ","hp ","heal","recovery","potion","dying"]):
		var tip := healing(game)
		if _has(q,["ulecz mnie","wylecz mnie","mozesz mnie ulecz","mozesz mnie wylecz","heal me "]):
			return _say("Sam cię nie uleczę. ","I can’t heal you myself. ") + tip
		return tip
	var id := Classes.id(p)
	if _has(q,["umiejet","umiejt","umjet","zdolno","skill","specjaln","przywol","ability","summon","cooldown",Words.normalize(L.t(Skills.SKILLS[id].name))]):
		if _has(q,["zasieg","promien","obrazen","szczegol","ilu ","range","damage","detail"]) and p.has_all(["charm","head","ring","oath","spell_power"]):
			return Skills.tooltip(p).replace("\n"," ")
		return _skill(p)
	if _has(q,["kula ogn","kule ogn","kuli ogn","fireball","fajerbol","firebal","rzucac czar","czarowac"]):
		if _has(q,["dmg","obrazen","ile bije","damage"]) and p.has_all(["charm","head","ring","oath","spell_power"]):
			return _say("Kula ognia zadaje bazowo %d pkt obrażeń. Każdy punkt mocy zaklęć dodaje jeden.",
				"Fireball deals %d base damage. Each point of spell power adds one.") % Economy.spell_damage(p)
		if p.get("mana",Economy.CAST_COST) < Economy.CAST_COST:
			return _say("Kula ognia kosztuje %d many. ","Fireball costs %d mana. ") % Economy.CAST_COST + _mana(p)
		return _say("Poza azylem wybierz kulę ognia %s, wyceluj i kliknij LPM. Koszt %d many.",
			"Outside the refuge select fireball %s, aim and click LMB. Costs %d mana.") % [_key("fireball"),Economy.CAST_COST]
	if _has(q,["mana ","mane ","manie ","mp "]) or (" many " in q and " how many " not in q): return _mana(p)
	if _has(q,["sprint","biega","biec ","kondyc","stamin","run ","running"]):
		var meter := "%d/%d. " % [p.stamina,p.max_stamina] if p.has_all(["stamina","max_stamina"]) else ""
		return meter + _say("Sprint %s zużywa kondycję. Wyłącz go i daj nogom odpocząć. Na PPM zostaw %d pkt.",
			"Sprint %s drains stamina. Stop sprinting to recover. Keep %d for RMB.") % [_key("sprint"),Style.defense_cost(Classes.id(p))]
	if _has(q,["poziom","poizom","awans","level ","lvl ","lv ","lewel","doswiadcz","exp ","expa ","xp ","pd "]) and p.has("xp"):
		if _has(q,["jak zdob","jak wbi","jak awans","jak exp","how to earn","how do i gain","how to level"]):
			return _say("Zrań wroga i trzymaj się blisko do końca walki. Ostatni cios nie musi być twój.",
				"Hit an enemy and stay nearby until it falls. The last blow needn’t be yours.")
		return _progress(p)
	if _has(q,["statyst","staty ","statow","stats ","atrybut","klase ","klasa ","kim jestem","jak rozwij","co rozwij","co ulepsz","class ","attribute"]):
		return _stats(p)
	if _has(q,["przysieg","oath"]) and Journey.OATHS.has(p.get("oath","")):
		var oath: Array = Journey.OATHS[p.oath]
		return L.t(oath[0]) + ". " + L.t(oath[1])
	if _has(q,["obrazen","dmg","damage","ile bije"]) and p.has_all(["charm","head","ring","oath","spell_power"]):
		return _damage(p)
	if _has(q,["blokow","blok ","bronic","obroni","unik","parow","sparow","kontra","kontrow","ppm ","defend","dodge","block","parry","counter","rmb "]):
		return "%s – %s (%s). %s" % [_say("PPM","RMB"),Style.defense_name(id),L.t("%d kondycji") % Style.defense_cost(id),Style.defense_tip(id)]
	if _has(q,["mocny cios","mocny atak","mocny strzal","silny cios","ciezki atak","naladowac atak","heavy attack","heavy blow","power attack","charged attack"]):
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
