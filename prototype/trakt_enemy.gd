extends RefCounted

const Patrol := preload("res://enemy_patrol.gd")
const HEALTH := {"rat":3, "skeleton":7, "zombie":10, "warden":56, "orc":14, "orc_archer":9, "orc_mage":8}
const SPEED := {"rat":1.85, "skeleton":1.25, "zombie":0.83, "warden":1.55, "orc":1.4, "orc_archer":1.15, "orc_mage":1.0}
const NAMES := {
	"rat":"Szczur młynarza","skeleton":"Kościany wartownik","zombie":"Popielnik","warden":"Dzwonnik z Pogorzeliska",
	"orc":"Ork wojownik","orc_archer":"Ork łucznik","orc_mage":"Ork mag"
}
const XP := {"rat":4,"skeleton":7,"zombie":8,"warden":18,"orc":11,"orc_archer":9,"orc_mage":10}
const DROP_CHANCE := {"rat":0.12,"skeleton":0.25,"zombie":0.30,"warden":1.0,"orc":0.38,"orc_archer":0.32,"orc_mage":0.36}
const COINS := {
	"rat":[1,1,1,1,5],"skeleton":[1,1,5,5,5],"zombie":[1,5,5,5,10],"warden":[10],
	"orc":[5,5,5,10],"orc_archer":[1,5,5,10],"orc_mage":[5,5,10]
}
# Distances in metres, timings in 20 Hz server ticks.
const NOTICE_RADIUS := 5.0
const CHASE_RADIUS := NOTICE_RADIUS * 2.0
const REACH := {"rat":1.22,"skeleton":1.5,"zombie":1.6,"warden":2.8,"orc":1.85,"orc_archer":8.5,"orc_mage":7.5}
const WINDUP := {"rat":7,"skeleton":9,"zombie":16,"warden":20,"orc":14,"orc_archer":20,"orc_mage":24}
const OVERSEER_REACH := 2.6
const OVERSEER_WINDUP := 24
const COOLDOWN := {"rat":24,"skeleton":29,"zombie":40,"warden":42,"orc":34,"orc_archer":31,"orc_mage":42}
const DAMAGE := {"rat":1,"skeleton":2,"zombie":3,"warden":4,"orc":3,"orc_archer":2,"orc_mage":3}
const RESPAWN_TICKS := {"rat":480,"skeleton":640,"zombie":800,"warden":1800,"orc":900,"orc_archer":900,"orc_mage":900}
const PROJECTILES := {
	"orc_archer":{"kind":"orc_arrow","speed":10.5,"height":0.95,"radius":0.07,"sound":"bow"},
	"orc_mage":{"kind":"orc_bolt","speed":6.5,"height":1.32,"radius":0.2,"sound":"spell"}
}
var cave_id := ""
var story_owner := 0
var story_step := 0
var raised := false
var channel_until := 0

func available_for(id: int) -> bool:
	return not story_owner or story_owner == id

var kind: String
var home: Vector2
var pos: Vector2
var hp: int
var target := 0
var next_attack := 0
var strike_at := 0
var swing_target := 0
var hurt_until := 0
var hit_serial := 0
var stagger_until := 0
var stagger_ready := 0
var attack_until := 0
var respawn_at := 0
var motion := "idle"
var facing := 0.0
var contributors := {}
var bleeds := {}
var poisons := {}
var curses := {}
var pinned_until := 0
var pin_ready := 0
var chill_until := 0
var freeze_until := 0
var freeze_ready := 0
var interrupted_until := 0
var patrol: Patrol
var training: bool
var expedition_tier := 0

func _init(species: String, origin: Vector2, practice := false):
	kind = species
	home = origin
	training = practice
	respawn()

# Talent and class attacks share one wound per source. Reapplying it must
# neither postpone the next tick nor shorten an existing effect.
func wound(effects: Dictionary, id: int, tick: int, duration: int):
	if not effects.has(id): effects[id] = {"at":tick+20,"left":0}
	effects[id].left = maxi(effects[id].left,duration)

func clear_effects():
	bleeds.clear()
	poisons.clear()
	curses.clear()
	pinned_until = 0
	pin_ready = 0
	chill_until = 0
	freeze_until = 0
	freeze_ready = 0
	interrupted_until = 0
	stagger_until = 0
	stagger_ready = 0

func respawn():
	if patrol: patrol.reset()
	pos = home
	hp = max_health()
	target = 0
	respawn_at = 0
	next_attack = 0
	attack_until = 0
	strike_at = 0
	swing_target = 0
	hurt_until = 0
	hit_serial = 0
	contributors.clear()
	clear_effects()
	motion = "idle"
	facing = 0.0

static func uses_skeleton_model(species: String) -> bool:
	return species == "skeleton" or species == "warden"

static func is_orc(species: String) -> bool:
	return species in ["orc","orc_archer","orc_mage"]

static func notice_radius(species: String) -> float:
	return 7.0 if PROJECTILES.has(species) else NOTICE_RADIUS

func locks_aim() -> bool:
	return kind == "skeleton" or is_orc(kind)

func face(direction: Vector2):
	if direction.length_squared() > 0.000001:
		facing = atan2(direction.x,direction.y)

func max_health() -> int:
	if story_step == 22: return 18
	if story_step == 72 and not raised: return 48
	return ceili(float(HEALTH[kind]) * (1.0 + 0.30 * expedition_tier))

func is_overseer() -> bool:
	return expedition_tier >= 3 and cave_id == "GornikZyly"

func attack_reach() -> float:
	return OVERSEER_REACH if is_overseer() else float(REACH[kind])

static func windup_duration(state: Dictionary) -> int:
	return OVERSEER_WINDUP if state.get("overseer",false) else WINDUP[state.kind]

func snapshot(tick := 0) -> Dictionary:
	var state := {"kind":kind,"p":pos,"hp":hp,"max_hp":max_health(),"tier":expedition_tier,"motion":motion}
	# These are short-lived hints, not separate RPCs. Keep idle snapshots small.
	if patrol and patrol.walking and motion == "walk" and hp > 0: state.patrolling = true
	if tick < hurt_until and hp > 0: state.hit_serial = hit_serial
	if tick < stagger_until: state.stagger_ticks = stagger_until - tick
	elif strike_at > tick: state.windup_ticks = strike_at - tick
	elif motion == "windup" and tick < interrupted_until: state.motion = "hurt"
	if not bleeds.is_empty(): state.bleeding = true
	if not poisons.is_empty(): state.poisoned = true
	if tick < pinned_until: state.pinned = true
	for until in curses.values():
		if tick < until:
			state.cursed = true
			break
	if tick < freeze_until: state.frozen = true
	elif tick < chill_until: state.chilled = true
	if tick < interrupted_until: state.interrupted = true
	state.facing = facing
	if is_overseer(): state.overseer = true
	if story_owner:
		state.story_step = story_step
		state.raised = raised
		if channel_until > tick:
			state.channel = true
			state.motion = "windup"
	return state

func hit(amount: int, tick: int) -> int:
	var dealt := mini(hp,amount)
	hp -= dealt
	if dealt > 0: hit_serial += 1
	hurt_until = tick + 4
	if strike_at == 0: motion = "hurt"
	if hp == 0:
		clear_effects()
		respawn_at = tick + int(RESPAWN_TICKS[kind])
		target = 0
		strike_at = 0
	return dealt
