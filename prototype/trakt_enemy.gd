extends RefCounted

const HEALTH := {"rat":3, "skeleton":7, "zombie":10, "warden":28}
const SPEED := {"rat":1.85, "skeleton":1.25, "zombie":0.83, "warden":1.55}
const NAMES := {"rat":"Szczur młynarza","skeleton":"Kościany wartownik","zombie":"Popielnik","warden":"Dzwonnik z Pogorzeliska"}
const XP := {"rat":4,"skeleton":7,"zombie":8,"warden":18}
const DROP_CHANCE := {"rat":0.18,"skeleton":0.32,"zombie":0.38,"warden":1.0}
const COINS := {"rat":[1,1,1,1,5],"skeleton":[1,5,5,5,10],"zombie":[1,5,5,10],"warden":[10]}
# Distances in metres, timings in 20 Hz server ticks.
const REACH := {"rat":0.95,"skeleton":1.5,"zombie":1.6,"warden":2.8}
const WINDUP := {"rat":4,"skeleton":9,"zombie":16,"warden":20}
const COOLDOWN := {"rat":24,"skeleton":29,"zombie":40,"warden":42}
const DAMAGE := {"rat":1,"skeleton":2,"zombie":3,"warden":4}
const RESPAWN_TICKS := 240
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
var contributors := {}
var training: bool

func _init(species: String, origin: Vector2, practice := false):
	kind = species
	home = origin
	training = practice
	respawn()

func respawn():
	pos = home
	hp = HEALTH[kind]
	target = 0
	respawn_at = 0
	next_attack = 0
	attack_until = 0
	strike_at = 0
	swing_target = 0
	hurt_until = 0
	contributors.clear()
	motion = "idle"

func snapshot() -> Dictionary:
	return {"kind":kind,"p":pos,"hp":hp,"motion":motion}

func hit(amount: int, tick: int) -> int:
	var dealt := mini(hp,amount)
	hp -= dealt
	hurt_until = tick + 4
	if strike_at == 0: motion = "hurt"
	if hp == 0:
		respawn_at = tick + (900 if kind == "warden" else RESPAWN_TICKS)
		target = 0
		strike_at = 0
	return dealt
