extends "res://crisp_view.gd"

signal picked(id: String)

const L := preload("res://language.gd")
const Classes := preload("res://hero_classes.gd")
const People := preload("res://people.gd")
const Style := preload("res://crypt_theme.gd")
const Clearing := preload("res://camp_clearing.gd")
# The opening between travellers leaves the hearth visible even for odd groups.
const PLACES := [
	[],[Vector2(-0.65,0.08)],
	[Vector2(-1.04,0.06),Vector2(1.04,0.06)],
	[Vector2(-2.01,0.26),Vector2(-0.54,-0.12),Vector2(1.69,0.12)],
	[Vector2(-2.22,0.24),Vector2(-0.91,-0.12),Vector2(0.91,-0.12),Vector2(2.22,0.24)]
]
const FIRE_X := [0.0,0.87,0.0,0.5,0.0]
const CREATOR_PLACES := [
	Vector2(-3.1,0.20),Vector2(-1.91,-0.01),Vector2(-0.76,-0.25),
	Vector2(0.76,-0.25),Vector2(1.91,-0.01),Vector2(3.1,0.20)
]
const VIGNETTE := """
shader_type canvas_item;
void fragment() {
	vec3 scene = texture(TEXTURE, UV).rgb;
	float edge = smoothstep(0.26, 0.73, length(UV - vec2(0.5, 0.51)));
	float shade = 0.88 * (1.0 - smoothstep(0.0, 0.235, UV.y));
	shade += 0.8 * smoothstep(0.76, 1.0, UV.y);
	COLOR = vec4(mix(scene, vec3(0.046, 0.039, 0.067), max(edge*0.68, shade)), 1.0);
}
"""
const RIM := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
uniform float weight = 0.0;
void fragment() {
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = vec3(1.0, 0.63, 0.23);
	ALPHA = weight * (0.045 + 0.42 * rim * rim) * (0.94 + 0.06 * sin(TIME * 2.8));
}
"""
const SHADOW := """
shader_type spatial;
render_mode unshaded, depth_draw_never;
uniform float weight = 0.0;
void fragment() {
	float d = length((UV - vec2(0.5)) * 2.0);
	float glow = 1.0 - smoothstep(0.0, 0.28, abs(d - 0.6));
	float line = 1.0 - smoothstep(0.006, 0.022, abs(d - 0.6));
	float shadow = 0.9 * (1.0 - smoothstep(0.06, 0.65, d));
	float gold = weight * (0.27 * glow + 0.6 * line);
	ALBEDO = mix(vec3(0.016, 0.01, 0.018), vec3(1.0, 0.66, 0.24), smoothstep(0.0, 0.25, gold));
	ALPHA = max(shadow, gold);
}
"""

class Greeting extends SkeletonModifier3D:
	var head := -1
	var angle := 0.0
	func _process_modification_with_delta(_delta: float):
		if angle == 0.0 or head < 0: return
		var rig := get_skeleton()
		var pose := rig.get_bone_global_pose(head)
		pose.basis = Basis(Vector3.RIGHT,angle) * pose.basis
		rig.set_bone_global_pose(head,pose)

class Traveller extends Node3D:
	var hero_id: String
	var model: int
	var outfit: Dictionary
	var class_showcase := false
	var actor: Node3D
	var rest: Vector3
	var greeting: Greeting
	var rim := ShaderMaterial.new()
	var shadow := ShaderMaterial.new()
	var transition: Tween
	var chosen := false
	var amount := 0.0

	func prepare(entry: Dictionary, point: Vector2, rim_shader: Shader, shadow_shader: Shader):
		hero_id = entry.id
		model = People.index(entry)
		outfit = entry
		rest = Vector3(point.x,0,point.y)
		position = rest
		rotation.y = -point.x * 0.19
		rim.shader = rim_shader
		shadow.shader = shadow_shader
		var contact := MeshInstance3D.new()
		var disc := PlaneMesh.new()
		disc.size = Vector2(1.56,1.34)
		disc.material = shadow
		contact.mesh = disc
		contact.position.y = 0.009
		add_child(contact)
		People.ready_to_show(model)

	func show_model():
		actor = People.spawn(model)
		add_child(actor)
		# Attach equipment before applying the selection glow to all visible meshes.
		if class_showcase: actor.set_meta("class_showcase",true)
		else: People.preview_outfit(actor,outfit)
		var rig: Skeleton3D = actor.get_meta("rig")
		greeting = Greeting.new()
		greeting.head = rig.find_bone("head" if model >= People.FIRST_HERO else "Head")
		rig.add_child(greeting)
		for mesh: MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
			mesh.material_overlay = rim
		var player: AnimationPlayer = actor.get_node("Motion")
		player.advance(float(get_index()) * 0.31)
		if chosen: select(true)

	func highlight(value: float):
		amount = value
		rim.set_shader_parameter("weight",value)
		shadow.set_shader_parameter("weight",value)

	func select(on: bool):
		chosen = on
		if not actor: return
		if transition: transition.kill()
		transition = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		var target := rest + Vector3.BACK * (0.30 if on else 0.0)
		var player: AnimationPlayer = actor.get_node("Motion")
		var moving := position.distance_to(target) > 0.04
		if moving:
			People.animate(actor,&"walk",true)
			player.speed_scale = 1.0 if on else -1.0
			if not on: player.seek(player.current_animation_length,true)
		var duration := 0.46 if moving else 0.12
		transition.tween_property(self,"position",target,duration)
		transition.parallel().tween_property(self,"rotation:y",-rest.x * (0.07 if on else 0.19),duration)
		if not on:
			actor.rotation.y = wrapf(actor.rotation.y,-PI,PI)
			transition.parallel().tween_property(actor,"rotation:y",0.0,duration)
		transition.parallel().tween_method(highlight,amount,1.0 if on else 0.0,0.23)
		transition.parallel().tween_property(greeting,"angle",0.0,0.12)
		transition.tween_callback(func():
			player.speed_scale = 1.0
			People.animate(actor,&"idle"))
		if on:
			transition.tween_property(greeting,"angle",0.21,0.19)
			transition.tween_property(greeting,"angle",0.0,0.27)

var travellers: Array[Traveller] = []
var names: Array[Button] = []
var current: Traveller
var selected: String:
	get: return current.hero_id if current else ""
var camera := Camera3D.new()
var clearing := Clearing.new()
var choosing_look := false
var rotating: Traveller
var preview: Traveller

func setup(roster: Array, creator := false):
	choosing_look = creator
	var places: Array = CREATOR_PLACES if creator else PLACES[roster.size()]
	var shade := ShaderMaterial.new()
	shade.shader = Shader.new()
	shade.shader.code = VIGNETTE
	material = shade
	clearing.is_outpost = not creator
	view.add_child(clearing)
	clearing.fire.position = Vector3(0.0 if creator else FIRE_X[roster.size()],0,0.83)
	clearing.fire.scale = Vector3.ONE * (1.08 if creator else 0.94)
	view.add_child(camera)
	camera.position = Vector3(0,1.39,5.75)
	camera.look_at(Vector3(0,0.84,0))
	camera.far = 35
	var rim_shader := Shader.new()
	rim_shader.code = RIM
	var shadow_shader := Shader.new()
	shadow_shader.code = SHADOW
	for i in roster.size():
		var entry: Dictionary = roster[i]
		var person := Traveller.new()
		person.class_showcase = creator
		person.prepare(entry,places[i],rim_shader,shadow_shader)
		view.add_child(person)
		travellers.append(person)
		var button := Button.new()
		button.clip_text = true
		# Hero names are player input, even if they happen to match a UI label.
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.text = entry.name
		if not creator:
			button.tooltip_text = L.t("%s\nKlasa · %s\nWygląd · %s") % [entry.name,Classes.title(entry),People.caption(person.model)]
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.toggle_mode = true
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.add_theme_font_override("font",Style.heading_font())
		button.add_theme_font_size_override("font_size",16)
		var normal := Style.surface(Color("#100f1478"),Color("#7f6a5377"),6)
		var active := Style.surface(Color("#382418eb"),Style.GOLD,6)
		active.border_width_bottom = 2
		button.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
		for state in ["normal","hover","pressed","hover_pressed"]:
			button.add_theme_stylebox_override(state,normal if state == "normal" else active)
		button.pressed.connect(choose.bind(i))
		names.append(button)
		add_child(button)
	view.size_changed.connect(compose)
	resized.connect(compose)
	mouse_exited.connect(func(): mouse_default_cursor_shape = Control.CURSOR_ARROW)
	compose()

func show_starting_look(show_preview: bool):
	if not choosing_look or not current or show_preview == (preview != null): return
	rotating = null
	for i in travellers.size():
		names[i].visible = not show_preview
		travellers[i].visible = not show_preview
		travellers[i].process_mode = Node.PROCESS_MODE_DISABLED if show_preview else Node.PROCESS_MODE_INHERIT
	if show_preview:
		# Keep the six display outfits separate from the actual new character.
		preview = Traveller.new()
		preview.prepare({"id":selected,"model":current.model},Vector2(-0.2,0.28),current.rim.shader,current.shadow.shader)
		view.add_child(preview)
	else:
		view.remove_child(preview)
		preview.queue_free()
		preview = null
	clearing.fire.position.x = 0.96 if show_preview else 0.0
	set_process(true)
	compose()

func _process(_delta: float):
	# All resources are requested together. Instantiate at most one rig per frame.
	if preview:
		if People.ready_to_show(preview.model):
			preview.show_model()
			set_process(false)
		return
	for person in travellers:
		if person.actor: continue
		if People.ready_to_show(person.model):
			person.show_model()
			return
	for person in travellers:
		if not person.actor: return
	set_process(false)

func compose():
	if not camera.is_inside_tree() or size.y <= 0 or size.x <= 0: return
	var aspect := float(view.size.x)/view.size.y
	if preview:
		camera.fov = rad_to_deg(2.0 * atan(maxf(2.67,3.8/aspect) / 11.5))
		return
	var min_width := 6.62 if travellers.size() == 4 else 5.85
	if choosing_look: min_width = 8.6
	camera.fov = rad_to_deg(2.0 * atan(maxf(3.12,min_width/aspect) / 11.5))
	var spacing := minf(size.x*0.148,156.0)
	var width := spacing - 6.0 if choosing_look else 148.0
	var centers := PackedFloat32Array()
	for i in travellers.size():
		if choosing_look:
			centers.append(size.x*0.5 + (i-(travellers.size()-1)*0.5)*spacing)
		else:
			var x := local_point(camera.unproject_position(travellers[i].rest)).x
			centers.append(x)
			width = minf(width,minf(x,size.x-x)*2.0-6.0)
			if i > 0: width = minf(width,x-centers[i-1]-6.0)
	for i in travellers.size():
		var button := names[i]
		var font := button.get_theme_font("font")
		var available := width - button.get_theme_stylebox("normal").get_minimum_size().x
		var points := 16
		while points > 11 and font.get_string_size(button.text,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x > available:
			points -= 1
		button.add_theme_font_size_override("font_size",points)
		button.size = Vector2(width,30)
		button.position = Vector2(centers[i] - width * 0.5,size.y-button.size.y-10).round()

func at_point(point: Vector2) -> int:
	# A forgiving silhouette keeps a sleeve or the brim of a hat clickable.
	for i in travellers.size():
		var pos := travellers[i].position
		var center := local_point(camera.unproject_position(pos+Vector3.UP*0.86))
		var top := local_point(camera.unproject_position(pos+Vector3.UP*1.83))
		var foot := local_point(camera.unproject_position(pos))
		if point.y < top.y or point.y > foot.y+6.0: continue
		if absf(point.x-center.x) < (foot.y-top.y)*0.319: return i
	return -1

func _gui_input(event):
	if preview:
		mouse_default_cursor_shape = Control.CURSOR_HSIZE
		if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			if preview.actor: preview.actor.rotate_y(event.relative.x * 0.016)
			accept_event()
		return
	if event is InputEventMouseMotion:
		if rotating and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			if rotating.actor: rotating.actor.rotate_y(event.relative.x * 0.016)
			accept_event()
			return
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if at_point(event.position) >= 0 else Control.CURSOR_ARROW
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		rotating = null
		if not event.pressed: return
		var index := at_point(event.position)
		if index >= 0:
			choose(index)
			if choosing_look: rotating = travellers[index]
			accept_event()

func choose(index: int, focus := true):
	if preview: return
	rotating = null
	current = travellers[index]
	for i in travellers.size():
		names[i].set_pressed_no_signal(i == index)
		if travellers[i].chosen or i == index: travellers[i].select(i == index)
	if focus: names[index].grab_focus()
	picked.emit(selected)
