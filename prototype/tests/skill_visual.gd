extends SceneTree

const Visual := preload("res://skill_visual.gd")
var errors := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: errors.append(message)

func _initialize(): run.call_deferred()

func run():
	var camera := Camera3D.new()
	var stage := Node3D.new()
	root.add_child(camera)
	root.add_child(stage)
	camera.position = Vector3(3,1.65,-11)
	var start := Vector2(3,-11)
	var target := Vector2(3,-16)
	Visual.play(stage,"necromancer",PackedVector2Array([start]))
	Visual.play(stage,"mage",PackedVector2Array([start]))
	Visual.play(stage,"rogue",PackedVector2Array([start,target]))
	check(stage.get_child_count() == 0,"Brak efektu dla przywołania i niepełnych ścieżek.")
	for kind in ["mage","knight","barbarian","rogue","ranger"]:
		var path := PackedVector2Array([start])
		match kind:
			"mage": path.append_array([target,Vector2(4,-17),Vector2(5,-16),Vector2(6,-18)])
			"ranger": path.append(target)
			"rogue": path.append_array([target+Vector2.DOWN*1.4,target])
		Visual.play(stage,kind,path)
		var effect := stage.get_child(-1) as Visual
		effect.set_process(false)
		check(effect.kind == kind and effect.points[0] == Vector3(3,0,-11),"Właściwa klasa i miejsce · "+kind)
		check(effect.get_child_count() == 0 and effect.mesh.get_surface_count() == 1,"Jeden obiekt i powierzchnia · "+kind)
		camera.position = Vector3(6,1.65,-8)
		for frame in 6:
			effect._process(Visual.DURATION[kind]/7.0)
			check(effect.mesh.get_surface_count() == 1 and not effect.is_queued_for_deletion(),"Odświeżanie bez narastania geometrii · "+kind)
		effect._process(Visual.DURATION[kind]/6.0)
		camera.position = Vector3(3,1.65,-11)
	Visual.play(stage,"ranger",PackedVector2Array([start,target]),4.4,6)
	var rain := stage.get_child(-1) as Visual
	rain.set_process(false)
	rain._process(3.3)
	check(is_equal_approx(rain.reach,4.4) and not rain.is_queued_for_deletion(),"Szeroki ostrzał pozostaje widoczny do szóstej salwy")
	rain._process(0.61)
	await process_frame
	check(stage.get_child_count() == 0,"Zakończone animacje nie pozostają na mapie.")
	stage.free()
	camera.free()
	for message in errors: push_error(message)
	if errors.is_empty(): print("OK · Efekty pięciu umiejętności, zmiana perspektywy i sprzątanie geometrii")
	quit(int(not errors.is_empty()))
