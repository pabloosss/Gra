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
var sword := MeshInstance3D.new()
var foe := Sprite3D.new()
var figures := {}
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
		host()
		return
	build_room()
	add_child(camera)
	camera.add_child(sword)
	sword.mesh = BoxMesh.new()
	sword.mesh.size = Vector3(0.065, 0.6, 0.04)
	sword.position = Vector3(0.28,-0.23,-0.5)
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
	players[id] = {"p":Vector2(0,5),"hp":hp,"name":nick.strip_edges().left(20) if not nick.strip_edges().is_empty() else "Wędrowiec","next":0}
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
	if delta.length()<2.5 and Vector2(-sin(angle),-cos(angle)).dot(delta.normalized())>0.45: health-=1

func _input(event):
	if not alive: return
	if event is InputEventKey and event.keycode==KEY_ESCAPE: Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		yaw-=event.relative.x*0.003
		pitch=clampf(pitch-event.relative.y*0.003,-1.2,1.2)
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		swing=1
		if multiplayer.is_server(): attack(1,yaw)
		else: strike.rpc_id(1,yaw)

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
	if health<=0 and tick%240==0: health=5; monster=Vector2(0,-4)
	for id in players:
		if id==1: draw_state(players,monster,health)
		else: draw_state.rpc_id(id,players,monster,health)

@rpc("authority","unreliable_ordered")
func draw_state(state:Dictionary,enemy:Vector2,hp:int):
	var me:int=multiplayer.get_unique_id()
	if not state.has(me): return
	panel.hide()
	var p:Dictionary=state[me]
	if not alive and p.hp>0: Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	alive=p.hp>0
	camera.position=Vector3(p.p.x,1.55,p.p.y)
	foe.position=Vector3(enemy.x,1.25,enemy.y)
	foe.visible=hp>0
	var names:=PackedStringArray()
	for id in state:
		names.append(str(state[id].name))
		if id==me: continue
		if not figures.has(id):
			var body:=box(Vector3(0.55,1.6,0.45),Vector3.ZERO,Color("897050"))
			figures[id]=body
		figures[id].position=Vector3(state[id].p.x,0.8,state[id].p.y)
		figures[id].visible=state[id].hp>0
	for id in figures.keys():
		if not state.has(id): figures[id].queue_free(); figures.erase(id)
	hud.text="Życie %d/5   •   Stwór %d/5   •   Online: %s\nWASD — ruch   Mysz — obrót   LPM — cios" % [p.hp,hp,", ".join(names)]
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
	camera.rotation=Vector3(pitch,yaw,0)
	swing=move_toward(swing,0,dt*3)
	sword.rotation.z=0.25+sin(swing*PI)*1.4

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
	for row in range(5):
		for n in range(8):
			for side in [-1,1]:
				var shade:=Color("625862").darkened(float((row+n)%3)*0.07)
				box(Vector3(0.4,0.77,1.98),Vector3(side*7,row*0.8+0.4,n*2-7),shade)
				box(Vector3(1.74,0.77,0.4),Vector3(n*1.75-6.125,row*0.8+0.4,side*8),shade)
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
