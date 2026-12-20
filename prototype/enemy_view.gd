extends Node3D

const L := preload("res://language.gd")
const Cave := preload("res://cave.gd")
const Enemy := preload("res://trakt_enemy.gd")
const SkeletonFoe := preload("res://skeleton_visual.gd")
const ZombieFoe := preload("res://zombie_visual.gd")
const RatFoe := preload("res://rat_visual.gd")
const OrcFoe := preload("res://orc_visual.gd")

# Show every actor inside the combat and health plate radii immediately.
const NEAR_DISTANCE := 20.0
const PREPARE_DISTANCE := 44.0
const RANGE_DISTANCE := Enemy.CHASE_RADIUS + 2.0
const STEP := 1.0 / 20.0

# Consume one server step evenly across render frames. Cap the queue when
# multiple snapshots arrive together after a slow frame.
class Stride:
	var goal: Vector3
	var remaining := 0.0
	var patrolling: bool
	var sample_time := 0.0
	var sample_offset := 0.0

	func _init(at: Vector3):
		goal = at

	func track(at: Vector3):
		if goal == at: return
		goal = at
		remaining = minf(remaining + STEP,2.0 * STEP)

	func advance(actor: Node3D, delta: float):
		if delta <= 0.0: return
		# Stagger distant rigs across the frames of the next server step.
		if sample_time > 0.0 and (remaining <= delta + sample_offset or sample_time >= 2.0 * STEP):
			actor.player.advance(sample_time)
			sample_time = 0.0
		if remaining <= delta or is_equal_approx(remaining,delta):
			# Only animate the fraction spent moving when a frame straddles
			# the end of the last known step. Never extrapolate through a wall.
			var fraction := minf(1.0,remaining / delta)
			if fraction < 1.0:
				actor.player.speed_scale *= fraction
			actor.position = goal
			remaining = 0.0
			return
		actor.position = actor.position.lerp(goal,delta / remaining)
		remaining -= delta

var enemy_nodes := {}
var turning := {}
var strides: Dictionary[Node3D,Stride] = {}
var pending: Array[Dictionary] = []
var encounter_slots := 0
var range_meshes := {}
var destinations: Dictionary
var make_plate: Callable

func _init(movement_targets: Dictionary, attach_plate: Callable):
	make_plate = attach_plate
	destinations = movement_targets

func clear() -> void:
	pending.clear()
	set_process(false)
	for index in enemy_nodes.keys():
		remove_enemy_node(index)
	encounter_slots = 0

func update_facing(follow: float) -> void:
	if turning.is_empty(): return
	var patrol_follow := 1.0 - pow(1.0 - follow,0.32)
	for foe: Node3D in turning.keys():
		var target: float = turning[foe]
		var stride := strides.get(foe) as Stride
		var angle := lerp_angle(foe.rotation.y,target,patrol_follow if stride and stride.patrolling else follow)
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
		strides.erase(foe)
		foe.queue_free()
		enemy_nodes.erase(index)

func suspend_enemy(foe: Node3D):
	turning.erase(foe)
	strides.erase(foe)
	reset_recoil(foe)
	foe.hide()
	destinations.erase(foe)
	foe.process_mode = Node.PROCESS_MODE_DISABLED

func finish_enemy_death(foe: Node3D):
	if foe.get_meta("dead",false):
		suspend_enemy(foe)

func start_enemy_death(foe: Node3D, entry: Dictionary):
	if foe.get_meta("dead",false): return
	strides.erase(foe)
	foe.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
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

func create_enemy_node(entry: Dictionary) -> Node3D:
	var foe: Node3D
	if Enemy.uses_skeleton_model(entry.kind):
		foe = SkeletonFoe.new()
	elif entry.kind == "zombie":
		foe = ZombieFoe.new()
	elif Enemy.is_orc(entry.kind):
		foe = OrcFoe.new(entry.kind)
	else:
		foe = RatFoe.new()
	foe.death_finished.connect(finish_enemy_death.bind(foe))
	foe.set_meta("species",entry.kind)
	foe.set_meta("story_step",entry.get("story_step",0))
	var label_height := RatFoe.HEIGHT + 0.20
	if foe is SkeletonFoe:
		label_height = SkeletonFoe.body_height(entry.kind == "warden") * 1.19
	elif foe is ZombieFoe:
		label_height = ZombieFoe.HEIGHT + 0.20
	elif foe is OrcFoe:
		label_height = OrcFoe.body_height(entry.kind) + 0.20
	foe.set_meta("plate_offset",label_height)
	add_child(foe)
	foe.set_meta("rest_rotation",foe.get_child(0).rotation)
	if entry.kind == "skeleton" or Enemy.is_orc(entry.kind):
		add_aim_marker(foe,entry.kind)
	var notice_ring := add_range_ring(foe,Enemy.notice_radius(entry.kind),Color("#e3aa5b88"))
	notice_ring.name = "Wykrycie"
	notice_ring.position.y = 0.035
	var chase_ring := add_range_ring(foe,Enemy.CHASE_RADIUS,Color("#69b9dd77"))
	chase_ring.name = "Poscig"
	chase_ring.position.y = 0.035
	make_plate.call(foe,Color("#cf514a"))
	return foe

func _process(delta: float):
	for foe in strides:
		strides[foe].advance(foe,delta)
	if not pending.is_empty():
		var next: Dictionary = pending.pop_back()
		if next.get("standby",false):
			var foe := create_enemy_node(next.entry)
			enemy_nodes[next.index] = foe
			suspend_enemy(foe)
		else:
			present(next.index,next.entry,null,false,true)
	set_process(not pending.is_empty() or not strides.is_empty())

# Camera.far is the depth of a plane, not a radius. A patrol at the edge
# of a wide screen can be beyond that radius and still be fully visible.
func in_view(planes: Array[Plane], at: Vector2, margin: float) -> bool:
	var center := Vector3(at.x,1.0,at.y)
	for plane in planes:
		if plane.distance_to(center) > margin: return false
	return not planes.is_empty()

func sync_enemies(encounters: Array, camera: Camera3D, show_ranges: bool, stream_distant := false):
	# A fresh snapshot replaces pending spawns on death, teleport or slot reuse.
	pending.clear()
	for i in range(encounters.size(),encounter_slots): remove_enemy_node(i)
	encounter_slots = encounters.size()
	var viewer := Vector2(camera.position.x,camera.position.z)
	var planes: Array[Plane] = camera.get_frustum() if camera.is_inside_tree() else []
	var underground := Cave.inside(viewer)
	for i in encounters.size():
		var entry: Dictionary = encounters[i]
		var foe: Node3D = enemy_nodes.get(i)
		# A hunt marker does not change a rat's model. Let the last victim
		# finish its death animation when the player's task advances.
		var change_role: bool = entry.kind != "rat" and entry.hp > 0
		if foe and (foe.get_meta("species") != entry.kind or (change_role and foe.get_meta("story_step",0) != entry.get("story_step",0))):
			remove_enemy_node(i)
			foe = null
		var margin := 8.0 if foe and foe.visible else 4.0
		var cutoff := camera.far + margin
		var distance_squared := viewer.distance_squared_to(entry.p)
		if Cave.inside(entry.p) != underground or (distance_squared > cutoff * cutoff and not in_view(planes,entry.p,margin)):
			if foe and foe.visible: suspend_enemy(foe)
			continue
		var distant := stream_distant and distance_squared > NEAR_DISTANCE * NEAR_DISTANCE
		# Keep nearby threats awake behind the player. Further out, allow a
		# turn margin and hysteresis so a patrol near the edge won't flicker.
		if distant and not planes.is_empty() and not in_view(planes,entry.p,margin + sqrt(distance_squared)*0.20):
			if foe and foe.visible: suspend_enemy(foe)
			elif not foe and entry.hp > 0 and distance_squared <= PREPARE_DISTANCE * PREPARE_DISTANCE:
				# Use spare frames to prepare the next group without animating it.
				pending.append({"index":i,"entry":entry,"distance_squared":INF,"standby":true})
			continue
		if entry.hp <= 0:
			if foe and foe.visible:
				start_enemy_death(foe,entry)
			continue
		if not foe and distant:
			pending.append({"index":i,"entry":entry,"distance_squared":distance_squared})
			continue
		present(i,entry,foe,show_ranges and distance_squared <= RANGE_DISTANCE * RANGE_DISTANCE,distant)
	if not pending.is_empty():
		pending.sort_custom(func(a,b): return a.distance_squared > b.distance_squared)
	set_process(not pending.is_empty() or not strides.is_empty())

func present(i: int, entry: Dictionary, foe: Node3D, show_ranges: bool, distant: bool):
	var overseer: bool = entry.get("overseer",false)
	var pos := Vector3(entry.p.x,0,entry.p.y)
	var spawned := not foe
	if spawned:
		foe = create_enemy_node(entry)
		enemy_nodes[i] = foe
	var reappeared: bool = spawned or not foe.visible or foe.get_meta("dead",false)
	if reappeared:
		foe.set_meta("dead",false)
		foe.set_meta("hit_serial",entry.get("hit_serial",0))
		foe.process_mode = Node.PROCESS_MODE_INHERIT
		foe.show()
	var snap := reappeared or foe.position.distance_squared_to(pos) > 9.0
	if snap:
		foe.position = pos
		strides.erase(foe)
		foe.set_meta("phase",fposmod((i + 1) * 0.382,1.0))
	update_identity(foe, entry)
	update_motion(foe, entry, snap, pos, distant)
	update_recoil(foe,entry,distant)
	foe.get_node("Wykrycie").visible = show_ranges
	foe.get_node("Poscig").visible = show_ranges
	if entry.has("story_step"): preload("res://royal_effects.gd").sync(foe,entry)
	# The king raises his arm for both a swing and a resurrection.
	# Only a swing hits the ground and calls for a dodge.
	var winding: bool = entry.motion == "windup" and not entry.get("stagger_ticks",0) and not entry.get("channel",false)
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
	if foe.has_meta("story_name"): title = L.t(foe.get_meta("story_name"))
	foe.get_meta("plate").actor_name = title + (L.t(" · głębia %d") % tier if tier > 0 else "")

func update_identity(foe: Node3D, entry: Dictionary) -> void:
	var boss: bool = entry.kind == "warden"
	var overseer: bool = entry.get("overseer",false)
	var tier: int = entry.get("tier",0)
	var role: String = entry.get("role","")
	if role != foe.get_meta("story_name",""):
		if role.is_empty(): foe.remove_meta("story_name")
		else: foe.set_meta("story_name",role)
		refresh_enemy_name(foe)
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
		warning.position.y = 0.06

func track_stride(foe: Node3D, pos: Vector3, patrolling: bool) -> float:
	var stride := strides.get(foe) as Stride
	if not stride:
		destinations.erase(foe)
		stride = Stride.new(foe.position)
		stride.sample_offset = foe.get_meta("phase") * STEP
		strides[foe] = stride
	stride.patrolling = patrolling
	stride.track(pos)
	return foe.position.distance_to(pos) / stride.remaining if stride.remaining > 0.0 else 0.0

func update_motion(foe: Node3D, entry: Dictionary, reappeared: bool, pos: Vector3, distant: bool):
	var staggered: bool = entry.get("stagger_ticks",0) > 0
	var moving: bool = not staggered and (entry.motion == "walk" or entry.motion == "run")
	var speed := 0.0
	if moving:
		speed = track_stride(foe,pos,entry.get("patrolling",false))
	else:
		strides.erase(foe)
		if foe.position != pos: destinations[foe] = pos
		else: destinations.erase(foe)
	var heading: float = entry.get("facing",foe.rotation.y)
	if foe is OrcFoe: foe.update_gaze(heading,not distant)
	if reappeared:
		turning.erase(foe)
		foe.rotation.y = heading
	elif absf(angle_difference(foe.rotation.y,heading)) > 0.001:
		turning[foe] = heading
	else:
		turning.erase(foe)

	var player: AnimationPlayer = foe.player
	# Far looping poses only need a bone update on the 20 Hz snapshot.
	# One-shot clips, including death and windups, always use the render clock.
	var action: StringName = &"hurt" if staggered else entry.motion
	var sampled := distant and (moving or action == &"idle")
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL if sampled else AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	var changed: bool = reappeared or foe.motion != action
	if changed and not reappeared and (foe.motion == &"walk" or foe.motion == &"run"):
		foe.set_meta("phase",player.current_animation_position / player.current_animation_length)
	foe.set_motion(action)
	if reappeared and action == &"idle" and foe is RatFoe:
		player.seek(foe.get_meta("phase") * player.current_animation_length,true)
	if moving:
		if changed: player.seek(foe.get_meta("phase") * player.current_animation_length,true)
		# Metres/second during foot contact on the unscaled KayKit rig.
		var rate: float = (3.15 if action == &"run" else 0.94) * foe.get_child(0).scale.y
		if foe is RatFoe: rate = RatFoe.RUN_SPEED if action == &"run" else RatFoe.WALK_SPEED
		player.speed_scale = minf(1.65,speed / rate)
		var stride := strides[foe]
		stride.sample_time = minf(stride.sample_time + STEP,2.0 * STEP) if sampled and speed > 0.0 else 0.0
	elif sampled and not reappeared:
		player.advance(STEP)
	# Enter a windup already in progress at the correct point in its clip.
	# Later snapshots must not restart the animation.
	if changed and action == &"windup" and entry.has("windup_ticks"):
		if not player.is_playing(): player.play(action)
		var progress := 1.0 - float(entry.windup_ticks) / Enemy.windup_duration(entry)
		player.seek(player.current_animation_length * clampf(progress,0.0,1.0),true)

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
