extends RefCounted

const Lore := preload("res://skull_lore.gd")
const Story := preload("res://corruption_script.gd")
const Field := preload("res://skull_field.gd")
const Trade := preload("res://skull_trade.gd")
const L := preload("res://language.gd")
const Journey := preload("res://journey.gd")
const Classes := preload("res://hero_classes.gd")
const Bindings := preload("res://bindings.gd")
const REGIONS := {
	"Osada pod Dzwonnicą":"w Osadzie pod Dzwonnicą",
	"Trakt pielgrzymów":"na Trakcie pielgrzymów",
	"Spalony Młyn":"przy Spalonym Młynie",
	"Rozbity wóz":"na drodze woźnicy",
	"Rozstaje przy wyrobisku":"na rozstajach przy wyrobisku",
	"Stary sad":"w starym sadzie",
	"Cmentarz przy rozstajach":"na Cmentarzu przy rozstajach",
	"Wypalona wieś":"w Wypalonej wsi",
	"Kaplica Popiołu":"przy Kaplicy Popiołu",
	Journey.Cave.TITLE:"w Wyrobisku Głuchych Żył"
}
const LANDMARKS := {
	"Dzwonnica": "dzwonnica",
	"Sad": "stary sad",
	"Mlyn": "Spalony Młyn",
	"ObozOrkow": "obóz orków",
	"Jaskinia/Wejscie": "wejście do wyrobiska",
}

# The model handles personal conversation. The dialogue system already
# answers factual questions from the world, inventory and quest journal.
static func for_chat(game: Node) -> String:
	var p: Dictionary = game.panel.wearer
	var en := L.english()
	var location := L.t(Journey.region(p.p))
	if p.get("practice_skull",false): location = "training arena" if en else "arena treningowa"
	elif p.p.distance_to(game.hearth_site) < 4: location = "by the village fire" if en else "przy ognisku w osadzie"
	var lines := PackedStringArray([("Your surroundings: " if en else "Otoczenie: ") + location + "."])
	if p.hp * 3 <= p.max_hp or not Field.threat(game).is_empty():
		lines.append("Your friend is in danger. Be serious." if en else "Przyjaciel jest w niebezpieczeństwie. Mów poważnie.")
	var guidance: String = game.skull_memory.guidance()
	if not guidance.is_empty(): lines.append(guidance)
	return "\n".join(lines)

# Read only the local hero's current HUD snapshot. Never serialize the player
# dictionary, identity, other players' names or chat into the model prompt.
static func describe(game: Node, question := "") -> String:
	if not is_instance_valid(game) or not is_instance_valid(game.panel): return ""
	var p: Dictionary = game.panel.wearer
	if not p.has("p"): return ""
	var pos: Vector2 = p.p
	var lines: Array[String] = ["Gra: Popielny Trakt.",_location(game,pos)]
	if p.has("trakt_step"):
		lines.append(preload("res://skull_places.gd").here(game))
	elif p.has_all(["quests","expedition","chapel","waystones"]):
		var action: String = game.world_action(p)
		if not action.is_empty(): lines.append("Tu [%s] %s. Aby to zrobić, najpierw zamknij rozmowę (Esc) i schowaj czaszkę [%s]." % [Bindings.keycap("interact"),action,Bindings.keycap("skull")])
	var danger := _danger(game,pos)
	if not danger.is_empty(): lines.append(danger)
	if p.has_all(["xp","hp","max_hp","mana","max_mana","potions","gold"]):
		lines.append("%s, poz. %d. Życie %d/%d, mana %d/%d, mikstury %d, złoto %d." % [
			Classes.title(p),Journey.level(p.xp),p.hp,p.max_hp,p.mana,p.max_mana,p.potions,p.gold])
	if p.has("trakt_step"): lines.append(Lore.facts(p,L.english()))
	if not question.is_empty():
		for detail in [Field.facts(game,question),Trade.facts(game,question)]:
			if not detail.is_empty(): lines.append(detail)
	var quest := _objective(game.panel)
	if not quest.is_empty(): lines.append(quest)
	if p.has("trakt_step"):
		lines.append(Classes.description(p))
		return "\n".join(lines)
	lines.append("J dziennik, M mapa, I plecak, C statystyki, T talenty, %s szlak do celu, %s schowaj czaszkę, %s interakcja, %s mikstura, %s broń, %s kula ognia. %s" % [
		Bindings.keycap("route"),Bindings.keycap("skull"),Bindings.keycap("interact"),Bindings.keycap("potion"),Bindings.keycap("weapon"),
		Bindings.keycap("fireball"),Classes.description(p)])
	return "\n".join(lines)

static func _location(game: Node, pos: Vector2) -> String:
	if preload("res://mill_layout.gd").inside(pos): return "Piwnica Spalonego Młyna. Wyjście po schodach."
	var region := Journey.region(pos)
	var place := "Położenie gracza: Jesteś %s." % REGIONS.get(region,region)
	var world: Node = game.town.get_parent()
	for path in LANDMARKS:
		var site := world.get_node_or_null(path) as Node3D
		if not site: continue
		var point := site.global_position
		var distance := pos.distance_to(Vector2(point.x,point.z))
		if distance <= 13.0:
			place += " W pobliżu: %s (ok. %d m)." % [LANDMARKS[path],roundi(distance)]
	if pos.distance_to(game.bell_site) <= 5.0: place += " Gracz stoi przy linie dzwonu."
	if pos.distance_to(game.hearth_site) <= 5.0: place += " Obok jest ognisko."
	return place

static func _danger(game: Node, pos: Vector2) -> String:
	var nearest := ""
	var distance := 10.0
	var count := 0
	for foe: Node3D in game.enemy_nodes.values():
		if not is_instance_valid(foe) or not foe.is_visible_in_tree() or foe.get_meta("dead",false): continue
		var point := foe.global_position
		var d := pos.distance_to(Vector2(point.x,point.z))
		if d > 10.0: continue
		count += 1
		if d > distance: continue
		distance = d
		nearest = Field.enemy_name(Field.kind_of(foe))
	if count == 0: return ""
	return "Wrogowie do 10 m: %d. Najbliżej: %s (ok. %d m)." % [count,nearest,roundi(distance)]

static func _objective(panel: Node) -> String:
	var p: Dictionary = panel.wearer
	if p.has("trakt_step"):
		if p.get("practice_skull",false): return ""
		if p.trakt_step < 80:
			return "%s. %s. %s" % [Story.title(p.trakt_step),Story.objective_with_count(p),Story.hint(p.trakt_step,p.get("count",0))]
	var id: String = panel.tracked_npc
	if id.is_empty(): id = panel.first_active()
	if id.is_empty(): id = panel.next_offer()
	if id.is_empty(): return ""
	var entry: Dictionary = panel.quest_entry(id)
	if entry.is_empty() or entry.index >= entry.steps.size(): return ""
	var state: String = {"offered":"do przyjęcia","active":"w toku","ready":"do oddania"}.get(entry.status,"")
	if state.is_empty(): return ""
	return "Zadanie „%s” (%s). Zleca %s (%s). Teraz: %s %s" % [
		entry.title,state,entry.giver,entry.location,entry.steps[entry.index],entry.hint]
