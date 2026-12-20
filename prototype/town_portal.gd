extends Node3D
## The server owns the destination and lifetime. This is the town end of the gate.
const LANDING := Vector2(0,23.5)
const CENTER := Vector2(0,21.8)
const REACH := 2.3
const Gate := preload("res://town_portal.gdshader")

var countdown := Label3D.new()
var remaining := 0

static func available(p: Dictionary) -> bool:
	return p.get("return_seconds",0) > 0 and in_reach(p.p)

static func in_reach(pos: Vector2) -> bool:
	return pos.distance_squared_to(CENTER) <= REACH * REACH

func _init():
	hide()
	position = Vector3(CENTER.x,0,CENTER.y)
	var gate := MeshInstance3D.new()
	gate.mesh = gate_mesh()
	gate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(gate)
	var light := OmniLight3D.new()
	light.position.y = 0.86
	light.light_color = Color("#58bcff")
	light.light_energy = 1.65
	light.light_specular = 0.2
	light.omni_range = 3.2
	add_child(light)
	countdown.position.y = 2.44
	countdown.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	countdown.font_size = 56
	countdown.pixel_size = 0.0026
	countdown.outline_size = 11
	countdown.render_priority = 3
	countdown.outline_render_priority = 2
	countdown.outline_modulate = Color("#081833")
	countdown.visibility_range_end = 16
	add_child(countdown)

func sync(seconds: int) -> void:
	if remaining == seconds: return
	remaining = seconds
	visible = seconds > 0
	if visible:
		countdown.text = "%02d:%02d" % [floori(seconds / 60.0),seconds % 60]
		countdown.modulate = Color("#ffbf7f") if seconds <= 10 else Color("#dcffff")

# One batch for the floor seal, upright vortex and orbiting sparks. The shader
# places the quads around a common axis without moving nodes every frame.
static func gate_mesh() -> ArrayMesh:
	var brush := SurfaceTool.new()
	brush.begin(Mesh.PRIMITIVE_TRIANGLES)
	var material := ShaderMaterial.new()
	material.shader = Gate
	brush.set_material(material)
	for i in 74:
		brush.set_uv2(Vector2(i,0))
		for p in [Vector2(-1,-1),Vector2(-1,1),Vector2(1,1),Vector2(1,-1)]:
			brush.set_uv(p)
			brush.add_vertex(Vector3(p.x,p.y,0))
		for corner in [0,1,2,0,2,3]:
			brush.add_index(4*i + corner)
	var mesh := brush.commit()
	mesh.custom_aabb = AABB(Vector3(-1.5,-0.1,-1.5),Vector3(3,3,3))
	return mesh
