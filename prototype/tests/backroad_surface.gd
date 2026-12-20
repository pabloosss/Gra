extends SceneTree

const Backroads := preload("res://backroads.gd")
const Yards := preload("res://valley_yards.gd")
const Valley := preload("res://valley_layout.gd")
var failures := PackedStringArray()

func _initialize():
	run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func sample_at(field: Image, bounds: Vector4, point: Vector2) -> Color:
	var uv := (point-Vector2(bounds.x,bounds.y)) / Vector2(bounds.z,bounds.w)
	return field.get_pixelv(Vector2i(uv*Vector2(field.get_size())))

func check_routes(world: Node3D, ground: MeshInstance3D):
	var road := ground.material_override as ShaderMaterial
	check(road != null,"Ziemia nie ma materiału dróg.")
	if not road: return
	var original := ground.mesh.surface_get_material(0) as ShaderMaterial
	check(original.shader == preload("res://art/trakt/weathered.gdshader"),"Podmieniono współdzielony materiał ziemi.")
	var field := (road.get_shader_parameter("routes") as Texture2D).get_image()
	var bounds: Vector4 = road.get_shader_parameter("bounds")
	var area := Rect2(Vector2(bounds.x,bounds.y),Vector2(bounds.z,bounds.w))
	check(area == Rect2(Valley.BOUNDS),"Materiał i granice doliny muszą się pokrywać.")
	check(field.has_mipmaps(),"Brak filtrowania odległych odcinków.")
	for id in Backroads.TRAILS:
		var route: Array = Backroads.TRAILS[id]
		for i in range(1,route.size()):
			var start: Vector2 = route[i-1]
			var end: Vector2 = route[i]
			if not area.has_point(start) or not area.has_point(end):
				failures.append("Boczny szlak wychodzi poza granice doliny · " + id)
				continue
			var steps := ceili(start.distance_to(end)*4)
			for j in steps+1:
				var p := start.lerp(end,float(j)/steps)
				if sample_at(field,bounds,p).g < 0.93:
					failures.append("Przerwa na szlaku %s przy %s" % [id,p])
					break
	for site: Array in Backroads.CAMPS.values():
		check(sample_at(field,bounds,site[0]).b > 0.94,"Brak polany przy %s." % site[1])
	for yard: Array in Yards.YARDS:
		var door: Vector2 = Yards.doorstep(yard)
		var center: Vector2 = yard[0]
		for i in 11:
			var footprint := center.lerp(door,i*0.1)
			check(sample_at(field,bounds,footprint).b > 0.94,"Zarośnięte wejście do budynku przy %s." % door)
	var count := 0
	for path in world.get_children():
		if not path is MeshInstance3D or not path.name.begins_with("Droga"): continue
		var length := (path.mesh as BoxMesh).size.z
		var steps := ceili(length*4)
		for j in steps+1:
			var sample: Vector3 = path.to_global(Vector3.BACK*length*(float(j)/steps-0.5))
			var point := Vector2(sample.x,sample.z)
			if sample_at(field,bounds,point).r < 0.93:
				failures.append("Brakuje bruku na %s przy %s." % [path.name,point])
				break
		check(not path.visible and path.material_override == road,"Druga powierzchnia bruku na %s." % path.name)
		count += 1
	check(count >= 19,"Brak rozwidlenia prowadzącego od rozstajów do kaplicy.")
	var ford: Vector4 = road.get_shader_parameter("ford")
	var deck := world.get_node("Droga3") as MeshInstance3D
	check(Vector2(ford.x,ford.y).is_equal_approx(Vector2(deck.position.x,deck.position.z)),"Bród pod pomostem.")
	var direction := Vector2(deck.basis.z.x,deck.basis.z.z)
	check(is_equal_approx(absf(Vector2(ford.z,ford.w).dot(direction)),1.0),"Pomost nie jest równoległy do drogi.")
	check(not world.get_node("Dziedziniec").visible,"Dziedziniec ma nałożone powierzchnie.")
	var verge := ground.get_node_or_null("Pobocza") as MultiMeshInstance3D
	check(verge != null and verge.multimesh.instance_count > 0,"Brakuje traw na poboczach.")
	check(ground.find_children("*","CollisionObject3D",true,false).size() == 1,"Dukty zmieniają fizykę ziemi.")
	world.set_surface_visible(false)
	check(not ground.is_visible_in_tree() and not ground.get_node("Body/Collider").disabled,"W kopalni ukryj wyłącznie warstwę wizualną.")
	world.set_surface_visible(true)
	check(ground.is_visible_in_tree() and not world.get_node("Droga0").visible,"Powrót z kopalni przywraca podwójną nawierzchnię.")

func run():
	var world := load("res://popielny_trakt.tscn").instantiate() as Node3D
	root.add_child(world)
	world.get_node("Rynek").set_process(false)
	var ground := world.get_node("Ziemia") as MeshInstance3D
	if "--server" in OS.get_cmdline_user_args():
		check(not ground.material_override and not ground.has_node("Pobocza"),"Serwer tworzy widok dróg.")
	else:
		check_routes(world,ground)
	for frame in 8: await process_frame
	world.queue_free()
	await process_frame
	await process_frame
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Ciągłość duktów, polany, pobocza i powierzchnia nad kopalnią")
	quit(0 if failures.is_empty() else 1)
