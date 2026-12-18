extends RefCounted

const Weapons := preload("res://weapon_data.gd")
const LIGHT := {
	"ghost":[Color.WHITE,Color("#c6ffe9"),Color("#3fffcc"),Color("#24978794"),Color("#3a73b700")],
	"arcane":[Color.WHITE,Color("#d3f6ff"),Color("#7ab9ff"),Color("#735fe494"),Color("#5748ac00")],
	"orc_bolt":[Color.WHITE,Color("#f7cdff"),Color("#cf58ff"),Color("#7a27dbba"),Color("#5a13db00")],
	"orc_arrow":[Color.WHITE,Color("#fff6ac"),Color("#ffac40"),Color("#e1512090"),Color("#f84e0800")]
}
const WAVES := {
	"corpse":[Color("#8affd7"),Color("#b750f7")],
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

# The wraith has its own silhouette, distinct from the mint trail of a cursed spell.
static func wraith() -> Sprite3D:
	if not sparks.has("wraith"):
		var image := Image.new()
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 64 64">'
		svg += '<path fill="#79ffdc" stroke="#e5fff4" stroke-width="1.5" d="M5 57L10 26 18 11 34 4 48 10 54 22 54 39 61 55 47 48 48 59 31 50 25 60 21 48Z"/>'
		svg += '<path fill="#199b89" d="M5 57L13 34 19 41 34 46 50 35 61 55 47 48 48 59 31 50 25 60 21 48Z"/>'
		svg += '<path fill="#112639" d="M13 40L20 21 33 13 46 23 51 40 32 47Z"/>'
		svg += '<path fill="#cdfff6" d="M17 25L29 32 25 37 19 34ZM48 25L35 32 39 37 45 34Z"/></svg>'
		if image.load_svg_from_string(svg) != OK: return glow("ghost")
		image.generate_mipmaps()
		sparks.wraith = ImageTexture.create_from_image(image)
	var spirit := Sprite3D.new()
	spirit.texture = sparks.wraith
	spirit.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	spirit.pixel_size = 0.005
	return spirit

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
	elif kind in ["orc_bolt","ghost"] or shot.get("cursed",false):
		var hue := "orc_bolt" if kind == "orc_bolt" else "ghost"
		node = wraith() if kind == "ghost" else glow(hue)
		var behind: Vector3 = -shot.v.normalized()
		for i in [1,2,3]:
			var tail := glow(hue)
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
