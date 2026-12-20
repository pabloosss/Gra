extends RefCounted

## Shared by the ground renderer, landmarks and the map. Coordinates are world X/Z.
const TRAILS := {
	"west": [Vector2(-2.6, -21.5), Vector2(-7, -20.6), Vector2(-13, -22.5),
		Vector2(-17.8, -26), Vector2(-18.1, -33), Vector2(-19.4, -38.5),
		Vector2(-18, -43.2), Vector2(-9.1, -42), Vector2(-4, -44.6)],
	"graves": [Vector2(-10, -58.4), Vector2(-15.3, -61.7), Vector2(-21.8, -61),
		Vector2(-28, -63.3), Vector2(-30, -69.2), Vector2(-28, -74.8),
		Vector2(-24.6, -79.2), Vector2(-18, -80.8), Vector2(-14.6, -81.2)],
	"east": [Vector2(4, -59.8), Vector2(8.7, -58.6), Vector2(14.5, -61.5),
		Vector2(21.3, -62), Vector2(23.6, -65.8), Vector2(26.4, -69.7),
		Vector2(26, -76.8), Vector2(23.4, -79.8), Vector2(19.2, -83),
		Vector2(14, -83.8), Vector2(10.3, -83.3)],
	"ridge": [Vector2(26.2, -73.3), Vector2(32.7, -74.4), Vector2(37.4, -75.1),
		Vector2(39.8, -77.4), Vector2(40, -81.4), Vector2(35.2, -81.15),
		Vector2(30, -82.2), Vector2(26.4, -83.8), Vector2(22, -85.8), Vector2(17, -83.4)],
}

const CAMPS := {
	"west": [Vector2(-21.8, -30), "Rozbity wóz", "Broken Cart"],
	"graves": [Vector2(-33.6, -71.6), "Kostnica", "Charnel House"],
	"east": [Vector2(31, -70.3), "Orczy totem", "Orc Totem"],
}
