extends SceneTree

const Roads := preload("res://backroads.gd")
var failures := PackedStringArray()

func _initialize():
	run.call_deferred()

func check_site(site: Node3D, server: bool):
	var point: Vector2 = Roads.CAMPS[site.name][0]
	var here := Vector2(site.global_position.x,site.global_position.z)
	if not here.is_equal_approx(point): failures.append("Obiekt poza mapą " + site.name)
	var shapes := site.find_children("*","CollisionShape3D",true,false)
	if shapes.size() != 1 or not shapes[0].shape is BoxShape3D:
		failures.append("Brak stałej przeszkody " + site.name)
		return
	var ray := PhysicsRayQueryParameters3D.create(site.global_position+Vector3.UP*5,site.global_position+Vector3.UP*0.1)
	var hit := site.get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.get("collider") != shapes[0].get_parent(): failures.append("Brak kolizji na mapie " + site.name)
	var box: BoxShape3D = shapes[0].shape
	var radius := Vector2(box.size.x,box.size.z).length()*0.5
	if radius > 1.65: failures.append("Zbyt duża przeszkoda " + site.name)
	for trail in Roads.TRAILS.values():
		for i in range(1,trail.size()):
			var edge := Geometry2D.get_closest_point_to_segment(point,trail[i-1],trail[i])
			if edge.distance_to(point) < radius+0.9: failures.append("Przeszkoda na ścieżce " + site.name)
	var meshes := site.find_children("*","MeshInstance3D",true,false)
	var lights := site.find_children("*","OmniLight3D",true,false)
	if server:
		if meshes or lights: failures.append("Serwer tworzy dekoracje " + site.name)
		return
	if meshes.size() != 3 or lights.size() != 1: failures.append("Brak grupowania geometrii " + site.name)
	for mesh: MeshInstance3D in meshes:
		if mesh.mesh.get_aabb().get_longest_axis_size() < 0.1 or mesh.visibility_range_end <= 0:
			failures.append("Błędna siatka " + site.name)
	for light: OmniLight3D in lights:
		if light.shadow_enabled or not light.distance_fade_enabled: failures.append("Kosztowne oświetlenie " + site.name)

func run():
	var world := preload("res://popielny_trakt.tscn").instantiate() as Node3D
	root.add_child(world)
	world.get_node("Rynek").set_process(false)
	await physics_frame
	await physics_frame
	var sites := world.get_node("NaUboczu")
	var server := "--server" in OS.get_cmdline_user_args()
	if sites.get_child_count() != 3: failures.append("Brak obiektów na uboczu")
	for site in sites.get_children(): check_site(site,server)
	world.set_surface_visible(false)
	if sites.is_visible_in_tree(): failures.append("Obiekty widoczne w kopalni")
	world.set_surface_visible(true)
	if not sites.is_visible_in_tree(): failures.append("Obiekty ukryte po wyjściu")
	for i in 8: await process_frame
	world.queue_free()
	await process_frame
	await process_frame
	for failure in failures: printerr(failure)
	if failures.is_empty(): print("OK · Rozbity wóz, kostnica i totem przy bocznych szlakach")
	quit(0 if failures.is_empty() else 1)
