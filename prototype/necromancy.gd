extends RefCounted

# The server simulates guards at 20 Hz. Negative combatant IDs never overlap
# network peers. Companions are neither player records nor enemy spawns.
const Paths := preload("res://skill_paths.gd")
const Classes := preload("res://hero_classes.gd")
const Economy := preload("res://economy.gd")
const Enemy := preload("res://trakt_enemy.gd")
const Cave := preload("res://cave.gd")
const Town := preload("res://town.gd")
const COST := 3
const COUNT := 2
const DURATION := 600
const COOLDOWN := 300
const HEALTH := 5
const RISE := 8
const REACH := 1.5
const NOTICE := 5.5
const LEASH := 10.0
const WINDUP := 9
const RECOVERY := 26

const GuardNavigation := preload("res://guard_navigation.gd")
var nav: GuardNavigation
var world: Node
var units := {}
var focus := {}
var serial := 0

func _init(game: Node):
	world = game
	nav = GuardNavigation.new(game)

static func guard_damage(p: Dictionary) -> int:
	return ceili(Economy.spell_damage(p)*0.5)

func cast(id: int) -> bool:
	if not world.may_attack(id): return false
	var p: Dictionary = world.players[id]
	if Classes.id(p) != "necromancer" or p.mana < COST or world.tick < p.get("summon_ready",0): return false
	dismiss(id)
	p.mana -= COST
	p.cast = world.tick + 10
	p.summon_ready = world.tick + int(Paths.value(p,"army_clock",COOLDOWN/20.0)*20)
	p.summon_until = world.tick + int(Paths.value(p,"army_bind",DURATION/20.0)*20)
	p.summon_limit = int(Paths.value(p,"army_legion",COUNT))
	var health := int(Paths.value(p,"army_armor",HEALTH))
	var shield := int(Paths.value(p,"army_bulwark")*20)
	if shield: p.shield_until = maxi(p.get("shield_until",0),world.tick+shield)
	p.attack_serial += 1
	p.gesture = &"cast"
	p.gesture_until = p.cast
	for i in p.summon_limit:
		serial -= 1
		var side: int = [-1,1,-2,2,0][i]
		units[serial] = {"id":serial,"owner":id,"anchor":p.p,"heading":p.facing,"side":side,"p":formation(p,side),
			"facing":p.facing,"motion":&"idle","hp":health,"max_hp":health,"target":null,
			"rise":world.tick+RISE,"strike":0,"ready":0,"attacking":0,"hurt":0}
	world.emit_battle_sound("spell",p.p)
	return true

func dismiss(id: int):
	for key in units.keys():
		if units[key].owner == id: units.erase(key)
	focus.erase(id)
	if world.players.has(id): world.players[id].erase("summon_until")

func hit(id: int, amount: int):
	if not units.has(id): return
	var guard: Dictionary = units[id]
	guard.hp = maxi(0,guard.hp-amount)
	world.emit_battle_sound("block",guard.p)
	if guard.hp == 0:
		units.erase(id)
		var p: Dictionary = world.players.get(guard.owner,{})
		var burst := Paths.value(p,"army_burst")
		if burst > 0 and p.hp > 0 and not Town.safe(guard.p):
			world.emit_blast(guard.p,"corpse")
			for foe in world.skills.around(guard.p,2.5,guard.owner):
				world.deal_damage(guard.owner,foe,ceili(Economy.spell_damage(p)*burst/100.0),"",true)
		for other in units.values():
			if other.owner == guard.owner: return
		dismiss(guard.owner)
	elif not guard.strike:
		guard.hurt = world.tick + 4
		guard.motion = &"hurt"

func mark(id: int, enemy: Enemy):
	if world.players[id].has("summon_until") and enemy.hp > 0:
		focus[id] = enemy

func owns(id: int, target: int) -> bool:
	return target == id or (target < 0 and units.has(target) and units[target].owner == id)

func snapshot(public: Dictionary):
	for guard in units.values():
		var entry: Dictionary = public[guard.owner]
		if not entry.has("summons"): entry.summons = []
		entry.summons.append({"id":guard.id,"p":guard.p,"rising":maxi(0,guard.rise-world.tick),"motion":guard.motion,
			"facing":guard.facing,"hp":guard.hp,"max_hp":guard.max_hp})

func private_snapshot(view: Dictionary, entry: Dictionary):
	if Classes.id(view) != "necromancer": return
	view.summons = entry.get("summons",[])
	view.summon_time = maxi(0,view.get("summon_until",0)-world.tick)
	view.summon_cooldown = maxi(0,view.get("summon_ready",0)-world.tick)

# Keep the middle of the player's sightline free. Fold the formation in
# near walls and doorways rather than spawning on the other side.
func formation(p: Dictionary, side: int) -> Vector2:
	return slot(p.p,p.facing,side)

func slot(origin: Vector2, heading: float, side: int) -> Vector2:
	var forward := Vector2(sin(heading),cos(heading))
	var flank := Vector2(-forward.y,forward.x)*signi(side)
	var preferred := forward*2.45 + flank*1.55
	if absi(side) == 2: preferred = flank*1.9-forward*0.65
	elif side == 0: preferred = -forward*2.15
	if nav.clear(origin,origin+preferred): return origin+preferred
	if side == 0:
		for offset: Vector2 in [-forward*1.1,forward*1.3,forward.orthogonal()*2.8]:
			if nav.clear(origin,origin+offset): return origin+offset
	else:
		if absi(side) == 2: forward = -forward
		for offset: Vector2 in [forward*1.5+flank*0.60,forward*0.55+flank,flank,-forward*0.85+flank*0.6,forward*1.1]:
			if nav.clear(origin,origin+offset): return origin+offset
	# Tight corners can block an entire flank. Use the open side of the
	# passage instead of spawning at the owner's exact position.
	for i in 8:
		var point := origin + preferred.rotated(i*TAU/8)*0.82
		if nav.clear(origin,point): return point
	return origin

func advance():
	for key in units.keys():
		# Dismissing an owner removes every guard from this iteration.
		if not units.has(key): continue
		var guard: Dictionary = units[key]
		var id: int = guard.owner
		var p: Dictionary = world.players.get(id,{})
		if p.is_empty() or p.hp <= 0 or world.tick >= p.get("summon_until",0) or Town.safe(p.p):
			dismiss(id)
			continue
		act(guard,p)

func strike(guard: Dictionary, p: Dictionary, target: Enemy):
	var damage := guard_damage(p)
	if focus.get(guard.owner) == target: damage += int(Paths.value(p,"army_mark"))
	world.deal_damage(guard.owner,target,damage,"hit",true)
	if target.hp > 0:
		target.target = guard.id
		var frost := int(Paths.value(p,"army_frost")*20)
		if frost: target.chill_until = maxi(target.chill_until,world.tick+frost)
	else:
		guard.hp = mini(guard.max_hp,guard.hp+int(Paths.value(p,"army_reap")))
		p.mana = mini(p.max_mana,p.mana+int(Paths.value(p,"army_feast")))

func eligible(guard: Dictionary, anchor: Vector2, enemy: Enemy) -> bool:
	if not enemy or not enemy.available_for(guard.owner) or enemy.hp <= 0 or not world.enemies.has(enemy) or Town.safe(enemy.pos): return false
	if anchor.distance_squared_to(enemy.pos) > LEASH*LEASH: return false
	return world.clear_path(anchor,enemy.pos) and world.clear_path(guard.p,enemy.pos)

func choose(guard: Dictionary, anchor: Vector2) -> Enemy:
	var marked: Enemy = focus.get(guard.owner)
	if eligible(guard,anchor,marked): return marked
	# Don't change sides between two nearby foes every few frames.
	if eligible(guard,anchor,guard.target): return guard.target
	var best: Enemy
	var distance := INF
	for enemy: Enemy in world.enemies:
		if enemy.hp <= 0: continue
		var radius := LEASH if owns(guard.owner,enemy.target) else NOTICE
		var d := anchor.distance_squared_to(enemy.pos)
		if d >= distance or d > radius*radius: continue
		if not eligible(guard,anchor,enemy): continue
		best = enemy
		distance = d
	return best

func act(guard: Dictionary, p: Dictionary):
	var now: int = world.tick
	var target: Enemy = guard.target
	var origin: Vector2 = p.p
	# Regroup on an actual change of floor or a waypoint jump, never because
	# a slow companion fell behind a sprinting player.
	var last: Vector2 = guard.anchor
	if Cave.inside(guard.p) != Cave.inside(origin) or last.distance_squared_to(origin) > 14.0*14.0:
		guard.p = formation(p,guard.side)
		guard.anchor = origin
		guard.heading = p.facing
		guard.facing = p.facing
		guard.strike = 0
		guard.attacking = 0
		guard.target = null
		guard.motion = &"idle"
		guard.erase("detour")
		guard.erase("trail")
		target = null
	# Looking around while standing still must not send the guards running
	# in circles. Turn the formation gradually, and only while travelling.
	if last.distance_squared_to(origin) > 0.0001:
		guard.heading = rotate_toward(guard.heading,p.facing,0.12)
	nav.follow(guard,origin)
	if guard.strike:
		if now < guard.strike: return
		guard.strike = 0
		guard.motion = &"attack"
		guard.attacking = now+6
		guard.ready = now+RECOVERY
		if eligible(guard,origin,target) and guard.p.distance_to(target.pos) <= REACH:
			strike(guard,p,target)
		return
	if now < guard.rise or now < guard.hurt or now < guard.attacking: return
	# Stagger enemy scans. Never keep a reference to a replaced training wave.
	if (now+guard.id)%4 == 0 or (target and not eligible(guard,origin,target)):
		target = choose(guard,origin)
		guard.target = target
	var goal: Vector2
	if target:
		var toward: Vector2 = target.pos-guard.p
		var reach := toward.length()
		if reach <= REACH and reach >= 0.69 and spaced(guard,guard.p):
			guard.facing = atan2(toward.x,toward.y)
			guard.speed = 0.0
			if now >= guard.ready:
				guard.strike = now+WINDUP
				guard.motion = &"windup"
			else: guard.motion = &"idle"
			return
		var front := target.pos.direction_to(origin)
		if front.is_zero_approx(): front = Vector2.DOWN
		var angle := PI if guard.side == 0 else (0.73 if absi(guard.side) == 1 else 1.86)*signi(guard.side)
		goal = target.pos + front.rotated(-angle)*1.12
		if not nav.clear(target.pos,goal):
			goal = target.pos.move_toward(guard.p,1.05)
	else:
		goal = slot(origin,guard.heading,guard.side)
	move_guard(guard,goal,target)

func spaced(guard: Dictionary, at: Vector2, separation := 0.71) -> bool:
	if at.distance_squared_to(guard.anchor) < 0.6: return false
	for other in units.values():
		if other.id != guard.id and other.p.distance_squared_to(at) < separation*separation: return false
	return true

# Slide around the owner, other guards and the enemy instead of trying to
# occupy the same spot. Add a sideways component to break head-on deadlocks.
func avoid(step: Vector2, away: Vector2, radius: float, side: int) -> Vector2:
	var next := away+step
	if next.length_squared() >= radius*radius or step.dot(away) > 0.0: return step
	var normal := away.normalized() if not away.is_zero_approx() else Vector2.RIGHT
	var slide := normal.orthogonal()
	# The rear guard has to round the entire pack. Commit to one side.
	if side != 0 and (slide.dot(step) < -0.01 or (absf(slide.dot(step)) < 0.01 and side < 0)): slide = -slide
	var overlap := maxf(0,radius-away.length())
	return slide*step.length() + normal*overlap

func move_guard(guard: Dictionary, goal: Vector2, target: Enemy):
	var at: Vector2 = guard.p
	var waypoint := nav.corner(guard,goal,target != null)
	var gap := waypoint.distance_to(at)
	var toward_slot := not target and waypoint == goal
	var stopped: bool = guard.motion == &"idle" and toward_slot
	var waiting := toward_slot and gap < 1.5 and not spaced(guard,goal,0.87)
	if waiting or gap < (0.29 if stopped else 0.09):
		guard.motion = &"idle"
		guard.speed = 0.0
		if target: guard.facing = atan2(target.pos.x-at.x,target.pos.y-at.y)
		else: guard.facing = guard.heading
		return
	# Continuous pursuit settles at the owner's speed. Different start/stop
	# distances prevent a walk/idle loop during slow corrections near a slot.
	var speed := minf(7.5,maxf(1.05,gap*4.5+(2.0 if target else 0.0)))
	guard.speed = move_toward(guard.get("speed",0.0),speed,2.4)
	var length := minf(gap,world.STEP*guard.speed)
	var direct := at.direction_to(waypoint)*length
	var step := avoid(direct,at-guard.anchor,0.94,guard.side)
	for other in units.values():
		if other.id == guard.id: continue
		# Take turns in narrow passages. A guard already near the exit
		# has priority, then the first summoned if both are level.
		if not target and not toward_slot and (at+step).distance_squared_to(other.p) < 0.67:
			var lead: float = at.distance_to(guard.anchor)-other.p.distance_to(guard.anchor)
			if lead > 0.1 or (absf(lead) <= 0.1 and guard.id < other.id):
				guard.motion = &"idle"
				guard.speed = 0.0
				return
			continue
		step = avoid(step,at-other.p,0.86,guard.side)
	if target: step = avoid(step,at-target.pos,0.78,guard.side)
	step = step.limit_length(length)
	if not nav.clear(at,at+step):
		# Edge contact can block just the start of an otherwise clear cast.
		# Test short, forward-facing steps to peel away from the obstruction.
		step = Vector2.ZERO
		for angle in [0.0,0.35,-0.35,0.85,-0.85]:
			var candidate := direct.rotated(angle)
			if nav.clear(at,at+candidate):
				step = candidate
				break
		if step.is_zero_approx():
			guard.motion = &"idle"
			guard.speed = 0.0
			return
	guard.p = at+step
	guard.motion = &"run" if guard.speed > 1.45 else &"walk"
	guard.facing = atan2(step.x,step.y)
