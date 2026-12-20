extends SceneTree

const Spell := preload("res://projectile_visual.gd")
var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func _initialize(): run.call_deferred()

func run():
	var camera := Camera3D.new()
	var stage := Node3D.new()
	root.add_child(camera)
	root.add_child(stage)
	camera.far = 180.0
	var mesh := Spell.mesh_for_wake()
	check(mesh.get_surface_count() == 1,"Wszystkie smugi korzystają z jednej powierzchni")
	var kinds := ["fireball","arcane","orc_bolt","ghost","fireball","arcane"]
	var directions := [Vector3.FORWARD,Vector3.UP,Vector3.DOWN,Vector3.RIGHT,Vector3.BACK,Vector3.ZERO]
	for i in kinds.size():
		var kind: String = kinds[i]
		var direction: Vector3 = directions[i]
		var shot := {"kind":kind,"v":direction * 13.0,"cursed":i>=4}
		var orb := Spell.create(shot) as Spell.Comet
		stage.add_child(orb)
		orb.position = Vector3((i-2.5)*1.2,0,-5)
		orb._process(0.01)
		var tail := orb.find_children("*","MeshInstance3D",false,false)
		check(orb.get_meta("kind") == kind and orb.modulate.a == 1.0,"Typ i widoczność · "+kind)
		check(orb.lamp.visible and not orb.lamp.shadow_enabled,"Światło bez cieni · "+kind)
		check(tail.size() == 1 and tail[0].mesh == mesh,"Wspólna geometria smugi · "+kind)
		if tail.is_empty(): continue
		var forward := -tail[0].basis.z as Vector3
		check(forward.is_equal_approx(direction if direction else Vector3.FORWARD),"Kierunek lotu · "+kind)
		check(tail[0].material_override == Spell.colors["ghost" if shot.cursed else kind],"Barwa klątwy · "+kind)
	await process_frame
	var near := stage.get_child(0) as Spell.Comet
	near.position = Vector3.FORWARD*0.56
	near._process(0.01)
	check(near.modulate.a < 0.10 and near.pixel_size < near.width,"Wygaszenie kuli przy oczach")
	near.position = Vector3.FORWARD*19.0
	near._process(0.01)
	check(not near.lamp.visible and near.modulate.a == 1.0,"Odległy pocisk nie rzuca światła")
	camera.far = 45.0
	near.position = Vector3.FORWARD*3.0
	near._process(0.01)
	check(not near.lamp.visible,"Zbędne źródło światła przy niskim zasięgu")
	for orb in stage.get_children(): orb.free()
	Spell.blast(stage,Vector2.ZERO,2.5,"unknown")
	Spell.blast(stage,Vector2.INF,2.5,"corpse")
	check(stage.get_child_count() == 0,"Niepoprawne zdarzenia nie tworzą efektów")
	for kind in Spell.WAVES:
		Spell.blast(stage,Vector2(0,-5),2.5,kind)
		var effect := stage.get_child(-1) as Spell.Impact
		effect.set_process(false)
		effect._process(0.13)
		check(effect.mesh.get_surface_count() == 1 and not effect.lamp.visible,"Jedna fala bez lampy · "+kind)
		camera.far = 180.0
		effect._process(0.07)
		check(effect.lamp.visible and effect.lamp.light_energy > 0.0,"Błysk · "+kind)
		camera.far = 45.0
		effect._process(0.3)
	await process_frame
	check(stage.get_child_count() == 0,"Fale i oświetlenie kończą się po rozbłysku")
	camera.free()
	stage.free()
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Smugi, barwy pocisków, niski zasięg, błyski i wygaszanie")
	quit(0 if failures.is_empty() else 1)
