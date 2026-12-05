extends Node3D
## Local origin is the centre of the right fist. All equipped meshes extend along +Y.
const Weapons := preload("res://weapon_data.gd")
const HAND_SCALES := {"guard_sword":0.50,"raider_axe":0.44,"iron_mace":0.54}
var starter := Node3D.new()
var equipped_mesh: Node3D
var weapon_id := ""

func _ready():
	starter.name = "Starter"
	add_child(starter)
	build_starter()
	var glove := Color("#624c43")
	var leather := Color("#503127")
	part(Vector3(0.028,-0.012,0.003),Vector3(0.065,0.108,0.074),glove)
	for i in range(4):
		part(Vector3(-0.003,0.032-0.024*i,0.022),Vector3(0.066,0.020,0.043),glove.lightened(0.09))
	part(Vector3(0.014,0.032,-0.029),Vector3(0.048,0.034,0.045),glove)
	var wrist:=part(Vector3(0.067,-0.081,0.057),Vector3(0.096,0.145,0.10),leather)
	wrist.rotation_degrees=Vector3(-27,0,25)
	var sleeve:=part(Vector3(0.105,-0.148,0.107),Vector3(0.109,0.16,0.12),Color("#343940"))
	sleeve.rotation_degrees=wrist.rotation_degrees

func set_weapon(item: String):
	var id := Weapons.id_for(item)
	if weapon_id == id: return
	weapon_id = id
	if equipped_mesh:
		remove_child(equipped_mesh)
		equipped_mesh.queue_free()
		equipped_mesh = null
	starter.visible = id.is_empty()
	if id.is_empty(): return
	equipped_mesh = Weapons.model(id)
	equipped_mesh.name = "HeldWeapon"
	equipped_mesh.scale *= float(HAND_SCALES[id])
	for mesh: MeshInstance3D in equipped_mesh.find_children("*","MeshInstance3D",true,false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Keep the atlas legible in the unlit mine without brightening world models.
		var material := mesh.get_active_material(0).duplicate() as StandardMaterial3D
		material.emission_enabled = true
		material.emission = Color.WHITE
		material.emission_texture = material.albedo_texture
		material.emission_energy_multiplier = 0.30
		mesh.material_override = material
	add_child(equipped_mesh)

func build_starter():
	var steel := Color("#aebeca")
	var edge := Color("#e1e9ec")
	var gold := Color("#be9452")
	var leather := Color("#503127")
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := []
	for section in [Vector2(0.085,0.038),Vector2(0.16,0.037),Vector2(0.63,0.026),Vector2(0.76,0)]:
		var y:float = section.x
		var width:float = section.y
		var ridge := width*0.38
		rings.append([Vector3(-width,y,0),Vector3(0,y,ridge),Vector3(width,y,0),Vector3(0,y,-ridge)])
	for row in range(3):
		for side in range(4):
			var next := (side+1)%4
			for vertex in [rings[row][side],rings[row+1][side],rings[row][next],rings[row][next],rings[row+1][side],rings[row+1][next]]:
				mesh.set_color(edge if side%2==0 else steel)
				mesh.add_vertex(vertex)
	mesh.generate_normals()
	var blade := MeshInstance3D.new()
	blade.mesh=mesh.commit()
	var material:=StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	blade.material_override=material
	starter.add_child(blade)
	part(Vector3(0,0.079,0),Vector3(0.215,0.027,0.042),gold,starter)
	part(Vector3.ZERO,Vector3(0.037,0.145,0.036),leather,starter)
	part(Vector3(0,-0.089,0),Vector3(0.051,0.040,0.045),gold,starter)
	part(Vector3(0,-0.090,0.025),Vector3(0.025,0.022,0.010),Color("#a43b43"),starter)

func part(at: Vector3, dimensions: Vector3, tint: Color, parent: Node3D = self) -> MeshInstance3D:
	var piece:=MeshInstance3D.new()
	var shape:=BoxMesh.new()
	shape.size=dimensions
	var material:=StandardMaterial3D.new()
	material.albedo_color=tint
	material.emission_enabled=true
	material.emission=tint
	material.emission_energy_multiplier=0.46
	shape.material=material
	piece.mesh=shape
	piece.position=at
	piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(piece)
	return piece
