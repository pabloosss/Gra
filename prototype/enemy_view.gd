extends Node3D

const L := preload("res://language.gd")
const Cave := preload("res://cave.gd")
const Enemy := preload("res://trakt_enemy.gd")
const SkeletonFoe := preload("res://skeleton_visual.gd")
const ZombieFoe := preload("res://zombie_visual.gd")
const OrcFoe := preload("res://orc_visual.gd")

# Show every actor inside the combat and health plate radii immediately.
const NEAR_DISTANCE := 20.0

var enemy_nodes := {}
var turning := {}
var pending: Array[Dictionary] = []
var pending_ranges := false
var encounter_slots := 0
var range_meshes := {}
var rat_frames: SpriteFrames
var destinations: Dictionary
var make_plate: Callable

func _init(movement_targets: Dictionary, attach_plate: Callable):
	make_plate = attach_plate
	destinations = movement_targets
	rat_frames = create_rat_frames()

func clear() -> void:
	pending.clear()
	set_process(false)
	for index in enemy_nodes.keys():
		remove_enemy_node(index)
	encounter_slots = 0

func update_facing(follow: float) -> void:
	if turning.is_empty(): return
	for foe: Node3D in turning.keys():
		var target: float = turning[foe]
		var angle := lerp_angle(foe.rotation.y,target,follow)
		if absf(angle_difference(angle,target)) < 0.001:
			turning.erase(foe)
			angle = target
		foe.rotation.y = angle

func remove_enemy_node(index: int):
	var foe: Node3D = enemy_nodes.get(index)
	if foe:
		foe.hide()
		destinations.erase(foe)
		turning.erase(foe)
		foe.queue_free()
		enemy_nodes.erase(index)

func suspend_enemy(foe: Node3D):
	turning.erase(foe)
	foe.hide()
	destinations.erase(foe)
	if foe is AnimatedSprite3D: foe.pause()
	else: foe.process_mode = Node.PROCESS_MODE_DISABLED

func finish_enemy_death(foe: Node3D):
	if foe.get_meta("dead",false):
		suspend_enemy(foe)

func start_enemy_death(foe: Node3D, entry: Dictionary):
	if foe.get_meta("dead",false): return
	foe.set_meta("dead",true)
	destinations[foe] = Vector3(entry.p.x,0,entry.p.y)
	foe.get_node("Wykrycie").hide()
	foe.get_node("Poscig").hide()
	if foe.has_node("Uderzenie"): foe.get_node("Uderzenie").hide()
	var plate = foe.get_meta("plate")
	plate.update_health(0,entry.get("max_hp",Enemy.HEALTH[entry.kind]))
	plate.set_process(false)
	plate.hide()
	foe.set_motion(&"death")

func create_enemy_node(entry: Dictionary, height: float) -> Node3D:
	var foe: Node3D
	if Enemy.uses_skeleton_model(entry.kind):
		foe = SkeletonFoe.new()
	elif entry.kind == "zombie":
		foe = ZombieFoe.new()
	elif Enemy.is_orc(entry.kind):
		foe = OrcFoe.new(entry.kind)
	else:
		var sprite := AnimatedSprite3D.new()
		sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sprite.sprite_frames = rat_frames
		sprite.pixel_size = 0.035
		foe = sprite
	if not foe is AnimatedSprite3D:
		foe.death_finished.connect(finish_enemy_death.bind(foe))
	foe.set_meta("species",entry.kind)
	var label_height := 0.16 if entry.kind == "rat" else 1.65
	# Unlike a centered sprite, the model's origin is at its feet.
	if foe is SkeletonFoe:
		label_height = SkeletonFoe.body_height(entry.kind == "warden") * 1.19
	elif foe is ZombieFoe:
		label_height = ZombieFoe.HEIGHT + 0.20
	elif foe is OrcFoe:
		label_height = OrcFoe.body_height(entry.kind) + 0.20
	foe.set_meta("plate_offset",label_height)
	add_child(foe)
	var notice_ring := add_range_ring(foe,Enemy.notice_radius(entry.kind),Color("#e3aa5b88"))
	notice_ring.name = "Wykrycie"
	notice_ring.position.y = 0.035 - height
	var chase_ring := add_range_ring(foe,Enemy.CHASE_RADIUS,Color("#69b9dd77"))
	chase_ring.name = "Poscig"
	chase_ring.position.y = 0.035 - height
	make_plate.call(foe,Color("#cf514a"))
	return foe

func _process(_delta: float):
	if not pending.is_empty():
		var next: Dictionary = pending.pop_back()
		present(next.index,next.entry,null,pending_ranges,true)
	set_process(not pending.is_empty())

func sync_enemies(encounters: Array, camera: Camera3D, show_ranges: bool, stream_distant := false):
	# A fresh snapshot replaces pending spawns on death, teleport or slot reuse.
	pending.clear()
	pending_ranges = show_ranges
	for i in range(encounters.size(),encounter_slots): remove_enemy_node(i)
	encounter_slots = encounters.size()
	var viewer := Vector2(camera.position.x,camera.position.z)
	var underground := Cave.inside(viewer)
	for i in encounters.size():
		var entry: Dictionary = encounters[i]
		var foe: Node3D = enemy_nodes.get(i)
		if foe and foe.get_meta("species") != entry.kind:
			remove_enemy_node(i)
			foe = null
		var cutoff := camera.far + (8.0 if foe and foe.visible else 4.0)
		var distance_squared := viewer.distance_squared_to(entry.p)
		if Cave.inside(entry.p) != underground or distance_squared > cutoff * cutoff:
			if foe and foe.visible: suspend_enemy(foe)
			continue
		if entry.hp <= 0:
			if foe and foe.visible:
				if foe is AnimatedSprite3D: suspend_enemy(foe)
				else: start_enemy_death(foe,entry)
			continue
		var distant := stream_distant and distance_squared > NEAR_DISTANCE * NEAR_DISTANCE
		if not foe and distant:
			pending.append({"index":i,"entry":entry,"distance_squared":distance_squared})
			continue
		present(i,entry,foe,show_ranges,distant)
	if not pending.is_empty():
		pending.sort_custom(func(a,b): return a.distance_squared > b.distance_squared)
	set_process(not pending.is_empty())

func present(i: int, entry: Dictionary, foe: Node3D, show_ranges: bool, distant: bool):
	var overseer: bool = entry.get("overseer",false)
	var height := 0.0
	if entry.kind == "rat": height = 0.56
	var pos := Vector3(entry.p.x,height,entry.p.y)
	var spawned := not foe
	if spawned:
		foe = create_enemy_node(entry,height)
		enemy_nodes[i] = foe
	var reappeared: bool = spawned or not foe.visible or foe.get_meta("dead",false)
	if reappeared:
		foe.position = pos
		foe.set_meta("dead",false)
		foe.process_mode = Node.PROCESS_MODE_INHERIT
		foe.show()
	if foe.position != pos: destinations[foe] = pos
	else: destinations.erase(foe)
	update_identity(foe, entry, height)
	update_motion(foe, entry, reappeared, overseer)
	foe.get_node("Wykrycie").visible = show_ranges
	foe.get_node("Poscig").visible = show_ranges
	if foe.has_node("Uderzenie"):
		foe.get_node("Uderzenie").visible = (entry.kind == "warden" or overseer) and entry.motion == "windup"
	var plate = foe.get_meta("plate")
	if distant:
		if plate.is_processing():
			plate.set_process(false)
			plate.hide()
	else:
		if reappeared or not plate.is_processing(): plate.update_visibility()
		plate.update_health(entry.hp,entry.get("max_hp",Enemy.HEALTH[entry.kind]),entry)

func _notification(what: int):
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		for foe: Node3D in enemy_nodes.values():
			refresh_enemy_name(foe)

func refresh_enemy_name(foe: Node3D):
	var tier: int = foe.get_meta("tier",0)
	var title := L.t("Nadzorca Żyły" if foe.get_meta("overseer",false) else Enemy.NAMES[foe.get_meta("species")])
	foe.get_meta("plate").actor_name = title + (L.t(" · głębia %d") % tier if tier > 0 else "")

func update_identity(foe: Node3D, entry: Dictionary, height: float) -> void:
	var boss: bool = entry.kind == "warden"
	var overseer: bool = entry.get("overseer",false)
	var tier: int = entry.get("tier",0)
	if foe.has_meta("tier") and foe.get_meta("tier") == tier and foe.get_meta("overseer") == overseer:
		return
	foe.set_meta("tier",tier)
	foe.set_meta("overseer",overseer)
	refresh_enemy_name(foe)
	if foe is SkeletonFoe: foe.configure(boss,overseer)
	if boss or overseer:
		var warning := foe.get_node_or_null("Uderzenie") as MeshInstance3D
		if not warning:
			warning = add_range_ring(foe,float(Enemy.REACH.warden),Color("#ff8144"))
			warning.name = "Uderzenie"
		var scale_factor := Enemy.OVERSEER_REACH / float(Enemy.REACH.warden) if overseer else 1.0
		warning.scale = Vector3(scale_factor,1,scale_factor)
		warning.position.y = 0.06-height

func update_motion(foe: Node3D, entry: Dictionary, reappeared: bool, overseer: bool):
	var windup: bool = entry.motion == "windup"
	if not foe is AnimatedSprite3D:
		var heading: float = entry.get("facing",foe.rotation.y)
		if reappeared:
			turning.erase(foe)
			foe.rotation.y = heading
		elif absf(angle_difference(foe.rotation.y,heading)) > 0.001:
			turning[foe] = heading
		else:
			turning.erase(foe)
		foe.set_motion(entry.motion)
	else:
		var sprite := foe as AnimatedSprite3D
		var animation: StringName = "idle" if windup else entry.motion
		if sprite.animation != animation or not sprite.is_playing(): sprite.play(animation)
		sprite.modulate = Color("#ebbc80") if overseer else Color.WHITE
		if windup: sprite.modulate = Color("#ffad55")
		elif entry.motion == "hurt": sprite.modulate = Color("#ff7355")

func create_rat_frames() -> SpriteFrames:
	var result := SpriteFrames.new()
	for anim in ["idle","walk","run","attack","hurt"]:
		var sheet: Texture2D = load("res://art/arena/rat_%s.png" % anim)
		result.add_animation(anim)
		result.set_animation_loop(anim,anim not in ["attack","hurt"])
		result.set_animation_speed(anim,6 if anim == "idle" else 10)
		for n in range(sheet.get_width()/64):
			var cell := AtlasTexture.new()
			cell.atlas = sheet
			cell.region = Rect2(n*64,0,64,64)
			result.add_frame(anim,cell)
	return result

func add_range_ring(foe: Node3D, radius: float, color: Color) -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	# Share unlit ground markings by radius and color.
	var key := "%s@%s" % [radius,color.to_html()]
	if not range_meshes.has(key):
		var vertices := PackedVector3Array()
		var segments := 96
		for i in range(segments + 1):
			var angle := TAU * float(i) / float(segments)
			var direction := Vector3(cos(angle),0,sin(angle))
			vertices.append(direction * (radius - 0.035))
			vertices.append(direction * (radius + 0.035))
		var surface := []
		surface.resize(Mesh.ARRAY_MAX)
		surface[Mesh.ARRAY_VERTEX] = vertices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP,surface)
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		paint.albedo_color = color
		if color.a < 1.0: paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mesh.surface_set_material(0,paint)
		range_meshes[key] = mesh
	ring.mesh = range_meshes[key]
	ring.visibility_range_end = 24.0
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	foe.add_child(ring)
	return ring
