extends SceneTree

const Arms := preload("res://first_person.gd")
const Held := preload("res://held_sword.gd")
const Orb := preload("res://held_orb.gd")
const Bag := preload("res://backpack.gd")

var errors := PackedStringArray()
var arms := Arms.new()
var held := Held.new()

func _initialize(): run.call_deferred()

func check(ok: bool, message: String):
	if not ok: errors.append(message)

func check_grips():
	var total := 0
	for id: String in Held.Weapons.STATS:
		if not Held.Weapons.stats(id).two_handed: continue
		total += 1
		held.set_weapon(id+"~edge","buckler")
		check(held.shield_mesh == null and held.two_handed and held.left.visible,"Oburącz bez tarczy · "+id)
		for reverse in [false,true]:
			held.combat_pose(1,0.68,0,false,reverse,0,"barbarian")
			var wound := held.right.transform
			held.combat_pose(0,0,0,false,not reverse,0,"barbarian")
			check(held.right.transform.is_equal_approx(wound),"Płynne puszczenie po poprzednim cięciu · "+id)
			for i in 51:
				var t := i/50.0
				held.combat_pose(t,0,0,false,not reverse,0,"barbarian")
				if held.grip == "shoot":
					if t < 0.34:
						var bow := held.equipped_mesh
						var cord: MeshInstance3D = bow.get_meta("bow_string")
						var nock := Held.Bow.nock_position(id,cord.get_blend_shape_value(0))
						var finger := held.right.transform * Held.Hand.NOCK
						check(finger.distance_to(held.left.transform * (bow.transform*nock)) < 0.0001,"Palce na cięciwie · "+id)
				else:
					var contact := held.right.transform.affine_inverse() * held.left.position
					var gap := Held.Grips.support(id)
					check(absf(gap) >= 0.108 and contact.is_equal_approx(Vector3.UP*gap),"Druga dłoń na trzonku · "+id)
	check(total == 12,"Dwanaście broni dwuręcznych z legendarnym toporem, kosturem i łukiem")
	# Older saves can have a shield equipped alongside the raider's axe.
	var old := {"melee_weapon":"raider_axe","offhand":"buckler","owned":["raider_axe","buckler"],"potions":0}
	Bag.restore(old,{})
	check(old.offhand == "" and old.bag.values() == ["buckler"],"Tarcza po migracji trafia do plecaka")

func check_gestures():
	held.set_weapon("guard_sword","guard_shield")
	var home := held.right.transform
	for action: StringName in Arms.DURATIONS:
		arms.gesture(action)
		arms.advance(Arms.DURATIONS[action]*0.5,&"idle",Vector2.ZERO,true)
		check(arms.use_hand.is_visible_in_tree() and not held.is_visible_in_tree(),"Jedna para rąk · "+action)
		check(arms.flask.is_visible_in_tree() == (action == &"potion"),"Mikstura · "+action)
		arms.advance(Arms.DURATIONS[action]*0.51,&"idle",Vector2.ZERO,true)
		check(arms.action.is_empty() and not arms.use_hand.visible and held.is_visible_in_tree(),"Powrót do broni · "+action)
	arms.gesture(&"potion")
	arms.advance(0.44,&"idle",Vector2.ZERO,true)
	arms.cancel()
	arms.advance(0.016,&"idle",Vector2.ZERO,false)
	check(arms.rig.visible and not arms.use_hand.visible and arms.rig.transform.is_equal_approx(Transform3D.IDENTITY),"Można natychmiast przerwać gest")
	arms.draw_weapon()
	arms.advance(0.05,&"run",Vector2(0.13,-0.09),true)
	check(not arms.rig.transform.is_equal_approx(Transform3D.IDENTITY) and held.right.transform == home,"Dobycie i ruch bez zmiany osi miecza")
	arms.reset()
	for fov in [55,75,100]:
		arms.fit(fov)
		var point := arms.transform * held.right.position
		var distance := point.y / (point.z*tan(deg_to_rad(fov*0.5)))
		check(absf(distance-home.origin.y/(home.origin.z*tan(deg_to_rad(37.5)))) < 0.001,"Zachowana wysokość dłoni przy zmianie pola widzenia")

func run():
	root.add_child(arms)
	arms.rig.add_child(held)
	arms.setup(held)
	check_grips()
	check_gestures()
	var palm := Node3D.new()
	arms.rig.add_child(palm)
	var fire := Orb.new()
	fire.name = "Orb"
	palm.add_child(fire)
	held.add_casting_hand(palm)
	held.hide()
	held.casting_pose(1,1,0,false,0,"mage")
	arms.advance(0.016,&"idle",Vector2.ZERO,true)
	check(arms.ward.is_visible_in_tree(),"Lewa dłoń pomaga ładować zaklęcie")
	check(fire.visible and fire.scale.x > 1 and fire.light.light_energy > Orb.LIGHT_ENERGY,"Kula oświetla dłoń")
	held.casting_pose(0.34,0,0,true,0,"mage")
	arms.advance(0.016,&"idle",Vector2.ZERO,true)
	check(not arms.ward.visible,"Lewa dłoń schodzi z linii strzału")
	check(not fire.visible and held.hands.poses[palm].x > 0.95,"Otwarcie dłoni przy wyrzucie")
	arms.free()
	for error in errors: printerr(error)
	if errors.is_empty(): print("OK · Chwyty oburącz, gesty, celowanie, rzut zaklęcia i starsze zapisy")
	quit(0 if errors.is_empty() else 1)
