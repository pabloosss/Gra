extends RefCounted

const Weapons := preload("res://weapon_data.gd")
const LIGHT := {
	"arcane":[Color.WHITE,Color("#d3f6ff"),Color("#7ab9ff"),Color("#735fe494"),Color("#5748ac00")],
	"orc_bolt":[Color.WHITE,Color("#f7cdff"),Color("#cf58ff"),Color("#7a27dbba"),Color("#5a13db00")],
	"orc_arrow":[Color.WHITE,Color("#fff6ac"),Color("#ffac40"),Color("#e1512090"),Color("#f84e0800")]
}
const WAVES := {
	"blast":[Color("#ffb243"),Color("#ff7c28")],
	"shatter":[Color("#c5f7ff"),Color("#51afff")],
	"shockwave":[Color("#ffe6d2"),Color("#ee6453")],
}
static var sparks := {}

# Reuse the projectile's color while the archer draws or the mage channels.
static func glow(kind: String) -> Sprite3D:
	if not sparks.has(kind):
		var spark := GradientTexture2D.new()
		spark.gradient = Gradient.new()
		spark.gradient.offsets = PackedFloat32Array([0.0,0.22,0.46,0.72,1.0])
		spark.gradient.colors = PackedColorArray(LIGHT[kind])
		spark.fill = GradientTexture2D.FILL_RADIAL
		spark.fill_from = Vector2(0.5,0.5)
		spark.fill_to = Vector2(1.0,0.5)
		sparks[kind] = spark
	var orb := Sprite3D.new()
	orb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	orb.texture = sparks[kind]
	orb.pixel_size = 0.0045 if kind == "orc_arrow" else 0.008
	return orb

static func create(shot: Dictionary) -> Node3D:
	var kind: String = shot.get("kind","fireball")
	var node: Node3D
	if kind == "arrow" or kind == "orc_arrow":
		node = Weapons.arrow_model("war_bow" if kind == "orc_arrow" else shot.weapon)
		if kind == "orc_arrow":
			var tip := glow(kind)
			tip.position.z = -0.58
			node.add_child(tip)
		var heading: Vector3 = shot.v.normalized()
		var up := Vector3.RIGHT if absf(heading.y) > 0.99 else Vector3.UP
		node.basis = Basis.looking_at(heading,up)
	elif kind == "orc_bolt":
		node = glow(kind)
		var behind: Vector3 = -shot.v.normalized()
		for i in [1,2,3]:
			var tail := glow(kind)
			tail.position = behind * (0.17 * i)
			tail.scale = Vector3.ONE * (1.0 - 0.23 * i)
			tail.modulate.a = 1.0 - 0.22 * i
			node.add_child(tail)
	elif kind == "arcane":
		node = glow(kind)
	else:
		var orb := Sprite3D.new()
		orb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		orb.texture = load("res://art/fire_projectile.png")
		orb.hframes = 2
		orb.vframes = 2
		orb.pixel_size = 0.0075
		orb.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		node = orb
	node.set_meta("kind",kind)
	return node

# Brief impact wave. Damage and line of sight are decided by the server.
static func blast(parent: Node3D, point: Vector2, radius: float, kind: String):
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
	heat.albedo_color = WAVES[kind][0]
	ring.material = heat
	wave.mesh = ring
	wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(wave)
	wave.position = Vector3(point.x,0.12,point.y)
	wave.scale = Vector3.ONE*0.15
	var flare := OmniLight3D.new()
	flare.position.y = 0.8
	flare.light_color = WAVES[kind][1]
	flare.light_energy = 4
	flare.omni_range = radius*1.6
	wave.add_child(flare)
	var motion := wave.create_tween().set_parallel(true)
	motion.tween_property(wave,"scale",Vector3.ONE,0.29).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	motion.tween_property(heat,"albedo_color",Color(flare.light_color,0.0),0.34)
	motion.tween_property(flare,"light_energy",0.0,0.33)
	motion.chain().tween_callback(wave.queue_free)
