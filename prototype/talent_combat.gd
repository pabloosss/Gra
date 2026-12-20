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
		if not foe.available_for(id): continue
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
			Economy.restore_stamina(p,2*(p.talents.count("barrage")-1))
			echoes[shot.owner] = {"at":world.tick+4,"shot":shot.duplicate(),"volley":true}

func side_shots(shot: Dictionary):
	var learned: Array = world.players[shot.owner].talents
	var rank := learned.count("volley" if shot.kind == "arrow" else "prism")
	for angle in [-14,14]:
		var side := shot.duplicate()
		side.v = shot.v.rotated(Vector3.UP,deg_to_rad(angle))
		side.damage = ranked_damage(shot.damage,rank)
		side.side = true
		release_shot(side)

func arrow_impact(shot: Dictionary, victim: Enemy):
	var id: int = shot.owner
	var p: Dictionary = world.players[id]
	var learned: Array = p.talents
	# A flank shot does not advance combo counters or generate further shots.
	if shot.get("side",false):
		world.deal_damage(id,victim,shot.damage,"arrow_hit",true)
		if p.hp <= 0 or victim.hp <= 0: return
		if "barbs" in learned: victim.wound(victim.bleeds,id,world.tick,1+learned.count("barbs"))
		if "snare" in learned: pin_arrow(victim,SECOND*learned.count("snare"))
		return
	var bleeding := not victim.bleeds.is_empty()
	var damage: int = shot.damage
	if p.hp > 0:
		if bleeding and "hunt" in learned: Economy.restore_stamina(p,2+learned.count("hunt"))
		if "longshot" in learned and p.p.distance_squared_to(victim.pos) >= 49.0:
			damage += learned.count("longshot")
	physical_hit(id,victim,damage,"arrow_hit",shot.weapon)
	if p.hp <= 0: return
	if victim.hp > 0:
		if "pin" in learned: pin_arrow(victim,30+10*learned.count("pin"))
		if bleeding and "hamstring" in learned:
			victim.chill_until = maxi(victim.chill_until,world.tick+SECOND*learned.count("hamstring"))
	elif bleeding and "trail_mana" in learned:
		p.mana = mini(p.max_mana,p.mana+learned.count("trail_mana"))
	if "ricochet" in learned:
		var neighbor := closest_neighbor(victim)
		if neighbor:
			var bounce := ranked_damage(damage,learned.count("ricochet"))
			world.deal_damage(id,neighbor,bounce,"arrow_hit",true)
	var split := learned.count("split_arrow") if victim.hp == 0 else 0
	var net := learned.count("net") if victim.hp == 0 else 0
	var pack := learned.count("pack_hunt") if bleeding else 0
	if not (split or net or pack): return
	var radius := RADIUS + maxi(0,split-1)
	if split: world.emit_blast(victim.pos,"shockwave")
	for other: Enemy in world.enemies:
		if not nearby(victim,other,radius): continue
		var splash := ceili(damage*0.5) if split else 0
		if victim.pos.distance_squared_to(other.pos) <= RADIUS*RADIUS:
			if net and can_disable(other):
				other.pinned_until = maxi(other.pinned_until,world.tick+SECOND*net)
			if not other.bleeds.is_empty(): splash += pack*2
		if splash: world.deal_damage(id,other,splash,"",true)

func can_disable(enemy: Enemy) -> bool:
	return enemy.kind != "warden" and not enemy.is_overseer()

func pin_arrow(enemy: Enemy, duration: int):
	if not can_disable(enemy) or world.tick < enemy.pin_ready: return
	enemy.pinned_until = maxi(enemy.pinned_until,world.tick+duration)
	enemy.pin_ready = world.tick + 5*SECOND

# Each rank above the first adds a quarter of the original hit. Round only once.
func ranked_damage(damage: int, rank: int, base := 0.5) -> int:
	return ceili(damage * (base + (rank-1)*0.25))

func freeze(foe: Enemy, rank: int):
	foe.freeze_until = maxi(foe.freeze_until,world.tick+(1+rank)*10)

func nova(id: int, rank := 1):
	var p: Dictionary = world.players[id]
	if world.tick < p.get("nova_ready",0): return
	p.nova_ready = world.tick + 6*SECOND
	world.emit_blast(p.p,"shatter")
	for enemy: Enemy in world.enemies:
		if not enemy.available_for(id): continue
		if enemy.hp > 0 and p.p.distance_squared_to(enemy.pos) <= RADIUS*RADIUS and world.clear_path(p.p,enemy.pos):
			freeze(enemy,rank)

func chill(victim: Enemy, duration: int, freeze_rank: int):
	if freeze_rank > 0 and world.tick < victim.chill_until and world.tick >= victim.freeze_ready:
		freeze(victim,freeze_rank)
		victim.freeze_ready = world.tick + 5*SECOND
	if duration > 0: victim.chill_until = maxi(victim.chill_until,world.tick+duration*SECOND)

func interrupt_spell(p: Dictionary, victim: Enemy, rank: int, timer: String):
	if victim.strike_at <= 0 or not can_disable(victim): return
	if world.tick < p.get(timer,0): return
	stop_attack(victim,SECOND)
	p[timer] = world.tick + (8-2*rank)*SECOND
	world.emit_battle_sound("block",victim.pos)

func restore_mana(p: Dictionary, rank: int, timer: String):
	if rank <= 0 or p.mana >= p.max_mana or world.tick < p.get(timer,0): return
	p.mana = mini(p.max_mana,p.mana+rank)
	p[timer] = world.tick+3*SECOND

func cursed_hit(id: int, victim: Enemy, damage: int) -> int:
	var p: Dictionary = world.players[id]
	var learned: Array = p.talents
	var was_cursed: bool = world.tick < victim.curses.get(id,0)
	victim.curses[id] = maxi(victim.curses.get(id,0),world.tick + 4*SECOND)
	if not was_cursed: return damage
	damage += ranked_damage(damage,learned.count("curse"))
	if "drain" in learned and world.tick >= p.get("drain_ready",0) and p.hp < p.max_hp:
		p.hp += 1
		p.drain_ready = world.tick + (4-learned.count("drain"))*SECOND
	if "soul_rend" in learned: interrupt_spell(p,victim,learned.count("soul_rend"),"soul_rend_ready")
	restore_mana(p,learned.count("soulwell"),"soulwell_ready")
	if "requiem" in learned:
		var shared := ranked_damage(damage,learned.count("requiem"),0.25)
		for other: Enemy in world.enemies:
			if world.tick < other.curses.get(id,0) and nearby(victim,other,5.0):
				world.deal_damage(id,other,shared,"",true)
	return damage

# Necromancy triggers only on a direct killing blow. Secondary damage never
# generates another corpse, shield, or mana refund.
func magic_hit(shot: Dictionary, victim: Enemy):
	if victim.hp <= 0: return
	var id: int = shot.owner
	var p: Dictionary = world.players[id]
	var damage: int = shot.damage
	var learned: Array = p.talents
	if p.hp > 0:
		if "curse" in learned: damage = cursed_hit(id,victim,damage)
		if world.tick < victim.chill_until:
			restore_mana(p,learned.count("deepwinter"),"deepwinter_ready")
		if "hoarfrost" in learned and damage < victim.hp:
			chill(victim,1+learned.count("hoarfrost"),learned.count("icebind"))
	if damage < victim.hp or p.hp <= 0:
		world.deal_damage(id,victim,damage,"magic_hit")
		return
	if shot.get("siphon",0): p.mana = mini(p.max_mana,p.mana+int(shot.siphon))
	if "bone" in learned: p.bone_shield = true
	if "souls" in learned: p.mana = mini(p.max_mana,p.mana+1+learned.count("souls"))
	if "gorge" in learned:
		var healed: int = p.hp+1+learned.count("gorge")
		p.mana = mini(p.max_mana,p.mana + maxi(0,healed-p.max_hp))
		p.hp = mini(p.max_hp,healed)
	world.deal_damage(id,victim,damage,"magic_hit")
	var corpse := learned.count("corpse")
	var plague := learned.count("pestilence")
	var glacier := learned.count("glacier")
	if corpse or plague or glacier:
		world.emit_blast(victim.pos,"shatter" if glacier else "corpse")
		for other: Enemy in world.enemies:
			if not nearby(victim,other): continue
			if plague:
				other.curses[id] = maxi(other.curses.get(id,0),world.tick+(1+2*plague)*SECOND)
			if glacier: freeze(other,glacier)
			if corpse: world.deal_damage(id,other,ranked_damage(damage,corpse),"",true)
	if "ghost" in learned:
		var target := closest_neighbor(victim,6.0)
		if target:
			var power := ranked_damage(Economy.spell_damage(p),learned.count("ghost"),1.0)
			launch_from_corpse(id,victim,target,power,"ghost")

func launch_from_corpse(id: int, victim: Enemy, target: Enemy, damage: int, kind: String):
	var start := Vector3(victim.pos.x,1.0,victim.pos.y)
	var end := Vector3(target.pos.x,0.42 if target.kind == "rat" else 1.15,target.pos.y)
	var shot := {"owner":id,"kind":kind,"p":start,"v":start.direction_to(end)*10.0,
		"remaining":6.1,"damage":damage}
	if kind == "fireball": shot.spark = true
	release_shot(shot)

func cast_fireball(shot: Dictionary, learned: Array):
	if "nova" in learned: nova(shot.owner,learned.count("nova"))
	if "curse" in learned: shot.cursed = true
	if "siphon" in learned: shot.siphon = learned.count("siphon")
	# Snapshot the side shots before attaching effects exclusive to the central pair.
	if "fan" in learned:
		for angle in [-15,15]:
			var side := shot.duplicate()
			side.v = shot.v.rotated(Vector3.UP,deg_to_rad(angle))
			side.damage = ranked_damage(shot.damage,learned.count("fan"))
			if "scatter" in learned: side.scatter = learned.count("scatter")
			release_shot(side)
	for effect in ["chain","frost","frostbite","shatter","cauterize","flareback","pyre","glacier"]:
		if effect in learned: shot[effect] = learned.count(effect)
	if "twin" in learned:
		# Save the original origin and velocity, even if the player turns or moves.
		var echo := shot.duplicate()
		var rank := learned.count("echo")
		echo.damage = ranked_damage(shot.damage,rank,1.0) if rank else ceili(shot.damage * 0.5)
		echoes[shot.owner] = {"at":world.tick+5-learned.count("twin"),"shot":echo}
	if "blast" in learned: shot.blast = learned.count("blast")
	if "flashfire" in learned: shot.flashfire = learned.count("flashfire")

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
	if shot.get("spark",false):
		world.deal_damage(shot.owner,victim,shot.damage,"magic_hit",true)
		return
	var p: Dictionary = world.players.get(shot.owner,{})
	if p.get("class_id","") == "necromancer":
		magic_hit(shot,victim)
		return
	var alive: bool = p.get("hp",0) > 0
	if alive:
		if shot.has("flashfire") and p.get("skill_ready",0) > world.tick:
			p.skill_ready = maxi(world.tick,p.skill_ready-10*shot.flashfire)
		if shot.has("flareback"): interrupt_spell(p,victim,shot.flareback,"flareback_ready")
	var shards := 0
	if shot.has("shatter") and world.tick < victim.freeze_until:
		shards = ranked_damage(shot.damage,shot.shatter)
		victim.freeze_until = 0
		victim.chill_until = 0
	elif victim.hp > shot.damage:
		chill(victim,2+shot.frost if shot.has("frost") else 0,shot.get("frostbite",0))

	# One explosion per hit. A direct kill can upgrade it, but a kill by shards cannot.
	var splash := ranked_damage(shot.damage,shot.blast) if shot.has("blast") else 0
	if shot.has("chain") and shot.damage >= victim.hp:
		splash = ranked_damage(shot.damage,shot.chain,1.0)
	splash = maxi(splash,shards)
	fire_damage(shot,victim,shot.damage + shards)
	if shot.has("scatter"):
		var closest := closest_neighbor(victim,RADIUS+shot.scatter-1)
		if closest: fire_damage(shot,closest,shot.damage,true)
		return
	var killed: bool = alive and victim.hp <= 0
	if killed and shot.has("cauterize"): p.hp = mini(p.max_hp,p.hp+shot.cauterize)
	var glacier: int = shot.get("glacier",0) if killed else 0
	if splash or glacier:
		world.emit_blast(victim.pos,"shatter" if shards or glacier else "blast")
		for other: Enemy in world.enemies:
			if not nearby(victim,other): continue
			if glacier: freeze(other,glacier)
			if splash: fire_damage(shot,other,splash,true)
	if killed and shot.has("pyre"):
		var targets: Array[Enemy] = []
		for other: Enemy in world.enemies:
			if nearby(victim,other,6.0): targets.append(other)
		targets.sort_custom(func(a: Enemy, b: Enemy):
			return victim.pos.distance_squared_to(a.pos) < victim.pos.distance_squared_to(b.pos))
		for i in mini(shot.pyre,targets.size()):
			launch_from_corpse(shot.owner,victim,targets[i],ceili(shot.damage*0.5),"fireball")

func fire_damage(shot: Dictionary, target: Enemy, damage: int, splash := false):
	if shot.get("siphon",0) and damage >= target.hp and world.players.has(shot.owner):
		var p: Dictionary = world.players[shot.owner]
		if p.hp > 0: p.mana = mini(p.max_mana,p.mana+int(shot.siphon))
	world.deal_damage(shot.owner,target,damage,"" if splash else "magic_hit",splash)

func nearby(victim: Enemy, other: Enemy, radius := RADIUS) -> bool:
	return other.story_owner == victim.story_owner and other != victim and other.hp > 0 and victim.pos.distance_squared_to(other.pos) <= radius*radius \
		and world.clear_path(victim.pos,other.pos)

func physical_hit(id: int, victim: Enemy, damage: int, sound: String, item := "", extra := 0):
	var p: Dictionary = world.players[id]
	var learned: Array = p.talents
	if p.hp <= 0 or learned.is_empty():
		world.deal_damage(id,victim,damage+extra,sound)
		return
	var melee: bool = Weapons.stats(item).kind == "melee"
	var dagger := melee and Weapons.scaling(item) == "dexterity"
	# Record these before death clears wounds and before this hit applies new ones.
	var bleeding := not victim.bleeds.is_empty()
	var poisoned := not victim.poisons.is_empty()
	var opener := dagger and victim.hp == victim.max_health() and "toxic_cut" in learned
	if melee and "rage" in learned and p.hp*2 <= p.max_hp:
		Economy.restore_stamina(p,Economy.weapon_stats(item,p).stamina+learned.count("rage")-1)
	if melee and "zeal" in learned and world.tick < p.veil_until:
		Economy.restore_stamina(p,learned.count("zeal"))
	if dagger:
		if "ambush" in learned and victim.hp*10 >= victim.max_health()*(11-learned.count("ambush")):
			damage *= 2
		if "flicker" in learned and world.tick < p.get("flicker_until",0):
			p.flicker_until = 0
			damage *= 2
	var third := false
	if "frenzy" in learned:
		p.combo = (p.combo+1) % 3
		third = p.combo == 0
		if third:
			damage *= 2
			Economy.restore_stamina(p,2*(learned.count("frenzy")-1))
			if bleeding: damage += learned.count("rend")
	if dagger and bleeding and poisoned and "rupture" in learned:
		damage += 1+learned.count("rupture")
	if "leech" in learned and bleeding and world.tick >= p.leech_ready and p.hp < p.max_hp:
		p.hp += 1
		p.leech_ready = world.tick + SECOND*(5-learned.count("leech"))
	var vulnerable := can_disable(victim)
	var interrupted: bool = vulnerable and "interrupt" in learned and victim.strike_at > 0 and world.tick >= p.interrupt_ready
	if interrupted:
		stop_attack(victim,SECOND)
		if "skull_crack" in learned:
			victim.pinned_until = maxi(victim.pinned_until,world.tick+SECOND*learned.count("skull_crack"))
		damage += learned.count("crusher")
		p.interrupt_ready = world.tick + (7-learned.count("interrupt"))*SECOND
		world.emit_battle_sound("block",victim.pos)
	# Keep the finishing blow out of cleave and shockwave damage.
	var left := victim.hp - damage - extra
	var execute := vulnerable and "execute" in learned and left > 0 and left*100 <= victim.max_health()*(20+5*learned.count("execute"))
	if execute: Economy.restore_stamina(p,5.0)
	var kill := melee and (execute or left <= 0)
	if kill: melee_kill(p,learned,dagger,bleeding,poisoned)
	world.deal_damage(id,victim,victim.hp if execute else damage+extra,sound)
	if victim.hp > 0:
		# Wounds retain the longest duration and the time of the next tick.
		if dagger and "venom" in learned: victim.wound(victim.poisons,id,world.tick,3+learned.count("venom"))
		if "bleed" in learned: victim.wound(victim.bleeds,id,world.tick,2+learned.count("bleed"))
		if opener:
			var duration := 1+learned.count("toxic_cut")
			victim.wound(victim.bleeds,id,world.tick,duration)
			victim.wound(victim.poisons,id,world.tick,duration)
	var wave := learned.count("shockwave") if interrupted else 0
	if not wave and "cleave" in learned:
		var closest := closest_neighbor(victim)
		if closest: world.deal_damage(id,closest,ranked_damage(damage,learned.count("cleave")),"",true)
	var spray := learned.count("blood_spray") if kill else 0
	var cloud := learned.count("venom_cloud") if kill and dagger else 0
	var quake := learned.count("quake") if kill else 0
	var carnage := learned.count("carnage") if third else 0
	if not (wave or spray or cloud or quake or carnage): return
	# Combine simultaneous effects into one pass. Only Shockwave gains range.
	var radius := RADIUS + maxi(0,wave-1)*0.5
	var splash := ranked_damage(damage,carnage,0.25) + (1+quake if quake else 0)
	if wave or splash: world.emit_blast(victim.pos,"shockwave")
	for other: Enemy in world.enemies:
		if not nearby(victim,other,radius): continue
		var dealt := damage if wave else 0
		if victim.pos.distance_squared_to(other.pos) <= RADIUS*RADIUS:
			if spray: other.wound(other.bleeds,id,world.tick,1+spray)
			if cloud: other.wound(other.poisons,id,world.tick,1+cloud)
			dealt += splash
		if dealt: world.deal_damage(id,other,dealt,"",true)

func stop_attack(enemy: Enemy, delay: int):
	enemy.strike_at = 0
	enemy.swing_target = 0
	enemy.next_attack = maxi(enemy.next_attack,world.tick+delay)
	enemy.interrupted_until = world.tick+16

func melee_kill(p: Dictionary, learned: Array, dagger: bool, bleeding: bool, poisoned: bool):
	if "reap" in learned:
		var rank := learned.count("reap")
		Economy.restore_stamina(p,2+rank)
		p.hp = mini(p.max_hp,p.hp+1+rank)
	if dagger and poisoned and "venom_feed" in learned:
		p.hp = mini(p.max_hp,p.hp+learned.count("venom_feed"))
	if bleeding and "hot_blood" in learned and world.tick < p.get("skill_ready",0):
		p.skill_ready = maxi(world.tick,p.skill_ready-SECOND*learned.count("hot_blood"))
	var recovery := learned.count("vigil") + (learned.count("backstep") if dagger else 0)
	if recovery and world.tick < p.dodge_ready:
		p.dodge_ready = maxi(world.tick,p.dodge_ready-SECOND*recovery)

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
	if "ferryman" in p.talents and p.hp*2 <= p.max_hp and not p.get("bone_shield",false) and world.tick >= p.get("ferryman_ready",0):
		p.bone_shield = true
		p.ferryman_ready = world.tick + (55-10*p.talents.count("ferryman"))*SECOND
	if p.get("bone_shield",false):
		p.bone_shield = false
		world.emit_battle_sound("block",p.p)
		world.tell_player(id,"Kościany pancerz pochłonął cios.")
		var ranks: Array = p.talents
		if "grave" in ranks: p.grave_until = world.tick + (1+ranks.count("grave"))*SECOND
		if "ossuary" in ranks: p.hp = mini(p.max_hp,p.hp+ranks.count("ossuary"))
		if "bargain" in ranks: p.mana = mini(p.max_mana,p.mana+ranks.count("bargain"))
		var bone := ranks.count("bone")
		if bone > 1: Economy.restore_stamina(p,4*(bone-1))
		var entomb := ranks.count("entomb")
		var thorns := ranks.count("thorns")
		if thorns or entomb:
			var shards := ranked_damage(Economy.spell_damage(p),thorns) if thorns else 0
			world.emit_blast(p.p,"corpse")
			for foe: Enemy in world.enemies:
				if not foe.available_for(id): continue
				if foe.hp <= 0 or p.p.distance_squared_to(foe.pos) > RADIUS*RADIUS or not world.clear_path(p.p,foe.pos): continue
				if entomb and can_disable(foe):
					foe.pinned_until = maxi(foe.pinned_until,world.tick+entomb*SECOND)
				if shards: world.deal_damage(id,foe,shards,"",true)
		if "revenant" in ranks and attacker.hp > 0 and world.clear_path(p.p,attacker.pos):
			world.emit_blast(attacker.pos,"corpse")
			world.deal_damage(id,attacker,ranked_damage(Economy.spell_damage(p),ranks.count("revenant"),1.0),"magic_hit",true)
		return true
	if "block" not in p.talents or world.tick < p.get("block_ready",0): return false
	if Weapons.compatible_offhand(p.melee_weapon,p.offhand).is_empty(): return false
	var learned: Array = p.talents
	p.block_ready = world.tick + (9-learned.count("block"))*SECOND
	if "aegis" in learned:
		p.aegis_until = world.tick + 30+10*learned.count("aegis")
		Economy.restore_stamina(p,5)
	if "rally" in learned: p.hp = mini(p.max_hp,p.hp+learned.count("rally"))
	world.emit_battle_sound("block",p.p)
	world.tell_player(id,"Parowanie!")
	if attacker.hp > 0 and world.clear_path(p.p,attacker.pos):
		if "shield_bash" in learned and can_disable(attacker):
			stop_attack(attacker,SECOND*(1+learned.count("shield_bash")))
		var reflected := 2
		if "mirror_shield" in learned and Enemy.PROJECTILES.has(attacker.kind):
			reflected += 1+2*learned.count("mirror_shield")
		world.deal_damage(id,attacker,reflected,"",true)
	if "sunburst" in learned:
		defense_wave(id,p.p,learned.count("sunburst"))
	return true

func survive(id: int, p: Dictionary, damage: int) -> bool:
	if damage < p.hp or "lich" not in p.talents or world.tick < p.get("lich_ready",0): return false
	var rank: int = p.talents.count("lich")
	var cost := 5-rank
	if p.mana < cost: return false
	p.lich_ready = world.tick + (70-10*rank)*SECOND
	p.mana -= cost
	p.hp = 1
	world.tell_player(id,"Filakterium uratowało ci życie!")
	return true

func evaded(id: int, attacker: Enemy) -> bool:
	var p: Dictionary = world.players[id]
	var learned: Array = p.get("talents",[])
	if learned.is_empty(): return false
	if world.tick < p.veil_until: return true
	if guarded(id,p,attacker): return true
	if "dodge" not in learned or world.tick < p.dodge_ready: return false
	p.dodge_ready = world.tick + SECOND*(14-2*learned.count("dodge"))
	if "flicker" in learned: p.flicker_until = world.tick + SECOND*(3+2*learned.count("flicker"))
	var message := "Unik!"
	if "veil" in learned:
		var rank := learned.count("veil")
		p.veil_until = world.tick + 30+10*rank
		message += "  ·  Zasłona na %s s" % ["2","2,5","3"][rank-1]
	if "breath" in learned:
		var rank := learned.count("breath")
		p.mana = mini(p.max_mana,p.mana+1+rank)
		Economy.restore_stamina(p,3+2*rank)
	if "mercy" in learned: p.hp = mini(p.max_hp,p.hp+learned.count("mercy"))
	world.emit_battle_sound("block",p.p)
	world.tell_player(id,message)
	if attacker.hp > 0 and ("poison_reply" in learned or "counter" in learned) and world.clear_path(p.p,attacker.pos):
		if "poison_reply" in learned: attacker.wound(attacker.poisons,id,world.tick,1+learned.count("poison_reply"))
		if "counter" in learned: world.deal_damage(id,attacker,1+learned.count("counter"),"",true)
	var blades := learned.count("shadow_blades")
	var damage := 2*blades
	if "consecrate" in learned: damage += 1+2*learned.count("consecrate")
	defense_wave(id,p.p,damage,learned.count("war_cry"),learned.count("smoke"),blades > 0)
	return true

func defense_wave(id: int, center: Vector2, damage: int, pin := 0, slow := 0, poison := false):
	if not (damage or pin or slow): return
	world.emit_blast(center,"shockwave")
	for foe: Enemy in world.enemies:
		if not foe.available_for(id): continue
		if foe.hp <= 0 or center.distance_squared_to(foe.pos) > RADIUS*RADIUS or not world.clear_path(center,foe.pos):
			continue
		if pin and can_disable(foe): foe.pinned_until = maxi(foe.pinned_until,world.tick+SECOND*pin)
		if slow: foe.chill_until = maxi(foe.chill_until,world.tick+SECOND*slow)
		if poison: foe.wound(foe.poisons,id,world.tick,2)
		if damage: world.deal_damage(id,foe,damage,"",true)
