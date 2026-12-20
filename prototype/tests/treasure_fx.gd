extends SceneTree

const Fx := preload("res://treasure_fx.gd")
var errors := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: errors.append(message)

func _initialize(): run.call_deferred()

func run():
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.position = Vector3(0,1.65,1.8)
	camera.look_at(Vector3(0,0.65,0))
	var other := Fx.new()
	root.add_child(other)
	for style in Fx.HUES.size():
		var fx := Fx.new(style)
		root.add_child(fx)
		check(fx.visible and not fx.is_processing() and not fx.lamp.visible,"Zamknięta skrzynia bez pętli animacji i światła.")
		check(fx.coins.multimesh.mesh == other.coins.multimesh.mesh and fx.glow != other.glow,"Wspólna geometria, odrębny czas efektów.")
		fx.set_near(true)
		check(fx.glow.get_shader_parameter("nearby") and not other.close,"Poświata tylko w pobliżu.")
		fx.pose_open(0.16)
		check(not fx.coins.visible and not fx.gems.visible,"Zamek puszcza przed odsłonięciem skarbów.")
		camera.far = 45.0
		fx.pose_open(0.68)
		check(not fx.lamp.visible,"Brak dodatkowego światła na niskim profilu.")
		camera.far = 100.0
		fx.pose_open(0.85)
		check(fx.lamp.visible and not fx.lamp.shadow_enabled,"Podświetlenie wnętrza.")
		for group: MultiMeshInstance3D in [fx.coins,fx.gems]:
			var batch := group.multimesh
			check(group.visible and batch.visible_instance_count == batch.instance_count,"Cały łup w powietrzu.")
			# The dummy renderer does not store individual MultiMesh transforms.
			if DisplayServer.get_name() == "headless": continue
			for i in batch.instance_count:
				var p := batch.get_instance_transform(i).origin
				check(p.y > 0.6 and p.y < 1.5 and absf(p.x) < 0.56 and absf(p.z) < 0.28,"Tor nad wnętrzem skrzyni.")
		await process_frame
		fx.pose_open(1.65)
		check(not fx.coins.visible and not fx.gems.visible and not fx.lamp.visible,"Monety znikają przed ostatnimi iskrami.")
		fx.pose_open(5.0)
		check(not fx.visible and other.visible,"Wczytanie otwartej skrzyni bez efektów.")
		fx.set_near(false)
		fx.pose_open(-1.0)
		check(fx.visible and not fx.close and not fx.coins.visible,"Powrót do stanu początkowego.")
		fx.free()
	other.free()
	camera.free()
	for message in errors: push_error(message)
	if errors.is_empty(): print("OK · Blask, łupy i światło czterech skrzyń.")
	quit(int(not errors.is_empty()))
