extends Node3D

const Quests := preload("res://quests.gd")
const Props := preload("res://relic_props.gd")
const REACH := 2.1

# Only stages with a physical interaction belong here. The server and each
# client use the same positions, but only the local client reveals a prop.
const SITES := {
	"Kupiec":{
		2:["Worek","Zabezpiecz worek żyta","Ostatni worek żyta",Vector2(-35.65,-158.95),1.53],
		3:["Bochen","Zabierz czarny bochen","Czarny bochen",Vector2(-36.9,-148.2),1.56]
	},
	"Zielarka":{
		0:["Bandaz","Zbadaj zakrwawiony bandaż","Zakrwawiony bandaż",Vector2(56.2,-339.6),1.6],
		2:["Srebrnik","Zerwij gałązkę srebrnika"],
		3:["Kociol","Uwarz odtrutkę","Kocioł zielarki",Vector2(66.8,-348.5),1.53]
	},
	"Strazniczka":{
		1:["Ksiega","Zabierz księgę warty"],
		2:["Znicz","Zapal znicz","Bezimienny grób",Vector2(-83.94,-344.14),1.21],
		3:["Pieczec","Zdejmij pieczęć z kraty","Pieczęć na kracie",Vector2(-89.95,-348.05),1.98]
	},
	Quests.RAID:{
		0:["Torba","Przeszukaj torbę gońca","Torba gońca",Vector2(70.8,-357.4),1.25],
		1:["Rog","Ucisz róg strażnika","Róg strażnika",Vector2(99.62,-393.04),1.81],
		3:["Rozkaz","Zabierz zapieczętowany rozkaz","Czerwony rozkaz",Vector2(105.7,-408.2),1.25]
	},
	Quests.STORY:{
		0:["Oltarz","Rozpal błękitny ogień","Błękitny ołtarz",Vector2(1.7,-532.6),1.91],
		1:["Lancuch","Zerwij łańcuch rytualny","Łańcuch rytualny",Vector2(0,-538.3),1.88]
	}
}

func _ready():
	var render := "--server" not in OS.get_cmdline_user_args()
	for stages: Dictionary in SITES.values():
		for site: Array in stages.values():
			# The book and the herb are authored in quest_relics.tscn.
			if site.size() == 2: continue
			var node := Node3D.new()
			node.name = site[0]
			node.position = Vector3(site[3].x,0,site[3].y)
			node.hide()
			add_child(node)
			if not render: continue
			var label := $Ksiega/Podpis.duplicate() as Label3D
			label.text = site[2]
			label.position.y = site[4]
			node.add_child(label)
			if node.name != &"Torba" and node.name != &"Rozkaz":
				node.add_child(Props.new(node.name))
	if not render: return
	# Keep the candle and brazier burning after the interaction.
	for key in ["Znicz","Oltarz"]:
		var lit := Props.new(key,true)
		lit.name = key + "Zapalone"
		lit.position = get_node(NodePath(key)).position
		lit.hide()
		add_child(lit)
	var bag := $Torba as Node3D
	var orders := $Rozkaz as Node3D
	bag.rotation.y = -0.5
	var leather := material("#533423")
	var red := material("#aa3024")
	var gold := material("#e7a849",0.55)
	box(bag,Vector3(0,0.24,0),Vector3(0.65,0.46,0.28),leather)
	box(bag,Vector3(0,0.47,0),Vector3(0.68,0.06,0.31),red)
	box(bag,Vector3(0,0.35,0.15),Vector3(0.68,0.22,0.05),red)
	for side in [-1,1]:
		box(bag,Vector3(0.2*side,0.27,0.18),Vector3(0.07,0.34,0.03),leather)
		box(bag,Vector3(0.2*side,0.22,0.20),Vector3(0.10,0.09,0.02),gold)
		box(bag,Vector3(0.13*side,0.54,0),Vector3(0.04,0.10,0.05),leather)
	box(bag,Vector3(0,0.60,0),Vector3(0.30,0.04,0.05),leather)
	orders.rotation.y = -0.16
	orders.add_child(preload("res://art/props/chest_wood.glb").instantiate())
	var paper := material("#ffe1a0",0.28)
	roll(orders,0.078,0.74,paper)
	roll(orders,0.084,0.14,red)
	box(orders,Vector3(0,0.80,0.087),Vector3(0.106,0.106,0.04),gold).rotation.z = PI/4

static func material(tint: Color, glow := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	if glow > 0:
		mat.emission_enabled = true
		mat.emission = tint
		mat.emission_energy_multiplier = glow
	return mat

static func box(parent: Node3D, at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	var part := MeshInstance3D.new()
	part.mesh = shape
	part.material_override = mat
	part.position = at
	parent.add_child(part)
	return part

static func roll(parent: Node3D, radius: float, length: float, mat: Material):
	var shape := CylinderMesh.new()
	shape.radial_segments = 10
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = length
	var part := MeshInstance3D.new()
	part.mesh = shape
	part.material_override = mat
	part.position = Vector3(0,0.80,0)
	part.rotation.z = PI/2
	parent.add_child(part)

func in_reach(key: String, pos: Vector2) -> bool:
	var point: Vector3 = get_node(NodePath(key)).global_position
	return pos.distance_squared_to(Vector2(point.x,point.z)) <= REACH * REACH

func nearby(states: Dictionary, pos: Vector2) -> String:
	for id in SITES:
		var stage := Quests.progress(states,id)
		if SITES[id].has(stage) and in_reach(SITES[id][stage][0],pos): return id
	return ""

static func prompt(id: String, states: Dictionary) -> String:
	return SITES[id][states[id]][1]

func display(states: Dictionary):
	for id in SITES:
		var stage := Quests.progress(states,id)
		for index in SITES[id]:
			get_node(NodePath(SITES[id][index][0])).visible = stage == index
	if has_node("ZniczZapalone"):
		$ZniczZapalone.visible = Quests.progress(states,"Strazniczka") > 2
		$OltarzZapalone.visible = Quests.progress(states,Quests.STORY) > 0
