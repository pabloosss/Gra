extends RefCounted

const HATCH := Vector2(-34,-148)
const CENTER := Vector2(-160,-31)
# Keep the machinery, chains, collisions and map anchored to the same walls.
const HALF_WIDTH := 9.0
const WIDTH := HALF_WIDTH * 2.0
const MILLSTONE := Vector3(1.04-HALF_WIDTH,0,-4.40)
const SLUICE := Vector3(HALF_WIDTH-1.19,0.67,-4.33)
const SIDE_X := HALF_WIDTH-1.4
const EXIT := CENTER + Vector2(0,9)
const ALTAR := CENTER + Vector2(0,-8)
const SEALS := [CENTER + Vector2(-SIDE_X,-4), CENTER + Vector2(SIDE_X,-4), CENTER + Vector2(0,-6.2)]

static func inside(pos: Vector2) -> bool:
	return pos.x < -preload("res://valley_layout.gd").INTERIOR_X
