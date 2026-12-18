extends RefCounted

# Server ticks are 50 ms. Only direct hits can trigger follow-up damage.
const Enemy := preload("res://trakt_enemy.gd")
const Economy := preload("res://economy.gd")
const Weapons := preload("res://weapon_data.gd")
const RADIUS := 2.5
const SECOND := 20
var world: Node
var echoes := {}

func _init(game: Node):
	world = game

func clear_actor(id: int):
	echoes.erase(id)
	for foe in world.enemies:
		foe.bleeds.erase(id)
		foe.poisons.erase(id)
		foe.curses.erase(id)
	var p: Dictionary = world.players[id]
	p.combo = 0
	p.veil_until = 0
	p.aegis_until = 0
	p.grave_until = 0
	p.bone_shield = false
	p.barrage_count = 0
	p.flicker_until = 0

func snapshot(view: Dictionary):
	for name in ["dodge","leech","interrupt","block","nova","drain","lich"]:
		if name in view.talents:
			view[name+"_ticks"] = maxi(0,view.get(name+"_ready",0) - world.tick)
	for name in ["veil","aegis","flicker","grave"]:
		if name in view.talents: view[name+"_ticks"] = maxi(0,view.get(name+"_until",0)-world.tick)

func launch_weapon(shot: Dictionary, p: Dictionary):
	var bow: bool = shot.kind == "arrow"
	if not bow and "curse" in p.talents: shot.cursed = true
	if ("volley" if bow else "prism") not in p.talents: return
	side_shots(shot)
	if bow and "barrage" in p.talents:
		p.barrage_count = (p.get("barrage_count",0)+1) % 3
		if p.barrage_count == 0:
			echoes[shot.owner] = {"at":world.tick+4,"shot":shot.duplicate(),"volley":true}

func side_shots(shot: Dictionary):
	for angle in [-14,14]:
		var side := shot.duplicate()
		side.v = shot.v.rotated(Vector3.UP,deg_to_rad(angle))
		side.damage = ceili(shot.damage*0.5)
		side.side = true
		release_shot(side)

func arrow_impact(shot: Dictionary, victim: Enemy):
	# A flank shot does not advance combo counters or generate further shots.
	if shot.get("side",false):
		world.deal_damage(shot.owner,victim,shot.damage,"arrow_hit",true)
		return
	var p: Dictionary = world.players[shot.owner]
	if p.hp > 0 and "hunt" in p.talents and not victim.bleeds.is_empty():
		p.stamina = minf(20,p.stamina+3)
	physical_hit(shot.owner,victim,shot.damage,"arrow_hit",shot.weapon)
	if p.hp <= 0: return
	if "pin" in p.talents and victim.hp > 0 and victim.kind != "warden" and not victim.is_overseer() and world.tick >= victim.pin_ready:
		victim.pinned_until = world.tick + 2*SECOND
		victim.pin_ready = world.tick + 5*SECOND
	if "ricochet" in p.talents:
		var neighbor := closest_neighbor(victim)
		if neighbor: world.deal_damage(shot.owner,neighbor,ceili(shot.damage*0.5),"arrow_hit",true)

func nova(id: int):
	var p: Dictionary = world.players[id]
	if world.tick < p.get("nova_ready",0): return
	p.nova_ready = world.tick + 6*SECOND
	world.emit_blast(p.p,"shatter")
	for enemy: Enemy in world.enemies:
		if enemy.hp > 0 and p.p.distance_squared_to(enemy.pos) <= RADIUS*RADIUS and world.clear_path(p.p,enemy.pos):
			enemy.freeze_until = maxi(enemy.freeze_until,world.tick+SECOND)

# Necromancy triggers only on a direct killing blow. Secondary damage never
# generates another corpse, shield, or mana refund.
func magic_hit(shot: Dictionary, victim: Enemy):
	if victim.hp <= 0: return
	var id: int = shot.owner
	var p: Dictionary = world.players[id]
	var damage: int = shot.damage
	var learned: Array = p.talents
	if p.hp > 0 and "curse" in learned:
		if world.tick < victim.curses.get(id,0):
			damage += ceili(damage*0.5)
			if "drain" in learned and world.tick >= p.get("drain_ready",0) and p.hp < p.max_hp:
				p.hp += 1
				p.drain_ready = world.tick + 3*SECOND
		victim.curses[id] = world.tick + 4*SECOND
	if damage < victim.hp or p.hp <= 0:
		world.deal_damage(id,victim,damage,"magic_hit")
		return
	if shot.get("siphon",false): p.mana = mini(p.max_mana,p.mana+1)
	if "bone" in learned: p.bone_shield = true
	if "souls" in learned: p.mana = mini(p.max_mana,p.mana+2)
	if "gorge" in learned:
		p.mana = mini(p.max_mana,p.mana + maxi(0,p.hp+2-p.max_hp))
		p.hp = mini(p.max_hp,p.hp+2)
	world.deal_damage(id,victim,damage,"magic_hit")
	if "corpse" in learned:
		world.emit_blast(victim.pos,"corpse")
		for other: Enemy in world.enemies:
			if nearby(victim,other): world.deal_damage(id,other,ceili(damage*0.5),"",true)
	if "ghost" in learned:
		var target := closest_neighbor(victim,6.0)
		if target:
			var start := Vector3(victim.pos.x,1.0,victim.pos.y)
			var end := Vector3(target.pos.x,0.42 if target.kind == "rat" else 1.15,target.pos.y)
			release_shot({"owner":id,"kind":"ghost","p":start,"v":start.direction_to(end)*10.0,
				"remaining":6.1,"damage":Economy.spell_damage(p)})

func cast_fireball(shot: Dictionary, learned: Array):
	if "nova" in learned: nova(shot.owner)
	if "curse" in learned: shot.cursed = true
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
		if echo.get("volley",false): side_shots(echo.shot)

func closest_neighbor(victim: Enemy, radius := RADIUS) -> Enemy:
	var closest: Enemy
	var distance := INF
	for other: Enemy in world.enemies:
		var d := victim.pos.distance_squared_to(other.pos)
		if d < distance and nearby(victim,other,radius):
			closest = other
			distance = d
	return closest

func fire_impact(shot: Dictionary, victim: Enemy):
	if victim.hp <= 0: return
	if world.players.has(shot.owner) and world.players[shot.owner].get("class_id","") == "necromancer":
		magic_hit(shot,victim)
		return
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

func nearby(victim: Enemy, other: Enemy, radius := RADIUS) -> bool:
	return other != victim and other.hp > 0 and victim.pos.distance_squared_to(other.pos) <= radius*radius \
		and world.clear_path(victim.pos,other.pos)

func physical_hit(id: int, victim: Enemy, damage: int, sound: String, item := ""):
	var p: Dictionary = world.players[id]
	var learned: Array = p.talents
	if p.hp <= 0 or learned.is_empty():
		world.deal_damage(id,victim,damage,sound)
		return
	var melee: bool = Weapons.stats(item).kind == "melee"
	var dagger := melee and Weapons.scaling(item) == "dexterity"
	if melee and "rage" in learned and p.hp*2 <= p.max_hp:
		p.stamina = minf(20,p.stamina + Weapons.stats(item).stamina)
	if dagger and "ambush" in learned and victim.hp == victim.max_health(): damage *= 2
	if dagger and "flicker" in learned and world.tick < p.get("flicker_until",0):
		p.flicker_until = 0
		damage *= 2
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
	if melee and "reap" in learned and (execute or left <= 0):
		p.stamina = minf(20,p.stamina+3)
		p.hp = mini(p.max_hp,p.hp+2)
	world.deal_damage(id,victim,victim.hp if execute else damage,sound)
	if victim.hp > 0 and dagger and "venom" in learned:
		if not victim.poisons.has(id): victim.poisons[id] = {"at":world.tick+SECOND}
		victim.poisons[id].left = 4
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

func advance_wounds(enemy: Enemy, wounds: Dictionary):
	for id in wounds.keys():
		if not world.players.has(id) or world.players[id].hp <= 0:
			wounds.erase(id)
			continue
		var effect: Dictionary = wounds[id]
		if world.tick < effect.at: continue
		effect.left -= 1
		effect.at += SECOND
		if effect.left == 0: wounds.erase(id)
		world.deal_damage(id,enemy,1,"",true)
		if enemy.hp == 0: break

func guarded(id: int, p: Dictionary, attacker: Enemy) -> bool:
	if world.tick < p.get("aegis_until",0) or world.tick < p.get("grave_until",0): return true
	if p.get("bone_shield",false):
		p.bone_shield = false
		world.emit_battle_sound("block",p.p)
		world.tell_player(id,"Kościany pancerz pochłonął cios.")
		if "grave" in p.talents: p.grave_until = world.tick + 2*SECOND
		if "thorns" in p.talents:
			world.emit_blast(p.p,"corpse")
			for foe: Enemy in world.enemies:
				if foe.hp > 0 and p.p.distance_squared_to(foe.pos) <= RADIUS*RADIUS and world.clear_path(p.p,foe.pos):
					world.deal_damage(id,foe,ceili(Economy.spell_damage(p)*0.5),"",true)
		if "revenant" in p.talents and attacker.hp > 0 and world.clear_path(p.p,attacker.pos):
			world.emit_blast(attacker.pos,"corpse")
			world.deal_damage(id,attacker,Economy.spell_damage(p),"magic_hit",true)
		return true
	if "block" not in p.talents or world.tick < p.get("block_ready",0): return false
	if Weapons.compatible_offhand(p.melee_weapon,p.offhand).is_empty(): return false
	p.block_ready = world.tick + 8*SECOND
	if "aegis" in p.talents:
		p.aegis_until = world.tick + 2*SECOND
		p.stamina = minf(20,p.stamina+5)
	world.emit_battle_sound("block",p.p)
	world.tell_player(id,"Parowanie!")
	world.deal_damage(id,attacker,2,"",true)
	return true

func survive(id: int, p: Dictionary, damage: int) -> bool:
	if damage < p.hp or "lich" not in p.talents or p.mana < 4 or world.tick < p.get("lich_ready",0): return false
	p.lich_ready = world.tick + 60*SECOND
	p.mana -= 4
	p.hp = 1
	world.tell_player(id,"Filakterium uratowało ci życie!")
	return true

func evaded(id: int, attacker: Enemy) -> bool:
	var p: Dictionary = world.players[id]
	var learned: Array = p.get("talents",[])
	if learned.is_empty(): return false
	if world.tick < p.veil_until: return true
	if guarded(id,p,attacker): return true
	if "dodge" not in learned: return false
	if world.tick < p.dodge_ready: return false
	p.dodge_ready = world.tick + SECOND*12
	if "flicker" in learned: p.flicker_until = world.tick + 5*SECOND
	if "veil" in learned: p.veil_until = world.tick + SECOND*2
	if "breath" in learned:
		p.mana = mini(p.max_mana,p.mana+2)
		p.stamina = minf(20.0,p.stamina+5.0)
	world.emit_battle_sound("block",p.p)
	world.tell_player(id,"Unik!" if "veil" not in learned else "Unik!  ·  Zasłona na 2 s")
	if "counter" in learned: world.deal_damage(id,attacker,2,"",true)
	return true
