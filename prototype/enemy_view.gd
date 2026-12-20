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
		var marker := foe.get_node_or_null("Kierunek") as Node3D
		if marker and marker.visible: marker.rotation.y = target - angle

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
	reset_recoil(foe)
	foe.hide()
	destinations.erase(foe)
	if foe is AnimatedSprite3D: foe.pause()
	else: foe.process_mode = Node.PROCESS_MODE_DISABLED

func finish_enemy_death(foe: Node3D):
	if foe.get_meta("dead",false):
		suspend_enemy(foe)

func start_enemy_death(foe: Node3D, entry: Dictionary):
	if foe.get_meta("dead",false): return
	reset_recoil(foe)
	foe.set_meta("dead",true)
	destinations[foe] = Vector3(entry.p.x,0,entry.p.y)
	foe.get_node("Wykrycie").hide()
	foe.get_node("Poscig").hide()
	if foe.has_node("Uderzenie"): foe.get_node("Uderzenie").hide()
	if foe.has_node("Kierunek"): foe.get_node("Kierunek").hide()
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
	if not foe is AnimatedSprite3D:
		foe.set_meta("rest_rotation",foe.get_child(0).rotation)
	if entry.kind == "skeleton" or Enemy.is_orc(entry.kind):
		add_aim_marker(foe,entry.kind)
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
		foe.set_meta("hit_serial",entry.get("hit_serial",0))
		foe.process_mode = Node.PROCESS_MODE_INHERIT
		foe.show()
	if foe.position != pos: destinations[foe] = pos
	else: destinations.erase(foe)
	update_identity(foe, entry, height)
	update_motion(foe, entry, reappeared, overseer)
	update_recoil(foe,entry,distant)
	foe.get_node("Wykrycie").visible = show_ranges
	foe.get_node("Poscig").visible = show_ranges
	var winding: bool = entry.motion == "windup" and not entry.get("stagger_ticks",0)
	if foe.has_node("Uderzenie"):
		foe.get_node("Uderzenie").visible = (entry.kind == "warden" or overseer) and winding
	var marker := foe.get_node_or_null("Kierunek") as Node3D
	if marker:
		marker.visible = winding and not overseer and not distant
		if marker.visible: marker.rotation.y = entry.get("facing",foe.rotation.y) - foe.rotation.y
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
	var staggered: bool = entry.get("stagger_ticks",0) > 0
	if not foe is AnimatedSprite3D:
		var heading: float = entry.get("facing",foe.rotation.y)
		if reappeared:
			turning.erase(foe)
			foe.rotation.y = heading
		elif absf(angle_difference(foe.rotation.y,heading)) > 0.001:
			turning[foe] = heading
		else:
			turning.erase(foe)
		var started: bool = windup and not staggered and (reappeared or foe.motion != &"windup")
		foe.set_motion("hurt" if staggered else entry.motion)
		# Enter a windup already in progress at the correct point in its clip.
		# Later snapshots must not restart the animation.
		if started and entry.has("windup_ticks"):
			var progress := 1.0 - float(entry.windup_ticks)/Enemy.windup_duration(entry)
			var player: AnimationPlayer = foe.player
			player.seek(player.current_animation_length * clampf(progress,0.0,1.0),true)
	else:
		var sprite := foe as AnimatedSprite3D
		var animation: StringName = "idle" if windup else entry.motion
		if sprite.animation != animation or not sprite.is_playing(): sprite.play(animation)
		sprite.modulate = Color("#ebbc80") if overseer else Color.WHITE
		if staggered: sprite.modulate = Color("#ffea98")
		elif windup: sprite.modulate = Color("#ffad55")
		elif entry.motion == "hurt": sprite.modulate = Color("#ff7355")

# Tilt only the rig. The collision origin, nameplate and attack direction
# remain stable even when several hits interrupt one another.
func reset_recoil(foe: Node3D):
	if not foe.has_meta("recoil"): return
	var tween: Tween = foe.get_meta("recoil")
	tween.kill()
	foe.remove_meta("recoil")
	foe.get_child(0).rotation = foe.get_meta("rest_rotation")
	foe.set_meta("staggered",false)

func update_recoil(foe: Node3D, entry: Dictionary, distant: bool):
	if foe is AnimatedSprite3D: return
	var serial: int = entry.get("hit_serial",0)
	var fresh: bool = serial > 0 and serial != foe.get_meta("hit_serial",0)
	if fresh: foe.set_meta("hit_serial",serial)
	if distant: return
	var staggered: bool = entry.get("stagger_ticks",0) > 0
	if not fresh and staggered == foe.get_meta("staggered",false): return
	foe.set_meta("staggered",staggered)
	if foe.has_meta("recoil"): foe.get_meta("recoil").kill()
	var body := foe.get_child(0) as Node3D
	var rest: Vector3 = foe.get_meta("rest_rotation")
	var tween := body.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	foe.set_meta("recoil",tween)
	if fresh or staggered:
		var force := 0.18 if staggered else 0.085
		if entry.kind == "warden" or entry.get("overseer",false) or entry.motion == "windup": force *= 0.45
		var tilt := Vector3(-force,0,force * (0.46 if serial % 2 else -0.46))
		tween.tween_property(body,"rotation",rest + tilt,0.055)
	if staggered: rest.x += 0.12
	tween.tween_property(body,"rotation",rest,0.14)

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

# A locked melee swing only covers the forward semicircle. Two arrowheads
# point along a projectile lane without predicting impacts behind walls.
func add_aim_marker(foe: Node3D, species: String):
	var ranged := Enemy.PROJECTILES.has(species)
	var reach: float = Enemy.REACH[species]
	var key := "ranged" if ranged else "arc@" + str(reach)
	if not range_meshes.has(key):
		var vertices := PackedVector3Array()
		if not ranged:
			for i in 36:
				var a := PI*i/36.0
				var b := PI*(i+1)/36.0
				var u := Vector3(cos(a),0,sin(a))
				var v := Vector3(cos(b),0,sin(b))
				var inset := reach-0.045
				vertices.append_array([u*reach,u*inset,v*reach,v*reach,u*inset,v*inset])
		for tip in ([1.22,1.84] if ranged else [reach-0.18]):
			for side in [-1,1]:
				vertices.append_array([Vector3(0,0,tip),Vector3(side*0.25,0,tip-0.32),Vector3(0,0,tip-0.14)])
		cache_mark(key,vertices,Mesh.PRIMITIVE_TRIANGLES,Color("#ffc067dc") if ranged else Color("#ff904eba"))
	var marker := ground_mark(foe,key)
	marker.name = "Kierunek"
	marker.position.y = 0.057
	marker.hide()

func add_range_ring(foe: Node3D, radius: float, color: Color) -> MeshInstance3D:
	var key := "%s@%s" % [radius,color.to_html()]
	if not range_meshes.has(key):
		var vertices := PackedVector3Array()
		var segments := 96
		for i in range(segments + 1):
			var angle := TAU * float(i) / float(segments)
			var direction := Vector3(cos(angle),0,sin(angle))
			vertices.append(direction * (radius - 0.035))
			vertices.append(direction * (radius + 0.035))
		cache_mark(key,vertices,Mesh.PRIMITIVE_TRIANGLE_STRIP,color)
	return ground_mark(foe,key)

func cache_mark(key: String, vertices: PackedVector3Array, primitive: Mesh.PrimitiveType, color: Color):
	var surface := []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = vertices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(primitive,surface)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.albedo_color = color
	if color.a < 1.0: paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.surface_set_material(0,paint)
	range_meshes[key] = mesh

func ground_mark(foe: Node3D, key: String) -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	ring.mesh = range_meshes[key]
	ring.visibility_range_end = 24.0
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	foe.add_child(ring)
	return ring
