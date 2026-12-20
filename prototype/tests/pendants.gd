extends SceneTree

const People := preload("res://people.gd")
const CLASP := {20:"Mage_Clasp",23:"Necromancer_Clasp"}
var failures := PackedStringArray()

func check(ok: bool, model: int, message: String):
	if not ok: failures.append("%s · %s" % [People.caption(model),message])

func _initialize(): run.call_deferred()

func run():
	for model in People.COUNT:
		var actor := People.spawn(model)
		root.add_child(actor)
		var rig: Skeleton3D = actor.get_meta("rig")
		var clasp: MeshInstance3D
		if CLASP.has(model):
			clasp = rig.get_node_or_null(CLASP[model])
			check(clasp and clasp.visible,model,"Brak początkowej zapinki.")
		var jewels := []
		for id in ["power","magic","bellheart","miners_knot"]:
			People.set_outfit(actor,{"charm":id+"~edge"})
			var hook := rig.get_node_or_null("Pendant") as BoneAttachment3D
			check(hook and hook.visible and hook.get_child_count() == 1,model,"Brak pojedynczego wisiorka " + id)
			if not hook or hook.get_child_count() == 0: continue
			check(hook.bone_name.to_lower() == "chest",model,"Wisiorek nie jest przypięty do klatki piersiowej.")
			if clasp: check(not clasp.visible,model,"Zapinka wystaje spod amuletu.")
			var mesh: Mesh = hook.get_child(0).mesh
			check(mesh and mesh.get_surface_count() == 1 and mesh.get_aabb().has_volume(),model,"Błędna siatka " + id)
			check(not mesh in jewels,model,"Przy zmianie amuletu pozostała poprzednia siatka.")
			jewels.append(mesh)
		People.set_outfit(actor,{})
		var pendant := rig.get_node_or_null("Pendant") as BoneAttachment3D
		check(not pendant or not pendant.visible,model,"Amulet pozostał po zdjęciu.")
		if clasp: check(not clasp.visible,model,"Zapinka klasowa wróciła po zdjęciu amuletu.")
		People.set_outfit(actor,{"charm":"power"})
		if not jewels.is_empty():
			check(rig.get_node("Pendant").get_child(0).mesh == jewels[0],model,"Ponowne założenie nie korzysta z pamięci podręcznej.")
		actor.free()
	People.release()
	for message in failures: push_error(message)
	if failures.is_empty(): print("OK · Amulety na wszystkich modelach graczy.")
	quit(0 if failures.is_empty() else 1)
