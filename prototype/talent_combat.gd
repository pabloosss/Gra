extends RefCounted

# Server ticks are 50 ms. Only direct hits can trigger follow-up damage.
const Enemy := preload("res://trakt_enemy.gd")
const RADIUS := 2.5
const SECOND := 20
var world: Node
var echoes := {}

func _init(game: Node):
	world = game

func clear_actor(id: int):
	echoes.erase(id)
	for foe in world.enemies: foe.bleeds.erase(id)
	var p: Dictionary = world.players[id]
	p.combo = 0
	p.veil_until = 0

func snapshot(view: Dictionary):
	for name in ["dodge","leech","interrupt"]:
		if name in view.talents:
			view[name+"_ticks"] = maxi(0,view[name+"_ready"] - world.tick)
	if "veil" in view.talents: view.veil_ticks = maxi(0,view.veil_until - world.tick)

func cast_fireball(shot: Dictionary, learned: Array):
	if "siphon" in learned: shot.siphon = true
	# Snapshot the side shots before attaching effects exclusive to the central pair.
	if "fan" in learned:
		for angle in [-15,15]:
			var side := shot.duplicate()
			side.v = shot.v.rotated(Vector3.UP,deg_to_rad(angle))
			side.damage = ceili(shot.damage * 0.5)
			if "scatter" in learned: side.scatter = true
			release_shot(side)
	for effect in ["chain","frost","frostbite","shatter"]:
		if effect in learned: shot[effect] = true
	if "twin" in learned:
		# Save the original origin and velocity, even if the player turns or moves.
		var echo := shot.duplicate()
		if "echo" not in learned: echo.damage = ceili(shot.damage * 0.5)
		echoes[shot.owner] = {"at":world.tick+4,"shot":echo}
	if "blast" in learned: shot.blast = true

func release_shot(shot: Dictionary):
	world.shot_number += 1
	world.shots[world.shot_number] = shot

func release_echoes():
	if echoes.is_empty(): return
	for id in echoes.keys():
		var echo: Dictionary = echoes[id]
		if world.tick < echo.at: continue
		echoes.erase(id)
		if not world.players.has(id) or world.players[id].hp <= 0: continue
		release_shot(echo.shot)

func closest_neighbor(victim: Enemy) -> Enemy:
	var closest: Enemy
	var distance := INF
	for other: Enemy in world.enemies:
		var d := victim.pos.distance_squared_to(other.pos)
		if d < distance and nearby(victim,other):
			closest = other
			distance = d
	return closest

func fire_impact(shot: Dictionary, victim: Enemy):
	if victim.hp <= 0: return
	var shatter: bool = shot.get("shatter",false) and world.tick < victim.freeze_until
	if shatter:
		victim.freeze_until = 0
		victim.chill_until = 0
	elif victim.hp > shot.damage:
		if shot.get("frostbite",false) and world.tick < victim.chill_until and world.tick >= victim.freeze_ready:
			victim.freeze_until = world.tick + SECOND
			victim.freeze_ready = world.tick + 5*SECOND
		if shot.get("frost",false): victim.chill_until = world.tick + 3*SECOND

	# Only the direct hit can detonate a kill, even if the ice damage finishes it.
	var chain: bool = shot.get("chain",false) and shot.damage >= victim.hp
	var half := ceili(shot.damage * 0.5)
	fire_damage(shot,victim,shot.damage + (half if shatter else 0))
	if shot.get("scatter",false):
		var closest := closest_neighbor(victim)
		if closest: fire_damage(shot,closest,shot.damage,true)
		return
	if not (chain or shatter or shot.get("blast",false)): return
	world.emit_blast(victim.pos,"shatter" if shatter else "blast")
	var splash: int = shot.damage if chain else half
	for other: Enemy in world.enemies:
		if nearby(victim,other): fire_damage(shot,other,splash,true)

func fire_damage(shot: Dictionary, target: Enemy, damage: int, splash := false):
	if shot.get("siphon",false) and damage >= target.hp and world.players.has(shot.owner):
		var p: Dictionary = world.players[shot.owner]
		if p.hp > 0: p.mana = mini(p.max_mana,p.mana+1)
	world.deal_damage(shot.owner,target,damage,"" if splash else "magic_hit",splash)

func nearby(victim: Enemy, other: Enemy) -> bool:
	return other != victim and other.hp > 0 and victim.pos.distance_squared_to(other.pos) <= RADIUS*RADIUS \
		and world.clear_path(victim.pos,other.pos)

func physical_hit(id: int, victim: Enemy, damage: int, sound: String):
	var p: Dictionary = world.players[id]
	var learned: Array = p.talents
	if p.hp <= 0 or learned.is_empty():
		world.deal_damage(id,victim,damage,sound)
		return
	if "frenzy" in learned:
		p.combo = (p.combo+1) % 3
		if p.combo == 0: damage *= 2
	if "leech" in learned and not victim.bleeds.is_empty() and world.tick >= p.leech_ready and p.hp < p.max_hp:
		p.hp += 1
		p.leech_ready = world.tick + SECOND*4
	var vulnerable := victim.kind != "warden" and not victim.is_overseer()
	var interrupted: bool = vulnerable and "interrupt" in learned and victim.strike_at > 0 and world.tick >= p.interrupt_ready
	if interrupted:
		victim.strike_at = 0
		victim.swing_target = 0
		victim.next_attack = maxi(victim.next_attack,world.tick+SECOND)
		victim.interrupted_until = world.tick+16
		p.interrupt_ready = world.tick+6*SECOND
		world.emit_battle_sound("block",victim.pos)
	# Keep the finishing blow out of cleave and shockwave damage.
	var left := victim.hp - damage
	var execute: bool = vulnerable and "execute" in learned and left > 0 and left*4 <= victim.max_health()
	if execute: p.stamina = minf(20.0,p.stamina+5.0)
	world.deal_damage(id,victim,victim.hp if execute else damage,sound)
	if victim.hp > 0 and "bleed" in learned:
		# Refresh the duration, not the next tick. Different players keep their kill credit.
		if not victim.bleeds.has(id): victim.bleeds[id] = {"at":world.tick+SECOND}
		victim.bleeds[id].left = 3
	if interrupted and "shockwave" in learned:
		world.emit_blast(victim.pos,"shockwave")
		for other: Enemy in world.enemies:
			if nearby(victim,other): world.deal_damage(id,other,damage,"",true)
	elif "cleave" in learned:
		var closest := closest_neighbor(victim)
		if closest: world.deal_damage(id,closest,ceili(damage*0.5),"",true)

func advance_bleeds(enemy: Enemy):
	for id in enemy.bleeds.keys():
		if not world.players.has(id) or world.players[id].hp <= 0:
			enemy.bleeds.erase(id)
			continue
		var effect: Dictionary = enemy.bleeds[id]
		if world.tick < effect.at: continue
		effect.left -= 1
		effect.at += SECOND
		if effect.left == 0: enemy.bleeds.erase(id)
		world.deal_damage(id,enemy,1,"",true)
		if enemy.hp == 0: break

func evaded(id: int, attacker: Enemy) -> bool:
	var p: Dictionary = world.players[id]
	var learned: Array = p.get("talents",[])
	if "dodge" not in learned: return false
	if world.tick < p.veil_until: return true
	if world.tick < p.dodge_ready: return false
	p.dodge_ready = world.tick + SECOND*12
	if "veil" in learned: p.veil_until = world.tick + SECOND*2
	if "breath" in learned:
		p.mana = mini(p.max_mana,p.mana+2)
		p.stamina = minf(20.0,p.stamina+5.0)
	world.emit_battle_sound("block",p.p)
	world.tell_player(id,"Unik!" if "veil" not in learned else "Unik!  ·  Zasłona na 2 s")
	if "counter" in learned: world.deal_damage(id,attacker,2,"",true)
	return true
