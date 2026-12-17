extends SceneTree

var failures := PackedStringArray()

func _initialize(): run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

# Sprawdzaj kolory na siatce, żeby wykryć też brak przypisanej tekstury.
func has_colour(part: MeshInstance3D, channel: StringName) -> bool:
	if not part or not part.is_visible_in_tree() or not part.mesh: return false
	var mat := part.get_active_material(0) as BaseMaterial3D
	if not mat or not mat.albedo_texture: return false
	var image := mat.albedo_texture.get_image()
	if not image or image.is_empty(): return false
	if image.is_compressed() and image.decompress() != OK: return false
	var uv = part.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
	if uv == null: return false
	var samples := 0
	for point: Vector2 in uv:
		if not Rect2(0,0,1,1).has_point(point): continue
		var colour := image.get_pixelv(Vector2i(point * Vector2(image.get_size()))) * mat.albedo_color
		if colour[channel] > colour.r + 0.08 and colour[channel] == colour.v: samples += 1
		if samples >= 16: return true
	return false

func run():
	var orc := preload("res://art/enemies/orc/Ork.glb").instantiate()
	var source := preload("res://zombie_visual.gd").new()
	root.add_child(orc)
	root.add_child(source)
	var rig := orc.get_node_or_null("Rig_Medium/Skeleton3D") as Skeleton3D
	var body := orc.find_child("Ork",true,false) as MeshInstance3D
	var axe := orc.find_child("Topor",true,false) as MeshInstance3D
	var player := orc.get_node_or_null("AnimationPlayer") as AnimationPlayer
	check(body and body.skin and rig and body.get_node_or_null(body.skeleton) == rig,"Ciało orka jest przypięte do szkieletu.")
	check(has_colour(body,&"g"),"Ork ma zieloną skórę.")
	check(has_colour(axe,&"b"),"Topór ma niebieską stal.")
	var slot := axe.get_parent() as BoneAttachment3D if axe else null
	check(slot and slot.get_parent() == rig and slot.bone_name == &"handslot.r","Topór jest przypięty do prawej dłoni.")
	var hand := rig.find_bone("handslot.r") if rig else -1
	check(player and hand >= 0,"Ork ma odtwarzacz animacji i kość chwytu.")
	if player and hand >= 0:
		for clip in [&"idle",&"walk",&"run",&"windup",&"attack",&"hurt",&"death"]:
			source.set_motion(clip)
			check(source.player.current_animation == clip and player.has_animation(clip),"Animacja Popielnika i orka — " + clip)
			if not player.has_animation(clip): continue
			player.play(clip)
			player.advance(0.0)
			var duration := source.player.current_animation_length / source.player.speed_scale
			check(absf(player.current_animation_length - duration) < 0.01,"Czas animacji — " + clip)
			check(player.get_animation(clip).loop_mode == source.player.get_animation(clip).loop_mode,"Powtarzanie animacji — " + clip)
			var start := rig.get_bone_global_pose(hand).origin
			player.seek(player.current_animation_length * 0.45,true)
			check(rig.get_bone_global_pose(hand).origin.distance_to(start) > 0.001,"Ruch dłoni orka — " + clip)
	orc.free()
	source.free()
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Tekstury orka, chwyt topora i siedem animacji Popielnika")
	quit(0 if failures.is_empty() else 1)
