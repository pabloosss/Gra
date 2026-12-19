extends Node3D
## Only the server resolves hits. These models never enter the enemy list.
const Cave := preload("res://cave.gd")
const HEIGHT := 1.65
const MINT := Color("#5af7c4")
const AZURE := Color("#75cbff")
const STEP := 1.0 / 20.0

class Guard extends "res://skeleton_visual.gd":
	# At 1.65 m tall the planted feet travel ~0.6 m per walking cycle
	# (1.067 s) and ~1.72 m per running cycle (0.8 s). The clips face +Z.
	const WALK_RATE := 0.56
	const RUN_RATE := 2.15
	var goal := Vector3.ZERO
	var remaining := 0.0
	var facing := 0.0
	var stride_phase := 0.0
	var hp := 0
	var max_hp := 0
	var seal := Sprite3D.new()
	var marker := Sprite3D.new()
	var fill := Sprite3D.new()
	var edge: StandardMaterial3D
	var charged: StandardMaterial3D

	func striding() -> bool:
		return motion == &"walk" or motion == &"run"

	func play_motion():
		if player.current_animation == &"walk" or player.current_animation == &"run":
			stride_phase = player.current_animation_position/player.current_animation_length
		super.play_motion()
		# Preserve which foot is planted through gait changes and short stops.
		if striding(): player.seek(stride_phase*player.current_animation_length,true)
		# Override the orange warning used by hostile warriors.
		blade.material_override = charged if motion == &"windup" else edge

	func track(point: Vector3, heading: float, snap: bool):
		facing = heading
		if snap or position.distance_squared_to(point) > 9.0:
			position = point
			rotation.y = facing
			remaining = 0.0
		elif not goal.is_equal_approx(point):
			# Consume one server step at constant speed. Two packets received
			# together still blend smoothly without a long queue under load.
			remaining = minf(remaining + STEP,2.0*STEP)
		goal = point

	func advance(delta: float):
		var previous := position
		if remaining > 0.0:
			position = position.lerp(goal,minf(1.0,delta/remaining))
			remaining = maxf(0.0,remaining-delta)
		var moving := striding()
		rotation.y = rotate_toward(rotation.y,facing,TAU*(3.0 if moving else 1.8)*delta)
		if moving and delta > 0.0:
			# A stationary frame holds the pose. Match even the fastest
			# pursuit (7.5 m/s), but cap large network corrections.
			var rate := RUN_RATE if motion == &"run" else WALK_RATE
			player.speed_scale = minf(3.5,position.distance_to(previous)/(delta*rate))

	func update_health(now: int, maximum: int):
		if hp == now and max_hp == maximum: return
		hp = now
		max_hp = maximum
		var width := 124.0*clampf(float(now)/maxi(1,maximum),0.0,1.0)
		fill.region_rect = Rect2(0,0,width,8)
		fill.offset.x = (width-124.0)*0.5

var guards: Dictionary[Vector2i,Guard] = {}
var paints := {}
var textures := {}

func _ready():
	set_process(false)

func clear():
	for guard: Guard in guards.values():
		guard.hide()
		guard.queue_free()
	guards.clear()
	set_process(false)

func sync(state: Dictionary, camera: Camera3D, local_id: int):
	var viewer := Vector2(camera.position.x,camera.position.z)
	var below := Cave.inside(viewer)
	var keep := {}
	for owner_id: int in state:
		var actor: Dictionary = state[owner_id]
		if not actor.has("summons") or actor.get("hp",1) <= 0: continue
		for unit: Dictionary in actor.summons:
			if unit.hp <= 0 or Cave.inside(unit.p) != below: continue
			var distance := viewer.distance_squared_to(unit.p)
			if distance > minf(48.0,camera.far)**2: continue
			var key := Vector2i(owner_id,unit.id)
			keep[key] = true
			var guard := guards.get(key) as Guard
			var pos := Vector3(unit.p.x,0,unit.p.y)
			var fresh := guard == null
			if fresh:
				guard = create_guard(owner_id == local_id,self,unit.get("rising",8))
				guards[key] = guard
				guard.stride_phase = fposmod(unit.id*0.382,1.0)
				guard.player.seek(guard.stride_phase*guard.player.current_animation_length,true)
			guard.track(pos,unit.facing,fresh)
			guard.update_health(unit.hp,unit.max_hp)
			guard.set_motion(unit.motion)
			# Keep the crosshair clear when a player walks through a guard.
			guard.visible = distance > 0.72**2
			guard.marker.visible = distance < 14.0**2
			guard.marker.scale = Vector3.ONE * clampf(sqrt(distance)*0.22,0.64,2.4)
	for key in guards.keys():
		if not keep.has(key):
			guards[key].hide()
			guards[key].queue_free()
			guards.erase(key)
	set_process(not guards.is_empty())

func _process(delta: float):
	for key in guards:
		guards[key].advance(delta)

func create_guard(local: bool, stage: Node3D = self, rising := 8) -> Guard:
	var guard := Guard.new()
	stage.add_child(guard)
	guard.body.scale *= HEIGHT / guard.HEIGHT
	if paints.is_empty():
		paints.helm = dye(guard.helmet,Color("#a3bbda"),Color("#379dba"))
		paints.cloak = dye(guard.helmet,Color("#593469"),Color("#651c84"),false)
		paints.eyes = dye(guard.eyes,Color("#88ffed"),Color("#35ffd7"),false)
		paints.blade = dye(guard.blade,Color("#b9fff0"),Color("#37bfd5"))
		paints.charged = dye(guard.blade,Color("#dafff4"),Color("#51ffb6"))
		paints.charged.emission_energy_multiplier = 1.0
		paints.eyes.emission_energy_multiplier = 1.15
		paints.crest = crest()
	guard.helmet.material_override = paints.helm
	var jewel := MeshInstance3D.new()
	jewel.mesh = paints.crest
	guard.helmet.add_child(jewel)
	jewel.position = Vector3(0,0.553,0.536)
	jewel.rotation.x = 0.1
	jewel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	guard.shield.material_override = paints.helm
	guard.eyes.material_override = paints.eyes
	guard.body.get_node("Rig_Medium/Skeleton3D/Skeleton_Warrior_Cloak").material_override = paints.cloak
	guard.edge = paints.blade
	guard.charged = paints.charged
	guard.blade.material_override = guard.edge
	if textures.is_empty(): build_textures()
	add_sprite(guard,guard.seal,textures.seal,0.003)
	guard.seal.rotation.x = -PI/2
	guard.seal.position.y = 0.035
	guard.seal.modulate = MINT if local else AZURE
	add_sprite(guard,guard.marker,textures.marker,0.004)
	guard.marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	guard.marker.position.y = 1.92
	add_sprite(guard.marker,guard.fill,textures.fill,0.004)
	guard.fill.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	guard.fill.render_priority = 1
	guard.fill.region_enabled = true
	guard.fill.modulate = guard.seal.modulate
	guard.fill.offset.y = 8.0
	if stage != self:
		guard.update_health(1,1)
		return guard
	# A guard returning to view after travelling is already above ground.
	if rising <= 0:
		guard.seal.modulate.a = 0.64
		return guard
	var duration := rising*STEP
	guard.body.position.y = -HEIGHT * pow(minf(1.0,duration/0.4),3.0)
	var rise := guard.create_tween().set_parallel(true)
	rise.tween_property(guard.body,"position:y",0.0,duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	rise.tween_property(guard.seal,"scale",Vector3.ONE,duration).from(Vector3.ONE*1.6)
	rise.tween_property(guard.seal,"modulate:a",0.64,duration+0.22)
	for layer in [guard.marker,guard.fill]:
		layer.modulate.a = 0.0
		rise.tween_property(layer,"modulate:a",1.0,duration*0.5).set_delay(duration*0.5)
	return guard

func dye(part: MeshInstance3D, color: Color, glow: Color, textured := true) -> StandardMaterial3D:
	var paint := part.get_active_material(0).duplicate() as StandardMaterial3D
	if not textured: paint.albedo_texture = null
	paint.albedo_color = color
	paint.emission_enabled = true
	paint.emission_texture = paint.albedo_texture
	paint.emission = glow
	paint.emission_energy_multiplier = 0.30 if textured else 0.52
	return paint

func add_sprite(parent: Node3D, sprite: Sprite3D, art: Texture2D, pixels: float):
	sprite.texture = art
	sprite.pixel_size = pixels
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(sprite)

func build_textures():
	var seal := '<g fill="none" stroke="white" stroke-width="5"><circle cx="192" cy="192" r="143"/>'
	for i in 8:
		seal += '<path transform="rotate(%d,192,192)" d="M206 28 A165 165 0 0 1 298 66 M192 7 L202 26 L192 51 L182 26 Z M180 64 L192 77 L204 64"/>' % (i*45)
	textures.seal = icon(384,384,seal+'</g>')
	textures.marker = icon(144,36,'<path fill="#14151c" stroke="#cfb981" stroke-width="2" d="M2 10 L9 2 H135 L142 10 L135 18 H81 L72 32 L63 18 H9Z"/><path fill="#b9fff0" d="M68 20 H76 L72 26Z"/>')
	textures.fill = icon(124,8,'<path fill="white" d="M0 0H124V8H0Z"/>')

func icon(width: int, height: int, shapes: String) -> Texture2D:
	var image := Image.new()
	image.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d">%s</svg>' % [width,height,shapes])
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

# The diamond follows the nose guard on the animated helmet.
func crest() -> ArrayMesh:
	var surface := SurfaceTool.new()
	var enamel := StandardMaterial3D.new()
	enamel.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	enamel.vertex_color_use_as_albedo = true
	enamel.vertex_color_is_srgb = true
	enamel.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(enamel)
	var frame := [Vector3(0,0.110,0),Vector3(0.068,0,0),Vector3(0,-0.110,0),Vector3(-0.068,0,0)]
	var tones := [Color("#8cffe6"),Color("#10ad9c"),Color("#0de5d1"),Color("#d4fff8")]
	for i in 4:
		var a: Vector3 = frame[i-1]
		var b: Vector3 = frame[i]
		var ca := a*0.68 + Vector3.BACK*0.024
		var cb := b*0.68 + Vector3.BACK*0.024
		surface.set_color(Color("#eac47b"))
		for v in [a,b,ca,ca,b,cb]: surface.add_vertex(v)
		surface.set_color(tones[i])
		for v in [ca,cb,Vector3.BACK*0.060]: surface.add_vertex(v)
	return surface.commit()
