extends "res://tests/duel.gd"

const Gear := preload("res://gear.gd")
const Economy := preload("res://economy.gd")

func wielder(kind: String) -> Dictionary:
	var p := hero(kind)
	p.melee_weapon = Gear.SIGNATURES[kind]
	p.oath = ""
	p.mana = 10
	p.max_mana = 10
	p.hp = 3
	p.stamina = 10
	return p

func test_weapons():
	var p := wielder("barbarian")
	var target := foe(Vector2.UP*1.6,"warden")
	var stranger := foe(Vector2(0.65,-1.7),"warden")
	stranger.story_owner = ID+1
	var adjacent := foe(Vector2(1.0,-1.6),"warden")
	var further := foe(Vector2(-1.6,-1.6),"warden")
	var damage := Economy.main_damage(p)
	game.attack(ID,0.0)
	check(target.hp == target.max_health()-damage and adjacent.hp == adjacent.max_health()-ceili(0.4*damage),"Topór trafia w drugi cel.")
	check(stranger.hp == stranger.max_health() and further.hp == further.max_health(),"Topór pomija cudzego wroga fabularnego i nie trafia trzeciego celu.")
	p = wielder("knight")
	target = foe(Vector2.UP,"warden")
	var start: float = p.stamina
	game.attack(ID,0.0)
	check(p.hp == 3 and p.stamina == start-3,"Zwykły cios mieczem nie leczy.")
	game.tick += 40
	game.combat.state(ID).counter_until = game.tick+10
	start = p.stamina
	game.attack(ID,0.0)
	check(p.hp == 4 and p.stamina == start,"Riposta mieczem leczy i zwraca kondycję.")
	p = wielder("rogue")
	target = foe(Vector2.UP,"warden")
	target.hp = target.max_health()/2
	var hp := target.hp
	game.attack(ID,0.0)
	check(target.hp == hp-Economy.main_damage(p)-2,"Sztylet na granicy połowy zdrowia.")

func test_projectiles():
	var p := wielder("ranger")
	var target := foe(Vector2.UP*3.0,"warden")
	var second := foe(Vector2.UP*5.0,"warden")
	var third := foe(Vector2.UP*6.5,"warden")
	var damage := Economy.main_damage(p)
	game.attack(ID,0.0)
	p.melee_weapon = "hunting_bow"
	flight()
	check(target.hp == target.max_health()-damage and second.hp == second.max_health()-ceili(damage*0.6)
		and third.hp == third.max_health(),"Przebicie strzały jest jednokrotne i zależy od broni przy wystrzale.")
	game.tick += 40
	var hp := second.hp
	game.attack(ID,0.0)
	p.melee_weapon = "thorn_bow"
	flight()
	check(second.hp == hp,"Zmiana broni nie wzmacnia strzały w locie.")
	p = wielder("mage")
	target = foe(Vector2.UP*3.0,"warden")
	game.attack(ID,0.0)
	flight()
	check(p.mana == 7,"Zwykły pocisk kostura zwraca wyłącznie klasowy punkt many.")
	game.tick += 40
	p.stamina = 20
	charge(p)
	flight()
	check(p.mana == 6,"Naładowany pocisk kostura zwraca dodatkowe 2 many.")
	p = wielder("necromancer")
	target = foe(Vector2.UP*2.0,"rat")
	game.attack(ID,0.0)
	flight()
	check(target.hp == 0 and p.hp == 4 and p.mana == 10,"Zabójstwo głównym pociskiem różdżki zwraca życie i manę.")
	game.tick += 40
	p.mana = 0
	target = foe(Vector2.UP*2.0,"rat")
	target.hp = 1
	game.attack(ID,0.0)
	flight()
	check(target.hp == 0 and p.hp == 4 and p.mana == 2,"Darmowa Iskra nie uruchamia efektu różdżki.")

func test_treasures():
	for item in ["bellheart","miners_knot","power"]:
		var p := wielder("mage")
		p.mana = 1
		p.hp = 1
		p.charm = item
		game.apply_item(ID,"potion")
		check(p.mana == (4 if item == "bellheart" else 1) and p.stamina == (14 if item == "miners_knot" else 10),
			"Dodatkowy zasób z mikstury · "+item)
		check(p.potions == 0 and p.hp == (5 if item == "miners_knot" else 4),"Jedna mikstura · "+item)
		var hp: int = p.hp
		game.apply_item(ID,"potion")
		check(p.hp == hp and p.potions == 0,"Brak darmowego leczenia bez mikstury.")
	var knight := wielder("knight")
	knight.armor = "iron_armor"
	knight.head = "helm"
	knight.hp = 1
	knight.talents = ["rage"]
	foe(Vector2.UP)
	game.attack(ID,0.0)
	check(knight.stamina == 10,"Szał zwraca dokładny koszt ataku w żelaznym zestawie.")

func test_loot():
	for kind in Gear.LOOT_POOLS:
		var eligible: bool = kind == "warden" or Gear.HUNTS.has(kind)
		var item := Gear.encounter_roll(kind,0.0)
		check((item in Gear.SIGNATURES.values()) == eligible,"Źródło legendy · "+kind)
		if Gear.HUNTS.has(kind): check(item in Gear.HUNTS[kind],"Łup pasuje do orka · "+kind)
		check(Gear.tier(Gear.encounter_roll(kind,0.12 if kind == "warden" else 0.02)) != Gear.Rarity.LEGENDARY,"Próg losowania · "+kind)
	var overseer := Enemy.new("zombie",HERE)
	overseer.cave_id = "GornikZyly"
	overseer.expedition_tier = 3
	var serial: int = game.drop_serial
	game.reward_encounter(overseer,0)
	var prize: String = game.drops[game.drop_serial].get("item","")
	check(game.drop_serial == serial+2 and (prize in Gear.SIGNATURES.values() or
		(Gear.base(prize) in Gear.LOOT_POOLS.warden and Gear.rune_count(prize) == 2)),
		"Nadzorca Żyły zostawia łup bossa, chociaż ma model Popielnika.")
	game.sync_drops({1:{"item":"pyre_axe","p":HERE},2:{"item":"arcanist_robe","p":HERE}},false)
	for key in [1,2]:
		var sprite: Sprite3D = game.drop_nodes[key]
		check(sprite.texture.get_width()*sprite.pixel_size <= 0.521,"Rozmiar łupu nie zależy od rozdzielczości ikony.")
		check(sprite.has_node("LegendBeam") == (key == 1),"Światło wskazuje tylko legendę.")
	game.sync_drops({},false)

func run():
	root.add_child(game)
	await physics_frame
	test_weapons()
	test_projectiles()
	test_treasures()
	test_loot()
	game.leave_world(ID)
	game.free()
	for error in errors: printerr(error)
	if errors.is_empty(): print("OK · Sześć efektów broni, amulety, kondycja i łup")
	quit(int(not errors.is_empty()))
