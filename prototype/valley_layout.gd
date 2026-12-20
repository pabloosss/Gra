extends RefCounted

## X/Z metres of the outdoor map. The mine and cellar use separate coordinates.
const BOUNDS := Rect2i(-120,-427,240,460)
# Interior scenes start beyond the side banks, around x = ±160 m.
const INTERIOR_X := 130.0

static func contains(point: Vector2) -> bool:
	return Rect2(BOUNDS).grow(-1.0).has_point(point)

static func region(pos: Vector2) -> String:
	if pos.y <= -335: return "Kaplica Popiołu"
	if pos.y <= -213: return "Cmentarz przy rozstajach" if pos.x < 0 else "Wypalona wieś"
	if pos.y <= -146: return "Rozstaje przy wyrobisku"
	if pos.x <= -50 and pos.y <= -31: return "Rozbity wóz"
	if pos.x >= 22 and pos.y <= -23: return "Stary sad"
	if pos.y <= -83: return "Spalony Młyn"
	return "Osada pod Dzwonnicą" if pos.y >= 1 else "Trakt pielgrzymów"
