extends RefCounted

# The server simulates guards at 20 Hz. Negative combatant IDs never overlap
# network peers. Companions are neither player records nor enemy spawns.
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

var world: Node
var units := {}
var focus := {}
var serial := 0

func _init(game: Node):
	world = game

static func guard_damage(p: Dictionary) -> int:
	return ceili(Economy.spell_damage(p)*0.5)

func cast(id: int) -> bool:
	if not world.may_attack(id): return false
	var p: Dictionary = world.players[id]
	if Classes.id(p) != "necromancer" or p.mana < COST or world.tick < p.get("summon_ready",0): return false
	dismiss(id)
	p.mana -= COST
	p.cast = world.tick + 10
	p.summon_ready = world.tick + COOLDOWN
	p.summon_until = world.tick + DURATION
	p.attack_serial += 1
	p.gesture = &"cast"
	p.gesture_until = p.cast
	for i in COUNT:
		serial -= 1
		var side := -1 if i == 0 else 1
		units[serial] = {"id":serial,"owner":id,"side":side,"p":formation(p,side),
			"facing":p.facing,"motion":&"idle","hp":HEALTH,"target":null,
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
		entry.summons.append({"id":guard.id,"p":guard.p,"motion":guard.motion,
			"facing":guard.facing,"hp":guard.hp,"max_hp":HEALTH})

func private_snapshot(view: Dictionary, entry: Dictionary):
	if Classes.id(view) != "necromancer": return
	view.summons = entry.get("summons",[])
	view.summon_time = maxi(0,view.get("summon_until",0)-world.tick)
	view.summon_cooldown = maxi(0,view.get("summon_ready",0)-world.tick)

func walkable(start: Vector2, dest: Vector2) -> bool:
	if Town.safe(dest) or Cave.inside(start) != Cave.inside(dest): return false
	if Cave.inside(dest) and not world.cave.walkable(dest): return false
	return world.clear_path(start,dest)

# Keep the middle of the player's sightline free. Fold the formation in
# near walls and doorways rather than spawning on the other side.
func formation(p: Dictionary, side: int) -> Vector2:
	var forward := Vector2(sin(p.facing),cos(p.facing))
	var flank := Vector2(-forward.y,forward.x)*side
	var point: Vector2 = p.p + forward*2.45 + flank*1.55
	if walkable(p.p,point): return point
	for offset: Vector2 in [flank,forward*0.8+flank*0.45,flank*0.5,-forward*0.75+flank*0.4]:
		if walkable(p.p,p.p+offset): return p.p+offset
	return p.p

func advance():
	for key in units.keys():
		# Dismissing an owner removes both guards from this iteration.
		if not units.has(key): continue
		var guard: Dictionary = units[key]
		var id: int = guard.owner
		var p: Dictionary = world.players.get(id,{})
		if p.is_empty() or p.hp <= 0 or world.tick >= p.get("summon_until",0) or Town.safe(p.p):
			dismiss(id)
			continue
		act(guard,p)

func eligible(guard: Dictionary, anchor: Vector2, enemy: Enemy) -> bool:
	if not enemy or enemy.hp <= 0 or not world.enemies.has(enemy) or Town.safe(enemy.pos): return false
	if anchor.distance_squared_to(enemy.pos) > LEASH*LEASH: return false
	return world.clear_path(anchor,enemy.pos) and world.clear_path(guard.p,enemy.pos)

func choose(guard: Dictionary, anchor: Vector2) -> Enemy:
	var marked: Enemy = focus.get(guard.owner)
	if eligible(guard,anchor,marked): return marked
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
	if guard.p.distance_squared_to(p.p) > 14.0*14.0:
		# Regroup after a waypoint or a change of floor, cancelling pending hits.
		guard.p = formation(p,guard.side)
		guard.strike = 0
		guard.attacking = 0
		target = null
		guard.target = null
	if guard.strike:
		if now < guard.strike: return
		guard.strike = 0
		guard.motion = &"attack"
		guard.attacking = now+6
		guard.ready = now+RECOVERY
		if eligible(guard,p.p,target) and guard.p.distance_to(target.pos) <= REACH:
			var damage := guard_damage(p)
			world.deal_damage(guard.owner,target,damage,"hit",true)
			if target.hp > 0: target.target = guard.id
		return
	if now < guard.rise or now < guard.hurt or now < guard.attacking: return
	# Stagger enemy scans. Never keep a reference to a replaced training wave.
	if (now+guard.id)%4 == 0 or (target and not eligible(guard,p.p,target)):
		target = choose(guard,p.p)
		guard.target = target
	var goal: Vector2
	if target:
		var toward: Vector2 = target.pos-guard.p
		if toward.length_squared() > 0.0001: guard.facing = atan2(toward.x,toward.y)
		if toward.length_squared() <= REACH*REACH and now >= guard.ready:
			guard.strike = now+WINDUP
			guard.motion = &"windup"
			return
		var front := target.pos.direction_to(p.p)
		if front.is_zero_approx(): front = Vector2.DOWN
		goal = target.pos + front*0.82 + front.orthogonal()*guard.side*0.79
		if not walkable(guard.p,goal): goal = target.pos
	else:
		goal = formation(p,guard.side)
	var at: Vector2 = guard.p
	if at.distance_squared_to(goal) < 0.06:
		guard.motion = &"idle"
		if not target: guard.facing = p.facing
		return
	var running := at.distance_squared_to(goal) > 1.5
	var step: float = world.STEP * (7.5 if running else 3.2)
	var next := at.move_toward(goal,step)
	if not walkable(at,next):
		# A wall can separate the guard from its owner's current formation.
		var waypoint: Vector2 = world.cave.route_point(at,p.p) if Cave.inside(at) else p.p
		next = at.move_toward(waypoint,step)
		if not walkable(at,next): next = at
	if next == at:
		guard.motion = &"idle"
		return
	guard.p = next
	guard.motion = &"run" if running else &"walk"
	guard.facing = atan2(next.x-at.x,next.y-at.y)
