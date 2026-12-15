extends RefCounted

const Weapons := preload("res://weapon_data.gd")
static var spark: GradientTexture2D

static func create(shot: Dictionary) -> Node3D:
	var kind: String = shot.get("kind","fireball")
	var node: Node3D
	if kind == "arrow":
		node = Weapons.arrow_model(shot.weapon)
		var heading: Vector3 = shot.v.normalized()
		var up := Vector3.RIGHT if absf(heading.y) > 0.99 else Vector3.UP
		node.basis = Basis.looking_at(heading,up)
	else:
		var orb := Sprite3D.new()
		orb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		if kind == "arcane":
			if not spark:
				spark = GradientTexture2D.new()
				spark.gradient = Gradient.new()
				spark.gradient.offsets = PackedFloat32Array([0.0,0.22,0.46,0.72,1.0])
				spark.gradient.colors = PackedColorArray([Color.WHITE,Color("#d3f6ff"),Color("#7ab9ff"),Color("#735fe494"),Color("#5748ac00")])
				spark.fill = GradientTexture2D.FILL_RADIAL
				spark.fill_from = Vector2(0.5,0.5)
				spark.fill_to = Vector2(1.0,0.5)
			orb.texture = spark
			orb.pixel_size = 0.008
		else:
			orb.texture = load("res://art/fire_projectile.png")
			orb.hframes = 2
			orb.vframes = 2
			orb.pixel_size = 0.0075
			orb.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		node = orb
	node.set_meta("kind",kind)
	return node

# Brief impact wave. Damage and line of sight are decided by the server.
static func blast(parent: Node3D, point: Vector2, radius: float):
	var wave := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = radius - 0.18
	ring.outer_radius = radius
	ring.rings = 36
	ring.ring_segments = 6
	var heat := StandardMaterial3D.new()
	heat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	heat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	heat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	heat.albedo_color = Color("#ffb243")
	ring.material = heat
	wave.mesh = ring
	wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(wave)
	wave.position = Vector3(point.x,0.12,point.y)
	wave.scale = Vector3.ONE*0.15
	var flare := OmniLight3D.new()
	flare.position.y = 0.8
	flare.light_color = Color("#ff7c28")
	flare.light_energy = 4
	flare.omni_range = radius*1.6
	wave.add_child(flare)
	var motion := wave.create_tween().set_parallel(true)
	motion.tween_property(wave,"scale",Vector3.ONE,0.29).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	motion.tween_property(heat,"albedo_color",Color(1.0,0.18,0.02,0.0),0.34)
	motion.tween_property(flare,"light_energy",0.0,0.33)
	motion.chain().tween_callback(wave.queue_free)
