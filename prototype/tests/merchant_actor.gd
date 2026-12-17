extends SceneTree

const People := preload("res://people.gd")
const Economy := preload("res://economy.gd")
const Quests := preload("res://quests.gd")
const ROGUE := 22
var failures := PackedStringArray()

func _initialize(): run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

# Capture colours by value so edits to a cached material cannot change the reference.
func appearance(actor: Node3D) -> Array:
	var result := []
	for part: MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
		if not part.is_visible_in_tree() or not part.mesh: continue
		result.append(part.mesh)
		for i in part.mesh.get_surface_count():
			var material := part.get_active_material(i)
			if material is BaseMaterial3D: result.append([material.albedo_color,material.albedo_texture])
	return result

# Sample the colours actually mapped to triangles, not unused parts of the texture.
func has_merchant_colours(actor: Node3D) -> bool:
	var red := 0
	var light := 0
	var brown := 0
	for part: MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
		if not part.is_visible_in_tree() or not part.mesh: continue
		for i in part.mesh.get_surface_count():
			var material := part.get_active_material(i) as BaseMaterial3D
			if not material or not material.albedo_texture: continue
			var image := material.albedo_texture.get_image()
			if not image or image.is_empty(): continue
			if image.is_compressed() and image.decompress() != OK: continue
			var size := Vector2(image.get_size())
			var arrays := part.mesh.surface_get_arrays(i)
			if arrays[Mesh.ARRAY_TEX_UV] == null: continue
			var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			var indices = arrays[Mesh.ARRAY_INDEX]
			if indices == null: indices = range(uv.size())
			for j in range(0,indices.size(),3):
				var a := uv[indices[j]]
				var b := uv[indices[j+1]]
				var c := uv[indices[j+2]]
				if (b-a).cross(c-a) == 0.0: continue
				var center := (a+b+c)/3.0
				if not Rect2(0,0,1,1).has_point(center): continue
				var color := image.get_pixelv(Vector2i(center * size)) * material.albedo_color
				if color.r > 0.45 and color.g < 0.35 and color.r > maxf(color.g,color.b)*2.0: red += 1
				elif color.r > 0.7 and color.g > 0.42 and color.r > color.b+0.12: light += 1
				elif color.r < 0.6 and color.r > color.g+0.04 and color.g > color.b: brown += 1
				if red >= 4 and light >= 4 and brown >= 4: return true
	return false

func check_job(town, actor: Node3D, status: String, glow: bool):
	var icon: Label3D = town.get_node("Kupiec/Zadanie")
	check(icon.visible == (status != "") and (not icon.visible or icon.text == status),"Znacznik zlecenia Dobromira " + status)
	var expected: Material = town.quest_glow if glow else null
	for part: MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
		if part.is_visible_in_tree(): check(part.material_overlay == expected,"Poświata kupca na części " + part.name)

func run():
	var rogue := People.spawn(ROGUE)
	root.add_child(rogue)
	var original := appearance(rogue)
	var town := preload("res://town_square.tscn").instantiate()
	root.add_child(town)
	# A server update can arrive while the client is still loading the model.
	town.show_jobs({})
	town._process(0.0)
	var seller: Node3D = town.inhabitants.Kupiec
	check(has_merchant_colours(seller),"Na modelu kupca brakuje tekstury z czerwienią beretu, jasną skórą i brązem brody.")
	var look := appearance(seller)
	var model := seller.get_child(0).scene_file_path
	check(model.get_file() == "Dobromir.glb" and not look.is_empty() and look != original,"Kupiec ma własny wygląd.")
	for i in People.COUNT:
		check(People.path_for(i) != model,"Kupca nie można wybrać jako wyglądu postaci.")
	check(town.inhabitants.Zielarka.get_child(0).scene_file_path == People.path_for(4),"Ruta zachowała swój model.")
	check(town.inhabitants.Strazniczka.get_child(0).scene_file_path == People.path_for(10),"Warta zachowała swój model.")
	var counter := Economy.SHOP + Vector2.DOWN * Economy.REACH
	check(town.point("Kupiec") == Economy.SHOP and town.nearby(counter) == "Kupiec","Gracz przed ladą może rozpocząć handel.")
	check(town.nearby(counter + Vector2.DOWN * 0.1) != "Kupiec","Poza zasięgiem kupca znika podpowiedź rozmowy.")
	var motion: AnimationPlayer = seller.get_node("Motion")
	check(motion.current_animation == &"idle","Dobromir czeka przy ladzie.")
	town.greet_players({5:{"hp":8,"p":counter}})
	for frame in 48: motion.advance(1.0/60)
	check(motion.current_animation == &"talk","Dobromir wita klienta.")
	if motion.has_animation(&"talk"):
		var rig: Skeleton3D = seller.get_meta("rig")
		var talk := motion.get_animation(&"talk")
		for i in talk.get_track_count():
			check(rig.find_bone(talk.track_get_path(i).get_subname(0)) >= 0,"Ścieżka powitania pasuje do szkieletu kupca.")
		var hand := rig.get_bone_global_pose(rig.find_bone("hand.l"))
		check(rig.to_global(hand.origin).y > 0.89,"W czasie powitania kupiec podnosi dłoń nad ladę.")
		check(talk.loop_mode == Animation.LOOP_LINEAR,"Podczas rozmowy gest kupca się powtarza.")
	town.greet_players({5:{"hp":0,"p":counter}})
	check(motion.current_animation == &"idle","Po rozmowie kupiec wraca do pozy spoczynkowej.")
	check_job(town,seller,"!",true)
	town.show_jobs({"Kupiec":0})
	check_job(town,seller,"?",false)
	var goal := Quests.goal("Kupiec")
	town.show_jobs({"Kupiec":goal})
	check_job(town,seller,"?",true)
	town.show_jobs({"Kupiec":goal+1})
	check_job(town,seller,"",false)
	var next := People.spawn(ROGUE)
	root.add_child(next)
	check(appearance(rogue) == original and appearance(next) == original,"Strój kupca nie zmienia obecnego ani kolejnego łotrzyka.")
	town.free()
	rogue.free()
	next.free()
	People.release()
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Wygląd Dobromira, rozmowa, zasięg handlu i podświetlenie zadań")
	quit(0 if failures.is_empty() else 1)
