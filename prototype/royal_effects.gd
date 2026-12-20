extends "res://camp_outpost.gd"
## Extra rig-bound props for the private Act I encounters. Geometry is built
## once on spawn. Motion and warnings follow the existing server snapshot.
const SkeletonFoe := preload("res://skeleton_visual.gd")
const GOLD := Color("#ffd079")
const BLOOD := Color("#971932")
const RUBY := Color("#fa3a33")
const STEEL := Color("#878796")
const DARK := Color("#231e35")
const LINKS := 11

var actor: SkeletonFoe
var rig: Skeleton3D
var mount: Node3D
var role := ""
var casting := false
var windup := false
var tension := 0.0
var time := 0.0
var prop: MeshInstance3D
var chain: MultiMesh
var buckler: MeshInstance3D
var left_hand: Node3D
var shard: MeshInstance3D
var flare: MeshInstance3D
var fire: OmniLight3D

static func sync(foe: Node3D, entry: Dictionary):
	if not foe is SkeletonFoe or not foe.body: return
	var tag: String
	match entry.get("story_step", 0):
		22: tag = "hook"
		50: tag = "sentinel"
		62: tag = "standard" if entry.get("role", "") == "Chorąży" else "raider"
		71: tag = "guard"
		72: tag = "raised" if entry.get("raised", false) else "king"
		_: return
	var fx = foe.get_meta("royal_effects") if foe.has_meta("royal_effects") else null
	if fx and fx.role != tag:
		fx.detach()
		fx = null
	if not fx:
		fx = new()
		fx.name = "RoyalEffects"
		fx.actor = foe
		fx.rig = foe.body.get_node("Rig_Medium/Skeleton3D")
		fx.role = tag
		foe.set_meta("royal_effects", fx)
		fx.rig.add_child(fx)
	fx.casting = entry.get("channel", false)
	if tag in ["guard","sentinel"]:
		fx.windup = entry.get("guarding", false)
	else:
		fx.windup = entry.get("motion", "") == "windup" and not entry.get("stagger_ticks", 0)

func detach():
	actor.helmet.show()
	actor.shield.show()
	actor.blade.show()
	actor.update_appearance()
	rig.remove_child(self)
	queue_free()

func _ready():
	process_priority = 1
	# Keep the requested suit independent of the shared skeleton materials.
	var eyes := StandardMaterial3D.new()
	eyes.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	eyes.albedo_color = Color("#ff7041") if role != "raised" else Color("#dc76ff")
	actor.eyes.material_override = eyes
	var iron := actor.helmet.get_active_material(0).duplicate() as StandardMaterial3D
	iron.albedo_color = Color("#8d596d") if role in ["guard","sentinel"] else Color("#68445f")
	if role != "hook":
		actor.helmet.material_override = iron
		actor.shield.material_override = iron
	match role:
		"hook": _hook()
		"king":
			_crown()
			_buckler()
		"guard","sentinel": _shield()
		"raider": _medallion()
		"standard": _banner()
		_:
			set_process(false)
			return
	_process(0.0)

func _begin():
	canvas.begin(Mesh.PRIMITIVE_TRIANGLES)
	canvas.set_smooth_group(-1)

func _finish(label: String) -> MeshInstance3D:
	finish(canvas, false)
	var mesh := get_child(-1) as MeshInstance3D
	mesh.name = label
	var skin := mesh.material_override as StandardMaterial3D
	skin.roughness = 0.61
	skin.metallic = 0.16
	skin.emission_enabled = true
	skin.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	skin.emission = Color.WHITE
	skin.emission_energy_multiplier = 0.22
	return mesh

func _hook():
	mount = rig.get_node("Blade")
	actor.blade.hide()
	# One instanced oval link. Alternate its plane along the chain.
	var ring := TorusMesh.new()
	ring.rings = 12
	ring.ring_segments = 5
	ring.inner_radius = 0.031
	ring.outer_radius = 0.078
	var steel := StandardMaterial3D.new()
	steel.albedo_color = STEEL
	steel.metallic = 0.38
	steel.roughness = 0.44
	steel.emission_enabled = true
	steel.emission = Color("#463546")
	ring.material = steel
	chain = MultiMesh.new()
	chain.transform_format = MultiMesh.TRANSFORM_3D
	chain.mesh = ring
	chain.instance_count = LINKS
	var links := MultiMeshInstance3D.new()
	links.name = "Chain"
	links.multimesh = chain
	links.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(links)
	_begin()
	rod(Vector3.ZERO, Vector3.DOWN * 0.18, 0.051, STEEL, 0.065)
	for h in [0.023, 0.12]: rod(Vector3.DOWN * h, Vector3.DOWN * (h + 0.046), 0.082, BRASS)
	var point := Vector3.DOWN * 0.18
	for j in 9:
		var theta := PI * (j + 1) / 8.0
		var to := Vector3(0.155 * (1.0 - cos(theta)), -0.18 - 0.155 * sin(theta), 0)
		rod(point, to, 0.066 - j * 0.004, STEEL, 0.061 - j * 0.004)
		point = to
	rod(point, Vector3(0.226, 0.011, 0), 0.049, GOLD, 0.002)
	rod(Vector3(0.278,-0.084,0), Vector3(0.21,-0.132,0), 0.035, BRASS, 0.002)
	prop = _finish("Hook")

func _crown():
	mount = actor.helmet.get_parent()
	actor.helmet.hide()
	_begin()
	for i in 12:
		var a := Vector3.BACK.rotated(Vector3.UP, TAU * (i - 0.5) / 12)
		var b := Vector3.BACK.rotated(Vector3.UP, TAU * (i + 0.5) / 12)
		var mid := (a + b).normalized()
		var base := Vector3.UP * 0.155
		panel(BLOOD.darkened(0.32), a * 0.443, b * 0.443, base + b * 0.443, base + a * 0.443)
		rod(a * 0.443, b * 0.443, 0.032, GOLD)
		rod(base + a * 0.443, base + b * 0.443, 0.024, BRASS)
		var tip := mid * 0.518 + base + Vector3.UP * (0.34 if i % 2 == 0 else 0.15)
		facet(BRASS, base + a * 0.443, base + b * 0.443, tip)
		rod(base + a * 0.443, tip, 0.032, GOLD, 0.012)
		rod(mid * 0.427 + Vector3.UP * 0.074, mid * 0.464 + Vector3.UP * 0.074, 0.038, GOLD, 0.021)
	prop = _finish("Crown")
	_begin()
	rod(Vector3.DOWN * 0.185, Vector3.ZERO, 0.001, Color("#85142e"), 0.106)
	rod(Vector3.ZERO, Vector3.UP * 0.185, 0.106, RUBY, 0.001)
	shard = _finish("Crystal")
	shard.reparent(prop, false)
	shard.position = Vector3(0, 0.171, 0.499)
	fire = OmniLight3D.new()
	fire.light_color = RUBY
	fire.omni_range = 2.4
	fire.light_specular = 0.34
	shard.add_child(fire)
	var gradient := GradientTexture2D.new()
	gradient.fill = GradientTexture2D.FILL_RADIAL
	gradient.fill_from = Vector2(0.5, 0.5)
	gradient.fill_to = Vector2(1.0, 0.5)
	gradient.gradient = Gradient.new()
	gradient.gradient.offsets = PackedFloat32Array([0, 0.28, 1])
	gradient.gradient.colors = PackedColorArray([Color.WHITE, Color(1,1,1,0.42), Color(1,1,1,0)])
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	glow.billboard_keep_scale = true
	glow.albedo_texture = gradient
	glow.albedo_color = RUBY
	flare = MeshInstance3D.new()
	flare.mesh = QuadMesh.new()
	flare.material_override = glow
	flare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flare.position.z = 0.108
	shard.add_child(flare)

func _crest(center: Vector3, radius: float):
	# Echo the seal on the mill hatch and the three locks.
	var outline := [Vector2(-0.88,-0.65), Vector2(-1,0.59), Vector2(-0.5,-0.04),
		Vector2(0,1.0), Vector2(0.5,-0.04), Vector2(1,0.59), Vector2(0.88,-0.65)]
	for i in outline.size():
		var a: Vector2 = outline[i-1] * radius
		var b: Vector2 = outline[i] * radius
		rod(center + Vector3(a.x,a.y,0), center + Vector3(b.x,b.y,0), radius * 0.085, GOLD)
	rod(center, center + Vector3.BACK * 0.045, radius * 0.23, RUBY, 0.001)

func _shield():
	mount = rig.get_node("Shield")
	actor.shield.hide()
	_begin()
	var points := [Vector3(0,-0.645,0), Vector3(0.34,-0.3,0), Vector3(0.394,0.421,0),
		Vector3(0,0.547,0), Vector3(-0.394,0.421,0), Vector3(-0.34,-0.3,0)]
	for i in points.size():
		var a: Vector3 = points[i-1]
		var b: Vector3 = points[i]
		var hub := Vector3(0,0,0.108)
		facet(BLOOD if i % 2 else WINE.darkened(0.18), a, b, hub)
		rod(a, b, 0.039, BRASS)
		rod(a, hub, 0.012, DARK)
		rod(a, a + Vector3.BACK * 0.058, 0.046, GOLD, 0.023)
	rod(Vector3.BACK * 0.076, Vector3.BACK * 0.117, 0.264, BRASS, 0.237)
	rod(Vector3.BACK * 0.118, Vector3.BACK * 0.129, 0.222, DARK)
	_crest(Vector3.BACK * 0.135, 0.163)
	rod(Vector3.FORWARD * 0.25, Vector3.ZERO, 0.061, IRON)
	prop = _finish("RoyalShield")

# In the assault, only the standard-bearer carries the banner. Give the
# other two thralls its insignia without suggesting that they can block.
func _medallion():
	mount = actor.helmet.get_parent()
	_begin()
	rod(Vector3.FORWARD * 0.045, Vector3.ZERO, 0.128, BRASS)
	rod(Vector3.ZERO, Vector3.BACK * 0.012, 0.106, DARK)
	_crest(Vector3.BACK * 0.017, 0.075)
	prop = _finish("CrownSeal")

# The dead king never performs the royal guards' shield block. His smaller
# round shield stays by his side, leaving the crystal visible during casting.
func _buckler():
	left_hand = rig.get_node("Shield")
	actor.shield.hide()
	_begin()
	var axis := Vector3.BACK
	for i in 12:
		var a := Vector3.UP.rotated(axis, TAU*i/12.0)
		var b := Vector3.UP.rotated(axis, TAU*(i+1)/12.0)
		facet(DARK if i%2 else IRON, a*0.387, b*0.387, axis*0.085)
		rod(a*0.38, b*0.38, 0.032, BRASS)
		rod(a*0.305 + axis*0.012, a*0.305 + axis*0.049, 0.026, GOLD, 0.012)
	rod(axis*-0.21, Vector3.ZERO, 0.064, IRON)
	rod(axis*0.038, axis*0.084, 0.244, BRASS)
	rod(axis*0.084, axis*0.099, 0.216, BLOOD.darkened(0.52))
	_crest(axis*0.108, 0.157)
	buckler = _finish("RoyalBuckler")

func _banner():
	mount = rig.get_node("Shield")
	actor.shield.hide()
	_begin()
	rod(Vector3.DOWN * 0.49, Vector3.UP * 2.51, 0.048, WOOD)
	rod(Vector3.UP * 2.43, Vector3.UP * 2.78, 0.105, GOLD, 0.001)
	rod(Vector3(-0.395,2.38,0), Vector3(0.47,2.38,0), 0.039, BRASS)
	for s: float in [-1, 1]:
		var inner := Vector3(0, 2.38, 0.065)
		var top := Vector3(0.393 * s, 2.38, 0.038)
		var hem := Vector3(0.393 * s, 1.53, 0.089)
		var tip := Vector3(0, 1.29, 0.126)
		panel(BLOOD if s < 0 else WINE, inner, top, hem, tip)
		rod(top, hem, 0.018, BRASS)
		rod(hem, tip, 0.025, GOLD)
		rod(hem, hem + Vector3.DOWN * 0.241, 0.021, GOLD, 0.004)
	_crest(Vector3(0, 1.856, 0.131), 0.231)
	prop = _finish("Standard")

func _process(delta: float):
	time += delta
	var fallen := actor.motion == &"death"
	tension = move_toward(tension, float(windup and not fallen), 4.0 * delta)
	match role:
		"hook": _swing()
		"king":
			buckler.position = left_hand.position + Vector3(0.15,0.07,0.26)
			buckler.rotation = Vector3(0.07,0.32,0.06)
			if fallen: buckler.transform = left_hand.transform
			prop.visible = not fallen
			prop.transform = mount.transform.translated_local(Vector3(0, 0.681, 0))
			var light := 0.94 + 0.16 * sin(time * 18) if casting else 0.12 + 0.03 * sin(time * 3)
			shard.scale = Vector3.ONE * (0.94 + 0.37 * light)
			flare.scale = Vector3.ONE * (0.3 + light)
			fire.light_energy = light * 2.85
			var mat := shard.material_override as StandardMaterial3D
			mat.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
			mat.emission = RUBY.lerp(Color("#ffd481"), light * 0.56)
			mat.emission_energy_multiplier = light * 2.5
		"raider":
			prop.transform = mount.transform.translated_local(Vector3(0,-0.153,0.407))
		"guard","sentinel":
			prop.position = mount.position + Vector3(-0.265 * tension, 0.175 + 0.29 * tension, 0.345 + 0.12 * tension)
			prop.rotation = Vector3(-0.13 * tension, 0.41 - 0.41 * tension, 0.06 + 0.1 * tension)
			if fallen: prop.transform = mount.transform
		"standard":
			prop.position = mount.position
			prop.rotation.z = -0.32 + 0.046 * sin(3.2 * time)
			prop.rotation.x = -0.085 + 0.049 * sin(2.4 * time)
			if fallen: prop.transform = mount.transform

func _swing():
	var angle := lerpf(-0.58 + 0.1 * sin(2.4 * time), -1.18, tension)
	if actor.motion == &"attack" and actor.player.current_animation == &"attack":
		var progress := actor.player.current_animation_position / actor.player.current_animation_length
		angle = lerpf(-1.18, 1.25, smoothstep(0, 0.55, progress))
		angle = lerpf(angle, -0.58, smoothstep(0.55, 1.0, progress))
	var aim := Vector3.BACK.rotated(Vector3.UP, angle)
	var across := aim.cross(Vector3.UP)
	var p := mount.position
	for i in LINKS:
		var t := (i + 0.5) / LINKS
		# As the links hit the floor they slide along it without shortening.
		var drop := sin(t * PI) * (1.0 - tension)
		var dy := minf(0.092 * drop + 0.012, maxf(0.0, p.y - 0.418))
		var end := p + aim * sqrt(0.109 * 0.109 - dy * dy) + Vector3.DOWN * dy
		var dir := p.direction_to(end)
		var side := across.rotated(dir, 0.5 * PI * (i % 2) + 0.32)
		var frame := Basis(dir * 1.54, side.cross(dir), side)
		chain.set_instance_transform(i, Transform3D(frame, (p + end) * 0.5))
		p = end
	prop.position = p
	prop.rotation.z = sin(time * 3.2) * 0.09 - 1.1 * tension
	prop.rotation.y = 0.3 * angle
