extends SceneTree

const Chest := preload("res://treasure_model.gd")
var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func _initialize():
	var covers := []
	for style in [Chest.OAK, Chest.SKULL, Chest.QUARTZ, Chest.RELIC]:
		var chest := Chest.new(style)
		var saved := Chest.new(style)
		check(chest.lid.mesh == saved.lid.mesh and chest.hoard.mesh == saved.hoard.mesh,
			"Skrzynie jednego rodzaju powinny współdzielić siatki.")
		check(not covers.has(chest.lid.mesh), "Każdy rodzaj ma własne wieko.")
		covers.append(chest.lid.mesh)
		var pivot := chest.lid.position
		var seal := chest.lock.transform
		check((chest.lid.transform * seal.origin).is_equal_approx(Chest.CLASP),
			"Zamek przylega do przedniej ściany.")
		chest.pose_open(0.18)
		check(chest.lock.rotation.x < -1.0 and is_zero_approx(chest.lid.rotation.x),
			"Zamek puszcza przed podniesieniem wieka.")
		var mid := 0.0
		var high := 0.0
		for frame in range(12,101):
			chest.pose_open(frame/60.0)
			check(chest.lid.position == pivot, "Tylny zawias przesunął się przy otwieraniu.")
			if frame == 24: mid = (chest.lid.transform * seal.origin).y
			if frame == 43:
				high = (chest.lid.transform * seal.origin).y
				check(chest.hoard.visible and chest.hoard.scale == Vector3.ONE,
					"W szczycie animacji gracz powinien widzieć złoto.")
		check(Chest.CLASP.y < mid and mid < high and high > 1.3, "Wieko otwiera się w górę.")
		check(not chest.hoard.visible and saved.hoard.visible, "Drugi egzemplarz pozostaje pełny.")
		saved.pose_open(5.0)
		check(chest.lid.transform.is_equal_approx(saved.lid.transform)
			and chest.lock.transform.is_equal_approx(saved.lock.transform) and not saved.hoard.visible,
			"Wczytany kufer powinien od razu przyjąć końcową pozę.")
		chest.pose_open(-1.0)
		check(chest.hoard.visible and chest.lock.transform.is_equal_approx(seal)
			and is_zero_approx(chest.lid.rotation.x), "Nowa postać zastaje zamknięty kufer.")
		chest.free()
		saved.free()
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Cztery modele skrzyń, ruch zamka, wieko i wczytanie stanu łupu")
	quit(0 if failures.is_empty() else 1)
