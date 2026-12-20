extends SceneTree

const Hand := preload("res://hand_model.gd")

var errors := PackedStringArray()

func _initialize():
	run.call_deferred()

func check(ok: bool, message: String):
	if not ok: errors.append(message)

func weights(hand: MeshInstance3D) -> Vector3:
	return Vector3(hand.get_blend_shape_value(0),hand.get_blend_shape_value(1),hand.get_blend_shape_value(2))

func run():
	var rig := Hand.new()
	var right := Node3D.new()
	var left := Node3D.new()
	var spell := Node3D.new()
	for pivot in [right,left,spell]:
		root.add_child(pivot)
		rig.attach(pivot,pivot == spell,pivot == left)
	var main: MeshInstance3D = right.get_node("Hand")
	var off: MeshInstance3D = left.get_node("Hand")
	var casting: MeshInstance3D = spell.get_node("Hand")
	rig.pose(right,0,1.0)
	rig.pose(left,0.75)
	for id in ["","leather_gloves","mage_gloves",""]:
		rig.dress(id)
		check(weights(main) == Vector3(0,0,1),"Strzała zostaje pomiędzy palcami podczas wymiany rękawic.")
		check(weights(off) == Vector3(0.5,0.5,0),"Lewa dłoń otwiera się niezależnie od prawej.")
		check(weights(casting) == Vector3(1,0,0),"Naturalnie zgięte palce podtrzymują kulę ognia.")
		check(off.basis.determinant() < 0 and main.basis.determinant() > 0,"Symetryczne ułożenie kciuków.")
		for pivot: Node3D in [right,left,spell]:
			var wrist: Node3D = pivot.get_node("Sleeve")
			var glove: Node3D = pivot.get_node("Hand")
			check(wrist.position.is_equal_approx(glove.transform * Hand.FIST_CUFF),"Styk rękawa z nadgarstkiem.")
		var mesh := main.mesh
		for i in 41:
			var progress := i / 40.0
			rig.pose(right,progress,1.0-progress)
			var w := weights(main)
			check(minf(w.x,minf(w.y,w.z)) >= 0 and w.x+w.y+w.z <= 1.00001,"Stabilne przejście od cięciwy do otwartej dłoni.")
		check(weights(main) == Vector3(0,1,0),"Wyprostowanie palców po strzale.")
		rig.pose(right,0)
		check(weights(main) == Vector3.ZERO and main.mesh == mesh,"Powrót do chwytu bez przebudowy modelu.")
		rig.pose(right,0,1.0)
	for pivot in [right,left,spell]: pivot.free()
	for error in errors: printerr(error)
	if errors.is_empty(): print("OK · Chwyt, swobodne palce, naciąg i nadgarstki w trzech strojach.")
	quit(int(not errors.is_empty()))
