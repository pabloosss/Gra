extends RefCounted

const HEALTH := {"rat":3, "skeleton":5, "zombie":9}
const SPEED := {"rat":1.65, "skeleton":1.0, "zombie":0.7}
const RESPAWN_TICKS := 240
var kind: String
var home: Vector2
var pos: Vector2
var hp: int
var target := 0
var next_attack := 0
var hurt_until := 0
var attack_until := 0
var respawn_at := 0
var motion := "idle"

func _init(species: String, origin: Vector2):
	kind = species
	home = origin
	respawn()

func respawn():
	pos = home
	hp = HEALTH[kind]
	target = 0
	respawn_at = 0
	next_attack = 0
	attack_until = 0
	hurt_until = 0
	motion = "idle"

func snapshot() -> Dictionary:
	return {"kind":kind,"p":pos,"hp":hp,"motion":motion}

func hit(amount: int, tick: int) -> int:
	var dealt := mini(hp,amount)
	hp -= dealt
	hurt_until = tick + 5
	motion = "hurt"
	if hp == 0:
		respawn_at = tick + RESPAWN_TICKS
		target = 0
	return dealt
