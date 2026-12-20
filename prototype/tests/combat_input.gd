extends SceneTree

const Game := preload("res://crypt.gd")
const Style := preload("res://combat_style.gd")

class Match extends "res://crypt.gd":
	func save_gear(_id: int) -> Error: return OK
	func play_battle_sound(_cue: String, _where: Vector2): pass

var game := Match.new()
var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func _initialize(): run.call_deferred()

func mouse(button: MouseButton, down: bool):
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = down
	game._input(event)

func step(ticks: int):
	for i in ticks:
		game.tick += 1
		game.combat.advance(1,game.players[1])
		for j in 3: game._process(Game.STEP/3)

func run():
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	game.set_process(false)
	game.equip_starter("test","knight")
	game.add_player(1,{"name":"Iga","id":"test","class_id":"knight","model":19})
	game.enemies.clear()
	game.tick = 100
	var p: Dictionary = game.players[1]
	p.p = Vector2(0,-6)
	game.alive = true
	game.panel.wearer = p
	game.panel.in_session = true
	game.panel.hide()
	game.equip(Game.Weapon.SWORD)
	mouse(MOUSE_BUTTON_LEFT,true)
	mouse(MOUSE_BUTTON_LEFT,false)
	step(2)
	check(p.attack_serial == 0,"Trafienie nie wyprzedza animacji")
	step(3)
	check(p.attack_serial == 1 and p.stamina == 17,"Jeden lekki cios po puszczeniu LPM")
	step(15)
	mouse(MOUSE_BUTTON_LEFT,true)
	step(Style.charge_ticks("knight")+1)
	check(game.charge == 1 and p.attack_serial == 1,"Ładowanie bez samoczynnego ataku")
	mouse(MOUSE_BUTTON_LEFT,false)
	step(6)
	check(p.attack_serial == 2 and p.stamina == 12,"Pełny zamach")
	step(15)
	mouse(MOUSE_BUTTON_LEFT,true)
	game.equip(Game.Weapon.FIREBALL)
	mouse(MOUSE_BUTTON_LEFT,false)
	step(14)
	check(p.attack_serial == 2 and not game.drawing,"Zmiana broni nie wyzwala ataku")
	mouse(MOUSE_BUTTON_LEFT,true)
	mouse(MOUSE_BUTTON_LEFT,false)
	step(8)
	check(p.attack_serial == 3 and game.shots.size() == 1 and p.mana == 4,"Kula ognia z LPM")
	mouse(MOUSE_BUTTON_RIGHT,true)
	check(game.guard_down and game.combat.state(1).guard,"PPM rozpoczyna obronę")
	game.panel.show()
	check(not game.guard_down and not game.combat.state(1).guard,"Menu zwalnia obronę")
	game.panel.hide()
	step(20)
	mouse(MOUSE_BUTTON_LEFT,true)
	game._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	mouse(MOUSE_BUTTON_LEFT,false)
	step(20)
	check(p.attack_serial == 3 and game.combat.state(1).draw < 0,"Utrata fokusu przerywa ładowanie")
	game._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	game.leave_world(1)
	game.queue_free()
	await process_frame
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · LPM, PPM, klatka trafienia, anulowanie, menu i utrata fokusu")
	quit(0 if failures.is_empty() else 1)
