extends SceneTree

const Orc := preload("res://orc_visual.gd")
const STEP := 1.0 / 60.0
const SHAPES := [&"Blink",&"LookX",&"LookY",&"Focus"]
var failures := PackedStringArray()

func _initialize(): run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func head_attached(foe: Orc) -> bool:
	var rig := foe.find_child("Skeleton3D",true,false) as Skeleton3D
	var eyes := foe.find_child("Oczy",true,false) as MeshInstance3D
	if not rig or not eyes or not eyes.mesh or eyes != foe.eyes: return false
	var socket := eyes.get_parent() as BoneAttachment3D
	if not socket or socket.get_parent() != rig or socket.bone_name != &"head": return false
	if socket.override_pose or rig.find_bone(&"head") < 0: return false
	for shape in SHAPES:
		if eyes.find_blend_shape_by_name(shape) < 0: return false
	return true

func matches_pose(foe: Orc) -> bool:
	var values := [foe.lid,foe.gaze.x,foe.gaze.y,foe.focus]
	for i in SHAPES.size():
		var index := foe.eyes.find_blend_shape_by_name(SHAPES[i])
		if not is_equal_approx(foe.eyes.get_blend_shape_value(index),values[i]): return false
	return true

func check_pair(foe: Orc, other: Orc):
	var pose := foe.eyes.transform
	foe.face_pose(0.0,Vector2(-0.55,0.25),0.2)
	other.face_pose(0.6,Vector2(0.25,-0.5),0.8)
	check(foe.eyes != other.eyes and matches_pose(foe) and matches_pose(other)
		and foe.lid < other.lid and foe.gaze.x < other.gaze.x and foe.gaze.y > other.gaze.y
		and foe.focus < other.focus,"Niezależna mimika dwóch instancji · "+foe.kind)
	foe.face_pose(0.0,Vector2.ZERO)
	other.face_pose(0.0,Vector2.ZERO)
	var blink_a := false
	var blink_b := false
	var separate := false
	var looking := false
	# Sample several natural cycles. An occasional double blink is allowed.
	for frame in 60*16:
		foe.advance_face(STEP)
		other.advance_face(STEP)
		blink_a = blink_a or foe.lid > 0.8
		blink_b = blink_b or other.lid > 0.8
		separate = separate or absf(foe.lid-other.lid) > 0.4
		looking = looking or (not foe.gaze.is_zero_approx() and not other.gaze.is_zero_approx())
	check(blink_a and blink_b and separate,"Orkowie mrugają spontanicznie i w różnym czasie · "+foe.kind)
	check(looking and matches_pose(foe) and matches_pose(other),"Rozglądanie się podczas postoju · "+foe.kind)
	check(pose.is_equal_approx(foe.eyes.transform),"Mimika nie przesuwa mocowania oczu · "+foe.kind)

func check_motion(foe: Orc):
	foe.blink()
	var closed := false
	var reopened := false
	for frame in 60:
		foe.advance_face(STEP)
		closed = closed or foe.lid > 0.8
		reopened = reopened or (closed and foe.lid < 0.2)
	check(reopened,"Wymuszone mrugnięcie kończy się otwarciem oczu · "+foe.kind)
	foe.blink()
	foe.set_motion(&"attack")
	var max_lid := 0.0
	for frame in 24:
		foe.advance_face(STEP)
		max_lid = maxf(max_lid,foe.lid)
	check(foe.focus > 0 and max_lid < 1.0 and matches_pose(foe),"Skupienie wzroku podczas ataku · "+foe.kind)
	foe.set_motion(&"hurt")
	var squint := false
	for frame in 24:
		foe.advance_face(STEP)
		squint = squint or foe.lid > 0
	check(squint,"Przymknięcie oczu po trafieniu · "+foe.kind)
	foe.set_motion(&"death")
	for frame in 90: foe.advance_face(STEP)
	check(foe.lid > 0.95 and matches_pose(foe),"Zamknięte oczy po śmierci · "+foe.kind)
	foe.set_motion(&"idle")
	for frame in 30: foe.advance_face(STEP)
	check(foe.lid < 0.2 and matches_pose(foe),"Otwarte oczy po odrodzeniu · "+foe.kind)

func run():
	for kind in ["orc","orc_archer","orc_mage"]:
		var foe := Orc.new(kind)
		var other := Orc.new(kind)
		root.add_child(foe)
		root.add_child(other)
		if head_attached(foe) and head_attached(other):
			check_pair(foe,other)
			check_motion(foe)
		else:
			failures.append("Mocowanie oczu do głowy i cztery kształty mimiki · "+kind)
		other.free()
		foe.free()
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Niezależne spojrzenia, mrugnięcia i reakcje trzech odmian orków.")
	quit(int(not failures.is_empty()))
