extends SceneTree

const People := preload("res://people.gd")
const Legwear := preload("res://legwear.gd")
var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func _initialize(): run.call_deferred()

func run():
	for model in People.COUNT:
		var actor := People.spawn(model)
		var other := People.spawn(model)
		root.add_child(actor)
		root.add_child(other)
		var rig: Skeleton3D = actor.get_meta("rig")
		var twin: Skeleton3D = other.get_meta("rig")
		var original := {}
		for part: MeshInstance3D in rig.find_children("*","MeshInstance3D",false,false):
			original[part.name] = part.mesh
		var title := People.caption(model)
		Legwear.dress(actor,"pants")
		var layer := rig.get_node_or_null("Legwear") as MeshInstance3D
		if not layer:
			failures.append("Brak spodni · " + title)
			actor.free()
			other.free()
			continue
		var leather := layer.mesh
		check(layer.visible and layer.get_node(layer.skeleton) == rig and layer.skin.get_bind_count() == 4,
			"Nogawki podpięte do szkieletu · " + title)
		for index in layer.skin.get_bind_count():
			var joint := rig.find_bone(layer.skin.get_bind_name(index))
			check(joint >= 0 and (rig.get_bone_global_rest(joint) * layer.skin.get_bind_pose(index)).is_equal_approx(Transform3D.IDENTITY),
				"Pozycja spoczynkowa nogawek · " + title)
		People.animate(actor,&"run")
		actor.get_node("Motion").advance(0.13)
		Legwear.dress(actor,"runner_legs")
		check(layer.visible and layer.mesh != leather and actor.get_meta("legs_id") == "runner_legs",
			"Zmiana spodni podczas biegu · " + title)
		if model < People.FIRST_HERO:
			var body := rig.find_child("char-*",false,false) as MeshInstance3D
			check(body and body.mesh != original[body.name],"Kolor stroju postaci ze starszego zapisu · " + title)
		var runner := layer.mesh
		Legwear.dress(actor,"weave_legs")
		check(layer.visible and layer.mesh != leather and layer.mesh != runner and actor.get_meta("legs_id") == "weave_legs",
			"Spodnie dla postaci magicznych mają oddzielny krój · " + title)
		for part in original:
			check(twin.get_node(NodePath(part)).mesh == original[part],"Zmienił się strój drugiego gracza · " + title)
		Legwear.dress(actor,"pants")
		check(rig.get_node("Legwear") == layer and layer.mesh == leather,"Ponowne użycie spodni · " + title)
		Legwear.dress(actor,"")
		check(not layer.visible,"Po zdjęciu spodni pozostały nogawki · " + title)
		for part in original:
			check(rig.get_node(NodePath(part)).mesh == original[part],"Nie przywrócono stroju · " + title)
		actor.free()
		other.free()
	Legwear.release()
	People.release()
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Trzy pary spodni, ruch i powrót do stroju początkowego na 24 modelach")
	quit(0 if failures.is_empty() else 1)
