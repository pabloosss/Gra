extends RefCounted

## Shared by the server, terrain shader, illustrated map and field notes.
## Centre X/Z, yaw in degrees, architecture style, optional exhibit id.
const YARDS := [
	[Vector2(10,-31),-90,"guard","gate"],
	[Vector2(-15,-28),90,"home",""],
	[Vector2(-37,-74),0,"stable","relay"],
	[Vector2(-49,-80),0,"home",""],
	[Vector2(-74,-105),0,"sheds",""],
	[Vector2(80,-68),-90,"herb","orchard"],
	[Vector2(80,-82),-90,"home",""],
	[Vector2(-50,-153),90,"granary","mill"],
	[Vector2(-53,-167),90,"ruin",""],
	[Vector2(-14,-158),-90,"ruin",""],
	[Vector2(-33,-196),90,"sheds",""],
	[Vector2(-1,-210),-90,"home",""],
	[Vector2(46,-235),-90,"winch","mine"],
	[Vector2(46,-249),-90,"sheds",""],
	[Vector2(-23,-294),-90,"watch",""],
	[Vector2(-90,-331),180,"house_graves","graves"],
	[Vector2(-97,-341),90,"ruin",""],
	[Vector2(-39,-357),0,"vigil","crossing"],
	[Vector2(-27,-361),0,"ruin",""],
	[Vector2(44,-323),90,"home",""],
	[Vector2(72,-320),-90,"ruin",""],
	[Vector2(80,-333),180,"infirmary","ward"],
	[Vector2(91,-345),-90,"ruin",""],
	[Vector2(47,-380),90,"home",""],
	[Vector2(37,-369),0,"ruin",""],
	[Vector2(87,-386),0,"watch",""],
	[Vector2(-46,-437),-90,"ruin",""],
	[Vector2(-60,-460),90,"watch",""],
	[Vector2(62,-453),-90,"ruin",""],
	[Vector2(-36,-513),90,"abbey","chapel"],
	[Vector2(-19,-529),90,"ruin",""],
	[Vector2(22,-507),-90,"watch",""],
]

const TITLES := {
	"gate":["Strażnica przy gościńcu","Roadside guardhouse"],
	"relay":["Stajnia woźnicy","Carter’s stable"],
	"orchard":["Suszarnia ziół","Herb drying house"],
	"mill":["Spichlerz nocnej zmiany","Night shift granary"],
	"mine":["Wyciąg górników","Miners’ hoist"],
	"graves":["Dom grabarza","Gravedigger’s house"],
	"crossing":["Dom czuwania","Vigil house"],
	"ward":["Izba opatrunkowa","Dressing station"],
	"chapel":["Dom pielgrzymów","Pilgrims’ lodge"]
}

static func title(id: String) -> String:
	return TITLES[id][int(preload("res://language.gd").english())] if TITLES.has(id) else ""

static func doorstep(yard: Array) -> Vector2:
	return yard[0] + Vector2.DOWN.rotated(-deg_to_rad(yard[1])) * 4.7
