extends SceneTree

const People := preload("res://people.gd")
const CLASP := {20:"Mage_Clasp",23:"Necromancer_Clasp"}
var failures := PackedStringArray()

func check(ok: bool, model: int, message: String):
	if not ok: failures.append("%s · %s" % [People.caption(model),message])

func _initialize(): run.call_deferred()

func run():
	for model in People.COUNT:
		test_fit(model)
	People.release()
	for message in failures: push_error(message)
	if failures.is_empty(): print("OK · Zbroje, szata i amulety na wszystkich modelach graczy.")
	quit(0 if failures.is_empty() else 1)

func check_shoulders(armor: MeshInstance3D, model: int):
	var data := armor.mesh.surface_get_arrays(0)
	var weights: PackedFloat32Array = data[Mesh.ARRAY_WEIGHTS]
	var bones: PackedInt32Array = data[Mesh.ARRAY_BONES]
	var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var left := false
	var right := false
	for i in weights.size():
		if weights[i] <= 0.0: continue
		var joint := String(armor.skin.get_bind_name(bones[i])).to_lower()
		if joint == "upperarm.l":
			left = true
			if vertices[i / 4].x > 0: continue
		elif joint == "upperarm.r":
			right = true
			if vertices[i / 4].x < 0: continue
		else: continue
		check(false,model,"Naramiennik porusza się z przeciwną ręką.")
		return
	check(left and right,model,"Oba naramienniki muszą poruszać się z ramionami.")
	if model >= People.FIRST_HERO:
		var rig := armor.get_node(armor.skeleton) as Skeleton3D
		var chest := rig.get_bone_global_rest(rig.find_bone("chest"))
		for i in armor.skin.get_bind_count():
			var joint := rig.find_bone(armor.skin.get_bind_name(i))
			var rest := rig.get_bone_global_rest(joint) * armor.skin.get_bind_pose(i)
			check(rest.is_equal_approx(chest),model,"Rękaw i naramiennik nie mają wspólnej pozycji spoczynkowej.")

func test_fit(model: int):
	var actor := People.spawn(model)
	root.add_child(actor)
	var rig: Skeleton3D = actor.get_meta("rig")
	var clasp: MeshInstance3D
	if CLASP.has(model): clasp = rig.get_node(CLASP[model])
	var base := {}
	for part: MeshInstance3D in rig.find_children("*","MeshInstance3D",true,false):
		base[part] = part.mesh
	People.set_outfit(actor,{"charm":"power"})
	var pendant := rig.get_node("Pendant").get_child(0) as MeshInstance3D
	var original := pendant.mesh
	var fitted: Mesh
	var versions := {}
	for id in ["leather_armor","iron_armor","arcanist_robe"]:
		People.set_outfit(actor,{"armor":id+"~edge","charm":"power"})
		var armor := rig.get_node_or_null("BodyArmor") as MeshInstance3D
		check(armor and armor.visible and armor.skin and armor.mesh,model,"Brak zbroi " + id)
		if not armor or not armor.skin or not armor.mesh: continue
		check(actor.get_meta("armor_id","") == id,model,"Niepoprawny typ zbroi.")
		check(armor.mesh.get_surface_count() == 1 and armor.mesh.get_aabb().has_volume(),model,"Błędna siatka zbroi.")
		check(not armor.mesh in versions.values(),model,"Pozostał model poprzedniej zbroi.")
		versions[id] = armor.mesh
		check(armor.get_node(armor.skeleton) == rig and armor.skin.get_bind_count() == 4,model,"Brak powiązania z kośćmi ramion i tułowia.")
		for i in armor.skin.get_bind_count():
			check(rig.find_bone(armor.skin.get_bind_name(i)) >= 0,model,"Brak kości zbroi.")
		check_shoulders(armor,model)
		check(pendant.mesh != original and pendant.is_visible_in_tree(),model,"Amulet pozostał pod zbroją.")
		fitted = pendant.mesh
		for part in base:
			check(part.mesh == base[part],model,"Zbroja zastąpiła oryginalną siatkę postaci.")
	var armor := rig.get_node_or_null("BodyArmor") as MeshInstance3D
	if armor:
		People.set_outfit(actor,{"armor":"leather_armor"})
		check(armor.mesh == versions.get("leather_armor"),model,"Brak ponownego użycia siatki.")
		if clasp: check(not clasp.visible,model,"Zapinka wystaje przez zbroję.")
		People.set_outfit(actor,{"armor":"leather_armor","charm":"power"})
		check(pendant.mesh == fitted,model,"Brak ponownego użycia dopasowanego amuletu.")
		People.set_outfit(actor,{"charm":"power"})
		check(not armor.visible and pendant.mesh == original,model,"Nie przywrócono amuletu po zdjęciu zbroi.")
		People.set_outfit(actor,{})
		if clasp: check(not clasp.visible,model,"Po zdjęciu stroju pojawiła się zapinka z pokazu klas.")
	actor.free()
