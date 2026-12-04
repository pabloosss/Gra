extends Node3D

const Economy := preload("res://economy.gd")
const Bag := preload("res://backpack.gd")
const PORT := 9080
const STEP := 0.05
const SAVE := "user://crypt_lives.cfg"
const EYE_HEIGHT := 1.65
const BODY_CENTER := 0.91
var start_marker: Marker3D
var training_marker: Marker3D
var training_index: int
var entering_character := ""
var walkers := {}
var players := {}
var inputs := {}
var tokens := {}
var lives := ConfigFile.new()
const Enemy := preload("res://trakt_enemy.gd")
const EnemySpawn := preload("res://enemy_spawn.gd")
var enemies: Array[Enemy] = []
var enemy_nodes := {}
var rat_frames: SpriteFrames
var spawn_lock := 0
var skeleton_frames: SpriteFrames
var zombie_frames: SpriteFrames
const STATIONS := [Vector2(-2,6), Vector2(2,6), Vector2(5,5)]
const COIN_VALUES := [1,5,10]
var tick := 0
var elapsed := 0.0
var yaw := 0.0
var pitch := 0.0
var swing := 0.0
var camera := Camera3D.new()
var sword := preload("res://held_sword.gd").new()
var strike_pending := false
var impact_pause := 0.0
enum Weapon { SWORD, FIREBALL }
var equipped := Weapon.SWORD
var held_fire := Node3D.new()
var held_flame := Sprite3D.new()
var slot_label := Label.new()
var weapon_icon := TextureRect.new()
var whoosh := AudioStreamPlayer.new()
var impact := AudioStreamPlayer.new()
const NOTICE_RADIUS := 5.0
const CHASE_RADIUS := NOTICE_RADIUS * 2.0
const SKELETON_HEIGHT := 0.896 * 1.5
var vitals := preload("res://vitals.gd").new()
var shown_stamina := 20.0
var figures := {}
var shots := {}
var shot_number := 0

var drops := {}
var drop_nodes := {}
var drop_serial := 0
const PICKUP_RADIUS := 1.0
var shot_nodes := {}
var destinations := {}
var last_hits := 0
var flash := 0.0
var aim := Label.new()
var fps := Label.new()
var fps_timer := 0.0
var panel := preload("res://crypt_menu.gd").new()
var sensitivity := 0.003
var address := LineEdit.new()
var sessions := {}
const People := preload("res://people.gd")
var account := LineEdit.new()
var status := Label.new()
var hud := Label.new()
var alive := false
var personal_token := ""
var server_only := false
var local_server := false
var idle_time := 0.0
var connect_deadline := 0
var local_attempts := 0
var endpoint := ""

func _ready():
	server_only = "--server" in OS.get_cmdline_user_args()
	multiplayer.peer_disconnected.connect(remove_player)
	load_world()
	if server_only:
		local_server = "--local" in OS.get_cmdline_user_args()
		Engine.max_fps = 60
		host()
		return
	build_room()
	camera.position = start_marker.global_position + Vector3.UP * EYE_HEIGHT
	add_child(camera)
	camera.add_child(sword)
	add_child(weapon_icon)
	weapon_icon.texture = preload("res://art/sword_icon.png")
	weapon_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	weapon_icon.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	weapon_icon.offset_left = 20
	weapon_icon.offset_top = -76
	weapon_icon.offset_right = 76
	weapon_icon.offset_bottom = -20
	weapon_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	weapon_icon.hide()
	add_child(whoosh)
	add_child(impact)
	whoosh.stream = preload("res://art/swing.wav")
	impact.stream = preload("res://art/impact.wav")
	sword.hide()
	camera.add_child(held_fire)
	held_fire.position = Vector3(0.23,-0.23,-0.51)
	held_fire.add_child(held_flame)
	held_flame.texture = preload("res://art/fire_hand.png")
	held_flame.hframes = 4
	held_flame.pixel_size = 0.0032
	held_flame.position.y = 0.14
	held_flame.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	for i in range(4):
		var finger := box(Vector3(0.021,0.04,0.08),Vector3.ZERO,Color("#715540"))
		finger.reparent(held_fire,false)
		finger.position = Vector3(-0.04+i*0.025,0.015,-0.04)
		finger.rotation.x = 0.35
	var palm := box(Vector3(0.12,0.055,0.13),Vector3.ZERO,Color("#614737"))
	palm.reparent(held_fire,false)
	var sleeve := box(Vector3(0.10,0.085,0.19),Vector3.ZERO,Color("#343940"))
	sleeve.reparent(held_fire,false)
	sleeve.position = Vector3(0.036,-0.04,0.12)
	sleeve.rotation_degrees = Vector3(17,21,0)
	held_fire.hide()
	add_child(slot_label)
	slot_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	slot_label.offset_left = 22
	slot_label.offset_top = -27
	slot_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot_label.hide()
	add_child(aim)
	aim.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	aim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aim.text = "+"
	aim.hide()
	add_child(fps)
	fps.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	fps.offset_left = -90
	fps.offset_top = 12
	personal_token = read_token()
	add_child(hud)
	hud.add_theme_constant_override("outline_size",4)
	hud.add_theme_font_size_override("font_size",14)
	hud.position = Vector2(16,103)
	add_child(vitals)
	add_child(panel)
	account.text = personal_token
	panel.setup(account, address, status, join_game)
	panel.create_requested.connect(func(n: String, c: int): create_character.rpc_id(1,n,c))
	panel.enter_requested.connect(request_entry)
	panel.preferences_changed.connect(apply_settings)
	panel.item_requested.connect(func(item: String): use_item.rpc_id(1,item))
	panel.resume_requested.connect(resume_game)
	panel.switch_requested.connect(func(): choose_another.rpc_id(1))
	panel.logout_requested.connect(func(): reset_menu("Wylogowano."))
	apply_settings()
	multiplayer.connected_to_server.connect(func(): login.rpc_id(1,account.text.strip_edges()))
	multiplayer.connection_failed.connect(on_connection_failed)
	multiplayer.server_disconnected.connect(func(): reset_menu("Serwer rozłączony."))

func apply_settings():
	var prefs := panel.prefs
	camera.fov = prefs.get_value("game","fov",75)
	sensitivity = 0.003 * float(prefs.get_value("game","sensitivity",100)) / 100.0
	var volume := float(prefs.get_value("game","volume",100)) / 100.0
	AudioServer.set_bus_mute(0, volume <= 0.0)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume,0.0001)))
	fps.visible = prefs.get_value("game","fps",true)
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if prefs.get_value("game","fullscreen",false) else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)

func resume_game():
	panel.inventory_open = false
	panel.hide()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if alive else Input.MOUSE_MODE_VISIBLE

func read_token() -> String:
	var path := "user://player.key"
	if FileAccess.file_exists(path): return FileAccess.get_file_as_string(path)
	var key := Crypto.new().generate_random_bytes(24).hex_encode()
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(key)
	return key

func reset_menu(message:String):
	vitals.hide()
	connect_deadline = 0
	if multiplayer.has_multiplayer_peer():
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null
	clear_world_view()
	panel.signed_in = false
	panel.roster.clear()
	panel.in_session = false
	panel.home()
	panel.show()
	status.text = message
	hud.text = ""

func clear_world_view():
	entering_character = ""
	vitals.hide()
	panel.in_session = false
	alive = false
	equip(Weapon.SWORD)
	weapon_icon.hide()
	sword.hide()
	for foe in enemy_nodes.values(): foe.queue_free()
	enemy_nodes.clear()
	aim.hide()
	last_hits = 0
	for body in figures.values():
		destinations.erase(body)
		body.queue_free()
	figures.clear()
	for projectile in shot_nodes.values():
		projectile.queue_free()
	shot_nodes.clear()
	for coin in drop_nodes.values(): coin.queue_free()
	drop_nodes.clear()
	destinations.clear()
	swing = 0
	strike_pending = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func host():
	var peer := WebSocketMultiplayerPeer.new()
	if peer.create_server(PORT, "127.0.0.1" if local_server else "*") != OK:
		if server_only: get_tree().quit(1)
		else: status.text = "Port 9080 jest zajęty."
		return
	multiplayer.multiplayer_peer = peer
	lives.load(SAVE)
	print("Krypta nasłuchuje na porcie ",PORT)


func join_game():
	if connect_deadline > 0: return
	var key := account.text.strip_edges()
	if key.length() != 48 or not key.is_valid_hex_number(false):
		status.text = "Klucz konta musi mieć 48 znaków szesnastkowych."
		return
	panel.save_value("address", address.text.strip_edges())
	endpoint = address.text.strip_edges()
	local_attempts = 0
	connect_deadline = Time.get_ticks_msec() + 12000
	connect_peer()

func connect_peer():
	var peer := WebSocketMultiplayerPeer.new()
	if peer.create_client("ws://127.0.0.1:9080" if local_attempts > 0 else endpoint) != OK:
		reset_menu("Sprawdź adres ws:// lub wss://")
		return
	multiplayer.multiplayer_peer = peer
	panel.show_loading("Uruchamianie lokalnego serwera…" if local_attempts > 0 else "Łączenie z serwerem…")

func on_connection_failed():
	if connect_deadline == 0: return
	if endpoint.trim_suffix("/") not in ["ws://localhost:9080", "ws://127.0.0.1:9080"]:
		reset_menu("Brak połączenia z %s. Sprawdź adres i dostępność serwera." % endpoint)
		return
	if local_attempts == 0:
		var args := PackedStringArray(["--headless"])
		if OS.has_feature("editor"):
			args.append_array(["--path", ProjectSettings.globalize_path("res://")])
		args.append_array(["--", "--server", "--local"])
		if OS.create_instance(args) < 0:
			reset_menu("Nie udało się uruchomić lokalnego serwera.")
			return
	local_attempts += 1
	multiplayer.multiplayer_peer = null
	await get_tree().create_timer(0.35).timeout
	if connect_deadline > 0: connect_peer()



@rpc("any_peer","reliable")
func login(key:String):
	if not server_only: return
	var id := multiplayer.get_remote_sender_id()
	if sessions.has(id): return
	if key.length() != 48 or not key.is_valid_hex_number(false):
		login_failed.rpc_id(id,"Nieprawidłowy klucz konta.")
		return
	var owner_key := "account_" + key.sha256_text()
	if owner_key in sessions.values():
		login_failed.rpc_id(id,"Konto jest już zalogowane.")
		return
	if lives.has_section(key) and not lives.has_section(owner_key):
		var legacy_id := Crypto.new().generate_random_bytes(16).hex_encode()
		lives.set_value(legacy_id,"hp",lives.get_value(key,"hp",5))
		lives.set_value(owner_key,"roster",[{"id":legacy_id,"name":"Wędrowiec","cloak":0}])
		if lives.save(SAVE) != OK:
			lives.erase_section(legacy_id)
			lives.erase_section(owner_key)
			login_failed.rpc_id(id,"Błąd zapisu na serwerze.")
			return
	sessions[id] = owner_key
	send_roster(id)

func request_entry(character_id: String):
	if not panel.signed_in or panel.in_session or connect_deadline > 0: return
	connect_deadline = Time.get_ticks_msec() + 8000
	entering_character = character_id
	panel.show_loading("Wchodzenie na Trakt…")
	if rpc_id(1,"enter_world",character_id) != OK:
		reset_menu("Utracono połączenie. Zaloguj się ponownie.")

func send_roster(id:int, preferred := ""):
	var list: Array = lives.get_value(sessions[id],"roster",[]).duplicate(true)
	for entry in list:
		entry.gold = lives.get_value(entry.id,"gold",0)
		entry.hp = lives.get_value(entry.id,"hp",5)
		entry.max_hp = lives.get_value(entry.id,"max_hp",5)
	receive_roster.rpc_id(id,list,preferred)

@rpc("authority","reliable")
func login_failed(message:String):
	reset_menu(message)

@rpc("authority","reliable")
func receive_roster(list:Array, preferred := ""):
	entering_character = ""
	if panel.in_session: clear_world_view()
	connect_deadline = 0
	panel.roster = list
	panel.selected_id = preferred if not preferred.is_empty() else str(panel.prefs.get_value("game","last_character",""))
	panel.signed_in = true
	panel.home()
	panel.show()
	status.text = ""
	hud.text = ""

@rpc("authority","reliable")
func show_error(message:String):
	if panel.signed_in and not panel.in_session:
		connect_deadline = 0
		if not entering_character.is_empty(): panel.home()
		entering_character = ""
		panel.show()
		hud.text = ""
	status.text = message

@rpc("any_peer","reliable")
func create_character(character_name:String, model:int):
	var id := multiplayer.get_remote_sender_id()
	if not server_only or not sessions.has(id) or players.has(id): return
	var list: Array = lives.get_value(sessions[id],"roster",[])
	var clean := character_name.strip_edges()
	if list.size() >= 4 or clean.length() < 2 or clean.length() > 20 or model < 0 or model >= People.COUNT or not clean.is_valid_filename():
		show_error.rpc_id(id,"Sprawdź imię i liczbę wolnych miejsc.")
		return
	for entry in list:
		if clean.nocasecmp_to(entry.name) == 0:
			show_error.rpc_id(id,"Masz już postać o tym imieniu.")
			return
	var updated := list.duplicate()
	updated.append({"id":Crypto.new().generate_random_bytes(16).hex_encode(),"name":clean,"model":model})
	lives.set_value(sessions[id],"roster",updated)
	if lives.save(SAVE) != OK:
		lives.set_value(sessions[id],"roster",list)
		show_error.rpc_id(id,"Błąd zapisu postaci na serwerze.")
		return
	send_roster(id,updated.back().id)

@rpc("any_peer","reliable")
func enter_world(character_id:String):
	var id := multiplayer.get_remote_sender_id()
	if not server_only or not sessions.has(id) or players.has(id): return
	for entry in lives.get_value(sessions[id],"roster",[]):
		if entry.id == character_id:
			add_player(id,entry)
			draw_state.rpc_id(id,players,enemy_snapshot(),shots,drops)
			return
	show_error.rpc_id(id,"Wybierz postać ze swojej listy.")

func player_spawn(id: int) -> Vector3:
	var origin := start_marker.global_position
	for offset in [Vector2.ZERO,Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN,Vector2.UP,Vector2(-1,1),Vector2(1,1),Vector2(-1,-1),Vector2(1,-1)]:
		var candidate := Vector2(origin.x,origin.z) + Vector2(offset) * 1.4
		var occupied := false
		for other in players:
			if other != id and players[other].hp > 0 and candidate.distance_squared_to(players[other].p) < 1.0:
				occupied = true
				break
		if not occupied: return Vector3(candidate.x,origin.y,candidate.y)
	return origin

func add_player(id:int,entry:Dictionary):
	var walker := CharacterBody3D.new()
	walker.collision_layer = 0
	var collider := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.35
	shape.height = 1.8
	collider.shape = shape
	walker.add_child(collider)
	walker.position = player_spawn(id) + Vector3.UP * BODY_CENTER
	add_child(walker)
	walkers[id] = walker
	tokens[id] = entry.id
	var hp := int(lives.get_value(entry.id,"hp",5))
	players[id] = {"character_id":entry.id,"p":Vector2(walker.position.x,walker.position.z),"hp":hp,"charm":lives.get_value(entry.id,"charm",""),"potions":lives.get_value(entry.id,"potions",0),"kills":lives.get_value(entry.id,"kills",0),"name":entry.name,"model":People.index(entry),"next":0,"cast":0,"hits":0}
	var p: Dictionary = players[id]
	for key in ["gold","strength","spell_power","max_hp","max_mana"]:
		var defaults := {"gold":0,"spell_power":2,"strength":2,"max_hp":5,"max_mana":6}
		p[key] = lives.get_value(entry.id,key,defaults[key])
	p.stamina = 20.0
	p.sprint = false
	p.rest_until = 0
	p.mana = lives.get_value(entry.id,"mana",p.max_mana)
	p.chest_claimed = lives.get_value(entry.id,"chest_claimed",[])
	p.ring = lives.get_value(entry.id,"ring","")
	p.head = lives.get_value(entry.id,"head","")
	p.legs = lives.get_value(entry.id,"legs","")
	p.owned = lives.get_value(entry.id,"owned",[p.charm] if p.charm in ["power","magic"] else [])
	Bag.restore(p,lives.get_value(entry.id,"bag",{}))
	inputs[id] = Vector2.ZERO

@rpc("any_peer","reliable")
func use_item(item: String):
	if server_only: apply_item(multiplayer.get_remote_sender_id(),item)

func apply_item(id: int, item: String):
	if not players.has(id) or players[id].hp <= 0: return
	var p: Dictionary = players[id]
	if item.begins_with("move/"):
		var fields := item.split("/",true)
		if fields.size()==5 and Bag.transfer(p,fields[1],fields[2],fields[3],fields[4]):
			save_gear(id)
		return
	var chest := item.begins_with("take/")
	if chest or item.begins_with("buy/"):
		var product := item.substr(item.find("/") + 1)
		if product in Economy.STORE_ITEMS:
			var station := Economy.CHEST if chest else Economy.SHOP
			if station.distance_to(p.p) > Economy.REACH or Economy.item_status(p,product,chest) != "": return
			if product != "potion" or p.potions == 0:
				p.bag[Bag.first_free(p.bag)] = product
		elif chest or not Economy.available(p,product): return
		if chest: p.chest_claimed = p.chest_claimed + [product]
		else: p.gold -= Economy.PRICES[product]
		match product:
			"strength": p.strength += 1
			"spell_power": p.spell_power += 1
			"max_hp":
				p.max_hp += 2
				p.hp += 2
			"max_mana":
				p.max_mana += 2
				p.mana += 2
			"potion": p.potions += 1
			_: p.owned = p.owned + [product]
		save_gear(id)
		return
	if item != "potion" or p.potions <= 0 or p.hp >= p.max_hp: return
	p.potions -= 1
	p.hp = mini(p.hp + 2, p.max_hp)
	if p.potions == 0: p.bag.erase(p.bag.find_key("potion"))
	save_gear(id)

func save_gear(id: int):
	for key in ["chest_claimed","charm","potions","hp","kills","gold","strength","spell_power","max_hp","max_mana","mana","owned","head","legs","ring","bag"]:
		lives.set_value(tokens[id],key,players[id][key])
	lives.save(SAVE)

@rpc("any_peer","reliable")
func choose_another():
	var id := multiplayer.get_remote_sender_id()
	if not server_only or not players.has(id): return
	var previous: String = tokens[id]
	leave_world(id)
	send_roster(id,previous)

func remove_player(id:int):
	sessions.erase(id)
	leave_world(id)

func leave_world(id:int):
	if players.has(id): save_gear(id)
	for enemy in enemies:
		if enemy.target == id: enemy.target = 0
	for key in shots.keys():
		if shots[key].owner == id: shots.erase(key)
	if walkers.has(id):
		walkers[id].queue_free()
		walkers.erase(id)
	players.erase(id)
	tokens.erase(id)
	inputs.erase(id)

@rpc("any_peer","unreliable_ordered")
func move(direction:Vector2, sprint:bool = false):
	var id := multiplayer.get_remote_sender_id()
	if multiplayer.is_server() and inputs.has(id) and direction.is_finite():
		inputs[id] = direction.limit_length()
		players[id].sprint = sprint

@rpc("any_peer","reliable")
func strike(angle:float):
	if multiplayer.is_server(): attack(multiplayer.get_remote_sender_id(),angle)

func attack(id:int,angle:float):
	if not players.has(id) or players[id].hp<=0 or tick<players[id].next or players[id].stamina < 3: return
	players[id].stamina -= 3
	players[id].rest_until = tick + 20
	players[id].next = tick+9
	var closest := 4.0
	var victim: Enemy
	var origin: Vector2 = players[id].p
	for enemy in enemies:
		var offset := enemy.pos - origin
		var distance := offset.length()
		if enemy.hp == 0 or distance > closest: continue
		if distance >= 0.7 and Vector2(-sin(angle),-cos(angle)).dot(offset.normalized()) <= 0.25: continue
		if not clear_path(origin,enemy.pos): continue
		victim = enemy
		closest = distance
	if victim: deal_damage(id,victim,Economy.sword_damage(players[id]))

func clear_path(start: Vector2, end: Vector2) -> bool:
	if start.is_equal_approx(end): return true
	var query := PhysicsRayQueryParameters3D.create(Vector3(start.x,0.6,start.y),Vector3(end.x,0.6,end.y))
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func deal_damage(id: int, enemy: Enemy, damage: int):
	if enemy.hp <= 0: return
	var dealt := enemy.hit(damage,tick)
	if players.has(id):
		players[id].hits += 1
		if enemy.hp > 0 and enemy.pos.distance_to(players[id].p) <= CHASE_RADIUS:
			enemy.target = id
	if enemy.hp == 0:
		drop_serial += 1
		drops[drop_serial] = {"p":enemy.pos,"ready":tick+14,"value":COIN_VALUES.pick_random()}
		if players.has(id):
			players[id].kills += 1
			save_gear(id)
	var point := Vector3(enemy.pos.x,0.85 if enemy.kind == "rat" else 2.95,enemy.pos.y)
	for viewer in players:
		if viewer == 1: show_damage(point, dealt)
		elif multiplayer.multiplayer_peer.get_peer(viewer).get_ready_state() == WebSocketPeer.STATE_OPEN:
			show_damage.rpc_id(viewer, point, dealt)

@rpc("authority","reliable")
func show_damage(point: Vector3, amount: int):
	var number := Label3D.new()
	number.text = str(amount)
	number.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	number.font_size = 48
	number.pixel_size = 0.008
	number.modulate = Color("#ffd48b")
	number.outline_size = 8
	number.position = point
	add_child(number)
	var flight := number.create_tween().set_parallel(true)
	flight.tween_property(number,"position",point + Vector3(randf_range(-0.3,0.3),0.95,0),0.8)
	flight.tween_property(number,"modulate:a",0.0,0.35).set_delay(0.45)
	flight.chain().tween_callback(number.queue_free)

func collect_drops():
	for key in drops.keys():
		var drop: Dictionary = drops[key]
		if tick < drop.ready: continue
		var nearest := PICKUP_RADIUS
		var winner := 0
		for id in players:
			var distance: float = players[id].p.distance_to(drop.p)
			if players[id].hp > 0 and distance <= nearest:
				winner = id
				nearest = distance
		if winner:
			players[winner].gold += drop.value
			save_gear(winner)
			drops.erase(key)

func sync_drops(visible_drops: Dictionary):
	for key in drop_nodes.keys():
		if not visible_drops.has(key):
			drop_nodes[key].queue_free()
			drop_nodes.erase(key)
	for key in visible_drops:
		if drop_nodes.has(key): continue
		var point: Vector2 = visible_drops[key].p
		var coin := Sprite3D.new()
		coin.texture = preload("res://art/arena/coin.png")
		coin.hframes = 6
		coin.pixel_size = 0.009
		coin.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		match int(visible_drops[key].value):
			1: coin.texture = preload("res://art/arena/bronze.png")
			5: coin.texture = preload("res://art/arena/silver.png")
		coin.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		add_child(coin)
		drop_nodes[key] = coin
		coin.position = Vector3(point.x,0.65,point.y)
		var arc := coin.create_tween()
		arc.tween_property(coin,"position:y",1.3,0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		arc.tween_property(coin,"position:y",0.21,0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		coin.create_tween().set_loops().tween_method(func(frame: float): coin.frame = mini(5,int(frame)),0.0,6.0,0.72)

@rpc("any_peer","reliable")
func cast(direction:Vector3):
	if multiplayer.is_server(): launch(multiplayer.get_remote_sender_id(),direction)

func launch(id:int, direction:Vector3):
	if not players.has(id) or players[id].hp <= 0 or tick < players[id].cast: return
	if not direction.is_finite() or direction.length_squared() < 0.5: return
	if players[id].mana < Economy.CAST_COST: return
	players[id].mana -= Economy.CAST_COST
	players[id].cast = tick + 12
	shot_number += 1
	var origin:Vector2 = players[id].p
	shots[shot_number] = {"owner":id,"damage":Economy.spell_damage(players[id]),"p":Vector3(origin.x,1.55,origin.y),"v":direction.normalized()*13.0}

func advance_shots():
	for key in shots.keys():
		var shot:Dictionary = shots[key]
		var start:Vector3 = shot.p
		var end:Vector3 = start + shot.v * STEP
		var wall := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(start,end))
		if not wall.is_empty(): end = wall.position
		var victim: Enemy
		var closest := INF
		for enemy in enemies:
			if enemy.hp <= 0: continue
			var center := Vector3(enemy.pos.x,0.42 if enemy.kind == "rat" else 1.25,enemy.pos.y)
			var nearest := Geometry3D.get_closest_point_to_segment(center,start,end)
			var distance := start.distance_squared_to(nearest)
			if nearest.distance_squared_to(center) <= 0.85*0.85 and distance < closest:
				if not clear_path(Vector2(nearest.x,nearest.z),enemy.pos): continue
				victim = enemy
				closest = distance
		if victim:
			deal_damage(shot.owner,victim,shot.damage)
			shots.erase(key)
		elif not wall.is_empty() or absf(end.x)>54 or end.z < -126 or end.z > 32 or end.y<0 or end.y>4:
			shots.erase(key)
		else:
			shot.p = end

func equip(slot: Weapon):
	if equipped != slot:
		swing = 0
		impact_pause = 0
		strike_pending = false
	equipped = slot
	sword.visible = alive and slot == Weapon.SWORD
	held_fire.visible = alive and slot == Weapon.FIREBALL
	weapon_icon.texture = preload("res://art/sword_icon.png") if slot == Weapon.SWORD else preload("res://art/fire_icon.png")
	weapon_icon.visible = alive
	slot_label.visible = alive
	slot_label.text = "1 • Miecz" if slot == Weapon.SWORD else "2 • Kula ognia"

@rpc("any_peer","reliable")
func press_station():
	if not server_only: return
	activate_station(multiplayer.get_remote_sender_id())

func activate_station(id: int):
	if not players.has(id) or players[id].hp <= 0 or tick < spawn_lock: return
	for i in STATIONS.size():
		if STATIONS[i].distance_to(players[id].p) > 1.6: continue
		var origin := training_marker.global_position
		var training := Enemy.new(["skeleton","zombie","rat"][i],Vector2(origin.x,origin.z))
		if enemies.size() == training_index: enemies.append(training)
		else: enemies[training_index] = training
		spawn_lock = tick + 20
		return

func _input(event):
	if server_only: return
	if event is InputEventKey and event.keycode in [KEY_I,KEY_C] and event.pressed and not event.echo and alive:
		var want_stats: bool = event.keycode == KEY_C
		if panel.inventory_open and not panel.shop_open and panel.stats_open == want_stats: resume_game()
		elif panel.inventory_open or not panel.visible:
			panel.inventory(false,want_stats)
			panel.show()
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.keycode == KEY_ESCAPE and event.pressed and not event.echo:
		if panel.visible and (panel.settings_open or panel.creating):
			panel.home()
		elif panel.in_session:
			if panel.visible: resume_game()
			else:
				panel.home()
				panel.show()
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_viewport().set_input_as_handled()
		return
	if panel.visible or not alive: return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_E:
			var location := Vector2(camera.position.x,camera.position.z)
			var at_chest := Economy.CHEST.distance_to(location) <= Economy.REACH
			if at_chest or Economy.SHOP.distance_to(location) <= Economy.REACH:
				panel.inventory(true,false,at_chest)
				panel.show()
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
				return
			if multiplayer.is_server(): activate_station(1)
			else: press_station.rpc_id(1)
		if event.keycode == KEY_1: equip(Weapon.SWORD)
		if event.keycode == KEY_2: equip(Weapon.FIREBALL)
	if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		yaw-=event.relative.x*sensitivity
		pitch=clampf(pitch-event.relative.y*sensitivity,-1.2,1.2)
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		if equipped == Weapon.FIREBALL:
			var direction := -Basis.from_euler(Vector3(pitch,yaw,0)).z
			if multiplayer.is_server(): launch(1,direction)
			else: cast.rpc_id(1,direction)
			return
		if swing > 0 or shown_stamina < 3: return
		swing=1
		strike_pending=true

func _physics_process(dt):
	if not multiplayer.has_multiplayer_peer() or multiplayer.multiplayer_peer.get_connection_status()!=MultiplayerPeer.CONNECTION_CONNECTED: return
	elapsed+=dt
	if elapsed<STEP: return
	elapsed-=STEP
	if alive:
		var direction := Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W))).limit_length().rotated(-yaw)
		if panel.visible: direction = Vector2.ZERO
		var sprint := Input.is_key_pressed(KEY_SHIFT) and not panel.visible
		if multiplayer.is_server():
			inputs[1]=direction
			players[1].sprint=sprint
		else: move.rpc_id(1,direction,sprint)
	if not multiplayer.is_server(): return
	tick+=1
	for id in players:
		var p:Dictionary=players[id]
		if p.hp<=0: continue
		if tick % 60 == 0: p.mana = mini(p.max_mana,p.mana + 1 + int(p.ring == "well_ring"))
		var running: bool = p.sprint and inputs[id] != Vector2.ZERO and p.stamina >= 0.25
		if running:
			p.stamina -= 0.20 if p.legs == "pants" else 0.25
			p.rest_until = tick + 20
		elif tick >= p.rest_until and (not p.sprint or inputs[id] == Vector2.ZERO):
			p.stamina = minf(20.0, p.stamina + 0.15)
		var speed := 4.0
		if running: speed = 6.9 if p.legs == "runner_legs" else 6.0
		var walker: CharacterBody3D = walkers[id]
		walker.position = Vector3(p.p.x,start_marker.global_position.y + BODY_CENTER,p.p.y)
		var step: Vector2 = inputs[id]*STEP*speed
		walker.move_and_collide(Vector3(step.x,0,0))
		walker.move_and_collide(Vector3(0,0,step.y))
		p.p = Vector2(walker.position.x,walker.position.z)
	for enemy in enemies: advance_enemy(enemy)
	advance_shots()
	collect_drops()
	var encounter_state := enemy_snapshot()
	for id in players:
		if id == 1: draw_state(players,encounter_state,shots,drops)
		elif multiplayer.multiplayer_peer.get_peer(id).get_ready_state() == WebSocketPeer.STATE_OPEN:
			draw_state.rpc_id(id,players,encounter_state,shots,drops)

func enemy_snapshot() -> Array:
	var result := []
	for enemy in enemies: result.append(enemy.snapshot())
	return result

func advance_enemy(enemy: Enemy):
	if enemy.hp == 0:
		if tick >= enemy.respawn_at: enemy.respawn()
		return
	var target := enemy.target
	if not players.has(target) or players[target].hp <= 0 or enemy.pos.distance_to(players[target].p) > CHASE_RADIUS:
		target = 0
	var nearest := NOTICE_RADIUS
	if target == 0:
		for id in players:
			var distance := enemy.pos.distance_to(players[id].p)
			if players[id].hp > 0 and distance <= nearest and clear_path(enemy.pos,players[id].p):
				target = id
				nearest = distance
	enemy.target = target
	var goal: Vector2 = players[target].p if target else enemy.home
	var distance := enemy.pos.distance_to(goal)
	enemy.motion = "idle"
	if distance > (1.0 if target else 0.01):
		var running := target != 0 and distance > 2.5
		var step := STEP * float(Enemy.SPEED[enemy.kind]) * (1.8 if running else 1.15)
		var dest := enemy.pos.move_toward(goal,step)
		if clear_path(enemy.pos,dest):
			enemy.pos = dest
			enemy.motion = "run" if running else "walk"
	elif target and tick >= enemy.next_attack and clear_path(enemy.pos,goal):
		enemy.attack_until = tick + 12
		enemy.next_attack = tick + (36 if enemy.kind == "zombie" else 25)
		var damage := 3 if enemy.kind == "zombie" else 1
		if players[target].head == "helm": damage = maxi(1,damage-1)
		players[target].hp = maxi(0,players[target].hp-damage)
		save_gear(target)
	if tick < enemy.attack_until: enemy.motion = "attack"
	if tick < enemy.hurt_until: enemy.motion = "hurt"

@rpc("authority","unreliable_ordered")
func draw_state(state:Dictionary,encounters:Array,projectiles:Dictionary,visible_drops:Dictionary):
	var me:int=multiplayer.get_unique_id()
	if not state.has(me): return
	var p: Dictionary = state[me]
	var entering := not panel.in_session
	if entering and not p.has("character_id"):
		reset_menu("Zaktualizuj i uruchom ponownie serwer Traktu.")
		return
	if entering and (entering_character.is_empty() or p.character_id != entering_character): return
	var eye := Vector3(p.p.x,start_marker.global_position.y + EYE_HEIGHT,p.p.y)
	if entering or (not alive and p.hp > 0):
		camera.position = eye
		camera.reset_physics_interpolation()
		yaw = 0.0
		pitch = 0.0
		camera.rotation = Vector3.ZERO
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if p.hp > 0 else Input.MOUSE_MODE_VISIBLE
	destinations[camera] = eye
	sync_drops(visible_drops)
	sync_enemies(encounters)
	if entering:
		connect_deadline = 0
		entering_character = ""
		panel.in_session = true
		panel.prefs.set_value("game","last_character",p.character_id)
		panel.prefs.save(panel.PATH)
		status.text = ""
		panel.hide()
		panel.home()
	if int(p.hits) > last_hits:
		flash = 0.23
		if swing > 0: impact_pause = 0.035
		impact.play()
	last_hits = p.hits
	alive=p.hp>0
	vitals.refresh(p)
	shown_stamina = p.stamina
	panel.update_inventory(p)
	equip(equipped)
	for key in projectiles:
		if not shot_nodes.has(key):
			var orb := Sprite3D.new()
			orb.texture = preload("res://art/fire_projectile.png")
			orb.hframes = 2
			orb.vframes = 2
			orb.pixel_size = 0.0075
			orb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			orb.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			add_child(orb)
			orb.position = projectiles[key].p
			shot_nodes[key] = orb
		destinations[shot_nodes[key]] = projectiles[key].p
	for key in shot_nodes.keys():
		if not projectiles.has(key):
			destinations.erase(shot_nodes[key])
			shot_nodes[key].queue_free()
			shot_nodes.erase(key)
	aim.visible = alive
	var names:=PackedStringArray()
	for id in state:
		names.append(str(state[id].name))
		if id==me: continue
		if not figures.has(id):
			if not People.ready_to_show(state[id].model): continue
			var body := People.spawn(state[id].model)
			body.position = Vector3(state[id].p.x,start_marker.global_position.y,state[id].p.y)
			add_child(body)
			figures[id]=body
			make_plate(body,Color("#69ab8c"))
			body.get_meta("plate").position.y += 0.8
		destinations[figures[id]]=Vector3(state[id].p.x,start_marker.global_position.y,state[id].p.y)
		figures[id].visible=state[id].hp>0
		figures[id].get_meta("plate").update_health(state[id].hp,state[id].max_hp)
	for id in figures.keys():
		if not state.has(id): destinations.erase(figures[id]); figures[id].queue_free(); figures.erase(id)
	hud.text="Złoto %d   •   Online: %s\nI  Plecak     C  Statystyki     Esc  Menu" % [p.gold,", ".join(names)]
	if not alive:
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
		hud.text+="\nPostać poległa. N — rozpocznij nowe życie."
		if not panel.visible and Input.is_key_pressed(KEY_N):
			if me==1: new_life(1)
			else: rebirth.rpc_id(1)

@rpc("any_peer","reliable")
func rebirth():
	if multiplayer.is_server(): new_life(multiplayer.get_remote_sender_id())

func new_life(id:int):
	if players.has(id) and players[id].hp==0:
		players[id].hp=players[id].max_hp
		players[id].mana=players[id].max_mana
		players[id].stamina=20.0
		var origin := player_spawn(id)
		players[id].p = Vector2(origin.x,origin.z)
		walkers[id].position = origin + Vector3.UP * BODY_CENTER
		save_gear(id)

func _process(dt):
	if server_only:
		if local_server and multiplayer.has_multiplayer_peer():
			idle_time = idle_time + dt if multiplayer.get_peers().is_empty() else 0.0
			if idle_time > 20.0: get_tree().quit()
		return
	if connect_deadline > 0 and Time.get_ticks_msec() >= connect_deadline:
		reset_menu("Serwer %s nie odpowiedział na czas." % endpoint)
	for node in destinations:
		node.position = node.position.lerp(destinations[node],1.0-exp(-25.0*dt))
	flash=maxf(0,flash-dt)
	aim.text = "×" if flash>0 else "+"
	aim.modulate = Color.ORANGE_RED if flash>0 else Color.WHITE
	fps_timer -= dt
	if fps_timer <= 0:
		fps.text = "%d FPS" % Engine.get_frames_per_second()
		fps_timer = 0.5
	camera.rotation=Vector3(pitch,yaw,0)
	if held_fire.visible:
		held_flame.frame = int(Time.get_ticks_msec()/200.0)%4
	for projectile in shot_nodes.values():
		projectile.frame = int(Time.get_ticks_msec()/120.0)%4
	if not alive:
		swing = 0
		strike_pending = false
	if impact_pause > 0:
		impact_pause = maxf(0,impact_pause-dt)
	else:
		swing = move_toward(swing,0,dt/0.55)
	var phase := 1.0-swing
	var draw := smoothstep(0,0.23,phase)
	var cut := smoothstep(0.23,0.48,phase)
	var recover := smoothstep(0.49,1,phase)
	if strike_pending and phase >= 0.34:
		strike_pending = false
		whoosh.play()
		if multiplayer.is_server(): attack(1,yaw)
		else: strike.rpc_id(1,yaw)
	var lift := draw-recover
	var sweep := cut-recover
	sword.position = Vector3(0.28+0.07*lift-0.44*sweep,-0.24+0.04*lift-0.035*sweep,-0.53-0.08*sweep)
	sword.rotation_degrees = Vector3(-38+19*lift-38*sweep,-12-16*lift+26*sweep,8-42*lift+109*sweep)
	weapon_icon.modulate = Color.WHITE.lerp(Color("#837769"),swing)
	camera.rotation.z = 0.012 * sin(PI*flash/0.23)


func box(size:Vector3,pos:Vector3,color:Color) -> MeshInstance3D:
	var mesh:=MeshInstance3D.new()
	mesh.mesh=BoxMesh.new()
	mesh.mesh.size=size
	mesh.position=pos
	var material:=StandardMaterial3D.new()
	material.albedo_color=color
	mesh.material_override=material
	add_child(mesh)
	return mesh

func load_world():
	var world := preload("res://popielny_trakt.tscn").instantiate()
	world.get_node("Wedrowiec").free()
	add_child(world)
	start_marker = world.get_node("PunktyStartowe/Gracz")
	training_marker = world.get_node("PunktyStartowe/Trening")
	if server_only:
		for marker in world.get_node("PunktyStartowe/Potwory").get_children():
			if marker is EnemySpawn:
				var pos: Vector3 = marker.global_position
				enemies.append(Enemy.new(marker.species,Vector2(pos.x,pos.z)))
		training_index = enemies.size()

func build_room():
	var frames := SpriteFrames.new()
	var sheets := {
		"idle": preload("res://art/enemies/skeleton/Idle/Sword/Skeleton_Default_Idle_Sword.png"),
		"walk": preload("res://art/enemies/skeleton/Walk/Sword/MP_Skeleton_Default_Walk_Sword.png"),
		"run": preload("res://art/enemies/skeleton/Run/Sword/Skeleton_Default_Run_Sword.png"),
		"attack": preload("res://art/enemies/skeleton/Attack/Sword/Skeleton_Default_Attack_Sword.png"),
		"hurt": preload("res://art/enemies/skeleton/Hurt/Skeleton_Default_Hurt.png"),
	}
	for anim in sheets:
		var sheet: Texture2D = sheets[anim]
		frames.add_animation(anim)
		frames.set_animation_speed(anim, 6 if anim == "idle" else 10)
		frames.set_animation_loop(anim, anim not in ["attack","hurt"])
		for n in range(sheet.get_width() / 64):
			var frame := AtlasTexture.new()
			frame.atlas = sheet
			frame.region = Rect2(n*64,0,64,64)
			frames.add_frame(anim,frame)
	skeleton_frames = frames
	zombie_frames = creature_frames("zombie")
	rat_frames = creature_frames("rat")
	for i in STATIONS.size():
		var pos: Vector2 = STATIONS[i]
		var base := Vector3(pos.x,0.42,pos.y)
		box(Vector3(0.85,0.84,0.85),base,Color("#605555"))
		box(Vector3(0.56,0.12,0.56),base+Vector3.UP*0.47,Color("#68a674") if i else Color("#bc8856"))
		var caption := Label3D.new()
		caption.text = ["[E] Przywołaj szkielet","[E] Przywołaj zombie","[E] Przywołaj szczura"][i]
		caption.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		caption.pixel_size = 0.004
		caption.position = base + Vector3.UP*0.86
		add_child(caption)
	add_waypost(Vector3(2.7,0,9),"Trakt do młyna  ↑")
	add_waypost(Vector3(-2,0,-50),"Cmentarz  ↖     ↗  Ruina\nKaplica za rozstajami")
	var counter := Vector3(Economy.SHOP.x,0.5,Economy.SHOP.y)
	box(Vector3(1.7,1,0.85),counter,Color("#624838"))
	box(Vector3(1.9,0.12,1.0),counter+Vector3.UP*0.52,Color("#b28b59"))
	var sign := Label3D.new()
	sign.text = "[E] Sklep"
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.pixel_size = 0.006
	sign.position = counter+Vector3.UP*1.1
	add_child(sign)
	var chest := Vector3(Economy.CHEST.x,0.34,Economy.CHEST.y)
	box(Vector3(1.45,0.68,0.82),chest,Color("#70472f"))
	box(Vector3(1.51,0.18,0.87),chest+Vector3.UP*0.36,Color("#a36f40"))
	for x in [-0.48,0.48]:
		box(Vector3(0.10,0.82,0.89),chest+Vector3(x,0.06,0),Color("#49474a"))
	box(Vector3(0.17,0.20,0.08),chest+Vector3(0,0.20,0.44),Color("#d4ae60"))
	var chest_sign := Label3D.new()
	chest_sign.text = "[E] Skrzynia osady"
	chest_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	chest_sign.pixel_size = 0.005
	chest_sign.position = chest+Vector3.UP*1.1
	add_child(chest_sign)

func add_waypost(base: Vector3, directions: String):
	box(Vector3(0.13,1.9,0.13),base+Vector3.UP*0.95,Color("#594334"))
	box(Vector3(2.5,0.68,0.14),base+Vector3.UP*1.65,Color("#493929"))
	var label := Label3D.new()
	label.text = directions
	label.pixel_size = 0.003
	label.position = base + Vector3(0,1.65,0.08)
	label.modulate = Color("#f1d7a4")
	add_child(label)

func sync_enemies(encounters: Array):
	for i in encounters.size():
		var entry: Dictionary = encounters[i]
		var is_rat: bool = entry.kind == "rat"
		var height := 0.56 if is_rat else SKELETON_HEIGHT
		var pos := Vector3(entry.p.x,height,entry.p.y)
		var foe: AnimatedSprite3D = enemy_nodes.get(i)
		if not foe:
			foe = AnimatedSprite3D.new()
			enemy_nodes[i] = foe
			add_child(foe)
			foe.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
			foe.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			add_range_ring(foe,NOTICE_RADIUS,Color("#e3aa5b"))
			add_range_ring(foe,CHASE_RADIUS,Color("#69b9dd"))
			make_plate(foe,Color("#cf514a"))
		if foe.get_meta("species","") != entry.kind:
			foe.set_meta("species",entry.kind)
			foe.sprite_frames = rat_frames if is_rat else zombie_frames if entry.kind == "zombie" else skeleton_frames
			foe.pixel_size = 0.035 if is_rat else 0.084
			foe.set_meta("plate_offset",0.16 if is_rat else 1.65)
			for ring in foe.get_children(): ring.position.y = 0.035-height
			foe.position = pos
		if not foe.visible: foe.position = pos
		destinations[foe] = pos
		foe.visible = entry.hp > 0
		if foe.animation != StringName(entry.motion) or not foe.is_playing(): foe.play(entry.motion)
		foe.modulate = Color("#ff7355") if entry.motion == "hurt" else Color.WHITE
		foe.get_meta("plate").update_health(entry.hp,Enemy.HEALTH[entry.kind])

func creature_frames(kind: String) -> SpriteFrames:
	var result := SpriteFrames.new()
	for anim in ["idle","walk","run","attack","hurt"]:
		var source: String = anim
		if kind == "zombie":
			if anim == "run": source = "walk"
			if anim == "attack": source = "attack1"
		var sheet: Texture2D = load("res://art/arena/%s_%s.png" % [kind,source])
		result.add_animation(anim)
		result.set_animation_loop(anim,anim not in ["attack","hurt"])
		result.set_animation_speed(anim,6 if anim == "idle" else 10)
		for n in range(sheet.get_width()/64):
			var cell := AtlasTexture.new()
			cell.atlas = sheet
			cell.region = Rect2(n*64,0,64,64)
			result.add_frame(anim,cell)
	return result

func add_range_ring(foe: Node3D, radius: float, color: Color):
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = radius - 0.035
	torus.outer_radius = radius + 0.035
	torus.rings = 96
	torus.ring_segments = 6
	ring.mesh = torus
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = color
	ring.material_override = paint
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position.y = 0.035 - SKELETON_HEIGHT
	foe.add_child(ring)

func make_plate(actor:Node3D, tint:Color):
	var plate := preload("res://health_plate.gd").new()
	add_child(plate)
	plate.setup(actor,tint)
	actor.set_meta("plate",plate)



func _exit_tree():
	if not server_only: People.release()
