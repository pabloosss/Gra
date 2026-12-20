extends RefCounted

const Weapons := preload("res://weapon_data.gd")
const Wake := preload("res://spell_wake.gdshader")
const LIGHT := {
	"fireball":[Color("#fff6bf"),Color("#ffd168"),Color("#ff720e70"),Color("#ff39002e"),Color("#ee270000")],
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
static var wake_mesh: ArrayMesh
static var colors := {}

class Comet extends Sprite3D:
	var lamp: OmniLight3D
	var width: float
	var aura: Sprite3D

	func _ready():
		set_process(lamp != null)

	func _process(_delta: float):
		var camera := get_viewport().get_camera_3d()
		if not camera: return
		var distance := camera.global_position.distance_to(global_position)
		var fade := smoothstep(0.35,1.95,distance)
		# Never cover the crosshair with the caster's own spell.
		if not is_equal_approx(fade,modulate.a):
			modulate.a = fade
			pixel_size = width * lerpf(0.39,1.0,fade)
			lamp.light_energy = 1.25 * fade
			if aura: aura.modulate.a = 0.42*fade
		lamp.visible = camera.far > 45.0 and distance < 14.0

# Vertex animation moves all ribbons and motes in one shared surface.
static func mesh_for_wake() -> ArrayMesh:
	if wake_mesh: return wake_mesh
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var index := 0
	for group in 3:
		var pieces: int = [6,4,24][group] # Flames, spiral arcs, sparks
		var steps: int = [11,7,1][group]
		for i in pieces:
			surface.set_uv2(Vector2(i,group))
			for j in steps+1:
				for side in [-1,0,1]:
					surface.set_uv(Vector2(float(j)/steps,side))
					surface.add_vertex(Vector3(side*0.4,0.0,float(j)/steps))
					if j > 0 and side > -1:
						for corner in [index-4,index-3,index,index-4,index,index-1]:
							surface.add_index(corner)
					index += 1
	wake_mesh = surface.commit()
	wake_mesh.custom_aabb = AABB(Vector3(-0.5,-0.5,-0.2),Vector3(1,1,1.8))
	return wake_mesh

static func wake(orb: Comet, kind: String, velocity: Vector3):
	if not colors.has(kind):
		var material := ShaderMaterial.new()
		material.shader = Wake
		material.set_shader_parameter("glow",LIGHT[kind][1])
		material.set_shader_parameter("ember",LIGHT[kind][3])
		material.set_shader_parameter("twist",1.0 if kind == "fireball" else -1.6)
		colors[kind] = material
	var trail := MeshInstance3D.new()
	trail.mesh = mesh_for_wake()
	trail.material_override = colors[kind]
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var direction := velocity.normalized() if not velocity.is_zero_approx() else Vector3.FORWARD
	trail.basis = Basis.looking_at(direction,Vector3.RIGHT if absf(direction.y)>0.99 else Vector3.UP)
	orb.add_child(trail)
	orb.width = orb.pixel_size
	orb.lamp = OmniLight3D.new()
	orb.lamp.light_color = Color(LIGHT[kind][2],1.0)
	orb.lamp.shadow_enabled = false
	orb.lamp.light_energy = 1.25
	orb.lamp.omni_range = 2.2
	orb.lamp.light_specular = 0.15
	orb.lamp.distance_fade_enabled = true
	orb.lamp.distance_fade_begin = 9
	orb.lamp.distance_fade_length = 5
	orb.add_child(orb.lamp)

# Reuse the projectile's color while the archer draws or the mage channels.
static func glow(kind: String, flying := false) -> Sprite3D:
	if not sparks.has(kind):
		var spark := GradientTexture2D.new()
		spark.gradient = Gradient.new()
		spark.gradient.offsets = PackedFloat32Array([0.0,0.22,0.46,0.72,1.0])
		spark.gradient.colors = PackedColorArray(LIGHT[kind])
		spark.fill = GradientTexture2D.FILL_RADIAL
		spark.fill_from = Vector2(0.5,0.5)
		spark.fill_to = Vector2(1.0,0.5)
		sparks[kind] = spark
	var orb := Comet.new() if flying else Sprite3D.new()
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
		if image.load_svg_from_string(svg) != OK: return glow("ghost",true)
		image.generate_mipmaps()
		sparks.wraith = ImageTexture.create_from_image(image)
	var spirit := Comet.new()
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
	else:
		var hue := "ghost" if shot.get("cursed",false) else kind
		if not LIGHT.has(hue): hue = "fireball"
		if kind == "ghost":
			node = wraith()
			var aura := glow(hue)
			node.aura = aura
			node.render_priority = 2
			aura.render_priority = -1
			aura.modulate.a = 0.42
			aura.scale = Vector3.ONE * 1.58
			node.add_child(aura)
		else:
			node = glow(hue,true)
			if hue == "fireball": node.pixel_size = 0.015
		wake(node,hue,shot.get("v",Vector3.FORWARD))
	node.set_meta("kind",kind)
	return node

# One depth-tested surface per confirmed impact. The server alone determines
# damage and line of sight. Keep the rim inside the actual radius of the hit.
static func blast(parent: Node3D, point: Vector2, radius: float, kind: String):
	if not is_finite(radius) or not point.is_finite() or radius <= 0.0 or not WAVES.has(kind): return
	var wave := Impact.new()
	wave.position = Vector3(point.x,0.12,point.y)
	wave.kind = kind
	wave.reach = radius
	wave.duration = 0.44
	parent.add_child(wave)

class Impact extends "res://skill_visual.gd":
	var lamp := OmniLight3D.new()

	func _ready():
		lamp.position.y = 0.8
		lamp.light_color = WAVES[kind][1]
		lamp.omni_range = reach * 1.6
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 9.0
		lamp.distance_fade_length = 5.0
		add_child(lamp)
		super()

	func _process(delta: float):
		age += delta
		if age >= duration:
			queue_free()
			return
		if age < next_frame: return
		next_frame = (floorf(age*40)+1.0)/40.0
		var camera := get_viewport().get_camera_3d()
		if camera:
			eye = to_local(camera.global_position)
			lamp.visible = camera.far > 45.0
		var t := age/duration
		fade = (1.0-smoothstep(0.22,1.0,t))*lerpf(0.48,1.0,smoothstep(1.7,3.8,eye.length()))
		lamp.light_energy = 3.6 * (1.0-smoothstep(0.0,0.78,t)) * fade
		var rim := reach*(1.0-0.8*(1.0-minf(1.0,t*1.65))**2)
		var heat: Color = WAVES[kind][0]
		var ash: Color = WAVES[kind][1]
		strokes.clear_surfaces()
		strokes.surface_begin(Mesh.PRIMITIVE_TRIANGLES,glow)
		ring(Vector3.ZERO,rim,minf(rim,0.39),Color(ash,0.62))
		ring(UP*0.02,rim,minf(rim,0.092),heat)
		for i in 16:
			var angle := i*TAU/16.0
			var out := ray(angle)
			var side := out.cross(UP)
			var length := 0.66 + 0.23 * sin(i*17.33)
			var base := out * (length*rim)
			var lift := length * 4.0*t*(1.0-t)
			var tip := base + UP*lift
			match kind:
				"blast":
					var cinder := tip+out*0.23+side*0.31*t
					streak(cinder,cinder-(out+UP)*0.18,0.031,heat,0.98,0.0)
					streak(base,tip*0.73,0.093,ash,0.60,0.0)
				"corpse":
					var bend := base + UP * lift*0.6 - side * 0.18
					streak(base*0.67,bend,0.048,ash,0.79)
					streak(bend,tip*0.86+side*0.25,0.048,heat,0.91,0.0)
				"shatter":
					var peak := tip + out*0.17
					band(base-side*0.095,base+side*0.095,peak,peak,Color(ash,0.32),heat)
					streak(peak,base,0.034,heat,0.96,0.0)
				"shockwave":
					streak(base*0.43,base,0.036,ash,0.72)
					streak(base,out*rim+UP*lift*0.18,0.042,heat,0.82,0.0)
		strokes.surface_end()
