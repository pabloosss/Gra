extends SceneTree

const People := preload("res://people.gd")
const Gloves := preload("res://gloves.gd")
var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func _initialize(): run.call_deferred()

func run():
	for model in People.COUNT:
		var actor := People.spawn(model)
		root.add_child(actor)
		var rig: Skeleton3D = actor.get_meta("rig")
		var title := People.caption(model)
		var original := {}
		for part: MeshInstance3D in rig.find_children("*","MeshInstance3D",false,false):
			original[part.name] = part.mesh
		People.set_weapon(actor,"guard_sword",true,"buckler")
		var sword := rig.get_node("SwordHand").get_child(0)
		var shield := rig.get_node("LeftHand").get_child(0)
		Gloves.dress(actor,"leather_gloves")
		var pair := rig.get_node_or_null("Gloves") as MeshInstance3D
		if not pair or not pair.skin or not pair.mesh:
			failures.append("Brak rękawic · " + title)
			actor.free()
			continue
		var leather := pair.mesh
		check(pair.visible and pair.get_node(pair.skeleton) == rig and leather.get_surface_count() == 1,
			"Obie rękawice na jednej siatce · " + title)
		var arrays := leather.surface_get_arrays(0)
		var used := {}
		for i in arrays[Mesh.ARRAY_WEIGHTS].size():
			if arrays[Mesh.ARRAY_WEIGHTS][i] > 0.0:
				used[pair.skin.get_bind_name(arrays[Mesh.ARRAY_BONES][i])] = true
		for side in ["L","R"]:
			var joint: String = "Hand." + side if model < People.FIRST_HERO else "hand." + side.to_lower()
			check(used.has(joint),"Brak rękawicy na kości " + joint + " · " + title)
		for index in pair.skin.get_bind_count():
			var joint := rig.find_bone(pair.skin.get_bind_name(index))
			check(joint >= 0 and (rig.get_bone_global_rest(joint) * pair.skin.get_bind_pose(index)).is_equal_approx(Transform3D.IDENTITY),
				"Pozycja spoczynkowa rękawic · " + title)
		People.animate(actor,&"run")
		actor.get_node("Motion").advance(0.13)
		Gloves.dress(actor,"mage_gloves")
		check(pair.visible and pair.mesh != leather and actor.get_meta("gloves_id") == "mage_gloves",
			"Zmiana rękawic podczas biegu · " + title)
		check(rig.get_node("SwordHand").get_child(0) == sword and rig.get_node("LeftHand").get_child(0) == shield,
			"Zmiana rękawic naruszyła uchwyt miecza lub tarczy · " + title)
		for name in original:
			check(rig.get_node(NodePath(name)).mesh == original[name],"Zmieniona siatka postaci · " + title)
		Gloves.dress(actor,"")
		check(not pair.visible and actor.get_meta("gloves_id") == "","Pozostały rękawice po zdjęciu · " + title)
		People.set_weapon(actor,"hunting_bow")
		Gloves.dress(actor,"leather_gloves")
		check(rig.get_node("Gloves") == pair and pair.visible and pair.mesh == leather,
			"Ponowne użycie rękawic przy łuku · " + title)
		actor.free()
	Gloves.release()
	People.release()
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Obie pary rękawic, szkielety i uchwyty broni na 24 modelach")
	quit(0 if failures.is_empty() else 1)
