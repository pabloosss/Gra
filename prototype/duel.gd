extends RefCounted

# Per-player server state. No timers, targets or input queues go into the save.
const Style := preload("res://combat_style.gd")
const Economy := preload("res://economy.gd")
const Classes := preload("res://hero_classes.gd")
const Weapons := preload("res://weapon_data.gd")
const Enemy := preload("res://trakt_enemy.gd")
const Town := preload("res://town.gd")
const Cave := preload("res://cave.gd")
const BUFFER := 4
const STEP_TICKS := 5

class State:
	var draw := -1
	var fire := false
	var item := ""
	var queued := false
	var angle := 0.0
	var pitch := 0.0
	var charged := false
	var guard := false
	var perfect_until := 0
	var defense_ready := 0
	var counter_until := 0
	var evade_until := 0
	var evade_origin := Vector2.ZERO
	var evade_step := Vector2.ZERO
	var evade_used := false
	var stacks := 0
	var stacks_until := 0
	var harvest_ready := 0
	var note := ""
	var note_until := 0
	var reaction_until := 0
	var power_until := 0
	var combat_until := 0

var world: Node
var states := {}

func _init(game: Node):
	world = game

func state(id: int) -> State:
	if not states.has(id): states[id] = State.new()
	return states[id]

func clear_actor(id: int):
	states.erase(id)

func cancel(id: int):
	if not states.has(id): return
	var s := state(id)
	s.draw = -1
	s.queued = false
	s.guard = false

func note(s: State, key: String):
	s.note = key
	s.note_until = world.tick+19
	s.combat_until = world.tick+80

func engage(id: int):
	if id > 0 and world.players.has(id):
		state(id).combat_until = world.tick+80

func snapshot(id: int, view: Dictionary):
	if not states.has(id): return
	var s := state(id)
	var now: int = world.tick
	view.combat_ticks = maxi(0,s.combat_until-now)
	view.defense_ticks = maxi(0,s.defense_ready-now)
	view.riposte_ticks = maxi(0,s.counter_until-now)
	if now < s.stacks_until: view.momentum = s.stacks
	if s.guard: view.guarding = true
	if now < s.note_until: view.combat_note = s.note
	if now < s.reaction_until: view.reaction_ticks = s.reaction_until-now
	if now < s.power_until: view.power_hit = true

func busy(id: int) -> bool:
	if not states.has(id): return false
	var s := state(id)
	return s.draw >= 0 or s.queued or s.guard

func begin(id: int, fire: bool) -> bool:
	var p: Dictionary = world.players.get(id,{})
	if p.is_empty() or p.hp <= 0 or Town.safe(p.p): return false
	var s := state(id)
	if busy(id): return false
	s.item = p.get("melee_weapon","")
	s.fire = fire
	# A held button cannot bank a heavy strike during another attack.
	s.draw = maxi(maxi(world.tick,s.evade_until),maxi(p.next,p.cast))
	s.combat_until = world.tick+80
	return true

func release(id: int, yaw: float, vertical: float, allow_power := true) -> bool:
	if not states.has(id): return false
	var s := state(id)
	if s.draw < 0: return false
	var start := s.draw
	s.draw = -1
	var p: Dictionary = world.players.get(id,{})
	if p.is_empty() or p.hp <= 0 or Town.safe(p.p) or s.item != p.get("melee_weapon",""): return false
	if not is_finite(yaw) or not is_finite(vertical) or world.tick < start-BUFFER: return false
	s.angle = wrapf(yaw,-PI,PI)
	s.pitch = clampf(vertical,-1.2,1.2)
	s.charged = allow_power and world.tick-start >= Style.charge_ticks(Classes.id(p))
	if world.tick < start:
		s.queued = true
		return true
	return commit(id,p,s)

func commit(id: int, p: Dictionary, s: State) -> bool:
	s.queued = false
	if not world.may_attack(id) or s.item != p.get("melee_weapon",""): return false
	var serial: int = p.attack_serial
	if s.fire:
		var direction := -Basis.from_euler(Vector3(s.pitch,s.angle,0)).z
		world.launch(id,direction,s.charged)
	else:
		world.attack(id,s.angle,s.pitch,s.charged)
	return p.attack_serial != serial

func advance(id: int, p: Dictionary):
	if not states.has(id): return
	if p.hp <= 0 or Town.safe(p.p):
		clear_actor(id)
		return
	var s := state(id)
	if s.draw >= 0 and s.item != p.get("melee_weapon",""): cancel(id)
	if s.queued and world.may_attack(id): commit(id,p,s)
	if s.guard:
		s.combat_until = world.tick+80
		p.rest_until = world.tick+8
		# Paying the exact entry cost still buys the entire parry window.
		if world.tick >= s.perfect_until:
			p.stamina = maxf(0,p.stamina-0.045)
			if p.stamina <= 0.0: break_guard(s)

func movement(id: int, p: Dictionary, step: Vector2) -> Vector2:
	if not states.has(id): return step
	var s := state(id)
	if world.tick <= s.evade_until and not s.evade_step.is_zero_approx():
		# The normal player sweep still resolves walls in crypt.gd.
		var end: Vector2 = p.p + s.evade_step
		if Town.safe(end) or Cave.inside(end) != Cave.inside(p.p) or (Cave.inside(end) and not world.cave.walkable(end)):
			return Vector2.ZERO
		return s.evade_step
	if s.guard: return step*0.52
	if s.draw >= 0 and world.tick-s.draw >= 4: return step*0.72
	return step

func sprint_allowed(id: int) -> bool:
	if not states.has(id): return true
	var s := state(id)
	return not s.guard and world.tick > s.evade_until and s.draw < 0

func shield(p: Dictionary) -> bool:
	return not Weapons.compatible_offhand(p.get("melee_weapon",""),p.get("offhand","")).is_empty()

func defend(id: int, pressed: bool, yaw: float, direction: Vector2) -> bool:
	if not world.players.has(id): return false
	var s := state(id)
	if not pressed:
		s.guard = false
		return true
	var p: Dictionary = world.players[id]
	if p.hp <= 0 or Town.safe(p.p) or not is_finite(yaw) or not direction.is_finite(): return false
	if s.guard or world.tick < s.defense_ready: return false
	var kind := Classes.id(p)
	var dodge := kind in ["rogue","ranger"]
	var cost := Style.defense_cost(kind)
	if p.stamina < cost:
		note(s,"stamina")
		return false
	cancel(id)
	p.stamina -= cost
	p.rest_until = world.tick+8
	p.facing = wrapf(yaw+PI,-PI,PI)
	s.combat_until = world.tick+80
	if dodge:
		var path := direction.normalized()
		if path.is_zero_approx():
			path = (Vector2.RIGHT if kind == "rogue" else Vector2.DOWN).rotated(-yaw)
		s.evade_origin = p.p
		s.evade_step = path*(1.55 if kind == "rogue" else 2.05)/STEP_TICKS
		s.evade_until = world.tick+STEP_TICKS
		s.evade_used = false
		s.defense_ready = world.tick+(23 if kind == "rogue" else 30)
		world.emit_battle_sound("evade",p.p)
		world.emit_combat_fx("evade",p.p,p.p+s.evade_step*STEP_TICKS,kind)
	else:
		s.guard = true
		s.perfect_until = world.tick+(7 if kind == "knight" else 5)
		s.defense_ready = world.tick+16
	return true

func break_guard(s: State):
	s.guard = false
	s.defense_ready = world.tick+22
	note(s,"break")

func reward(id: int, p: Dictionary, s: State, origin: Vector2, dodge: bool):
	s.counter_until = world.tick+Style.COUNTER
	s.reaction_until = world.tick+6
	var kind := Classes.id(p)
	if kind in ["mage","barbarian"]:
		s.stacks = 2
		s.stacks_until = world.tick+80
	if kind in ["mage","necromancer"]: p.mana = mini(p.max_mana,p.mana+2)
	if kind == "necromancer":
		for unit: Dictionary in world.necromancy.units.values():
			if unit.owner == id: unit.hp = mini(unit.max_hp,unit.hp+1)
	Economy.restore_stamina(p,Style.defense_cost(kind)+4)
	note(s,"evade" if dodge else "parry")
	if not dodge:
		world.emit_battle_sound("parry",p.p)
		world.emit_combat_fx("parry",origin,p.p,kind)

# A step that physically leaves the attack arc must also earn the counter.
func avoided(id: int, enemy: Enemy):
	if not states.has(id): return
	var s := state(id)
	if s.evade_used or world.tick > s.evade_until or s.evade_step.is_zero_approx(): return
	if enemy.pos.distance_to(s.evade_origin) > enemy.attack_reach() or not world.clear_path(enemy.pos,s.evade_origin): return
	var p: Dictionary = world.players.get(id,{})
	if p.is_empty() or p.hp <= 0 or Town.safe(p.p): return
	s.evade_used = true
	reward(id,p,s,enemy.pos,true)

# Return the damage left after active defense, before passive talent checks.
func mitigate(id: int, p: Dictionary, origin: Vector2, damage: int) -> int:
	var s := state(id)
	s.combat_until = world.tick+80
	if world.tick <= s.evade_until and not s.evade_step.is_zero_approx():
		if not s.evade_used:
			s.evade_used = true
			reward(id,p,s,origin,true)
		return 0
	if not s.guard: return damage
	var forward := Vector2(sin(p.facing),cos(p.facing))
	if forward.dot((origin-p.p).normalized()) < 0.26: return damage
	if world.tick < s.perfect_until:
		s.perfect_until = 0
		reward(id,p,s,origin,false)
		return 0
	var cost := 2+damage
	if p.stamina < cost:
		break_guard(s)
		p.stamina = 0.0
		return damage
	p.stamina -= cost
	p.rest_until = world.tick+16
	s.reaction_until = world.tick+4
	note(s,"block")
	world.emit_battle_sound("block",p.p)
	if Classes.id(p) == "knight" and shield(p): return 0
	return floori(damage*0.5)

# Only the primary blow carries these modifiers. Talent echoes, side shots,
# minions and damage over time neither spend nor return class resources.
func spend(id: int, p: Dictionary, stamina: int, mana: int, heavy: bool) -> Dictionary:
	var s := state(id)
	var kind := Classes.id(p)
	var spark: bool = p.mana < mana
	if spark and kind not in ["mage","necromancer"]:
		note(s,"mana")
		return {}
	if spark:
		heavy = false
		stamina = Style.SPARK_COST
		mana = 0
	if heavy: stamina += Style.POWER_COST
	if p.stamina < stamina:
		note(s,"stamina")
		return {}
	cancel(id)
	p.stamina -= stamina
	p.mana -= mana
	if stamina > 0: p.rest_until = world.tick+8
	var stacks := s.stacks if world.tick < s.stacks_until else 0
	var counter: bool = world.tick < s.counter_until
	s.counter_until = 0
	if heavy: s.stacks = 0
	s.combat_until = world.tick+80
	return {"style":kind,"power":heavy,"counter":counter,"stacks":stacks,"spark":spark,
		"origin":p.p,"magic":mana > 0 or spark,"shield":shield(p)}

func bonus(move: Dictionary, victim: Enemy, damage: int) -> int:
	var kind: String = move.style
	var extra := 0
	if move.get("legend","") == "dusk_dagger" and victim.hp*2 <= victim.max_health():
		extra += 2
	if move.counter: extra += damage if kind == "knight" else ceili(damage*0.5)
	if not move.power: return extra
	extra += ceili(damage*0.5)
	match kind:
		"barbarian","mage": extra += move.stacks
		"knight": extra += int(move.shield)
		"ranger": extra += floori(damage*0.5) if move.get("bow",false) else 0
		"rogue":
			var back := Vector2(sin(victim.facing),cos(victim.facing)).dot(victim.pos.direction_to(move.origin)) < -0.3
			if back or move.counter:
				extra += ceili(damage*0.75)
				move.flank = back
	return extra

func stagger(victim: Enemy, duration: int) -> bool:
	if victim.hp <= 0 or not world.effects.can_disable(victim) or world.tick < victim.stagger_ready: return false
	world.effects.stop_attack(victim,duration+4)
	victim.stagger_until = world.tick+duration
	victim.stagger_ready = world.tick+46
	victim.motion = "hurt"
	return true

func splash(id: int, target: Enemy, amount: int, radius: float, limit: int):
	var candidates: Array[Enemy] = world.skills.around(target.pos,radius,id)
	candidates.erase(target)
	candidates.sort_custom(func(a,b): return target.pos.distance_squared_to(a.pos) < target.pos.distance_squared_to(b.pos))
	for i in mini(limit,candidates.size()):
		world.deal_damage(id,candidates[i],amount,"",true)

func pierce(id: int, target: Enemy, shot: Dictionary, amount: int) -> bool:
	var start: Vector3 = shot.p
	var ray: Vector3 = shot.v.normalized()
	var along := (Vector2(ray.x,ray.z)).dot(target.pos-Vector2(start.x,start.z))
	var reach := minf(shot.remaining,maxf(along,0)+7.0)
	var end := start + ray*reach
	var wall: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(start,end))
	if not wall.is_empty(): end = wall.position
	var next: Enemy = world.projectile_target(start,end,target,shot.get("origin",Vector2.INF),id)
	if not next or (next.pos-target.pos).dot(Vector2(ray.x,ray.z)) <= 0: return false
	if target.pos.distance_squared_to(next.pos) > 49.0: return false
	world.deal_damage(id,next,amount,"arrow_hit",true)
	return true

# Only a direct weapon hit carries the original move. Side shots, free Spark,
# summoned units and secondary damage cannot trigger another weapon effect.
func legendary_hit(id: int, p: Dictionary, target: Enemy, move: Dictionary, amount: int, shot: Dictionary):
	match move.legend:
		"pyre_axe":
			if not move.power: splash(id,target,ceili(amount*0.4),2.0,1)
		"oath_blade":
			if move.counter:
				p.hp = mini(p.max_hp,p.hp+1)
				Economy.restore_stamina(p,3)
		"star_staff":
			if move.power: p.mana = mini(p.max_mana,p.mana+2)
		"thorn_bow":
			if not move.power and pierce(id,target,shot,ceili(amount*0.6)):
				note(state(id),"pierce")
		"grave_wand":
			if target.hp == 0:
				p.hp = mini(p.max_hp,p.hp+1)
				p.mana = mini(p.max_mana,p.mana+2)

func landed(id: int, victim: Enemy, move: Dictionary, amount: int, shot := {}):
	var p: Dictionary = world.players.get(id,{})
	if p.is_empty() or p.hp <= 0: return
	if move.has("legend"): legendary_hit(id,p,victim,move,amount,shot)
	var s := state(id)
	var kind: String = move.style
	if move.magic and kind in ["mage","necromancer"]:
		p.mana = mini(p.max_mana,p.mana+(2 if move.spark else 1))
	if move.spark: note(s,"siphon")
	if move.counter: note(s,"counter")
	if not move.power:
		if kind in ["barbarian","mage"]:
			s.stacks = mini(2,s.stacks+1) if world.tick < s.stacks_until else 1
			s.stacks_until = world.tick+80
		return
	s.power_until = world.tick+6
	var feedback := "counter" if move.counter else "power"
	world.emit_combat_fx("power",move.origin,victim.pos,kind)
	match kind:
		"barbarian":
			splash(id,victim,ceili(amount*0.6),2.6,2)
			if move.stacks == 2 and stagger(victim,9): feedback = "stagger"
		"knight":
			if stagger(victim,15 if move.shield else 9): feedback = "stagger"
		"ranger":
			if move.get("bow",false) and pierce(id,victim,shot,ceili(amount*0.8)): feedback = "pierce"
		"rogue":
			if move.get("flank",false): feedback = "flank"
			if victim.hp == 0: s.defense_ready = 0
		"mage":
			splash(id,victim,ceili(amount*0.5),2.2+0.5*move.stacks,1+move.stacks)
			if move.stacks == 2: p.mana = mini(p.max_mana,p.mana+1)
		"necromancer":
			world.necromancy.mark(id,victim)
			for unit: Dictionary in world.necromancy.units.values():
				if unit.owner == id: unit.ready = maxi(world.tick,unit.ready-12)
			if p.hp < p.max_hp and world.tick >= s.harvest_ready:
				p.hp += 1
				s.harvest_ready = world.tick+100
				feedback = "heal"
	note(s,feedback)
