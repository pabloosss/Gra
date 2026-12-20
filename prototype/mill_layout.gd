extends RefCounted

const HATCH := Vector2(-11,-26)
const CENTER := Vector2(-160,-31)
const EXIT := CENTER + Vector2(0,9)
const ALTAR := CENTER + Vector2(0,-8)
const SEALS := [CENTER + Vector2(-5.6,-4), CENTER + Vector2(5.6,-4), CENTER + Vector2(0,-6.2)]

static func inside(pos: Vector2) -> bool:
	return pos.x < -100.0
