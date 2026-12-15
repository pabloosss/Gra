extends RefCounted

const HEALTH := {"rat":3, "skeleton":7, "zombie":10, "warden":28}
const SPEED := {"rat":1.85, "skeleton":1.25, "zombie":0.83, "warden":1.55}
const NAMES := {"rat":"Szczur młynarza","skeleton":"Kościany wartownik","zombie":"Popielnik","warden":"Dzwonnik z Pogorzeliska"}
const XP := {"rat":4,"skeleton":7,"zombie":8,"warden":18}
const DROP_CHANCE := {"rat":0.12,"skeleton":0.25,"zombie":0.30,"warden":1.0}
const COINS := {"rat":[1,1,1,1,5],"skeleton":[1,1,5,5,5],"zombie":[1,5,5,5,10],"warden":[10]}
# Distances in metres, timings in 20 Hz server ticks.
const NOTICE_RADIUS := 5.0
const CHASE_RADIUS := NOTICE_RADIUS * 2.0
const REACH := {"rat":0.95,"skeleton":1.5,"zombie":1.6,"warden":2.8}
const WINDUP := {"rat":4,"skeleton":9,"zombie":16,"warden":20}
const OVERSEER_REACH := 2.6
const OVERSEER_WINDUP := 24
const COOLDOWN := {"rat":24,"skeleton":29,"zombie":40,"warden":42}
const DAMAGE := {"rat":1,"skeleton":2,"zombie":3,"warden":4}
const RESPAWN_TICKS := {"rat":480,"skeleton":640,"zombie":800,"warden":1800}
var cave_id := ""
var kind: String
var home: Vector2
var pos: Vector2
var hp: int
var target := 0
var next_attack := 0
var strike_at := 0
var swing_target := 0
var hurt_until := 0
var attack_until := 0
var respawn_at := 0
var motion := "idle"
var facing := 0.0
var contributors := {}
var bleeds := {}
var training: bool
var expedition_tier := 0

func _init(species: String, origin: Vector2, practice := false):
	kind = species
	home = origin
	training = practice
	respawn()

func respawn():
	pos = home
	hp = max_health()
	target = 0
	respawn_at = 0
	next_attack = 0
	attack_until = 0
	strike_at = 0
	swing_target = 0
	hurt_until = 0
	contributors.clear()
	bleeds.clear()
	motion = "idle"
	facing = 0.0

static func uses_skeleton_model(species: String) -> bool:
	return species == "skeleton" or species == "warden"

func face(direction: Vector2):
	if kind != "rat" and direction.length_squared() > 0.000001:
		facing = atan2(direction.x,direction.y)

func max_health() -> int:
	return ceili(float(HEALTH[kind]) * (1.0 + 0.30 * expedition_tier))

func is_overseer() -> bool:
	return expedition_tier >= 3 and cave_id == "GornikZyly"

func attack_reach() -> float:
	return OVERSEER_REACH if is_overseer() else float(REACH[kind])

func snapshot() -> Dictionary:
	var state := {"kind":kind,"p":pos,"hp":hp,"max_hp":max_health(),"tier":expedition_tier,"motion":motion}
	if not bleeds.is_empty(): state.bleeding = true
	if kind != "rat": state.facing = facing
	if is_overseer(): state.overseer = true
	return state

func hit(amount: int, tick: int) -> int:
	var dealt := mini(hp,amount)
	hp -= dealt
	hurt_until = tick + 4
	if strike_at == 0: motion = "hurt"
	if hp == 0:
		bleeds.clear()
		respawn_at = tick + int(RESPAWN_TICKS[kind])
		target = 0
		strike_at = 0
	return dealt
