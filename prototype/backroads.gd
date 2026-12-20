extends RefCounted

## Shared by the ground renderer, landmarks and the map. Coordinates are world X/Z.
const TRAILS := {
	# Two loops from the first bend. Follow the wheel tracks to the cart
	# and the stream, or go through the orchard and rejoin before the ford.
	"west": [Vector2(-4,-40),Vector2(-16,-46),Vector2(-29,-44),Vector2(-38,-47),
		Vector2(-50,-56),Vector2(-64,-63),Vector2(-65,-67),Vector2(-72,-70),
		Vector2(-72,-75),Vector2(-78,-83),Vector2(-87,-90),Vector2(-81,-97),
		Vector2(-70,-99),Vector2(-59,-104),Vector2(-46,-104),Vector2(-36,-101),
		Vector2(-31,-104),Vector2(-26,-100.4),Vector2(-22,-104)],
	"orchard": [Vector2(-4,-40),Vector2(7,-37),Vector2(20,-41),Vector2(27,-46),
		Vector2(36,-50),Vector2(45,-54),Vector2(51,-63),Vector2(45,-71),
		Vector2(30,-73),Vector2(18,-69),Vector2(11,-72),Vector2(2,-70)],
	"mill": [Vector2(-31,-104),Vector2(-36,-107),Vector2(-36,-113),Vector2(-37,-118),
		Vector2(-33,-123),Vector2(-27,-122),Vector2(-22,-123)],
	"pit": [Vector2(-4,-172),Vector2(4,-174),Vector2(13,-176),Vector2(22,-176),
		Vector2(28,-178),Vector2(29,-183),Vector2(25,-196)],
	"graves": [Vector2(-57,-243),Vector2(-64,-241),Vector2(-70,-243),Vector2(-72,-249),
		Vector2(-70,-255),Vector2(-66,-259),Vector2(-59,-258)],
	# The funeral road connects the mortuary and the field hospital.
	"lazaret": [Vector2(-57,-243),Vector2(-48,-246),Vector2(-35,-243),Vector2(-25,-248),
		Vector2(-15,-249),Vector2(-4,-246),Vector2(8,-251),Vector2(18,-249),
		Vector2(29,-251),Vector2(39,-247),Vector2(50,-242),Vector2(54,-245)],
	"east": [Vector2(50,-242),Vector2(58,-242),Vector2(65,-248),Vector2(64,-257),
		Vector2(59,-261),Vector2(51,-263),Vector2(48,-259)],
	"ridge": [Vector2(65,-248),Vector2(73,-254),Vector2(76,-264),Vector2(84,-278),
		Vector2(84,-285),Vector2(89,-285),Vector2(93,-288.2),Vector2(98,-289),
		Vector2(93,-291.8),Vector2(89,-291),Vector2(84,-293),Vector2(71,-287),
		Vector2(62,-277),Vector2(59,-261)],
}

const CAMPS := {
	"west": [Vector2(-74.8,-71), "Rozbity wóz", "Broken Cart"],
	"graves": [Vector2(-75.6,-251.6), "Kostnica", "Charnel House"],
	"east": [Vector2(89,-278.3), "Orczy totem", "Orc Totem"],
}
