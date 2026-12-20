extends Node3D
## A spell cupped above the caster's palm. Local +Y is the direction of the plume.
const Heart := preload("res://held_heart.gdshader")
const Flame := preload("res://held_orb.gdshader")
const LIGHT_ENERGY := 0.12
static var core: SphereMesh
static var plume: ArrayMesh
var light := OmniLight3D.new()

func _init():
	if not core:
		core = SphereMesh.new()
		core.radius = 0.042
		core.height = 0.084
		core.radial_segments = 32
		core.rings = 18
		var material := ShaderMaterial.new()
		material.shader = Heart
		core.material = material
		plume = build_plume()
	for surface in [core,plume]:
		var part := MeshInstance3D.new()
		part.mesh = surface
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(part)
	light.light_color = Color("#ff812c")
	light.light_energy = LIGHT_ENERGY
	light.light_specular = 0.12
	light.omni_range = 0.25
	light.shadow_enabled = false
	add_child(light)
	set_notify_local_transform(true)

func _notification(what: int):
	if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED:
		# The hand scales this spell down to a spark immediately after release.
		light.light_energy = LIGHT_ENERGY * clampf(scale.x,0.0,1.5)

# The geometry is shared. Only the shader moves the ribbons and sparks.
static func build_plume() -> ArrayMesh:
	var brush := SurfaceTool.new()
	brush.begin(Mesh.PRIMITIVE_TRIANGLES)
	var material := ShaderMaterial.new()
	material.shader = Flame
	brush.set_material(material)
	var index := 0
	for group in 3:
		var pieces: int = [1,15,24][group] # soft glow, rising flame, drifting embers
		var steps: int = [1,18,1][group]
		for i in pieces:
			brush.set_uv2(Vector2(group,i))
			for j in steps+1:
				for side in [-1,1]:
					brush.set_uv(Vector2(side,float(j)/steps))
					brush.add_vertex(Vector3(side * 0.06,0.12 * j/steps,0))
					if j > 0 and side == 1:
						for corner in [index-3,index-2,index,index-3,index,index-1]:
							brush.add_index(corner)
					index += 1
	var mesh := brush.commit()
	mesh.custom_aabb = AABB(Vector3(-0.13,-0.13,-0.13),Vector3(0.26,0.31,0.26))
	return mesh
