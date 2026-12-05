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
