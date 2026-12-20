extends RefCounted

## Authoritative, per-character checkpoints. The old quest dictionary and
## expedition stay intact; neither is evidence of meeting the companion.
const ScriptData := preload("res://corruption_script.gd")
const Rewards := preload("res://corruption_rewards.gd")
const Trophies := preload("res://trophies.gd")
const Cellar := preload("res://mill_cellar.gd")
const Sites := preload("res://corruption_sites.gd")
const Enemy := preload("res://trakt_enemy.gd")
const Journey := preload("res://journey.gd")
const Bag := preload("res://backpack.gd")
const L := preload("res://language.gd")
const FIGHTS := {11:5,21:2,22:1,50:1,62:5,71:2,72:1}
const HUNT := {11:Sites.MILL + Vector2(7.2,7.5),50:Vector2(-72.5,-343.7)}
const WAVES := {
	21:[Vector2(-161.6,-28),Vector2(-158,-31)],
	22:[Vector2(-160,-33)],
	62:[Vector2(-1,-1.7),Vector2(1.7,-3.1),Vector2(-3.2,-4.9),Vector2(3.2,-4.9),Vector2(0,-6.8)],
	71:[Sites.CRYPT + Vector2(-1.6,-4),Sites.CRYPT + Vector2(1.7,-6)],
	72:[Sites.CRYPT + Vector2(0,-8)]
}
const REACH := 2.4
const ENTER := -1
const EXIT := -2
const NONE := -3
const OPEN := -4
const PROGRESS := ["trakt_step","count","seals"]
var game: Node
var waves := {}

func _init(world: Node):
	game = world

static func campaign(p: Dictionary) -> bool:
	return p.has("trakt_step") and not p.get("practice_skull",false)

static func companion(p: Dictionary) -> bool:
	return p.get("trakt_step",0) >= 30

static func state(p: Dictionary) -> Dictionary:
	return {"trakt_step":p.trakt_step,"count":p.count,"seals":p.seals}

static func saved(save: ConfigFile, key: String) -> Dictionary:
	var record: Dictionary = save.get_value(key,"zepsucie",{})
	var step: int = record.get("trakt_step",0)
	if step not in ScriptData.STEPS: step = 0
	# In the orchard count stores which patch was harvested (0, 1 or 2).
	# Both bits together would already have advanced the character to 42.
	var count := clampi(record.get("count",0),0,2 if step == 41 else FIGHTS.get(step,1)-1)
	var seals := 7 if step >= 24 else (int(record.get("seals",0)) & 3 if step == 23 else 0)
	return {"trakt_step":step,"count":count,"seals":seals}

func enter(id: int):
	var p: Dictionary = game.players[id]
	p.merge(saved(game.lives,p.character_id),true)
	# A practice hero lives in a separate save, outside the story.
	if game.training_server:
		p.trakt_step = 30
		p.practice_skull = true
		return
	if p.trakt_step in [61,62]:
		p.trakt_step = 60
		p.count = 0
	refresh_wave(id)

static func can_read_receipt(p: Dictionary) -> bool:
	return p.get("trakt_step",-1) == 30 and not p.get("practice_skull",false) and (not Cellar.inside(p.p) or p.p.y >= Cellar.ALTAR.y + 3.2)

static func seal_at(p: Dictionary) -> int:
	for i in 3:
		if i == 2 and (p.seals & 3) != 3: break
		if not (p.seals & (1<<i)) and p.p.distance_to(Cellar.SEALS[i]) <= 1.95:
			return 1<<i
	return 0

func location(step: int) -> Vector2:
	var who := ScriptData.npc(step)
	if not who.is_empty(): return game.town.point(who)
	if step in [13,20]: return Cellar.HATCH
	if step in [45,75,76]: return game.hearth_site
	if step == 24: return Cellar.ALTAR
	if step == 80: return game.town.point("Strazniczka")
	return Sites.SITES.get(step,Vector2.INF)

# The code identifies the expected step. A retry of the same RPC cannot
# accidentally hand in the next quest at the same merchant.
func interaction(p: Dictionary) -> int:
	if not campaign(p) or p.hp <= 0: return NONE
	var step: int = p.trakt_step
	if step == 20:
		if Cellar.inside(p.p): return 20
		return OPEN if p.p.distance_to(Cellar.HATCH) <= REACH else NONE
	if step == 30 and can_read_receipt(p): return 30
	if Cellar.inside(p.p) and p.p.distance_to(Cellar.EXIT) <= REACH: return EXIT
	if step in [21,22,23,24] and p.p.distance_to(Cellar.HATCH) <= REACH: return ENTER
	if step == 30: return NONE
	if step == 23: return 23 if seal_at(p) else NONE
	if step == 41: return 41 if Sites.herb_at(p.p,p.count,REACH) else NONE
	if step == 80 or FIGHTS.has(step): return NONE
	var who := ScriptData.npc(step)
	if not who.is_empty(): return step if game.town.nearby(p.p) == who else NONE
	return step if p.p.distance_to(location(step)) <= REACH else NONE

func prompt(p: Dictionary) -> String:
	var action := interaction(p)
	match action:
		NONE: return ""
		ENTER,OPEN: return "Enter the cellar" if L.english() else "Wejdź do piwnicy"
		EXIT: return "Return to the mill" if L.english() else "Wyjdź pod młyn"
		24: return L.t("Porozmawiaj z czaszką")
	if not ScriptData.npc(action).is_empty(): return ""
	return ScriptData.action(action)

func travel(id: int, inside: bool):
	var p: Dictionary = game.players[id]
	var point := Cellar.EXIT + Vector2.UP*2.85 if inside else Cellar.HATCH + Vector2.DOWN*2.7
	game.skills.clear_actor(id)
	game.combat.clear_actor(id)
	game.necromancy.dismiss(id)
	p.p = point
	p.travel_after = game.tick + 10
	game.walkers[id].position = Vector3(point.x,game.start_marker.global_position.y+game.BODY_CENTER,point.y)
	game.inputs[id] = Vector2.ZERO
	refresh_wave(id)

func confirm(id: int, step: int, seal: int = 0) -> bool:
	if not game.players.has(id) or step == NONE: return false
	var p: Dictionary = game.players[id]
	if interaction(p) != step: return false
	if step == OPEN:
		travel(id,true)
		return true
	if step == ENTER or step == EXIT:
		if game.tick < p.travel_after: return false
		travel(id,step == ENTER)
		return true
	var previous := p.duplicate(true)
	if step == 23:
		if not seal or seal_at(p) != seal: return false
		p.seals |= seal
		if p.seals != 7: return commit(id,previous)
	if step == 41:
		p.count |= Sites.herb_at(p.p,p.count,REACH)
		if p.count != 3: return commit(id,previous)
	if step == 74 and "bellheart" not in p.owned:
		var slot := Bag.first_free(p.bag)
		if slot.is_empty():
			game.tell_player(id,"Zwolnij jedno miejsce w plecaku na relikwię.")
			return false
		p.bag[slot] = "bellheart"
		p.owned.append("bellheart")
	if step == 76:
		p.chapel = 2
		p.story_accepted = false
	if Rewards.REWARDS.has(step):
		var amounts: Array = Rewards.REWARDS[step]
		p.gold += amounts[0]
		Journey.gain_xp(p,amounts[1])
		Trophies.earn(p)
	advance(p)
	if not commit(id,previous): return false
	return true

func advance(p: Dictionary):
	p.trakt_step = ScriptData.STEPS[ScriptData.STEPS.find(p.trakt_step)+1]
	p.count = 0

func commit(id: int, previous: Dictionary) -> bool:
	if game.save_gear(id) != OK:
		game.players[id].assign(previous)
		game.cache_gear(id)
		game.tell_player(id,"Serwer nie zapisał zadania. Spróbuj ponownie.")
		return false
	return true

# Patrols can cross a region boundary. The trail and quest credit follow
# the same spawn group, even after a monster has chased the hero away.
static func hunt_target(step: int, foe: Enemy) -> bool:
	if foe.training or foe.story_owner or not foe.cave_id.is_empty(): return false
	if step == 11: return foe.kind == "rat" and foe.home.distance_to(Sites.MILL) <= 16.0
	return step == 50 and foe.kind == "skeleton" and Journey.region(foe.home) == "Cmentarz przy rozstajach"

func defeated(id: int, foe: Enemy):
	var p: Dictionary = game.players[id]
	var step: int = p.get("trakt_step",-1)
	if foe.training or not FIGHTS.has(step) or not foe.cave_id.is_empty() or p.hp <= 0: return
	if WAVES.has(step):
		if foe.story_owner != id or foe.story_step != step or foe.raised: return
	elif not hunt_target(step,foe): return
	var old := p.duplicate(true)
	p.count += 1
	if p.count >= FIGHTS[step]: advance(p)
	if not commit(id,old) and foe.story_owner: foe.respawn()

func retry_defense(p: Dictionary):
	if p.get("trakt_step",0) in [61,62]:
		p.trakt_step = 60
		p.count = 0

# Personal encounters append after the fixed spawns. No shared projectile
# references their indices (only archer and mage enemies launch missiles).
func discard(id: int):
	if not waves.has(id): return
	for foe in waves[id].actors: game.enemies.erase(foe)
	waves.erase(id)

func refresh_wave(id: int):
	var p: Dictionary = game.players[id]
	var step: int = p.get("trakt_step",-1)
	if step in [21,22] and not Cellar.inside(p.p): step = -1
	# The two advance guards must fall before the flanking unit arrives.
	# Change groups here, outside the server's hit and projectile loops.
	var vanguard: bool = step == 62 and p.count < ScriptData.VANGUARD
	if waves.has(id):
		if waves[id].step == step and waves[id].vanguard == vanguard: return
		discard(id)
	if not WAVES.has(step) or game.training_server: return
	var group := {"step":step,"actors":[],"cast":game.tick+100,"vanguard":vanguard}
	waves[id] = group
	for i in range(p.count,ScriptData.VANGUARD if vanguard else WAVES[step].size()):
		var foe := Enemy.new("warden" if step in [22,72] else "skeleton",WAVES[step][i])
		foe.story_owner = id
		foe.story_step = step
		foe.respawn()
		if step == 62 and not vanguard: foe.next_attack = game.tick + 26
		group.actors.append(foe)
		game.enemies.append(foe)

func tick_wave(id: int):
	refresh_wave(id)
	if not waves.has(id) or waves[id].step != 72: return
	var group: Dictionary = waves[id]
	var king: Enemy = group.actors[0]
	if king.hp <= 0 or king.pos.distance_to(game.players[id].p) > 12:
		if king.channel_until:
			king.channel_until = 0
			group.cast = game.tick + 100
		return
	if king.channel_until > 0 and game.tick >= king.channel_until:
		king.channel_until = 0
		if group.actors.size() < 3:
			var guard := Enemy.new("skeleton",king.pos + Vector2(1.1,1.0))
			guard.story_owner = id
			guard.story_step = 72
			guard.raised = true
			group.actors.append(guard)
			game.enemies.append(guard)
		else:
			for guard: Enemy in group.actors:
				if guard.raised and guard.hp == 0:
					guard.respawn()
					break
	if game.tick >= group.cast and not king.strike_at:
		king.channel_until = game.tick + 40
		group.cast = game.tick + 155

func goal(p: Dictionary, encounters: Array) -> Vector2:
	var step: int = p.trakt_step
	if Cellar.inside(p.p):
		if step >= 30: return Cellar.EXIT
		if step == 23:
			for i in 3:
				if not (p.seals & (1 << i)): return Cellar.SEALS[i]
	elif step in [21,22,23,24]: return Cellar.HATCH
	if step == 41: return Sites.target(step,p.p,p.count)
	if FIGHTS.has(step):
		var distance := INF
		var point: Vector2 = HUNT[step] if HUNT.has(step) else WAVES[step][0]
		if step == 62 and p.count >= ScriptData.VANGUARD: point = WAVES[step][-1]
		for foe: Dictionary in encounters:
			if foe.hp <= 0: continue
			if foe.get("story_step",-1) != step or foe.get("raised",false): continue
			var d: float = p.p.distance_squared_to(foe.p)
			if d < distance:
				point = foe.p
				distance = d
		return point
	if step == 30: return game.hearth_site
	return location(step)

func for_viewer(id: int, shared: Array) -> Array:
	var result := shared.duplicate()
	var step: int = game.players[id].get("trakt_step",-1)
	if HUNT.has(step):
		var i := 0
		for enemy: Enemy in game.enemies:
			if enemy.story_owner: continue
			if i >= shared.size(): break
			if hunt_target(step,enemy):
				result[i] = shared[i].duplicate()
				result[i].story_step = step
				if step == 50: result[i].role = "Królewski wartownik"
			i += 1
	if not waves.has(id): return result
	for foe: Enemy in waves[id].actors:
		var entry := foe.snapshot(game.tick)
		match foe.story_step:
			22: entry.role = "Strażnik Młyna"
			62: entry.role = "Chorąży" if foe.home == WAVES[62][-1] else "Sługa korony"
			71:
				entry.role = "Królewska straż"
				entry.guarding = game.tick % 80 < 38
			72: entry.role = "Sługa korony" if foe.raised else "Martwy Król"
		result.append(entry)
	return result
