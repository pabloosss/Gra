extends RefCounted

## X/Z metres of the outdoor map. The mine and cellar use separate coordinates.
const BOUNDS := Rect2i(-134,-607,268,640)
# Interior scenes start beyond the side banks, around x = ±160 m.
const INTERIOR_X := 138.0

static func contains(point: Vector2) -> bool:
	return Rect2(BOUNDS).grow(-1.0).has_point(point)

static func region(pos: Vector2) -> String:
	if pos.y <= -466: return "Kaplica Popiołu"
	if pos.y <= -295: return "Cmentarz przy rozstajach" if pos.x < 0 else "Wypalona wieś"
	if pos.y <= -205: return "Rozstaje przy wyrobisku"
	if pos.x <= -61 and pos.y <= -44: return "Rozbity wóz"
	if pos.x >= 28 and pos.y <= -35: return "Stary sad"
	if pos.y <= -118: return "Spalony Młyn"
	return "Osada pod Dzwonnicą" if pos.y >= 1 else "Trakt pielgrzymów"
