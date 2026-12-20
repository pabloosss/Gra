extends SceneTree

const Enemy := preload("res://trakt_enemy.gd")
const L := preload("res://language.gd")
const Plate := preload("res://health_plate.gd")
const View := preload("res://enemy_view.gd")
var failures := PackedStringArray()
var camera := Camera3D.new()
var view := View.new({},make_plate)

func _initialize(): run.call_deferred()

func make_plate(actor: Node3D, tint: Color):
	var plate := Plate.new()
	root.add_child(plate)
	plate.setup(actor,tint)
	actor.set_meta("plate",plate)

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func show_foe(foe: Enemy, tick: int) -> Node3D:
	view.sync_enemies([bytes_to_var(var_to_bytes(foe.snapshot(tick)))],camera,false,true)
	return view.enemy_nodes[0]

func run():
	L.apply("pl")
	root.add_child(camera)
	camera.position = Vector3(0,1.65,0)
	root.add_child(view)
	var foe := Enemy.new("skeleton",Vector2(0,-2.8))
	var actor := show_foe(foe,0)
	var plate: Plate = actor.get_meta("plate")
	var marker: MeshInstance3D = actor.get_node("Kierunek")
	var body: Node3D = actor.get_child(0)
	var rest := body.transform
	check(not marker.visible and plate.windup_ticks == 0,"Brak ostrzeżeń w spoczynku")
	foe.strike_at = 9
	foe.motion = "windup"
	foe.facing = 1.2
	show_foe(foe,4)
	view.update_facing(0.5)
	check(marker.visible and is_equal_approx(marker.global_rotation.y,foe.facing),"Kierunek ataku niezależny od obrotu modelu")
	check(plate.windup_ticks == 5 and plate.windup_total == 9,"Spóźniony pakiet pokazuje pozostały czas")
	var player := actor.get_node("Motion") as AnimationPlayer
	check(is_equal_approx(player.current_animation_position/player.current_animation_length,4.0/9.0),"Animacja uwzględnia brak pierwszych klatek")
	foe.hit(2,5)
	show_foe(foe,5)
	var reaction: Tween = actor.get_meta("recoil")
	reaction.custom_step(0.05)
	check(not body.transform.is_equal_approx(rest) and marker.visible and actor.motion == &"windup","Trafienie nie anuluje sygnalizowanego zamachu")
	check(plate.damage_trail > plate.gauge.ratio,"Ślad ubytku zdrowia")
	show_foe(foe,6)
	check(actor.get_meta("recoil") == reaction,"Brak powtórki odchylenia przy kolejnym pakiecie")
	foe.hit(1,6)
	show_foe(foe,6)
	check(actor.get_meta("recoil") != reaction,"Drugi cios w trakcie reakcji")
	foe.stagger_until = 14
	foe.strike_at = 0
	foe.interrupted_until = 11
	show_foe(foe,7)
	check(foe.snapshot(7).stagger_ticks == 7 and plate.staggered.visible and not plate.interrupted.visible,"Jedno oznaczenie zachwiania")
	check(not marker.visible and not plate.windup_ticks and actor.motion == &"hurt","Przełamanie usuwa zamach")
	foe.motion = "idle"
	show_foe(foe,14)
	actor.get_meta("recoil").custom_step(0.3)
	plate._process(0.4)
	check(not plate.staggered.visible and body.transform.is_equal_approx(rest) and plate.damage_trail <= plate.gauge.ratio,"Powrót do postawy i wygaśnięcie śladu")
	foe.stagger_until = 29
	foe.stagger_ready = 70
	foe.hit(foe.hp,15)
	show_foe(foe,15)
	check(not actor.has_meta("recoil") and not marker.visible and not plate.visible and not foe.stagger_ready,"Śmierć czyści sygnały i odporność")
	foe.respawn()
	show_foe(foe,16)
	check(foe.hit_serial == 0 and foe.stagger_until == 0 and not actor.has_meta("recoil"),"Odrodzony przeciwnik bez starych trafień")
	foe.cave_id = "GornikZyly"
	foe.expedition_tier = 3
	foe.respawn()
	foe.motion = "windup"
	foe.strike_at = Enemy.OVERSEER_WINDUP
	show_foe(foe,1)
	check(plate.area_attack.visible and plate.windup_total == 24 and not marker.visible and actor.get_node("Uderzenie").visible,"Nadzorca atakuje dookoła")
	L.apply("en")
	check(plate.area_attack.tr(plate.area_attack.text) == "Area attack" and plate.staggered.tr(plate.staggered.text) == "Staggered","Nazwy angielskie")
	for kind in ["orc","orc_mage","orc_archer","zombie","rat","warden"]:
		var other := Enemy.new(kind,Vector2(0,-1.7))
		other.motion = "windup"
		other.strike_at = Enemy.WINDUP[kind]
		actor = show_foe(other,1)
		plate = actor.get_meta("plate")
		plate._process(0.05)
		check(plate.windup_ticks == Enemy.WINDUP[kind]-1 and plate.visible,kind + " · ostrzeżenie z bliska")
		if Enemy.is_orc(kind): check(actor.get_node("Kierunek").visible,"Atak kierunkowy " + kind)
		if kind == "warden": check(plate.area_attack.visible,"Dzwonnik sygnalizuje cios obszarowy")
		other.strike_at = 0
		other.motion = "attack"
		show_foe(other,25)
		check(not plate.windup_ticks and not plate.area_attack.visible,"Koniec sygnału " + kind)
	var king := Enemy.new("warden",Vector2(0,-3))
	king.story_owner = 1
	king.story_step = 72
	king.channel_until = 40
	actor = show_foe(king,1)
	plate = actor.get_meta("plate")
	check(plate.royal_cue.visible and "crown" in plate.royal_cue.text, "Crown cue during resurrection")
	check(not actor.get_node("Uderzenie").visible and not plate.area_attack.visible, "Summoning does not telegraph an area hit")
	king.channel_until = 0
	king.stagger_until = 20
	L.apply("pl")
	show_foe(king,2)
	check(plate.royal_cue.text == "Wezwanie przerwane" and not plate.staggered.visible, "Potwierdzenie przerwania rozkazu")
	king.motion = "windup"
	king.strike_at = 43
	show_foe(king,23)
	check(not plate.royal_cue.visible and actor.get_node("Uderzenie").visible, "Zwykły zamach króla nadal pokazuje obszar ataku")
	var guard := Enemy.new("skeleton",Vector2(0,-3))
	guard.story_owner = 1
	guard.story_step = 71
	var snapshot := guard.snapshot()
	snapshot.guarding = true
	view.sync_enemies([snapshot],camera,false,true)
	plate = view.enemy_nodes[0].get_meta("plate")
	check(plate.royal_cue.visible and "od tyłu" in plate.royal_cue.text, "Wskazówka tylko podczas bloku")
	show_foe(guard,40)
	check(not plate.royal_cue.visible, "Opuszczenie tarczy usuwa wskazówkę")
	view.clear()
	view.queue_free()
	camera.queue_free()
	await process_frame
	await process_frame
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Zamachy, kierunek, reakcje na trafienia i przełamanie, PL/EN")
	quit(0 if failures.is_empty() else 1)
