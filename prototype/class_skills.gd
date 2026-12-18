extends RefCounted

const Classes := preload("res://hero_classes.gd")
const Necromancy := preload("res://necromancy.gd")
const Economy := preload("res://economy.gd")
const Enemy := preload("res://trakt_enemy.gd")
const Cave := preload("res://cave.gd")
const Town := preload("res://town.gd")

# Durations are in 20 Hz server ticks. A profession stays with the character
# even when changing weapons or using another appearance.
const SKILLS := {
	"barbarian":{"name":"Krwawy wir","cost":5,"resource":"stamina","cooldown":140,
		"description":"Tniesz wszystkich w promieniu 4 m. Rany krwawią przez 3 s."},
	"knight":{"name":"Święta tarcza","cost":4,"resource":"stamina","cooldown":180,
		"description":"Przez 2 s odpierasz ciosy. Fala w promieniu 4 m\nprzerywa ataki zwykłych wrogów."},
	"mage":{"name":"Łańcuch błyskawic","cost":4,"resource":"mana","cooldown":140,
		"description":"Wskaż wroga do 14 m. Piorun przeskoczy do 3 razy,\nza każdym razem na innego wroga w promieniu 5 m."},
	"ranger":{"name":"Grad strzał","cost":4,"resource":"stamina","cooldown":160,
		"description":"Wskaż wroga do 16 m. Trzy salwy spadają w to samo miejsce\ni przyszpilają zwykłych wrogów w promieniu 3,2 m."},
	"rogue":{"name":"Skok cienia","cost":4,"resource":"stamina","cooldown":120,
		"description":"Doskok do celu w zasięgu 8 m. Cięcie zatruwa ofiarę na 4 s."},
	"necromancer":{"name":"Straż umarłych","cost":Necromancy.COST,"resource":"mana","cooldown":Necromancy.COOLDOWN,
		"description":"Przyzywasz dwa szkielety na 30 s. Atakując wroga, wskazujesz im cel."},
}

const REACH := {"mage":14.0,"ranger":16.0,"rogue":8.0}
const CUES := {"barbarian":"heavy_swing","knight":"block","mage":"spell","ranger":"bow","rogue":"quick_swing"}
const RAIN_STEP := 13
var world: Node
var rain := {}

func _init(game: Node):
	world = game

static func tooltip(p: Dictionary) -> String:
	var kind := Classes.id(p)
	var spec: Dictionary = SKILLS[kind]
	var amount := damage(p)
	var result := "%d pkt obrażeń" % amount
	match kind:
		"barbarian": result += " + 3 od krwawienia"
		"ranger": result = "3 × %d pkt obrażeń" % amount
		"rogue": result += " + 4 od trucizny"
		"mage": result += " w pierwszy cel, potem o 1 mniej (min. 1)"
		"necromancer": result = "Cios szkieletu · %d" % amount
	return "[3] %s   ·   %d pkt %s   ·   Odnowienie %d s\n%s\n%s   ·   %s" % [
		spec.name,spec.cost,"many" if spec.resource == "mana" else "kondycji",spec.cooldown/20.0,
		spec.description,Economy.NAMES[Classes.stat(p)],result]

static func damage(p: Dictionary) -> int:
	if Classes.id(p) == "necromancer": return Necromancy.guard_damage(p)
	var attr := Classes.stat(p)
	var power := Economy.spell_damage(p) if attr == "spell_power" else Economy.physical_power(p,attr)
	var weapon: String = p.get("melee_weapon","")
	if Economy.WeaponData.scaling(weapon) == attr:
		power += int(Economy.WeaponData.stats(weapon).damage)
	match Classes.id(p):
		"barbarian": return power + 1
		"mage","rogue": return power * 2
		"ranger": return ceili(power * 0.6)
		_: return power

func snapshot(view: Dictionary):
	if Classes.id(view) == "necromancer":
		view.skill_cooldown = view.summon_cooldown
	else:
		view.skill_cooldown = maxi(0,view.get("skill_ready",0)-world.tick)
	if view.has("shield_until"): view.shield_ticks = maxi(0,view.shield_until-world.tick)

func clear_actor(id: int):
	rain.erase(id)
	world.players[id].erase("shield_until")

func cast(id: int, yaw: float, pitch: float) -> bool:
	if not is_finite(yaw) or not is_finite(pitch) or not world.may_attack(id): return false
	var p: Dictionary = world.players[id]
	var kind := Classes.id(p)
	if kind == "necromancer": return world.necromancy.cast(id)
	var skill: Dictionary = SKILLS[kind]
	if world.tick < p.get("skill_ready",0) or p[skill.resource] < skill.cost: return false
	var origin: Vector2 = p.p
	var points := PackedVector2Array([origin])
	var target: Enemy
	var victims: Array[Enemy] = []
	if REACH.has(kind):
		target = aim(origin,yaw,clampf(pitch,-1.2,1.2),REACH[kind])
		if not target:
			world.tell_player(id,"Wskaż widocznego przeciwnika w zasięgu %d m." % REACH[kind],true)
			return false
		if kind == "rogue":
			if not dash(id,p,target.pos):
				world.tell_player(id,"Coś blokuje drogę do celu.",true)
				return false
			points.append(p.p)
		points.append(target.pos)
	else:
		victims = around(origin,4.0)
		if kind == "barbarian" and victims.is_empty():
			world.tell_player(id,"Podejdź do przeciwnika na 4 m.",true)
			return false

	p[skill.resource] -= skill.cost
	if skill.resource == "stamina": p.rest_until = world.tick + 20
	p.skill_ready = world.tick + skill.cooldown
	p.cast = world.tick + 8
	p.attack_serial += 1
	p.gesture = &"shoot" if kind == "ranger" else (&"cast" if kind == "mage" else &"melee")
	p.gesture_until = p.cast
	p.facing = wrapf(yaw+PI,-PI,PI)
	world.emit_battle_sound(CUES[kind],origin)
	var amount := damage(p)
	match kind:
		"barbarian":
			for foe in victims:
				world.deal_damage(id,foe,amount,"")
				if foe.hp > 0: foe.wound(foe.bleeds,id,world.tick,3)
		"knight":
			p.shield_until = world.tick + 40
			for foe in victims:
				world.deal_damage(id,foe,amount,"")
				if foe.hp <= 0 or foe.kind == "warden" or foe.is_overseer(): continue
				foe.strike_at = 0
				foe.swing_target = 0
				foe.interrupted_until = world.tick + 20
				foe.next_attack = maxi(foe.next_attack,foe.interrupted_until)
		"mage":
			chain(id,target,amount,points)
		"ranger":
			rain[id] = {"center":target.pos,"damage":amount,"next":world.tick+RAIN_STEP,"left":2}
			volley(id,rain[id])
		"rogue":
			world.deal_damage(id,target,amount)
			if target.hp > 0: target.wound(target.poisons,id,world.tick,4)
	world.emit_skill(kind,points)
	return true

func visible_from(center: Vector2, foe: Enemy, radius: float) -> bool:
	return foe.hp > 0 and center.distance_squared_to(foe.pos) <= radius*radius \
		and not Town.safe(foe.pos) and Cave.inside(center) == Cave.inside(foe.pos) \
		and world.clear_path(center,foe.pos)

func around(center: Vector2, radius: float) -> Array[Enemy]:
	var result: Array[Enemy] = []
	for foe: Enemy in world.enemies:
		if visible_from(center,foe,radius): result.append(foe)
	return result

# Use the actual crosshair ray first. A small cone forgives near misses,
# including short enemies too low for the default horizontal look direction.
func aim(origin: Vector2, yaw: float, pitch: float, reach: float) -> Enemy:
	var eye := Vector3(origin.x,world.EYE_HEIGHT,origin.y)
	var ray := -Basis.from_euler(Vector3(pitch,yaw,0.0)).z
	var hit: Enemy = world.projectile_target(eye,eye + ray*(reach+1.0))
	if hit and visible_from(origin,hit,reach): return hit
	var forward := Vector2(-sin(yaw),-cos(yaw))
	var best := INF
	var target: Enemy
	for foe: Enemy in world.enemies:
		var offset := foe.pos-origin
		var distance := offset.length()
		if foe.hp <= 0 or distance > reach or offset.dot(forward) < 0: continue
		var miss := absf(forward.cross(offset))
		if miss > 0.55 + distance*0.095: continue
		var height: float = world.EYE_HEIGHT + distance*tan(pitch)
		if height < -0.5 or height > 2.8: continue
		var score := miss/maxf(1.0,distance) + distance*0.006
		if score < best and visible_from(origin,foe,reach):
			target = foe
			best = score
	return target

func dash(id: int, p: Dictionary, target: Vector2) -> bool:
	var start: Vector2 = p.p
	var end := target.move_toward(start,1.4)
	if end.is_equal_approx(start): return true
	if Town.safe(end) or (Cave.inside(start) and not world.cave.walkable(end)): return false
	var body: CharacterBody3D = world.walkers[id]
	var pose := body.global_transform
	pose.origin = Vector3(start.x,world.start_marker.global_position.y+world.BODY_CENTER,start.y)
	# Sweep the whole capsule. A ray can fit between posts where a hero cannot.
	if body.test_move(pose,Vector3(end.x-start.x,0,end.y-start.y)): return false
	body.global_position = Vector3(end.x,pose.origin.y,end.y)
	p.p = end
	return true

func chain(id: int, first: Enemy, amount: int, points: PackedVector2Array):
	var struck: Array[Enemy] = [first]
	var current := first
	while struck.size() < 4:
		var nearest: Enemy
		var limit := 5.0
		for foe: Enemy in world.enemies:
			if foe in struck or not visible_from(current.pos,foe,limit): continue
			nearest = foe
			limit = current.pos.distance_to(foe.pos)
		if not nearest: break
		struck.append(nearest)
		points.append(nearest.pos)
		current = nearest
	for foe in struck:
		world.deal_damage(id,foe,amount,"magic_hit" if foe == first else "",foe != first)
		amount = maxi(1,amount-1)

func volley(id: int, area: Dictionary):
	for foe in around(area.center,3.2):
		world.deal_damage(id,foe,area.damage,"",area.left < 2)
		if foe.hp > 0 and foe.kind != "warden" and not foe.is_overseer():
			foe.pinned_until = maxi(foe.pinned_until,world.tick+RAIN_STEP+1)

func advance():
	if rain.is_empty(): return
	for id in rain.keys():
		var area: Dictionary = rain[id]
		var p: Dictionary = world.players.get(id,{})
		if p.is_empty() or p.hp <= 0 or Town.safe(p.p) or Cave.inside(p.p) != Cave.inside(area.center):
			rain.erase(id)
		elif world.tick >= area.next:
			area.left -= 1
			area.next += RAIN_STEP
			volley(id,area)
			if area.left == 0: rain.erase(id)
