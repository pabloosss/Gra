extends RefCounted

## Shared by the ground renderer, landmarks and the map. Coordinates are world X/Z.
const TRAILS := {
	# Two loops from the first bend. Follow the wheel tracks past the relay to
	# the cart and the stream, or go through the orchard and rejoin at the ford.
	"west": [Vector2(-4,-55),Vector2(-17,-62),Vector2(-29,-61),Vector2(-37,-64),
		Vector2(-49,-68),Vector2(-59,-76),Vector2(-71,-82),Vector2(-80,-85),
		Vector2(-81,-89),Vector2(-88,-92),Vector2(-88,-97),Vector2(-94,-105),
		Vector2(-103,-112),Vector2(-97,-119),Vector2(-81,-124),Vector2(-73,-134),
		Vector2(-60,-139),Vector2(-50,-138),Vector2(-41,-143),Vector2(-36,-146),
		Vector2(-31,-142.4),Vector2(-27,-146)],
	"orchard": [Vector2(-4,-55),Vector2(9,-51),Vector2(24,-53),Vector2(37,-60),
		Vector2(46,-66),Vector2(55,-70),Vector2(64,-74),Vector2(70,-83),
		Vector2(64,-91),Vector2(49,-93),Vector2(37,-89),Vector2(24,-96),
		Vector2(11,-93),Vector2(2,-97)],
	"mill": [Vector2(-36,-146),Vector2(-41,-149),Vector2(-41,-155),Vector2(-42,-160),
		Vector2(-38,-165),Vector2(-32,-164),Vector2(-27,-165)],
	"pit": [Vector2(-4,-240),Vector2(6,-238),Vector2(12,-242),Vector2(21,-244),
		Vector2(30,-244),Vector2(36,-246),Vector2(37,-251),Vector2(33,-264)],
	"graves": [Vector2(-72,-343),Vector2(-79,-341),Vector2(-85,-343),Vector2(-87,-349),
		Vector2(-85,-355),Vector2(-81,-359),Vector2(-74,-358)],
	# The funeral road connects the mortuary and the field hospital.
	"lazaret": [Vector2(-72,-343),Vector2(-59,-346),Vector2(-48,-343),Vector2(-39,-348),
		Vector2(-27,-351),Vector2(-16,-348),Vector2(-4,-340),Vector2(11,-343),
		Vector2(27,-350),Vector2(43,-351),Vector2(54,-347),Vector2(65,-342),Vector2(69,-345)],
	"east": [Vector2(65,-342),Vector2(73,-342),Vector2(80,-348),Vector2(79,-357),
		Vector2(74,-361),Vector2(66,-363),Vector2(63,-359)],
	"ridge": [Vector2(79,-357),Vector2(88,-358),Vector2(92,-368),Vector2(100,-381),
		Vector2(97.5,-392),Vector2(96,-399),Vector2(101,-399),Vector2(105,-402.2),
		Vector2(110,-403),Vector2(105,-405.8),Vector2(101,-405),Vector2(96,-407),
		Vector2(83,-401),Vector2(77,-387),Vector2(69,-374),Vector2(74,-361)],
	# Short turnoffs to yards beyond sight of the paving.
	"gate": [Vector2(-9,-28),Vector2(-2,-30),Vector2(4,-31)],
	"coach": [Vector2(-71,-82),Vector2(-70,-89),Vector2(-74,-98),Vector2(-81,-97),Vector2(-88,-92)],
	"herbalist": [Vector2(64,-74),Vector2(68,-69),Vector2(74,-68)],
	"winch": [Vector2(30,-244),Vector2(33,-238),Vector2(40,-235)],
	"watch": [Vector2(-42,-290),Vector2(-36,-292),Vector2(-29,-294)],
	"abbey": [Vector2(-22,-495),Vector2(-30,-505),Vector2(-29,-513),Vector2(-20,-518),
		Vector2(-12,-520),Vector2(-11,-517.5)],
}

const CAMPS := {
	"west": [Vector2(-90.8,-93), "Rozbity wóz", "Broken Cart"],
	"graves": [Vector2(-90.6,-351.6), "Kostnica", "Charnel House"],
	"east": [Vector2(101,-392.3), "Orczy totem", "Orc Totem"],
}
