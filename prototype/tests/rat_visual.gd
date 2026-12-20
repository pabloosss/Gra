extends SceneTree

const Enemy := preload("res://trakt_enemy.gd")
const Rat := preload("res://rat_visual.gd")
var failures := PackedStringArray()
var rat := Rat.new()
var rig: Skeleton3D

func _initialize(): run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func pose(bone: String, phase: float) -> Vector3:
	rat.player.seek(rat.player.current_animation_length * phase,true)
	return rig.get_bone_global_pose(rig.find_bone(bone)).origin

func run():
	var source := Enemy.new("rat",Vector2(0,-3))
	source.face(Vector2.LEFT)
	var packet: Dictionary = bytes_to_var(var_to_bytes(source.snapshot()))
	check(is_equal_approx(packet.get("facing",0.0),-PI/2),"Serwer przekazuje kierunek ruchu szczura.")
	root.add_child(rat)
	rig = rat.find_child("Skeleton3D",true,false)
	var body: MeshInstance3D = rig.get_node("Szczur")
	var bounds := body.get_aabb()
	check(bounds.position.y >= -0.02 and bounds.position.y < 0.02 and absf(bounds.end.y-Rat.HEIGHT) < 0.02,"Łapy przy podłożu i właściwa wysokość modelu.")
	check(body.get_active_material(0).vertex_color_use_as_albedo,"Sierść i pysk korzystają z kolorów wierzchołków.")
	check(pose("Nose",0.0).z > 0.6,"Pysk jest zwrócony do przodu.")
	check(pose("Tail8",0.15).distance_to(pose("Tail8",0.63)) > 0.04,"Ogon porusza się podczas postoju.")
	for gait in [&"walk",&"run"]:
		rat.set_motion(gait)
		rat.player.advance(0.06)
		var start := pose("ForeLPaw",0.1)
		var finish := pose("ForeLPaw",0.3)
		var speed := Rat.RUN_SPEED if gait == &"run" else Rat.WALK_SPEED
		check(absf(start.z-finish.z-speed*rat.player.current_animation_length*0.2) < 0.02,"Brak poślizgu łapy w fazie podparcia · " + gait)
		check(pose("ForeLPaw",0.74).y > start.y + 0.06,"Uniesienie łapy · " + gait)
	rat.set_motion(&"windup")
	rat.player.advance(0.06)
	var crouch := pose("Nose",0.6)
	var bite := pose("Nose",1.0)
	check(bite.z-crouch.z > 0.32 and bite.y-crouch.y > 0.35 and bite.z < Enemy.REACH.rat,"Przysiad i skok do celu na końcu zamachu.")
	rat.set_motion(&"attack")
	check(pose("Nose",0.0).distance_to(bite) < 0.02,"Płynne przejście od skoku do ugryzienia.")
	rat.set_motion(&"hurt")
	rat.player.advance(0.05)
	check(pose("Head",0.5).z < pose("Head",1.0).z-0.05,"Cofnięcie głowy po trafieniu.")
	rat.set_motion(&"death")
	for frame in 30: rat.player.advance(1.0/60)
	check(rig.get_bone_global_pose(rig.find_bone("Body")).basis.y.y < 0.4,"Upadek na bok.")
	rat.free()
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Model szczura, zwrot do celu, podparcie łap, skok, reakcja na cios i upadek")
	quit(0 if failures.is_empty() else 1)
