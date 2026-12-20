extends RefCounted

## X/Z metres of the outdoor map. The mine and cellar use separate coordinates.
const BOUNDS := Rect2i(-86,-247,172,280)

static func contains(point: Vector2) -> bool:
	return Rect2(BOUNDS).grow(-1.0).has_point(point)

static func region(pos: Vector2) -> String:
	if pos.y <= -184: return "Kaplica Popiołu"
	if pos.y <= -119: return "Cmentarz przy rozstajach" if pos.x < 0 else "Wypalona wieś"
	if pos.y <= -88: return "Rozstaje przy wyrobisku"
	if pos.x <= -36 and pos.y <= -20: return "Rozbity wóz"
	if pos.x >= 12 and pos.y <= -12: return "Stary sad"
	if pos.y <= -49: return "Spalony Młyn"
	return "Osada pod Dzwonnicą" if pos.y >= 1 else "Trakt pielgrzymów"
