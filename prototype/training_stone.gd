extends Node3D

const L := preload("res://language.gd")
const REACH := 1.6
const STATIONS := [
	{"p":Vector2(-16,14), "prompt":"Przywołaj kościanego wartownika", "foes":["skeleton"], "color":Color("#e9bf79")},
	{"p":Vector2(-16,10), "prompt":"Przywołaj popielnika", "foes":["zombie"], "color":Color("#a6c381")},
	{"p":Vector2(-16,6), "prompt":"Przywołaj szczura", "foes":["rat"], "color":Color("#c7977e")},
	{"p":Vector2(-23,14), "prompt":"Przywołaj stado szczurów", "foes":["rat","rat","rat"], "color":Color("#e49b63")},
	{"p":Vector2(-23,10), "prompt":"Przywołaj patrol nieumarłych", "foes":["skeleton","zombie"], "color":Color("#99bfd1")},
	{"p":Vector2(-23,6), "prompt":"Przywołaj Dzwonnika", "foes":["warden"], "color":Color("#e98262")},
	{"p":Vector2(-29,14), "prompt":"Przywołaj orka wojownika", "foes":["orc"], "color":Color("#ef6452")},
	{"p":Vector2(-29,10), "prompt":"Przywołaj orka łucznika", "foes":["orc_archer"], "color":Color("#4de6bc")},
	{"p":Vector2(-29,6), "prompt":"Przywołaj orka maga", "foes":["orc_mage"], "color":Color("#c787ff")},
]
const FORMATIONS := {
	1:[Vector2.ZERO],
	2:[Vector2(-1,0),Vector2(1,0)],
	3:[Vector2(0,0.8),Vector2(-1.25,-0.75),Vector2(1.25,-0.75)]
}

static func nearby(point: Vector2) -> Dictionary:
	for site in STATIONS:
		if point.distance_squared_to(site.p) <= REACH * REACH: return site
	return {}

static func add_colliders(world: Node3D):
	var stones := StaticBody3D.new()
	stones.name = "KolizjeKamieniTreningowych"
	var shape := CylinderShape3D.new()
	shape.radius = 0.41
	shape.height = 1.12
	for site in STATIONS:
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.position = Vector3(site.p.x,0.56,site.p.y)
		stones.add_child(collider)
	world.add_child(stones)

var prompt := ""

func place(site: Dictionary):
	position = Vector3(site.p.x,0,site.p.y)
	var pigment := StandardMaterial3D.new()
	pigment.albedo_color = site.color
	pigment.emission_enabled = true
	pigment.emission = site.color
	pigment.emission_energy_multiplier = 0.6
	$Obrecz.material_override = pigment
	$Runa.material_override = pigment
	prompt = "[E] " + site.prompt
	add_to_group("localized_signs")
	refresh_language()

func refresh_language():
	$Nazwa.text = L.t(prompt)
