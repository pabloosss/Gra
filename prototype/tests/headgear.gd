extends SceneTree

const People := preload("res://people.gd")
const Gear := preload("res://gear.gd")
const HATS := {
	18:["Barbarian_BearHat"],19:["Knight_Helmet","Knight_HelmetVisor"],
	20:["Mage_Hat"],23:["Necromancer_Hood"]
}
var failures := PackedStringArray()

func check(ok: bool, model: int, message: String):
	if not ok: failures.append(People.caption(model) + " · " + message)

func _initialize(): run.call_deferred()

func check_hat(rig: Skeleton3D, model: int, shown: bool):
	for hat in HATS.get(model,[]):
		var part := rig.get_node_or_null(NodePath(hat)) as MeshInstance3D
		check(part and part.visible == shown,model,"Widoczność " + hat)

func check_model(model: int):
	var actor := People.spawn(model)
	var other := People.spawn(model)
	root.add_child(actor)
	root.add_child(other)
	var rig: Skeleton3D = actor.get_meta("rig")
	var twin: Skeleton3D = other.get_meta("rig")
	var original := {}
	for part: MeshInstance3D in rig.find_children("*","MeshInstance3D",false,false):
		original[part.name] = part.mesh
	var socket_name := &"Head" if model < People.FIRST_HERO else &"head"
	var state := {"head":"helm~edge~herb","legs":"","charm":"bellheart"}
	People.set_outfit(actor,state)
	var socket := rig.get_node_or_null("Headgear") as BoneAttachment3D
	check(socket and socket.bone_name == socket_name,model,"Mocowanie do kości głowy")
	check_hat(rig,model,false)
	check_hat(twin,model,true)
	if socket and socket.get_child_count():
		var helmet := socket.get_child(0)
		check(helmet.scene_file_path == "res://art/armor/IronHelm.glb",model,"Hełm z rytami")
		People.animate(actor,&"run")
		actor.get_node("Motion").advance(0.19)
		People.set_outfit(actor,{"head":"helm","charm":"bellheart"})
		check(socket.get_child_count()==1 and socket.get_child(0)==helmet,model,"Ten sam model bez ponownego tworzenia")
		state.legs = "runner_legs"
		People.set_outfit(actor,state)
		state.head = "seer_mask~cinder"
		People.set_outfit(actor,state)
		check(socket.get_child_count()==1 and socket.get_child(0).scene_file_path=="res://art/armor/SeerMask.glb",
			model,"Zamiana hełmu na maskę podczas biegu")
		check_hat(rig,model,false)
		# The old one-piece bodies need to restore the *current* trousers.
		People.set_outfit(other,{"legs":"runner_legs"})
		for part in original:
			check(rig.get_node(NodePath(part)).mesh == twin.get_node(NodePath(part)).mesh,model,"Zamiana hełmu zachowuje spodnie")
		People.set_outfit(actor,{"head":"helm","legs":"pants"})
		People.set_outfit(actor,{"head":"helm"})
		People.set_outfit(actor,{})
		People.set_outfit(other,{})
		check(socket.get_child_count() == 0,model,"Zdjęcie przedmiotu")
		check_hat(rig,model,true)
		for part in original:
			check(rig.get_node(NodePath(part)).mesh == original[part],model,"Powrót do oryginalnego modelu")
			check(twin.get_node(NodePath(part)).mesh == original[part],model,"Osobny strój u drugiego gracza")
	else:
		failures.append("Brak hełmu · "+People.caption(model))
	actor.free()
	other.free()

func run():
	for id in Gear.SLOTS:
		if Gear.SLOTS[id] == "head" and not People.Headgear.MODELS.has(id):
			failures.append("Brak modelu · "+id)
	for model in People.COUNT: check_model(model)
	People.release()
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Hełm, maska, zmiana stroju i przywracanie sylwetki na 24 modelach")
	quit(0 if failures.is_empty() else 1)
