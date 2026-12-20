extends RefCounted
## View-model sockets in metres. In the hand frame +Y follows the shaft and
## -Z is the striking edge. The imported meshes and their world pivots stay intact.
const Bow := preload("res://weapon_bow.gd")
const Weapons := preload("res://weapon_data.gd")

# Source X/Z scale, shaft scale, yaw, and grip centre on the source Y axis.
# Separate longitudinal scaling leaves ~35 mm for the fingers to wrap around
# even when a staff or a greatsword needs a long space for the second hand.
const MOUNTS := {
	"":              Vector4(0.39, 0.53, -90,  0.000),
	"guard_sword":   Vector4(0.42, 0.55, -90, -0.020),
	"duelist_rapier": Vector4(0.41, 0.50, -90,  0.000),
	"rune_sword":    Vector4(0.47, 0.52,  90, -0.010),
	"greatsword":    Vector4(0.37, 0.46, -90,  0.110),
	"wood_axe":      Vector4(0.34, 0.56, -90,  0.000),
	"raider_axe":    Vector4(0.34, 0.58, -90, -0.120),
	"bearded_axe":   Vector4(0.34, 0.54, -90, -0.025),
	"forge_hammer":  Vector4(0.36, 0.54, -90,  0.000),
	"iron_mace":     Vector4(0.35, 0.57,   0, -0.025),
	"war_hammer":    Vector4(0.32, 0.67,   0, -0.045),
	"scout_dagger":  Vector4(0.42, 0.45, -90, -0.035),
	"hooked_dagger": Vector4(0.43, 0.44, -90, -0.015),
	"watch_spear":   Vector4(0.35, 0.53, -90, -0.350),
	"watch_halberd": Vector4(0.35, 0.50, -90, -0.350),
	"ash_staff":     Vector4(0.35, 0.60,   0, -0.215),
	"ember_staff":   Vector4(0.39, 0.56,   0, -0.200),
	"spark_wand":    Vector4(0.41, 0.51,   0,  0.000),
	"march_sword":   Vector4(1.24, 1.15, -90, -0.008),
	"march_axe":     Vector4(1.09, 1.02,  90, -0.015),
	"march_mace":    Vector4(1.12, 1.07,   0, -0.015),
}
# Signed distance along the *mounted* haft. Only the greatsword has its
# supporting hand behind the sword hand, between it and the pommel.
const SUPPORT := {
	"greatsword": -0.126, "raider_axe": 0.194, "war_hammer": 0.20,
	"watch_halberd": 0.245, "watch_spear": 0.31,
	"ash_staff": 0.255, "ember_staff": 0.26,
}
# Y interval past the upper hand, then horizontal scale of the weapon head.
# Heavy heads retain most of their original proportions above a narrow haft.
const HEADS := {
	"war_hammer":    Vector3(0.35, 0.60, 0.55),
	"greatsword":    Vector3(0.21, 0.25, 0.46),
	"raider_axe":    Vector3(0.29, 0.40, 0.46),
	"watch_halberd": Vector3(0.25, 0.40, 0.42),
	"forge_hammer":  Vector3(0.16, 0.33, 0.45),
	"iron_mace":     Vector3(0.22, 0.45, 0.44),
}
# Board scale, stand-off, and bracket depth to the inside of the board.
const SHIELDS := {
	"buckler":      Vector3(0.47, 0.127, 0.132),
	"guard_shield": Vector3(0.45, 0.127, 0.132),
	"tower_shield": Vector3(0.47, 0.127, 0.132),
	"round_shield": Vector3(0.66, 0.075, 0.086),
	"kite_shield":  Vector3(0.68, 0.075, 0.094),
}

static func support(id: String) -> float:
	return SUPPORT.get(Weapons.silhouette(id), 0.0)

static func mount(model: Node3D, item: String) -> void:
	var id := Weapons.silhouette(item)
	if SHIELDS.has(id):
		var board: Vector3 = SHIELDS[id]
		model.basis = Basis(Vector3.UP, PI).scaled(Vector3.ONE * board.x)
		model.position.z = -board.y
		mount_handle(model, board.z)
	elif id in ["hunting_bow", "war_bow"]:
		# Limbs along +X, arrow along +Z in the source rig. Raise the nock
		# over the index finger while keeping the arrow on the animated cord.
		var size := 0.50 if id == "hunting_bow" else 0.53
		model.basis = Basis(Vector3(-0.15,0.989,0).normalized(), Vector3(0.989,0.15,0).normalized(), Vector3.FORWARD).scaled(Vector3.ONE * size)
		model.position = model.basis.x * 0.052
		Bow.mount(model, item)
	elif id in ["brass_knuckles", "claw_knuckles"]:
		# Strike along source -X with the bar running down the four fingers.
		model.basis = Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP).scaled(Vector3.ONE * 0.44)
		model.position = Vector3(0,0,-0.016) if id == "brass_knuckles" else Vector3.ZERO
	else:
		var fit: Vector4 = MOUNTS.get(id, MOUNTS[""])
		model.basis = Basis(Vector3.UP, deg_to_rad(fit.z)).scaled(Vector3(fit.x, fit.y, fit.x))
		model.position = -model.basis.y * fit.w
		if HEADS.has(id): fit_head(model, fit.x, HEADS[id])

# Only the prewarmed view model gets a private copy. Never deform the shared
# imported mesh, which also supplies the shop, loot and other players.
static func fit_head(model: Node3D, grip_scale: float, head: Vector3) -> void:
	for part: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		var fitted := ArrayMesh.new()
		for surface in part.mesh.get_surface_count():
			var arrays := part.mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			for i in points.size():
				var p := points[i]
				var width := lerpf(1.0, head.z/grip_scale, smoothstep(head.x, head.y, p.y))
				var factor := Vector3(width, 1, width)
				points[i] = p * factor
				normals[i] = (normals[i] / factor).normalized()
			arrays[Mesh.ARRAY_VERTEX] = points
			arrays[Mesh.ARRAY_NORMAL] = normals
			fitted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			fitted.surface_set_material(surface, part.mesh.surface_get_material(surface))
		part.mesh = fitted

# Original shield backs have either a flat strap or a horizontal boss.
# Bridge the gap with a vertical leather grip and two iron brackets. Bake
# them into a single surface at equip/warmup time, in unscaled hand space.
static func mount_handle(model: Node3D, depth: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var material := StandardMaterial3D.new()
	material.albedo_texture = preload("res://art/weapons/medieval/palette.png")
	material.roughness = 0.8
	tool.set_material(material)
	var part := CylinderMesh.new()
	part.top_radius = 1.0
	part.bottom_radius = 1.0
	part.radial_segments = 8
	part.rings = 0
	var faces := part.get_faces()
	stamp(tool, faces, Vector3.ZERO, Vector3(0.017,0.078,0.017), Vector2(6.5,0.5))
	for sign_y in [-1, 1]:
		var y: float = 0.077 * sign_y
		stamp(tool, faces, Vector3(0,y,-depth*0.5), Vector3(0.016,0.016,depth*0.5+0.013), Vector2(2.5,0.5))
		stamp(tool, faces, Vector3(0,y,-depth+0.006), Vector3(0.028,0.028,0.009), Vector2(3.5,0.5))
		stamp(tool, faces, Vector3(0,y,0.012), Vector3(0.010,0.010,0.005), Vector2(2.5,1.5))
	tool.generate_normals()
	tool.index()
	var handle := MeshInstance3D.new()
	handle.name = "ShieldGrip"
	handle.mesh = tool.commit()
	handle.transform = model.transform.affine_inverse()
	model.add_child(handle)

static func stamp(tool: SurfaceTool, faces: PackedVector3Array, center: Vector3, size: Vector3, tile: Vector2) -> void:
	var frame := Basis.IDENTITY if center.is_zero_approx() else Basis(Vector3.RIGHT, PI/2)
	for vertex in faces:
		tool.set_uv(tile / 8.0)
		tool.add_vertex(center + (frame * vertex) * size)
