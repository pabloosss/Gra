extends SceneTree

const Classes := preload("res://hero_classes.gd")
const Enemy := preload("res://trakt_enemy.gd")
const Weapons := preload("res://weapon_data.gd")
const Style := preload("res://combat_style.gd")
const ORIGIN := Vector2(0,-6)
const PEER := 42
const LIMIT := 400 # 20 seconds at 20 Hz

# Exercise the real world, server collision, regeneration and projectile AI.
# No transport or disk writes. Training enemies have normal health and AI
# but grant no XP, so earning a level cannot heal the winner on the last hit.
class Arena extends "res://crypt.gd":
	func _ready():
		server_only = true
		load_world()
		set_physics_process(false)

	func send_view(_id: int, _public: Dictionary, _encounters: Array): pass
	func save_gear(_id: int) -> Error: return OK

enum Plan { LIGHT, OPENER, TACTICAL, POWER }

var game := Arena.new()
var power_hits := {}
var failures := PackedStringArray()

func _initialize(): run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func prepare(profession: String, kind: String) -> Dictionary:
	game.tick = 0
	game.lives.clear()
	game.drops.clear()
	game.enemies.clear()
	game.equip_starter(profession,profession)
	game.add_player(PEER,{"name":"Iga","id":profession,"class_id":profession,"model":Classes.FIRST+Classes.IDS.find(profession)})
	var p: Dictionary = game.players[PEER]
	var item: String = Classes.INFO[profession][2]
	check(game.Bag.transfer(p,"bag0",game.Gear.slot(item),item,""),"Uzbrojenie do sparingu · "+profession)
	# Test the boss after three level-ups and two ranks of the main stat.
	# Keep the same starter weapon, Spring oath, no talents or consumables.
	if kind == "warden":
		game.Journey.gain_xp(p,48)
		p.gold = 26
		var stat := Classes.stat(p)
		for _rank in 2:
			var price := game.Economy.training_price(p,stat)
			check(game.Economy.buy_training(p,stat,price),"Trening · "+profession)
	p.p = ORIGIN
	p.facing = PI
	return p

# Wait for the named class mechanic when it matters. Use only state
# normally available to the owning client.
func power_ready(p: Dictionary, stats: Dictionary, view: Dictionary) -> bool:
	if p.mana < stats.mana or p.stamina < stats.stamina + Style.POWER_COST: return false
	match p.class_id:
		"barbarian","mage": return view.get("momentum",0) == 2
		"rogue","knight": return view.get("riposte_ticks",0) > 0
	return true

# LIGHT only attacks. OPENER starts with the class skill. TACTICAL also
# reacts 200 ms before a hit. POWER adds one charged attack.
# All start four metres apart and approach only until the weapon can reach.
func duel(profession: String, kind: String, plan: Plan) -> Dictionary:
	var p := prepare(profession,kind)
	var stats := Weapons.stats(p.melee_weapon)
	var enemy := Enemy.new(kind,ORIGIN+Vector2.UP*4,true)
	game.enemies.append(enemy)
	var guard_end := -1
	var release_at := -1
	var released := false
	var power_hit := false
	var defended := false
	var skill_pending := plan != Plan.LIGHT
	# Casting the knight's invulnerability first would remove the opportunity
	# for a perfect parry. In both defensive plans, counter before casting.
	var counter_first := profession == "knight" and plan >= Plan.TACTICAL
	for _frame in LIMIT:
		var view := {}
		game.combat.snapshot(PEER,view)
		if view.get("power_hit",false): power_hit = true
		var offset: Vector2 = enemy.pos - p.p
		var yaw := atan2(-offset.x,-offset.y)
		var close: bool = offset.length() <= stats.reach
		game.inputs[PEER] = Vector2.ZERO if close else offset.normalized()
		p.facing = wrapf(yaw+PI,-PI,PI)
		if guard_end == game.tick:
			game.combat.defend(PEER,false,yaw,Vector2.ZERO)
			guard_end = -1
		var incoming := enemy.strike_at-game.tick
		# A boss swing can hit us even when it targets a skeleton.
		var threatened := enemy.swing_target == PEER or (kind == "warden" and offset.length() <= enemy.attack_reach())
		var exposed: bool = threatened and p.get("shield_until",0) <= enemy.strike_at
		if plan >= Plan.TACTICAL and guard_end < 0 and incoming > 0 and incoming <= 4 and exposed:
			if game.combat.defend(PEER,true,yaw,Vector2.ZERO):
				defended = true
				guard_end = game.tick + incoming + 1
				release_at = -1
		if guard_end >= 0:
			game.inputs[PEER] = Vector2.ZERO
		elif skill_pending and (not counter_first or (defended and view.get("riposte_ticks",0) == 0)):
			skill_pending = not game.skills.cast(PEER,yaw,0)
		elif release_at == game.tick:
			released = game.combat.release(PEER,yaw,0)
			release_at = -1
		elif release_at < 0 and close and game.may_attack(PEER):
			if plan == Plan.POWER and not released and power_ready(p,stats,view) and game.combat.begin(PEER,false):
				release_at = game.tick + Style.charge_ticks(profession)
			else:
				game.attack(PEER,yaw,0)
		if enemy.hp == 0: break
		game._physics_process(game.STEP)
		if enemy.hp == 0 or p.hp == 0: break
	var last := {}
	game.combat.snapshot(PEER,last)
	var report := {"ticks":game.tick,"hp":p.hp,"remaining":enemy.hp,"guard":defended,
		"landed_power":released and (power_hit or last.get("power_hit",false))}
	var title := "%s %s %s" % [kind,profession,Plan.keys()[plan]]
	check(not skill_pending and enemy.hp < enemy.max_health(),"Brak ataku · "+title)
	check(game.tick < LIMIT,"Pat · "+title)
	check(p.mana >= 0 and p.mana <= p.max_mana and p.stamina >= 0 and p.stamina <= 20,
		"Nieprawidłowe zasoby · "+title)
	check(p.hp >= 0 and p.hp <= p.max_hp,"Nieprawidłowe życie · "+title)
	game.leave_world(PEER)
	return report

func describe(result: Dictionary) -> String:
	var info := "%.2f s" % (result.ticks*game.STEP)
	if result.remaining > 0: return info + " · porażka, wróg %d HP" % result.remaining
	return info + " · %d HP" % result.hp

func trial(kind: String):
	print(Enemy.NAMES[kind],"    LPM    |    [3] + LPM    |    z obroną    |    z obroną i mocnym")
	var fastest := LIMIT
	var slowest := 0
	var saved_life := false
	for profession in Classes.IDS:
		var light := duel(profession,kind,Plan.LIGHT)
		var opener := duel(profession,kind,Plan.OPENER)
		var tactical := duel(profession,kind,Plan.TACTICAL)
		var power := duel(profession,kind,Plan.POWER)
		print("%s    %s    |    %s    |    %s    |    %s" % [
			profession,describe(light),describe(opener),describe(tactical),describe(power)])
		if power.landed_power: power_hits[profession] = true
		if tactical.guard and tactical.hp > opener.hp: saved_life = true
		var best := LIMIT
		for result in [tactical,power]:
			if result.hp > 0 and result.remaining == 0: best = mini(best,result.ticks)
		check(best < LIMIT,"Oba warianty obronne przegrane · %s %s" % [kind,profession])
		fastest = mini(fastest,best)
		slowest = maxi(slowest,best)
	# Compare the faster winning defensive plan per class, independent of
	# whether its specialty is speed, control or sustaining a longer fight.
	check(fastest >= Enemy.WINDUP[kind],"Walka krótsza od jednego zamachu · "+kind)
	check(slowest <= 2*fastest,"Ponad dwukrotna różnica czasu walki · %s (%d / %d)" % [kind,slowest,fastest])
	print("Najlepszy wariant z obroną dla każdej klasy · %.2f – %.2f s" % [fastest*game.STEP,slowest*game.STEP])
	check(saved_life,"Obrona nie uchroniła nikogo przed utratą życia · "+kind)

func run():
	root.add_child(game)
	await physics_frame
	print("4 m · sprzęt startowy · ork na 1. poziomie postaci · Dzwonnik na 4. poziomie po dwóch treningach")
	trial("orc")
	trial("warden")
	for id in Classes.IDS:
		check(power_hits.has(id),"Brak potwierdzonego mocnego trafienia · "+id)
	game.free()
	for error in failures: printerr(error)
	quit(0 if failures.is_empty() else 1)
