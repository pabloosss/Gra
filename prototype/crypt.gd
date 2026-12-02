extends Node3D

const PORT := 9080
const STEP := 0.05
const SAVE := "user://crypt_lives.cfg"
var players := {}
var inputs := {}
var tokens := {}
var lives := ConfigFile.new()
var monster := Vector2(0, -4)
var health := 5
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
var previous_enemy_hp := 5
var enemy_flash := 0.0
var foe := Sprite3D.new()
var figures := {}
var shots := {}
var shot_number := 0

var shot_nodes := {}
var destinations := {}
var last_hits := 0
var flash := 0.0
var aim := Label.new()
var fps := Label.new()
var fps_timer := 0.0
var panel := VBoxContainer.new()
var address := LineEdit.new()
var nickname := LineEdit.new()
var status := Label.new()
var hud := Label.new()
var alive := false
var personal_token := ""
var server_only := false

func _ready():
	server_only = "--server" in OS.get_cmdline_user_args()
	multiplayer.peer_disconnected.connect(remove_player)
	if server_only:
		Engine.max_fps = 60
		host()
		return
	build_room()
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
	foe.hide()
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
	fps.position = Vector2(16, 74)
	personal_token = read_token()
	add_child(panel)
	panel.position = Vector2(32,32)
	panel.custom_minimum_size.x = 340
	var title := Label.new()
	title.text = "POPIELNY TRAKT   /   Krypta"
	panel.add_child(title)
	panel.add_child(nickname)
	nickname.placeholder_text = "Imię postaci"
	panel.add_child(address)
	address.text = "ws://localhost:9080"
	for label in ["Graj i hostuj", "Dołącz"]:
		var button := Button.new()
		button.text = label
		panel.add_child(button)
		if label == "Dołącz": button.pressed.connect(join_game)
		else: button.pressed.connect(host)
	panel.add_child(status)
	add_child(hud)
	hud.position = Vector2(16,12)
	multiplayer.connected_to_server.connect(func(): register.rpc_id(1,personal_token,nickname.text))
	multiplayer.connection_failed.connect(func(): reset_menu("Nie udało się połączyć."))
	multiplayer.server_disconnected.connect(func(): reset_menu("Serwer rozłączony."))

func read_token() -> String:
	var path := "user://player.key"
	if FileAccess.file_exists(path): return FileAccess.get_file_as_string(path)
	var key := Crypto.new().generate_random_bytes(24).hex_encode()
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(key)
	return key

func reset_menu(message:String):
	multiplayer.multiplayer_peer = null
	alive = false
	equip(Weapon.SWORD)
	weapon_icon.hide()
	sword.hide()
	foe.hide()
	aim.hide()
	last_hits = 0
	for body in figures.values():
		destinations.erase(body)
		body.queue_free()
	figures.clear()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	panel.show()
	status.text = message
	hud.text = ""

func host():
	var peer := WebSocketMultiplayerPeer.new()
	if peer.create_server(PORT) != OK:
		if server_only: get_tree().quit(1)
		else: status.text = "Port 9080 jest zajęty."
		return
	multiplayer.multiplayer_peer = peer
	lives.load(SAVE)
	print("Krypta nasłuchuje na porcie ",PORT)
	if not server_only: add_player(1,personal_token,nickname.text)

func join_game():
	var peer := WebSocketMultiplayerPeer.new()
	if peer.create_client(address.text.strip_edges()) != OK:
		status.text = "Sprawdź adres ws:// lub wss://"
		return
	multiplayer.multiplayer_peer = peer
	panel.hide()
	hud.text = "Łączenie…"


@rpc("any_peer","reliable")
func register(key:String, nick:String):
	if multiplayer.is_server(): add_player(multiplayer.get_remote_sender_id(),key,nick)

func add_player(id:int,key:String,nick:String):
	if players.has(id) or key.length()!=48 or not key.is_valid_hex_number(false) or key in tokens.values():
		return
	tokens[id] = key
	var hp := int(lives.get_value(key,"hp",5))
	players[id] = {"p":Vector2(0,5),"hp":hp,"name":nick.strip_edges().left(20) if not nick.strip_edges().is_empty() else "Wędrowiec","next":0,"cast":0,"hits":0}
	inputs[id] = Vector2.ZERO

func remove_player(id:int):
	players.erase(id)
	tokens.erase(id)
	inputs.erase(id)

@rpc("any_peer","unreliable_ordered")
func move(direction:Vector2):
	var id := multiplayer.get_remote_sender_id()
	if multiplayer.is_server() and inputs.has(id) and direction.is_finite(): inputs[id] = direction.limit_length()

@rpc("any_peer","reliable")
func strike(angle:float):
	if multiplayer.is_server(): attack(multiplayer.get_remote_sender_id(),angle)

func attack(id:int,angle:float):
	if not players.has(id) or players[id].hp<=0 or tick<players[id].next or health<=0: return
	players[id].next = tick+9
	var delta:Vector2 = monster-players[id].p
	if delta.length() <= 4.0 and (delta.length() < 0.7 or Vector2(-sin(angle),-cos(angle)).dot(delta.normalized()) > 0.25):
		deal_damage(id, 2)

func deal_damage(id:int, damage:int):
	health = maxi(health - damage, 0)
	if players.has(id): players[id].hits += 1

@rpc("any_peer","reliable")
func cast(direction:Vector3):
	if multiplayer.is_server(): launch(multiplayer.get_remote_sender_id(),direction)

func launch(id:int, direction:Vector3):
	if not players.has(id) or players[id].hp <= 0 or tick < players[id].cast: return
	if not direction.is_finite() or direction.length_squared() < 0.5: return
	players[id].cast = tick + 12
	shot_number += 1
	var origin:Vector2 = players[id].p
	shots[shot_number] = {"owner":id,"p":Vector3(origin.x,1.55,origin.y),"v":direction.normalized()*13.0}

func advance_shots():
	var center := Vector3(monster.x,1.25,monster.y)
	for key in shots.keys():
		var shot:Dictionary = shots[key]
		var start:Vector3 = shot.p
		var end:Vector3 = start + shot.v * STEP
		var nearest := Geometry3D.get_closest_point_to_segment(center,start,end)
		if health > 0 and nearest.distance_squared_to(center) <= 0.85*0.85:
			deal_damage(shot.owner,2)
			shots.erase(key)
		elif absf(end.x)>6.9 or absf(end.z)>7.9 or end.y<0 or end.y>4:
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

func _input(event):
	if not alive: return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_1: equip(Weapon.SWORD)
		if event.keycode == KEY_2: equip(Weapon.FIREBALL)
	if event is InputEventKey and event.keycode==KEY_ESCAPE: Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		yaw-=event.relative.x*0.003
		pitch=clampf(pitch-event.relative.y*0.003,-1.2,1.2)
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		if equipped == Weapon.FIREBALL:
			var direction := -Basis.from_euler(Vector3(pitch,yaw,0)).z
			if multiplayer.is_server(): launch(1,direction)
			else: cast.rpc_id(1,direction)
			return
		if swing > 0: return
		swing=1
		strike_pending=true

func _physics_process(dt):
	if not multiplayer.has_multiplayer_peer() or multiplayer.multiplayer_peer.get_connection_status()!=MultiplayerPeer.CONNECTION_CONNECTED: return
	elapsed+=dt
	if elapsed<STEP: return
	elapsed-=STEP
	if alive:
		var direction := Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W))).limit_length().rotated(-yaw)
		if multiplayer.is_server(): inputs[1]=direction
		else: move.rpc_id(1,direction)
	if not multiplayer.is_server(): return
	tick+=1
	var closest := 100.0
	var target := 0
	for id in players:
		var p:Dictionary=players[id]
		if p.hp<=0: continue
		p.p=(p.p+inputs[id]*STEP*4.0).clamp(Vector2(-6.6,-7.6),Vector2(6.6,7.6))
		var dist:float=p.p.distance_to(monster)
		if dist<closest: closest=dist; target=id
	if health>0 and target:
		if closest>1.0: monster=monster.move_toward(players[target].p,STEP*1.35)
		elif tick%25==0:
			players[target].hp-=1
			lives.set_value(tokens[target],"hp",players[target].hp)
			lives.save(SAVE)
	advance_shots()
	if health<=0 and tick%240==0: health=5; monster=Vector2(0,-4)
	for id in players:
		if id==1: draw_state(players,monster,health,shots)
		else: draw_state.rpc_id(id,players,monster,health,shots)

@rpc("authority","unreliable_ordered")
func draw_state(state:Dictionary,enemy:Vector2,hp:int,projectiles:Dictionary):
	var me:int=multiplayer.get_unique_id()
	if not state.has(me): return
	panel.hide()
	var p:Dictionary=state[me]
	if not alive and p.hp>0:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		camera.position=Vector3(p.p.x,1.55,p.p.y)
	if int(p.hits) > last_hits:
		flash = 0.23
		if swing > 0: impact_pause = 0.035
		impact.play()
	last_hits = p.hits
	alive=p.hp>0
	destinations[camera]=Vector3(p.p.x,1.55,p.p.y)
	destinations[foe]=Vector3(enemy.x,1.25,enemy.y)
	foe.visible=hp>0
	if hp < previous_enemy_hp: enemy_flash = 0.16
	previous_enemy_hp = hp
	foe.get_meta("plate").update_health(hp)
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
			var body:=box(Vector3(0.55,1.6,0.45),Vector3.ZERO,Color("897050"))
			figures[id]=body
			make_plate(body,Color("#69ab8c"))
		destinations[figures[id]]=Vector3(state[id].p.x,0.8,state[id].p.y)
		figures[id].visible=state[id].hp>0
		figures[id].get_meta("plate").update_health(state[id].hp)
	for id in figures.keys():
		if not state.has(id): destinations.erase(figures[id]); figures[id].queue_free(); figures.erase(id)
	hud.text="Życie %d/5   •   Stwór %d/5   •   Online: %s\nWASD — ruch   Mysz — obrót   1 — miecz   2 — kula ognia   LPM — atak" % [p.hp,hp,", ".join(names)]
	if not alive:
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
		hud.text+="\nPostać poległa. N — rozpocznij nowe życie."
		if Input.is_key_pressed(KEY_N):
			if me==1: new_life(1)
			else: rebirth.rpc_id(1)

@rpc("any_peer","reliable")
func rebirth():
	if multiplayer.is_server(): new_life(multiplayer.get_remote_sender_id())

func new_life(id:int):
	if players.has(id) and players[id].hp==0:
		players[id].hp=5
		players[id].p=Vector2(0,5)
		lives.set_value(tokens[id],"hp",5)
		lives.save(SAVE)

func _process(dt):
	if server_only: return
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
	enemy_flash = maxf(0,enemy_flash-dt)
	foe.modulate = Color.WHITE.lerp(Color("#ff7355"),enemy_flash/0.16)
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

func build_room():
	box(Vector3(14,0.25,16),Vector3(0,-0.125,0),Color("645951"))
	var walls := MultiMeshInstance3D.new()
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	var brick := BoxMesh.new()
	brick.size = Vector3.ONE
	var stone := StandardMaterial3D.new()
	stone.vertex_color_use_as_albedo = true
	brick.material = stone
	batch.mesh = brick
	batch.instance_count = 160
	var index := 0
	for row in range(5):
		for n in range(8):
			for side in [-1,1]:
				var shade:=Color("625862").darkened(float((row+n)%3)*0.07)
				for transform3d in [Transform3D(Basis.from_scale(Vector3(0.4,0.77,1.98)),Vector3(side*7,row*0.8+0.4,n*2-7)),Transform3D(Basis.from_scale(Vector3(1.74,0.77,0.4)),Vector3(n*1.75-6.125,row*0.8+0.4,side*8))]:
					batch.set_instance_transform(index,transform3d)
					batch.set_instance_color(index,shade)
					index+=1
	walls.multimesh=batch
	add_child(walls)
	for z in [-5,0,5]:
		for side in [-1,1]:
			var light:=OmniLight3D.new()
			light.position=Vector3(side*5.8,2,z)
			light.light_color=Color("ffb16b")
			light.omni_range=10
			add_child(light)
			box(Vector3(0.16,0.4,0.16),light.position,Color("ffca77"))
	foe.texture=preload("res://art/grell.png")
	foe.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	foe.pixel_size=0.036
	foe.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	add_child(foe)
	make_plate(foe, Color("#cf514a"))

func make_plate(actor:Node3D, tint:Color):
	var plate := preload("res://health_plate.gd").new()
	add_child(plate)
	plate.setup(actor,tint)
	actor.set_meta("plate",plate)


