extends RefCounted

## Shared by the ground renderer, landmarks and the map. Coordinates are world X/Z.
const TRAILS := {
	# Two short loops from the first bend. Both rejoin the paved mill road.
	"west": [Vector2(-4,-22),Vector2(-16,-28),Vector2(-29,-26),Vector2(-38,-31),Vector2(-39,-35),
		Vector2(-46,-38),Vector2(-46,-43),Vector2(-55,-49),Vector2(-49,-55),
		Vector2(-36,-58),Vector2(-26,-55),Vector2(-21,-58),Vector2(-16,-54.4),Vector2(-12,-58)],
	"orchard": [Vector2(-4,-22),Vector2(7,-19),Vector2(16,-23),Vector2(25,-27),
		Vector2(31,-36),Vector2(25,-44),Vector2(10,-46),Vector2(-1,-39)],
	"mill": [Vector2(-21,-58),Vector2(-26,-61),Vector2(-26,-67),Vector2(-27,-72),
		Vector2(-23,-77),Vector2(-17,-76),Vector2(-12,-77)],
	"pit": [Vector2(-4,-92),Vector2(5,-96),Vector2(14,-96),Vector2(20,-98),Vector2(21,-103),Vector2(17,-116)],
	"graves": [Vector2(-35,-135),Vector2(-42,-133),Vector2(-48,-135),Vector2(-50,-141),
		Vector2(-48,-147),Vector2(-44,-151),Vector2(-37,-150)],
	# The flat funeral road joins both halves of the investigation below the crossroads.
	"lazaret": [Vector2(-35,-135),Vector2(-26,-138),Vector2(-13,-135),Vector2(-6,-140),
		Vector2(7,-143),Vector2(17,-139),Vector2(28,-134),Vector2(32,-137)],
	"east": [Vector2(28,-134),Vector2(36,-134),Vector2(43,-140),Vector2(42,-149),
		Vector2(37,-153),Vector2(29,-155),Vector2(26,-151)],
	"ridge": [Vector2(43,-140),Vector2(51,-146),Vector2(56,-153),Vector2(56,-160),
		Vector2(61,-160),Vector2(65,-163.2),Vector2(70,-164),Vector2(65,-166.8),Vector2(61,-166),Vector2(56,-168),
		Vector2(43,-162),Vector2(37,-153)],
}

const CAMPS := {
	"west": [Vector2(-48.8,-39), "Rozbity wóz", "Broken Cart"],
	"graves": [Vector2(-53.6,-143.6), "Kostnica", "Charnel House"],
	"east": [Vector2(61,-153.3), "Orczy totem", "Orc Totem"],
}
