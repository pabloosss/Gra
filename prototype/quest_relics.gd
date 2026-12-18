extends Node3D

const Quests := preload("res://quests.gd")
const SITES := {"Zielarka":["Srebrnik",0,"Zerwij gałązkę srebrnika"],"Strazniczka":["Ksiega",1,"Zabierz księgę warty"]}
const RAID_SITES := {
	0:["Torba","Przeszukaj torbę gońca"],
	2:["Rozkaz","Zabierz zapieczętowany rozkaz"]
}

func _ready():
	var bag := new_site("Torba",Vector3(19.8,0,-77.4),"Torba gońca")
	var orders := new_site("Rozkaz",Vector3(35.7,0,-86.2),"Czerwony rozkaz")
	if "--server" in OS.get_cmdline_user_args(): return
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

func new_site(key: String, point: Vector3, caption: String) -> Node3D:
	var node := Node3D.new()
	node.name = key
	node.position = point
	node.hide()
	add_child(node)
	if "--server" not in OS.get_cmdline_user_args():
		var label := $Ksiega/Podpis.duplicate() as Label3D
		label.text = caption
		label.position.y = 1.25
		node.add_child(label)
	return node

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
	return pos.distance_squared_to(Vector2(point.x,point.z)) <= 2.1 * 2.1

func nearby(states: Dictionary, pos: Vector2) -> String:
	for npc in SITES:
		var site: Array = SITES[npc]
		if Quests.progress(states,npc) == site[1] and in_reach(site[0],pos): return npc
	var stage := Quests.progress(states,Quests.RAID)
	if RAID_SITES.has(stage) and in_reach(RAID_SITES[stage][0],pos): return Quests.RAID
	return ""

static func prompt(id: String, states: Dictionary) -> String:
	return RAID_SITES[states[id]][1] if id == Quests.RAID else SITES[id][2]

func display(states: Dictionary):
	for npc in SITES:
		var site: Array = SITES[npc]
		get_node(NodePath(site[0])).visible = Quests.progress(states,npc) == site[1]
	for stage in RAID_SITES:
		get_node(NodePath(RAID_SITES[stage][0])).visible = Quests.progress(states,Quests.RAID) == stage
