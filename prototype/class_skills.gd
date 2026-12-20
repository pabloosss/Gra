extends RefCounted

const L := preload("res://language.gd")
const Paths := preload("res://skill_paths.gd")
const Classes := preload("res://hero_classes.gd")
const Necromancy := preload("res://necromancy.gd")
const Economy := preload("res://economy.gd")
const Enemy := preload("res://trakt_enemy.gd")
const Cave := preload("res://cave.gd")
const Town := preload("res://town.gd")

# Durations are in 20 Hz server ticks. A profession stays with the character
# even when changing weapons or using another appearance.
const SKILLS := {
	"barbarian":{"name":"Krwawy wir","cost":5,"resource":"stamina","cooldown":140},
	"knight":{"name":"Święta tarcza","cost":4,"resource":"stamina","cooldown":180},
	"mage":{"name":"Łańcuch błyskawic","cost":4,"resource":"mana","cooldown":140},
	"ranger":{"name":"Grad strzał","cost":4,"resource":"stamina","cooldown":160},
	"rogue":{"name":"Skok cienia","cost":4,"resource":"stamina","cooldown":120},
	"necromancer":{"name":"Straż umarłych","cost":Necromancy.COST,"resource":"mana","cooldown":Necromancy.COOLDOWN},
}

const REACH := {"mage":14.0,"ranger":16.0,"rogue":8.0}
const CUES := {"barbarian":"heavy_swing","knight":"block","mage":"spell","ranger":"bow","rogue":"quick_swing"}
const RAIN_STEP := 13
var world: Node
var rain := {}
var echoes := {}

func _init(game: Node):
	world = game

static func cooldown(p: Dictionary) -> int:
	var kind := Classes.id(p)
	var key: String = Paths.BRANCHES[kind][2]+"_clock"
	return int(Paths.value(p,key,SKILLS[kind].cooldown/20.0)*20)

static func reach(p: Dictionary) -> float:
	match Classes.id(p):
		"mage": return Paths.value(p,"bolt_reach",REACH.mage)
		"rogue": return Paths.value(p,"step_reach",REACH.rogue)
		_: return REACH.ranger

static func radius(p: Dictionary) -> float:
	match Classes.id(p):
		"barbarian": return Paths.value(p,"spin_wide",4.0)
		"knight": return Paths.value(p,"ward_wide",4.0)
		"ranger": return Paths.value(p,"rain_wide",3.2)
		_: return 0.0

static func decimal(value: float) -> String:
	var amount := str(value).trim_suffix(".0")
	return amount if L.english() else amount.replace(".",",")

static func tooltip(p: Dictionary) -> String:
	var kind := Classes.id(p)
	var spec: Dictionary = SKILLS[kind]
	var amount := damage(p)
	var result := L.t("%d pkt obrażeń") % amount
	var description := ""
	match kind:
		"barbarian":
			description = L.t("Wir tnie wokół ciebie w promieniu %s m.\nKrwawienie trwa %d s.") % [decimal(radius(p)),Paths.value(p,"spin_scars",3)]
		"knight":
			description = L.t("Tarcza chroni przez %s s. Fala w promieniu %s m\nprzerywa ataki zwykłych wrogów.") % [decimal(Paths.value(p,"ward_hold",2)),decimal(radius(p))]
		"ranger":
			description = L.t("Wskaż cel do 16 m. Salwy spadają w to samo miejsce\ni przyszpilają zwykłych wrogów w promieniu %s m.") % decimal(radius(p))
			result = L.t("%d × %d pkt obrażeń") % [Paths.value(p,"rain_echo",3),amount]
		"rogue":
			description = L.t("Skok do celu w zasięgu %d m. Cięcie zatruwa ofiarę na %d s.") % [reach(p),Paths.value(p,"step_venom",4)]
		"mage":
			description = L.t("Wskaż wroga do %d m. Piorun razi do %d celów.\nZasięg przeskoku wynosi %d m.") % [reach(p),Paths.value(p,"bolt_extra",4),Paths.value(p,"bolt_leap",5)]
			result += L.t(" w pierwszy cel, potem o 1 mniej (min. 1)")
		"necromancer":
			description = L.t("Liczba szkieletów · %d   Czas · %d s   Życie · %d\nAtakując wroga, wskazujesz im cel.") % [
				Paths.value(p,"army_legion",Necromancy.COUNT),Paths.value(p,"army_bind",Necromancy.DURATION/20.0),Paths.value(p,"army_armor",Necromancy.HEALTH)]
			result = L.t("Cios szkieletu · %d") % amount
	return L.t("[3] %s   ·   %d pkt %s   ·   Odnowienie %d s\n%s\n%s   ·   %s") % [
		L.t(spec.name),spec.cost,L.t("many") if spec.resource == "mana" else L.t("kondycji"),cooldown(p)/20.0,
		description,L.t(Economy.NAMES[Classes.stat(p)]),result]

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
	echoes.erase(id)
	world.players[id].erase("ward_until")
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
		target = aim(origin,yaw,clampf(pitch,-1.2,1.2),reach(p),id)
		if not target:
			world.tell_player(id,"Wskaż widocznego przeciwnika w zasięgu %d m." % reach(p),true)
			return false
		if kind == "rogue":
			if not dash(id,p,target.pos):
				world.tell_player(id,"Coś blokuje drogę do celu.",true)
				return false
			points.append(p.p)
		points.append(target.pos)
	else:
		victims = around(origin,radius(p),id)
		if kind == "barbarian" and victims.is_empty():
			world.tell_player(id,"Podejdź do przeciwnika na %s m." % decimal(radius(p)),true)
			return false

	p[skill.resource] -= skill.cost
	if skill.resource == "stamina": p.rest_until = world.tick + 20
	p.skill_ready = world.tick + cooldown(p)
	p.cast = world.tick + 8
	p.attack_serial += 1
	p.gesture = &"shoot" if kind == "ranger" else (&"cast" if kind == "mage" else &"melee")
	p.gesture_until = p.cast
	p.facing = wrapf(yaw+PI,-PI,PI)
	world.emit_battle_sound(CUES[kind],origin)
	var amount := damage(p)
	var pulses := 3
	match kind:
		"barbarian":
			whirl(id,p,victims,amount)
			schedule(id,p,12,amount)
		"knight":
			ward(id,p,victims,amount)
			schedule(id,p,p.ward_until-world.tick,amount)
		"mage":
			chain(id,p,target,amount,points)
			schedule(id,p,10,amount,target)
		"ranger":
			pulses = int(Paths.value(p,"rain_echo",3))
			rain[id] = {"center":target.pos,"damage":amount,"next":world.tick+RAIN_STEP,"left":pulses-1,"radius":radius(p)}
			volley(id,rain[id],true)
		"rogue":
			shadow(id,p,target,amount)
			schedule(id,p,8,amount,target)
	world.emit_skill(kind,points,radius(p),pulses)
	return true

static func ordinary(foe: Enemy) -> bool:
	return foe.kind != "warden" and not foe.is_overseer()

func interrupt(foe: Enemy, seconds: float):
	if seconds <= 0 or not ordinary(foe): return
	foe.strike_at = 0
	foe.swing_target = 0
	foe.interrupted_until = maxi(foe.interrupted_until,world.tick+int(seconds*20))
	foe.next_attack = maxi(foe.next_attack,foe.interrupted_until)

func slow(foe: Enemy, seconds: float):
	if seconds > 0: foe.chill_until = maxi(foe.chill_until,world.tick+int(seconds*20))

func whirl(id: int, p: Dictionary, victims: Array[Enemy], amount: int):
	for foe in victims:
		var hit := amount
		if not foe.bleeds.is_empty(): hit += ceili(amount*Paths.value(p,"spin_rend")/100.0)
		world.deal_damage(id,foe,hit,"")
		if foe.hp > 0 and ordinary(foe) and foe.hp*100 <= foe.max_health()*Paths.value(p,"spin_final"):
			world.deal_damage(id,foe,foe.hp,"",true)
		if foe.hp > 0:
			foe.wound(foe.bleeds,id,world.tick,int(Paths.value(p,"spin_scars",3)))
			interrupt(foe,Paths.value(p,"spin_break"))
			slow(foe,Paths.value(p,"spin_chill"))
		else:
			Economy.restore_stamina(p,Paths.value(p,"spin_thirst"))
	if victims.size() >= 2: p.hp = mini(p.max_hp,p.hp+int(Paths.value(p,"spin_harvest")))

func ward(id: int, p: Dictionary, victims: Array[Enemy], amount: int):
	p.ward_until = world.tick + int(Paths.value(p,"ward_hold",2)*20)
	p.shield_until = maxi(p.get("shield_until",0),p.ward_until)
	if p.hp*2 <= p.max_hp: p.hp += mini(p.max_hp-p.hp,int(Paths.value(p,"ward_heal")))
	var protection := int(Paths.value(p,"ward_allies")*20)
	if protection:
		for peer in world.players:
			var ally: Dictionary = world.players[peer]
			if id == peer or ally.hp <= 0 or p.p.distance_to(ally.p) > 5: continue
			if Cave.inside(ally.p) != Cave.inside(p.p) or not world.clear_path(p.p,ally.p): continue
			ally.shield_until = maxi(ally.get("shield_until",0),world.tick+protection)
	for foe in victims:
		world.deal_damage(id,foe,amount,"")
		if foe.hp <= 0 or not ordinary(foe): continue
		interrupt(foe,Paths.value(p,"ward_stop",1))
		var pin := int(Paths.value(p,"ward_bind")*20)
		if pin: foe.pinned_until = maxi(foe.pinned_until,world.tick+pin)

func shield_hit(id: int, p: Dictionary, enemy: Enemy):
	# A borrowed shield or a rogue's veil does not trigger a knight's riposte.
	if world.tick >= p.get("ward_until",0): return
	Economy.restore_stamina(p,Paths.value(p,"ward_return"))
	var reflect := int(Paths.value(p,"ward_reflect"))
	if reflect and enemy.hp > 0: world.deal_damage(id,enemy,reflect,"",true)

func shadow(id: int, p: Dictionary, target: Enemy, amount: int):
	if not target.poisons.is_empty(): p.hp = mini(p.max_hp,p.hp+int(Paths.value(p,"step_heal")))
	if target.hp == target.max_health(): amount += ceili(amount*Paths.value(p,"step_ambush")/100.0)
	world.deal_damage(id,target,amount)
	if target.hp > 0:
		target.wound(target.poisons,id,world.tick,int(Paths.value(p,"step_venom",4)))
		var scars := int(Paths.value(p,"step_scars"))
		if scars: target.wound(target.bleeds,id,world.tick,scars)
		interrupt(target,Paths.value(p,"step_break"))
	var veil := int(Paths.value(p,"step_veil")*20)
	if veil: p.shield_until = maxi(p.get("shield_until",0),world.tick+veil)
	var cloud := int(Paths.value(p,"step_cloud"))
	if cloud:
		for foe in around(p.p,3.0,id):
			if foe != target: foe.wound(foe.poisons,id,world.tick,cloud)

func visible_from(center: Vector2, foe: Enemy, radius: float) -> bool:
	return foe.hp > 0 and center.distance_squared_to(foe.pos) <= radius*radius \
		and not Town.safe(foe.pos) and Cave.inside(center) == Cave.inside(foe.pos) \
		and world.clear_path(center,foe.pos)

func around(center: Vector2, radius: float, id := 0) -> Array[Enemy]:
	var result: Array[Enemy] = []
	for foe: Enemy in world.enemies:
		if foe.available_for(id) and visible_from(center,foe,radius): result.append(foe)
	return result

# Use the actual crosshair ray first. A small cone forgives near misses,
# including short enemies too low for the default horizontal look direction.
func aim(origin: Vector2, yaw: float, pitch: float, reach: float, id := 0) -> Enemy:
	var eye := Vector3(origin.x,world.EYE_HEIGHT,origin.y)
	var ray := -Basis.from_euler(Vector3(pitch,yaw,0.0)).z
	var hit: Enemy = world.projectile_target(eye,eye + ray*(reach+1.0),null,Vector2.INF,id)
	if hit and visible_from(origin,hit,reach): return hit
	var forward := Vector2(-sin(yaw),-cos(yaw))
	var best := INF
	var target: Enemy
	for foe: Enemy in world.enemies:
		if not foe.available_for(id): continue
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

func chain(id: int, p: Dictionary, first: Enemy, amount: int, points: PackedVector2Array):
	var struck: Array[Enemy] = [first]
	var current := first
	while struck.size() < Paths.value(p,"bolt_extra",4):
		var nearest: Enemy
		var limit := Paths.value(p,"bolt_leap",5)
		for foe: Enemy in world.enemies:
			if not foe.available_for(id) or foe in struck or not visible_from(current.pos,foe,limit): continue
			nearest = foe
			limit = current.pos.distance_to(foe.pos)
		if not nearest: break
		struck.append(nearest)
		points.append(nearest.pos)
		current = nearest
	var splash := ceili(amount*Paths.value(p,"bolt_ash")/100.0)
	var killed: Array[Vector2] = []
	if struck.size() == 1: amount += ceili(amount*Paths.value(p,"bolt_surge")/100.0)
	for foe in struck:
		world.deal_damage(id,foe,amount,"magic_hit" if foe == first else "",foe != first)
		if foe.hp > 0:
			interrupt(foe,Paths.value(p,"bolt_stun"))
			slow(foe,Paths.value(p,"bolt_ice"))
		elif splash:
			killed.append(foe.pos)
		amount = maxi(1,amount-1)
	# Resolve after the chain so a splash can't invalidate later links.
	for center in killed:
		for foe in around(center,2.5,id):
			world.deal_damage(id,foe,splash,"",true)
	var drain := int(Paths.value(p,"bolt_drain"))
	if struck.size() >= 3 and drain: p.mana = mini(p.max_mana,p.mana+drain)

func volley(id: int, area: Dictionary, first := false):
	var p: Dictionary = world.players[id]
	var victims := around(area.center,area.radius,id)
	var pin := int(Paths.value(p,"rain_nails",(RAIN_STEP+1)/20.0)*20)
	var scars := int(Paths.value(p,"rain_scars"))
	var venom := int(Paths.value(p,"rain_venom"))
	for foe in victims:
		var amount: int = area.damage
		if area.left == 0 and foe.hp*2 <= foe.max_health():
			amount += ceili(amount*Paths.value(p,"rain_finish")/100.0)
		world.deal_damage(id,foe,amount,"",not first)
		if foe.hp <= 0: continue
		if ordinary(foe): foe.pinned_until = maxi(foe.pinned_until,world.tick+pin)
		if first:
			interrupt(foe,Paths.value(p,"rain_break"))
			if scars: foe.wound(foe.bleeds,id,world.tick,scars)
		if area.left == 0 and venom: foe.wound(foe.poisons,id,world.tick,venom)
		slow(foe,Paths.value(p,"rain_frost"))
	if first and victims.size() >= 2: Economy.restore_stamina(p,Paths.value(p,"rain_hunt"))

# One pending follow-up per caster. Cooldowns are longer than these delays,
# and secondary damage never schedules another skill.
func schedule(id: int, p: Dictionary, delay: int, amount: int, target: Enemy = null):
	var kind := Classes.id(p)
	var power := Paths.value(p,Paths.BRANCHES[kind][2]+"_echo")
	if power <= 0: return
	echoes[id] = {"at":world.tick+delay,"kind":kind,"target":target,"center":p.p,
		"damage":ceili(amount*power/100.0),"radius":radius(p)}

func repeat_hit(id: int, p: Dictionary, event: Dictionary):
	var points := PackedVector2Array([p.p])
	var target: Enemy = event.target
	if target:
		if target not in world.enemies or not visible_from(p.p,target,3.0 if event.kind == "rogue" else reach(p)): return
		if event.kind == "rogue": points.append(p.p)
		points.append(target.pos)
		world.deal_damage(id,target,event.damage,"hit",true)
	else:
		for foe in around(p.p,event.radius,id):
			world.deal_damage(id,foe,event.damage,"",true)
	world.emit_skill(event.kind,points,event.radius)

func valid_caster(p: Dictionary, center: Vector2) -> bool:
	return not p.is_empty() and p.hp > 0 and not Town.safe(p.p) and Cave.inside(p.p) == Cave.inside(center)

func advance():
	if rain.is_empty() and echoes.is_empty(): return
	for id in echoes.keys():
		var event: Dictionary = echoes[id]
		var p: Dictionary = world.players.get(id,{})
		if not valid_caster(p,event.center):
			echoes.erase(id)
		elif world.tick >= event.at:
			echoes.erase(id)
			repeat_hit(id,p,event)
	for id in rain.keys():
		var area: Dictionary = rain[id]
		if not valid_caster(world.players.get(id,{}),area.center):
			rain.erase(id)
		elif world.tick >= area.next:
			area.left -= 1
			area.next += RAIN_STEP
			volley(id,area)
			if area.left == 0: rain.erase(id)
