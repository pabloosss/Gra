extends SceneTree

const People := preload("res://people.gd")
const Weapons := preload("res://weapon_data.gd")
const HeldWeapon := preload("res://held_sword.gd")
var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func _initialize(): call_deferred("run")

func check_loadout(actor: Node3D, socket: StringName, first_person):
	var rig: Skeleton3D = actor.get_meta("rig")
	for id in ["guard_sword","raider_axe","iron_mace"]:
		var marked := str(id) + "~1"
		People.set_weapon(actor,marked)
		People.animate(actor,&"idle")
		var hand: BoneAttachment3D = rig.get_node("SwordHand")
		check(hand.visible and hand.bone_name == socket and hand.get_child_count() == 1,"Jeden przedmiot w prawej dłoni: " + id)
		check(hand.get_child(0).scene_file_path == Weapons.MODELS[id],"Wybrany model u drugiego gracza: " + id)
		People.set_weapon(actor,marked,false)
		People.animate(actor,&"cast")
		check(not hand.visible,"Schowana broń w trybie czaru: " + id)
		first_person.set_weapon(marked)
		check(not first_person.starter.visible and first_person.equipped_mesh.scene_file_path == Weapons.MODELS[id],"Wybrany model w FPP: " + id)
	People.set_weapon(actor,"")
	check(rig.get_node("SwordHand").get_child(0).scene_file_path == Weapons.MODELS[""],"Powrót do miecza początkowego.")
	first_person.set_weapon("")
	check(first_person.starter.visible and first_person.equipped_mesh == null,"Początkowy miecz wraca także w FPP.")

func skinned_foot_height(leg: MeshInstance3D, rig: Skeleton3D) -> float:
	var arrays := leg.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var deformations: Array[Transform3D] = []
	for i in leg.skin.get_bind_count():
		var bone := rig.find_bone(leg.skin.get_bind_name(i))
		deformations.append(rig.global_transform * rig.get_bone_global_pose(bone) * leg.skin.get_bind_pose(i))
	var per_vertex := weights.size() / points.size()
	var lowest := INF
	for i in points.size():
		var y := 0.0
		for j in per_vertex:
			var binding := i * per_vertex + j
			y += (deformations[bones[binding]] * points[i]).y * weights[binding]
		lowest = minf(lowest,y)
	return lowest

func run():
	var source_library: AnimationLibrary
	var first_person := HeldWeapon.new()
	root.add_child(first_person)
	for id in range(People.FIRST_HERO,People.COUNT):
		var actor := People.spawn(id)
		root.add_child(actor)
		var rig: Skeleton3D = actor.find_children("*","Skeleton3D",true,false).front()
		var player: AnimationPlayer = actor.get_node("Motion")
		if not source_library: source_library = player.get_animation_library(&"")
		check(player.get_animation_library(&"") == source_library,"Biblioteka współdzielona " + People.caption(id))
		check(player.current_animation == &"idle" and player.get_node(player.root_node) == rig,"Odpoczynek na szkielecie bohatera.")
		var right_arm := rig.find_bone("upperarm.r")
		var upper_leg := rig.find_bone("upperleg.r")
		for clip in [&"idle",&"walk",&"run",&"cast",&"melee"]:
			People.animate(actor,clip)
			player.advance(0.13)
			check(player.current_animation == clip, "Odtwarzanie " + str(clip))
			var anim := player.get_animation(clip)
			for track in anim.get_track_count():
				check(rig.find_bone(anim.track_get_path(track).get_subname(0)) >= 0,"Ścieżka klipu odpowiada kości modelu.")
			var bone := upper_leg if clip in [&"walk",&"run"] else right_arm
			var start := rig.get_bone_pose_rotation(bone)
			player.advance(0.11)
			check(start.angle_to(rig.get_bone_pose_rotation(bone)) > 0.001,"Zmiana pozy kości w klipie "+str(clip))
		# The cut moves from above the right shoulder to the front of the torso.
		# Check the actual socket orientation after blending on the character rig.
		player.seek(0.10,true)
		var grip := rig.find_bone("handslot.r")
		check(rig.get_bone_global_pose(grip).basis.y.normalized().y > 0.7,"Uniesienie ostrza przed cięciem.")
		player.seek(0.23,true)
		var strike := rig.get_bone_global_pose(grip)
		check(strike.origin.z > 0.45 and strike.basis.y.normalized().x > 0.7,"Cięcie przed postacią.")
		var hand: BoneAttachment3D = rig.get_node("SwordHand")
		check(hand.visible and hand.bone_name == &"handslot.r" and hand.get_child_count()==1,"Broń na gnieździe prawej dłoni przy zamachu.")
		People.animate(actor,&"idle")
		player.advance(0.2)
		check(not hand.visible,"Schowanie broni po zamachu.")
		var leg: MeshInstance3D = rig.find_children("*LegRight","MeshInstance3D",false,false).front()
		var foot := skinned_foot_height(leg,rig)
		check(absf(foot) < 0.055, "Stopa w pozycji spoczynku przy podłożu: %s (%f m)" % [People.caption(id),foot])
		var toe := rig.get_bone_global_rest(rig.find_bone("toes.r")).origin
		check(toe.z > rig.get_bone_global_rest(rig.find_bone("foot.r")).origin.z,"Przód ku +Z w podglądzie i po sieci.")
		var texture: Texture2D = leg.get_active_material(0).albedo_texture
		check(texture != null and texture.get_width() > 0,"Tekstura postaci jest częścią zaimportowanego modelu.")
		if id == People.FIRST_HERO: check_loadout(actor,&"handslot.r",first_person)
		actor.free()
	check(People.index({"cloak":16})==16 and People.index({"model":10,"appearance":18})==18,"Wybór wyglądu i stare zapisy.")
	var original := People.spawn(8)
	root.add_child(original)
	People.animate(original,&"walk")
	check(original.get_node_or_null("Motion")==null,"Poprzedni wygląd pozostaje dostępny dla mieszkańców i bohaterów.")
	check_loadout(original,&"Hand.R",first_person)
	original.free()
	first_person.free()
	People.release()
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Sześć modeli, kości i kroki, stopy, tekstury oraz broń w dłoni")
	quit(0 if failures.is_empty() else 1)
