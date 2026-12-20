extends SceneTree

const Weapon := preload("res://held_sword.gd")
const Data := preload("res://weapon_data.gd")
var errors := PackedStringArray()
var hand := Weapon.new()

func _initialize(): run.call_deferred()

func verify(ok: bool, message: String):
	if not ok: errors.append(message)

func check_arm(pivot: Node3D, mirrored: bool, casting := false):
	var sleeve: Node3D = pivot.get_node("Sleeve")
	var wrist := pivot.transform * sleeve.transform
	var elbow := Vector3(-0.27 if mirrored else 0.27,-0.43,-0.14)
	var offset := elbow - wrist.origin
	verify(wrist.is_finite() and wrist.basis.y.dot(offset.normalized()) < -0.999,"Połączenie rękawa z nadgarstkiem")
	verify(wrist.origin.distance_to(pivot.position) < 0.06,"Styk z dłonią " + ("czaru" if casting else "broni"))

func check_blades():
	for item: String in Data.STATS:
		if Data.stats(item).kind == "shield": continue
		hand.set_weapon(item)
		var home := hand.right.transform
		for amount in [0.6,1.0]:
			hand.combat_pose(1,amount,0,false,false,0,"barbarian")
			var wound := hand.right.transform
			verify(not wound.is_equal_approx(home),item+" · przygotowanie")
			var heavy: bool = amount == 1.0
			hand.combat_pose(0,0,0,heavy,true,0,"barbarian")
			verify(wound.is_equal_approx(hand.right.transform),item+" · ciągłość przy puszczeniu LPM")
			for phase in [0.1,0.2,0.34,0.46,0.63,0.81,1.0]:
				hand.combat_pose(phase,0,0,heavy,true,0,"barbarian")
				check_arm(hand.right,false)
				if hand.left.visible: check_arm(hand.left,true)
			verify(hand.right.transform.is_equal_approx(home),item+" · powrót do spoczynku")
	hand.set_weapon("guard_sword","guard_shield")
	var home := hand.left.position
	hand.combat_pose(1,0,1,false,false,0,"knight")
	var parry := hand.left.position
	verify(parry.y > home.y and parry.x > home.x,"Tarcza na linii ataku")
	hand.combat_pose(1,0,1,false,false,1,"knight")
	verify(hand.left.position.z > parry.z,"Odbicie tarczy po ciosie")
	hand.combat_pose(1,1,0,false,false,0,"knight")
	var windup := hand.left.transform
	hand.combat_pose(0,0,0,true,false,0,"knight")
	verify(windup.is_equal_approx(hand.left.transform),"Płynne rozpoczęcie uderzenia tarczą")
	hand.combat_pose(0.34,0,0,true,false,0,"knight")
	verify(hand.left.position.z < home.z and hand.left.position.x > parry.x,"Uderzenie tarczą")
	hand.combat_pose(0.2,0,0,false,false,0,"knight")
	var first := hand.right.position
	hand.combat_pose(0.2,0,0,false,true,0,"knight")
	verify(first.x > 0 and hand.right.position.x < 0,"Naprzemienne cięcia")

func check_bows():
	for id in ["hunting_bow","war_bow","thorn_bow"]:
		hand.set_weapon(id)
		var bow := hand.equipped_mesh
		var string: MeshInstance3D = bow.get_meta("bow_string")
		var arrow: Node3D = bow.get_meta("bow_arrow")
		if id == "thorn_bow":
			var shaft: MeshInstance3D = arrow.find_children("*","MeshInstance3D",true,false).front()
			verify(shaft.get_active_material(0) == string.get_active_material(0),"Lotki i cięciwa Ciernia Kniei")
		for tension in [0.0,0.5,1.0]:
			hand.combat_pose(1,tension,0,false,false,0,"ranger")
			# Check the limb at the reticle's height in camera space.
			var stave := hand.left.transform * bow.transform
			var axis := stave.basis.x
			var point := stave.origin - axis * (stave.origin.y / axis.y)
			verify(point.z < 0 and point.x > -point.z * 0.2,id+" · łuk po prawej stronie celownika")
			verify(hand.right.position.z > hand.left.position.z,id+" · dłoń z cięciwą bliżej gracza")
		var palm := hand.right.position
		verify(is_equal_approx(string.get_blend_shape_value(0),1.0) and arrow.visible,id+" · pełny naciąg")
		hand.combat_pose(0.33,0,0,true,false,0,"ranger")
		verify(palm.is_equal_approx(hand.right.position) and arrow.visible,id+" · trzymanie strzały")
		hand.combat_pose(0.34,0,0,true,false,0,"ranger")
		verify(palm.is_equal_approx(hand.right.position) and not arrow.visible and is_zero_approx(string.get_blend_shape_value(0)),id+" · cięciwa oddziela się od dłoni")
		hand.pose(1)
		verify(arrow.visible and is_equal_approx(string.get_blend_shape_value(0),0.18),id+" · kolejna strzała")

func check_legends():
	for id: String in Data.SILHOUETTES:
		var regular := Data.model(Data.silhouette(id))
		var legend := Data.model(id)
		var plain: MeshInstance3D = regular.find_children("*","MeshInstance3D",true,false).front()
		var rare: MeshInstance3D = legend.find_children("*","MeshInstance3D",true,false).front()
		verify(plain.mesh == rare.mesh and plain.get_active_material(0) != rare.get_active_material(0),id+" · własna paleta bez zmiany zwykłej broni")
		verify(legend.has_node("Inlay") and not regular.has_node("Inlay"),id+" · własne zdobienie")
		hand.set_weapon(id)
		var equipped: MeshInstance3D = hand.equipped_mesh.find_children("*","MeshInstance3D",true,false).front()
		verify(equipped.get_active_material(0) == rare.get_active_material(0),id+" · zgodne barwy w obu widokach")
		verify(hand.equipped_mesh.has_node("Inlay"),id+" · zdobienie na modelu w dłoni")
		legend.free()
		regular.free()

func check_spell():
	var orb := Node3D.new()
	root.add_child(orb)
	var fire := Sprite3D.new()
	orb.add_child(fire)
	hand.add_casting_hand(orb)
	hand.casting_pose(1,1,0,false,0,"mage")
	var palm := orb.transform
	verify(fire.visible and fire.scale.x > 1,"Wzmocniony czar")
	hand.casting_pose(0,0,0,true,0,"mage")
	verify(orb.transform.is_equal_approx(palm),"Zwolnienie czaru")
	hand.casting_pose(0.34,0,0,true,0,"mage")
	verify(not fire.visible and orb.position.z < palm.origin.z,"Lot kuli")
	check_arm(orb,false,true)
	hand.casting_pose(1,0,0,false,0,"mage")
	verify(fire.visible and fire.scale.is_equal_approx(Vector3.ONE),"Gotowość po zaklęciu")
	orb.free()

func run():
	root.add_child(hand)
	hand.set_gloves("leather_gloves")
	check_blades()
	check_bows()
	check_legends()
	hand.set_gloves("mage_gloves")
	check_spell()
	hand.free()
	for error in errors: printerr(error)
	if errors.is_empty(): print("OK · Zamachy, blok, naciąg, wypuszczenie strzały i czar")
	quit(0 if errors.is_empty() else 1)
