extends SceneTree

const Game := preload("res://crypt.gd")
const L := preload("res://language.gd")
const Bindings := preload("res://bindings.gd")
var failures := PackedStringArray()

func _initialize(): run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func run():
	var game := Game.new()
	root.add_child(game)
	await process_frame
	root.size = Vector2i(960,540)
	root.content_scale_factor = 1.2
	game.set_physics_process(false)
	game.set_process(false)
	L.apply("pl")
	Bindings.active = Bindings.DEFAULTS.duplicate()
	Bindings.active.potion = KEY_P
	var p := {"p":Vector2(-12,-62),"hp":10,"max_hp":10,"potions":1,"quests":{},"trakt_step":31}
	game.panel.wearer = p
	game.panel.prefs.set_value("game","skull_volume",55)
	game.panel.in_session = true
	game.panel.hide()
	game.alive = true
	game.equip(Game.Weapon.SKULL)
	var events := game.skull_events
	game.equip(Game.Weapon.SWORD)
	game.equip(Game.Weapon.SKULL)
	check(game.skull_events == events,"A single observer survives repeated draws")
	events.set_process(false)
	events._process(0.1)
	check(not events.caption.visible,"Wait for the hand to rise")
	events._process(0.5)
	check("rodzinne strony" in events.last_line and game.skull.talking,"Cemetery greeting")
	check(events.voice.playing and events.caption.visible,"One initial whisper with subtitle")
	await process_frame
	check(not events.caption.get_rect().intersects(game.hud.location_card.get_rect()),"Stay below the location")
	check(events.caption.get_rect().end.y < game.hud.vitals.position.y,"First caption fits above vitals at 120%")
	p.hp = 2
	events._process(0.1)
	check("[P]" in events.last_line and game.skull.mood == "danger","Urgent warning with rebound key")
	game.panel.show()
	events._process(0.1)
	check(not events.caption.visible and not game.skull.talking and not events.voice.playing,"No interruption in menus")
	game.panel.hide()
	events._process(20)
	check(not events.caption.visible,"No repeated low health warning")
	game.skull.hide()
	var foe := Node3D.new()
	game.add_child(foe)
	game.enemy_nodes[0] = foe
	foe.position = Vector3(p.p.x,0,p.p.y+3)
	foe.set_meta("species","skeleton")
	p.hp = 0
	events._process(0.1)
	p.hp = 10
	p.p = Vector2.ZERO
	events._process(0.1)
	check(events.recent_death() and "Kościany" in events.after_death() and "[P]" in events.after_death(),"Death advice persists after respawn with skull stowed")
	game.skull.draw()
	events._process(1)
	check("Oddychasz" in events.last_line,"Relief after respawn")
	game.skull.hide()
	events._process(91)
	check(not events.recent_death() and not events.caption.visible,"Death info expires")
	events.reset()
	game.skull.draw()
	p.quests = {"Strazniczka":5,"CzerwonyRozkaz":5}
	events._process(1)
	check(events.last_line.is_empty(),"Old quests cannot unlock the royal voice")
	game.nearby_site = "Kupiec"
	p.trakt_step = 31
	events._process(1)
	check("kwit" in events.last_line and "jedenaście" not in events.last_line,"Receipt alone does not reveal the count")
	p.trakt_step = 33
	events._process(18)
	check("jedenaście" in events.last_line.to_lower(),"Store inspection reveals the missing sack")
	events.reset()
	game.nearby_site = ""
	p.trakt_step = 52
	p.quests = {"Kupiec":4,"Zielarka":1,"Strazniczka":3,"CzerwonyRozkaz":4}
	events._process(1)
	check(events.last_line.is_empty(),"No legacy quest reactions on the new campaign and no royal voice yet")
	p.trakt_step = 74
	events._process(1)
	check("wody" in events.last_line and game.skull.mood != "royal","No commands after the crown is broken")
	events.reset()
	p.trakt_step = 53
	events._process(1)
	check(game.skull.mood == "royal" and "Wysokość" in events.last_line,"Royal reaction after the confession")
	game.skull_chat = Game.SkullChat.new()
	game.add_child(game.skull_chat)
	game.skull_chat.show()
	game.skull.set_talking(true)
	events._process(0.5)
	check(not events.caption.visible and not events.voice.playing and game.skull.talking,"Chat takes over the jaw without a second voice")
	game.skull_chat.hide()
	game.skull.set_talking(false)
	events._process(19)
	check(not events.caption.visible,"No duplicate reaction")
	events.reset()
	game.skull.draw()
	check(events.last_line.is_empty() and not events.recent_death(),"Session memory cleared")
	game.enemy_nodes.clear()
	L.apply("en")
	game.enemy_nodes[0] = foe
	game.panel.prefs.set_value("game","skull_volume",0)
	p.p = Vector2(-12,-62)
	events._process(1)
	check("overbite" in events.last_line and not events.voice.playing,"English skeleton encounter respects mute")
	game.queue_free()
	await process_frame
	await create_timer(0.18).timeout
	for error in failures: printerr(error)
	if failures.is_empty(): print("OK · Kostek reaguje na zagrożenia, śmierć, okolicę i fabułę bez powtarzania szeptu")
	quit(0 if failures.is_empty() else 1)
