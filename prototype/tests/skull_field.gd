extends SceneTree

const Field := preload("res://skull_field.gd")
const L := preload("res://language.gd")
const Bindings := preload("res://bindings.gd")
const Classes := preload("res://hero_classes.gd")
const Combat := preload("res://combat_style.gd")
const Talents := preload("res://talents.gd")
const Skills := preload("res://class_skills.gd")
const Plate := preload("res://health_plate.gd")

class Game extends Node:
	var panel := {"wearer":{}}
	var enemy_nodes := {}

class Effect extends RefCounted:
	var casting := false
	var windup := false

var game := Game.new()
var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func ask(question: String, expected: Array):
	var answer := Field.answer(game,question)
	for word in expected:
		check(word in answer, "%s → %s (missing %s)" % [question,answer,word])

func foe(kind: String, distance: float) -> Node3D:
	var enemy := Node3D.new()
	game.add_child(enemy)
	game.enemy_nodes[game.enemy_nodes.size()] = enemy
	enemy.position = Vector3(12+distance,0,-12)
	enemy.set_meta("species",kind)
	return enemy

func _initialize():
	run.call_deferred()

func run():
	root.add_child(game)
	L.apply("pl")
	Bindings.active = Bindings.DEFAULTS.duplicate()
	Bindings.active.potion = KEY_P
	Bindings.active.skill = KEY_F
	Bindings.active.skull = KEY_9
	Bindings.active.interact = KEY_R
	check(Field.answer(game,"jak walczyć?").is_empty(),"No HUD snapshot")
	var p := {"p":Vector2(12,-12),"hp":3,"max_hp":11,"potions":2,"oath":"spring","name":"SECRET",
		"character_id":"SECRET","ring":"well_ring","mana":4,"max_mana":7,"class_id":"knight","xp":0,
		"stamina":17.5,"max_stamina":20,"strength":3,"spell_power":4,"dexterity":5,"talents":[],
		"melee_weapon":"","offhand":"","charm":"","head":"","armor":"","gloves":""}
	game.panel.wearer = p
	var before := p.duplicate(true)
	for text in ["co u ciebie?","kim jesteś?","pomóż z zadaniem","wyjaśnij fabułę","co ma w sklepie?","czy jesteś zły?",
			"co słychać u Ruty?","kim była ta czaszka?","jak otworzyć bramę?","how many villagers live here?"]:
		check(Field.answer(game,text).is_empty() and Field.facts(game,text).is_empty(),"Unrelated question: "+text)
	for text in ["Ile HP ma smok?","Ile życia ma Dobromir?","Ile masz HP?","Jakie staty ma żelazny hełm?",
			"ile kosztuje mikstura","Co mam na sobie?","Co mam w plecaku?","Gdzie jest mój hełm?",
			"Ile HP ma wartownik?","Jak szybko zabierzesz mnie do młyna?", "Ile kosztuje skill?", "Jaką masz klasę?"]:
		check(Field.status(game,text).is_empty(),"Foreign subject in early personal response: "+text)
	for text in ["Ile HP ma smok?","Ile życia ma Dobromir?","Ile masz HP?","Jakie staty ma żelazny hełm?",
			"Kto zabiera mąkę?","Jak zginęła Ruta?", "Jaką masz klasę?", "Czy to jest ciężkie?", "Czy jestem mocny?"]:
		check(Field.answer(game,text).is_empty(),"Used hero's stats for someone else: "+text)
	ask("ile mam hp many i staminy",["3/11 HP","4/7 many","17/20 kondycji"])
	ask("Ile mam potek?",["2"])
	ask("Ile leczy mikstura?",["5 HP"])
	ask("Ile mam siły?",["Siła 3","broni białej"])
	ask("co daje zrecznosc",["Zręczność 5","łuków"])
	ask("Ile mam mocy zaklęć?",["Moc zaklęć 4"])
	ask("jaka gram klasa",["Rycerz","Święta tarcza","[F]"])
	ask("ile mam pancerza",["0 pkt obrony"])
	ask("ile bije",["broni","kuli ognia"])
	ask("ile many kosztuje kula ognia",["[2]","2 many"])
	ask("ile bije fireball",["4 pkt obrażeń"])
	ask("ile expa do lvl",["8 PD"])
	ask("ktory mam poizom",["Poziom 1"])
	ask("Kostek, jak się wyleczyć?",["3/11 HP","[P]","5 HP"])
	ask("Ile mam many?",["4/7","2 pkt co 3 s"])
	ask("Jakie mam staty?",["Rycerz","Siła 3","zręczność 5","moc zaklęć 4","[C]"])
	ask("Ile zadaję obrażeń?",["broni","kuli ognia","Obrona"])
	ask("Jak szybciej biegać?",["17/20","kondycję"])
	ask("Jak cię schować?",["[Esc]","[9]","[R]"])
	ask("Jak otworzyć mapę?",["[M]"])
	ask("Jak mam walczyć?",["[1]","Parada"])
	ask("Kiedy następny poziom?",["Poziom 1","8 PD"])
	ask("Który talnet?",["[T]","8 PD"])
	check(before == p,"Reading field advice must leave the character unchanged")
	p.gold = 9
	p.training_ranks = {"strength":3}
	ask("jak zwiększyć obrażenia?",["Siła","32 złota","z 3 do 4","23 złota"])
	p.melee_weapon = "hunting_bow"
	ask("jak podbić dmg",["Zręczność","10 złota","z 5 do 6"])
	ask("jak ulepszyć zdrowie",["Zdrowie","10 złota","z 11 do 13"])
	check(p.gold == 9 and p.max_hp == 11,"Advice never spends gold or trains")
	p.melee_weapon = ""
	p.xp = 10
	ask("ile mam xp",["Poziom 2","2 z 16 PD","14 PD"])
	ask("ile mam pd łącznie",["10 PD"])
	p.hp = 10
	ask("mało hp",["1 HP"])
	p.potions = 0
	ask("Ratuj!",["[9]","[R]","Rutę"])
	p.hp = p.max_hp
	ask("ulecz mnie",["nie uleczę","11/11","Wszystko na miejscu"])
	p.xp = 8
	for id in Classes.IDS:
		p.class_id = id
		ask("jak użyć umiejętności?",["[F]",Skills.SKILLS[id].name,"[9]"])
		ask("szczegóły umiejętności",["[F]",Skills.SKILLS[id].name,L.t(Field.Economy.NAMES[Classes.stat(p)])])
		ask("jak się bronić?",[Combat.defense_name(id)])
		ask("mocny cios",[Combat.power_name(id)])
		ask("Który talent?",["[T]",Talents.trees(p)[0].title,"4"])
	p.class_id = "mage"
	p.talents = ["twin"]
	ask("Jakie mam talenty?",["Dwie kule","1/3"])
	ask("Ile mam punktów talentów?",["3","4"])
	ask("Co daje Dwie kule?",["Dwie kule","2/3"])
	ask("Co daje talent Dwie kule?",["Dwie kule","2/3",Talents.describe(p,"twin",2)])
	ask("Jak zresetować talenty?",["Zwróć punkty","azylu"])
	p.talents = []
	p.skill_cooldown = 22
	ask("mój skill?",["2 s"])
	p.skill_cooldown = 0
	p.mana = 1
	ask("Czemu nie działa umiejetnosc?",["Brakuje ci 3 pkt"])
	ask("mana?",["Iskrę"])
	ask("czemu nie mogę puścić kuli ognia",["2 many","Iskrę"])
	p.p = Vector2(0,12)
	ask("mój skill",["azyl"])
	p.p = Vector2(12,-12)
	var rat := foe("rat",1)
	rat.hide()
	var archer := foe("orc_archer",10)
	var afar := foe("zombie",10.01)
	var guard := foe("skeleton",2)
	var plate := Plate.new()
	game.add_child(plate)
	plate.setup(guard,Color.RED)
	guard.set_meta("plate",plate)
	plate.update_health(5,7)
	guard.set_meta("dead",true)
	check(Field.threat(game) == "Ork łucznik","Skip invisible, dead, and distant actors")
	ask("Jak go pokonac?",["Ork łucznik","10 m","8,5 m"])
	p.trakt_step = 30
	ask("Jak pokonać Martwego Króla?",["Nie widziałem"])
	check("Dzwonnik" not in Field.answer(game,"Jak pokonać Dzwonnika?"),"No former boss in the story")
	p.practice_skull = true
	ask("Jak pokonac dzwonnika?",["Dzwonnik","dookoła","2,8 m"])
	p.practice_skull = false
	guard.set_meta("dead",false)
	ask("Co mnie bije?",["Kościany wartownik","2 m","1,5 m","5/7 HP"])
	ask("Ile życia zostało szkieletowi?",["5/7 HP"])
	ask("Ile HP zabiera szkielet?",["2 pkt obrażeń"])
	ask("Ile bije szkielet?",["Kościany wartownik","2 pkt obrażeń"])
	guard.set_meta("tier",3)
	p.armor = "iron_armor"
	ask("Ile obrażeń zadaje szkielet?",["4 pkt obrażeń","zostaje 2"])
	guard.set_meta("tier",0)
	p.armor = ""
	ask("Ile bije szczur?",["nie ocenię"])
	plate.update_health(2,7)
	ask("Jak go zabić?",["2/7 HP"])
	guard.set_meta("overseer",true)
	check(Field.threat(game) == "Nadzorca Żyły","Overseer overrides ordinary enemy species")
	var facts := Field.facts(game,"jak mam walczyć?")
	check("Nadzorca Żyły" in facts and "SECRET" not in facts,"No personal information in battle facts")
	guard.set_meta("overseer",false)
	guard.set_meta("story_name","SECRET")
	check("SECRET" not in Field.facts(game,"jak walczyć?"),"An arbitrary name cannot enter the prompt")
	guard.set_meta("story_name","Królewska straż")
	guard.set_meta("story_step",71)
	check(Field.threat(game) == "Ork łucznik","Stale wave does not spoil a later chapter")
	p.trakt_step = 71
	check(Field.threat(game) == "Królewska straż","Story role supersedes the shared skeleton species")
	ask("Jak pokonać króla?",["Najpierw straż","Osłonić"])
	ask("Jak pokonać królewską straż?",["Królewska straż","Osłonić","2/7 HP"])
	var fx := Effect.new()
	guard.set_meta("royal_effects",fx)
	fx.windup = true
	ask("Jak go pokonać?",["Tarcza w górze","od tyłu"])
	p.trakt_step = 62
	guard.set_meta("story_step",62)
	guard.set_meta("story_name","Chorąży")
	ask("Jak pokonać chorążego?",["Chorąży","Oszczędź mieszkańców"])
	guard.set_meta("story_name","Sługa korony")
	ask("Co mnie bije?",["Sługa korony","1,5 m"])
	p.trakt_step = 72
	guard.set_meta("story_step",72)
	guard.set_meta("story_name","Martwy Król")
	guard.set_meta("species","warden")
	plate.update_health(29,48)
	ask("Jak pokonać Martwego Króla?",["Martwy Król","Powstać","29/48 HP","2,8 m"])
	ask("Ile ma HP Martwy Król?",["29/48 HP"])
	ask("Ile HP ma szczur?",["Nie widzę paska życia"])
	ask("Jak przerwać wskrzeszanie?",["Powstać","kryształ korony"])
	fx.casting = true
	ask("Jak go zabić?",["Teraz","ogłuszysz"])
	L.apply("en")
	ask("How much damage does the king deal?",["The Dead King","4 damage"])
	ask("How much strength do I have?",["Strength 3"])
	ask("How much hp and mana do I have?",["11/11 HP","1/7 mana"])
	ask("How do I defeat the king?",["The Dead King","Now!","29/48 HP","resurrection"])
	facts = Field.facts(game,"How to fight?")
	check("The Dead King" in facts and "resurrection" in facts and "Bellkeeper" not in facts,"Correct enemy and live action in context")
	p.trakt_step = 73
	ask("How to beat the king?",["fallen","Shatter"])
	p.trakt_step = 74
	ask("How to beat the king?",["gone"])
	L.apply("pl")
	guard.free()
	archer.hide()
	check(Field.threat(game).is_empty(),"Ignore stale references and actors outside radius")
	ask("kto mnie bije?",["nie widzę"])
	afar.position.x -= 2
	L.apply("en")
	ask("How do I defeat it?",["Ash Walker","1.6 m"])
	ask("my skill",["Chain Lightning","mana"])
	ask("How do I block?",["Ward","RMB"])
	for failure in failures: printerr(failure)
	if failures.is_empty(): print("OK · Kostek reads the hero, controls, talents and nearby threats")
	quit(0 if failures.is_empty() else 1)
