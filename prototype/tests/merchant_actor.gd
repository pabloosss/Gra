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
func has_costume_colours(actor: Node3D, npc: String) -> bool:
	var red := 0
	var light := 0
	var brown := 0
	var green := 0
	var blue := 0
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
				elif color.g > 0.22 and color.g > maxf(color.r,color.b)*1.25: green += 1
				elif color.b > 0.3 and color.b > color.r*1.35 and color.b > color.g*1.1: blue += 1
				if light < 4: continue
				if npc == "Kupiec" and red >= 4 and brown >= 4: return true
				if npc == "Strazniczka" and blue >= 20: return true
				if npc == "Zielarka" and green >= 20: return true
	return false

func check_job(town, npc: String, status: String, glow: bool):
	var actor: Node3D = town.inhabitants[npc]
	var icon: Label3D = town.get_node(NodePath(npc + "/Zadanie"))
	check(icon.visible == (status != "") and (not icon.visible or icon.text == status),npc + " · znacznik zadania " + status)
	var expected: Material = town.quest_glow if glow else null
	for part: MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
		if part.is_visible_in_tree(): check(part.material_overlay == expected,npc + " · poświata na części " + part.name)

func check_villager(town, npc: String, model: String, rest: StringName):
	var actor: Node3D = town.inhabitants[npc]
	check(actor.get_child(0).scene_file_path.get_file() == model + ".glb",model + " ma własny model.")
	check(town.FOLK[npc] >= People.COUNT,model + " pozostaje poza kreatorem.")
	check(has_costume_colours(actor,npc),model + " zachowuje kolory stroju i twarzy.")
	check_job(town,npc,"",false)
	var rig: Skeleton3D = actor.get_meta("rig")
	var motion: AnimationPlayer = actor.get_node("Motion")
	check(motion.current_animation == rest,model + " zaczyna w pozie spoczynkowej.")
	for clip in [rest,&"talk"]:
		var animation := motion.get_animation(clip)
		check(animation.loop_mode == Animation.LOOP_LINEAR and animation.get_track_count() > 0,model + " · pętla " + str(clip))
		for i in animation.get_track_count():
			check(rig.find_bone(animation.track_get_path(i).get_subname(0)) >= 0,model + " · kość ścieżki " + str(i))
	var hand := rig.find_bone("hand.r")
	var start := rig.get_bone_global_pose(hand).origin
	town.greet_players({5:{"hp":8,"p":town.point(npc)}})
	for frame in 60: motion.advance(1.0/60)
	check(motion.current_animation == &"talk" and start.distance_to(rig.get_bone_global_pose(hand).origin) > 0.05,model + " wita gracza ruchem dłoni.")
	town.greet_players({})
	check(motion.current_animation == rest,model + " wraca do pozy spoczynkowej.")

func run():
	var rogue := People.spawn(ROGUE)
	root.add_child(rogue)
	var original := appearance(rogue)
	var town := preload("res://town_square.tscn").instantiate()
	root.add_child(town)
	# A server update can arrive while the client is still loading the model.
	town.show_jobs({})
	town._process(0.0)
	# Real renderers load villager scenes asynchronously. Headless loading is immediate.
	var deadline := Time.get_ticks_msec()+5000
	while not town.waiting.is_empty() and Time.get_ticks_msec() < deadline:
		await process_frame
	if not town.waiting.is_empty():
		printerr("Nie załadowano mieszkańców ",town.waiting)
		town.free()
		rogue.free()
		People.release()
		quit(1)
		return
	var seller: Node3D = town.inhabitants.Kupiec
	check(has_costume_colours(seller,"Kupiec"),"Na modelu kupca brakuje tekstury z czerwienią beretu, jasną skórą i brązem brody.")
	var look := appearance(seller)
	var model := seller.get_child(0).scene_file_path
	check(model.get_file() == "Dobromir.glb" and not look.is_empty() and look != original,"Kupiec ma własny wygląd.")
	for i in People.COUNT:
		check(People.path_for(i) != model,"Kupca nie można wybrać jako wyglądu postaci.")
	check_villager(town,"Zielarka","Ruta",&"idle")
	check_villager(town,"Strazniczka","Warta",&"watch")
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
	check_job(town,"Kupiec","!",true)
	town.show_jobs({"Kupiec":0,"Zielarka":0,"Strazniczka":0},{"state":"active"},0,true)
	for npc in town.FOLK: check_job(town,npc,"?",false)
	var goal := Quests.goal("Kupiec")
	town.show_jobs({"Kupiec":goal,"Zielarka":Quests.goal("Zielarka"),"Strazniczka":Quests.goal("Strazniczka")})
	for npc in town.FOLK: check_job(town,npc,"?",true)
	town.show_jobs({"Kupiec":goal+1})
	check_job(town,"Kupiec","",false)
	check_job(town,"Zielarka","!",true)
	check_job(town,"Strazniczka","",false)
	var stages := {"Kupiec":goal+1,"Zielarka":Quests.goal("Zielarka")}
	town.show_jobs(stages)
	check_job(town,"Zielarka","?",true)
	check_job(town,"Strazniczka","",false)
	stages.Zielarka += 1
	town.show_jobs(stages)
	check_job(town,"Zielarka","",false)
	check_job(town,"Strazniczka","!",true)
	stages.Strazniczka = Quests.goal("Strazniczka")+1
	town.show_jobs(stages)
	check_job(town,"Strazniczka","!",true)
	stages[Quests.RAID] = Quests.goal(Quests.RAID)+1
	town.show_jobs(stages,{},0,true)
	check_job(town,"Strazniczka","?",false)
	town.show_jobs(stages,{},2,true)
	check_job(town,"Strazniczka","?",true)
	town.show_jobs(stages,{},2,false)
	check_job(town,"Strazniczka","!",true)
	var next := People.spawn(ROGUE)
	root.add_child(next)
	check(appearance(rogue) == original and appearance(next) == original,"Strój kupca nie zmienia obecnego ani kolejnego łotrzyka.")
	town.free()
	rogue.free()
	next.free()
	People.release()
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Modele i gesty Dobromira, Ruty i Warty, zasięg handlu i podświetlenie zadań")
	quit(0 if failures.is_empty() else 1)
