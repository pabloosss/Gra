extends Node3D

const L := preload("res://language.gd")
const Cave := preload("res://cave.gd")
var cave: Cave
const Economy := preload("res://economy.gd")
const Gear := preload("res://gear.gd")
const WeaponData := preload("res://weapon_data.gd")
const ProjectileVisual := preload("res://projectile_visual.gd")
const HeldWeapon := preload("res://held_sword.gd")
const Town := preload("res://town.gd")
var town: Town
var nearby_site := ""
var in_refuge := false
const Expedition := preload("res://expedition.gd")
var cave_run := {}
const Quests := preload("res://quests.gd")
const QuestSites := preload("res://quest_relics.gd")
var quest_sites: QuestSites
const Portal := preload("res://town_portal.gd")
const Scrolls := preload("res://portal_travel.gd")
var portal: Portal
var portals := Scrolls.new(self)
const QuestPath := preload("res://quest_path.gd")
var quest_path: QuestPath
const Treasure := preload("res://treasure.gd")
const Trophies := preload("res://trophies.gd")
const TreasureChest := preload("res://treasure_chest.gd")
const TreasureToast := preload("res://treasure_toast.gd")
var chests := {}
var treasure_toast: TreasureToast
const Journey := preload("res://journey.gd")
const Classes := preload("res://hero_classes.gd")
const Talents := preload("res://talents.gd")
const Style := preload("res://combat_style.gd")
const Duel := preload("res://duel.gd")
const CombatFx := preload("res://combat_fx.gd")
var combat := Duel.new(self)
const TalentCombat := preload("res://talent_combat.gd")
var effects := TalentCombat.new(self)
const ClassSkills := preload("res://class_skills.gd")
const SkillVisual := preload("res://skill_visual.gd")
var skills := ClassSkills.new(self)
const Necromancy := preload("res://necromancy.gd")
const SummonView := preload("res://summon_view.gd")
var necromancy := Necromancy.new(self)
var summon_view: SummonView
const Bag := preload("res://backpack.gd")
const FieldHUD := preload("res://field_hud.gd")
const ItemInspector := preload("res://item_inspector.gd")
const Bindings := preload("res://bindings.gd")
const Menu := preload("res://crypt_menu.gd")
const PORT := 9080
const TRAINING_PORT := 9081
const STEP := 0.05
const Snapshot := preload("res://world_snapshot.gd")
var compact_server := false
var compact_peers := {}
var save_path := "user://crypt_lives.cfg"
var training_server := false
var training_ground: Node3D
var chest_sign: Label3D
var local_port := 0
const EYE_HEIGHT := 1.65
const BODY_CENTER := 0.91
const BODY_RADIUS := 0.35
var start_marker: Marker3D
var training_entry: Marker3D
var training_marker: Marker3D
var training_index: int
var entering_character := ""
var walkers := {}
var players := {}
var inputs := {}
var tokens := {}
var lives := ConfigFile.new()
const Enemy := preload("res://trakt_enemy.gd")
const SkeletonFoe := preload("res://skeleton_visual.gd")
const ZombieFoe := preload("res://zombie_visual.gd")
const OrcFoe := preload("res://orc_visual.gd")
const Navigation := preload("res://guard_navigation.gd")
var enemy_navigation := Navigation.new(self)
const EnemySpawn := preload("res://enemy_spawn.gd")
var enemies: Array[Enemy] = []
const EnemyView := preload("res://enemy_view.gd")
var enemy_view: EnemyView
var enemy_nodes: Dictionary:
	get: return enemy_view.enemy_nodes
var spawn_lock := 0
const Training := preload("res://training_stone.gd")
var tick := 0
var elapsed := 0.0
var yaw := 0.0
var pitch := 0.0
var swing := 0.0
var camera: Camera3D
var sword: HeldWeapon
var held_item := ""
var held_offhand := ""
var swing_seconds: float = WeaponData.stats("").ticks * STEP
var strike_pending := false
var drawing := false
var guard_down := false
var charge := 0.0
var guard_pose := 0.0
var power_swing := false
var reverse_swing := false
var power_hit := false
var profession := "knight"
var reaction := 0.0
var flinch := 0.0
var previous_hp := 0
var charge_delay := 0.0
var step_pose := 0.0
var impact_pause := 0.0
enum Weapon { SWORD, FIREBALL, SKULL = 4 }
const Chapter := preload("res://corruption.gd")
const Story := preload("res://corruption_script.gd")
const Scene := preload("res://corruption_scene.gd")
const Records := preload("res://valley_records.gd")
const Cellar := preload("res://mill_cellar.gd")
const Sites := preload("res://corruption_sites.gd")
var chapter := Chapter.new(self)
var scene: Scene
var cellar: Cellar
var sites: Sites
var goal_marker: Marker3D
var last_checkpoint := -1
var next_scene := 0
var warning_seen := false
const SkullView := preload("res://skull_view.gd")
const SkullChat := preload("res://skull_chat.gd")
var skull: SkullView
var skull_chat: SkullChat
const SkullEvents := preload("res://skull_events.gd")
var skull_events: SkullEvents
var skull_memory := preload("res://skull_memory.gd").new()
var before_skull := Weapon.SWORD
var equipped := Weapon.SWORD
var held_fire: Node3D
const FirstPerson := preload("res://first_person.gd")
const Orb := preload("res://held_orb.gd")
var arms: FirstPerson
var held_flame: Orb
const BattleAudio := preload("res://battle_audio.gd")
var battle_audio: BattleAudio
const Soundscape := preload("res://soundscape.gd")
var soundscape: Soundscape
var idle_numbers: Array[Label3D] = []
const NOTICE_RADIUS := Enemy.NOTICE_RADIUS
const CHASE_RADIUS := Enemy.CHASE_RADIUS
var shown_stamina := float(Economy.BASE_STAMINA)
var shown_mana := 0
var figures := {}
var shots := {}
var visible_shots := {}
var shot_number := 0

var drops := {}
var drop_nodes := {}
var newest_drop_seen := 0
var drop_serial := 0
const PICKUP_RADIUS := 1.0
const LOOT_RANGE := 64.0
var shot_nodes := {}
var destinations := {}
var motion_steps: Dictionary[Node3D,MotionStep] = {}
var last_hits := 0
var flash := 0.0
const Reticle := preload("res://reticle.gd")
var aim: Reticle
var fps: Label
var fps_timer := 0.0
var panel: Menu
var sensitivity := 0.003
var address: LineEdit
var sessions := {}
const People := preload("res://people.gd")
var account: LineEdit
var status: Label
const TOWN_LABEL_LAYER := 20
var hud: FieldHUD
var loot_inspector: ItemInspector
var notice: Label
var notice_until := 0
var skill_hint := false
var bell_audio: AudioStreamPlayer3D
var bell_site: Vector2
var hearth_site: Vector2
var show_ranges := true
var show_crosshair := true
var show_numbers := true
var camera_shake := true
var hit_stop := true
var toggle_sprint := false
var sprint_latched := false
var y_sign := 1.0
var foreground_limit := 165
var background_limit := 30
var last_language := ""
var last_interact := ""
var muted_in_background := false
var master_volume := 1.0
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
	training_server = server_only and "--training" in OS.get_cmdline_user_args()
	multiplayer.peer_disconnected.connect(remove_player)
	load_world()
	if server_only:
		local_server = "--local" in OS.get_cmdline_user_args()
		if training_server: save_path = "user://crypt_training.cfg"
		Engine.max_fps = 60
		host()
		return
	build_room()
	camera = Camera3D.new()
	camera.position = start_marker.global_position + Vector3.UP * EYE_HEIGHT
	camera.near = 0.012
	add_child(camera)
	arms = FirstPerson.new()
	camera.add_child(arms)
	sword = HeldWeapon.new()
	arms.rig.add_child(sword)
	arms.setup(sword)
	battle_audio = BattleAudio.new()
	add_child(battle_audio)
	soundscape = Soundscape.new()
	add_child(soundscape)
	soundscape.prepare(town.get_parent(),hearth_site)
	sword.hide()
	held_fire = Node3D.new()
	arms.rig.add_child(held_fire)
	held_flame = Orb.new()
	held_flame.name = "Orb"
	held_fire.add_child(held_flame)
	sword.add_casting_hand(held_fire)
	sword.casting_pose(1,0,0,false,0,"")
	held_fire.hide()
	personal_token = read_token()
	bell_audio = AudioStreamPlayer3D.new()
	bell_audio.stream = preload("res://art/trakt/bell.ogg")
	bell_audio.position = Vector3(bell_site.x,3,bell_site.y)
	bell_audio.unit_size = 12.0
	add_child(bell_audio)
	hud = FieldHUD.new()
	add_child(hud)
	treasure_toast = TreasureToast.new()
	hud.add_child(treasure_toast)
	hud.top_cards.append(treasure_toast)
	for chest: TreasureChest in chests.values(): chest.revealed.connect(treasure_toast.reveal)
	loot_inspector = ItemInspector.new()
	hud.add_child(loot_inspector)
	enemy_view = EnemyView.new(destinations, hud.make_plate)
	add_child(enemy_view)
	summon_view = SummonView.new()
	add_child(summon_view)
	fps = hud.fps
	notice = hud.reward_notice
	aim = Reticle.new()
	hud.add_child(aim)
	aim.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	aim.offset_left = -12
	aim.offset_right = 12
	aim.offset_top = -12
	aim.offset_bottom = 12
	aim.hide()
	panel = Menu.new()
	panel.z_index = 5
	add_child(panel)
	address = LineEdit.new()
	account = LineEdit.new()
	status = Label.new()
	account.text = personal_token
	panel.map_world = get_node("PopielnyTrakt")
	quest_path = QuestPath.new()
	add_child(quest_path)
	portal = Portal.new()
	add_child(portal)
	panel.setup(account, address, status, join_game)
	scene = Scene.new()
	add_child(scene)
	scene.finished.connect(end_scene)
	skull_events = SkullEvents.new()
	add_child(skull_events)
	panel.story_requested.connect(func():
		resume_game()
		begin_scene(chapter.interaction(panel.wearer)))
	for service in Town.PROMPTS:
		var sign: Label3D = town.get_node(NodePath(service + "/Nazwa"))
		sign.layers = 1 << (TOWN_LABEL_LAYER-1)
	panel.visibility_changed.connect(update_world_overlays)
	update_world_overlays()
	panel.create_requested.connect(func(n: String, c: int, points: Dictionary): create_character.rpc_id(1,n,c,points))
	panel.appearance_requested.connect(func(character_id: String, model: int): change_appearance.rpc_id(1,character_id,model))
	panel.delete_requested.connect(request_deletion)
	panel.enter_requested.connect(request_entry)
	panel.preferences_changed.connect(apply_settings)
	panel.heal_requested.connect(func(): press_station.rpc_id(1))
	panel.waypoint_requested.connect(func(source: String, destination: String):
		if multiplayer.is_server(): travel_stone(1,source,destination)
		else: request_waypoint.rpc_id(1,source,destination))
	panel.item_requested.connect(func(item: String):
		if multiplayer.is_server(): apply_item(1,item)
		else: use_item.rpc_id(1,item))
	panel.resume_requested.connect(resume_game)
	panel.arena_requested.connect(join_game.bind(true))
	panel.switch_requested.connect(func(): choose_another.rpc_id(1))
	panel.logout_requested.connect(func(): reset_menu("Wylogowano."))
	apply_settings(not has_meta("startup_resources"))
	multiplayer.connected_to_server.connect(func(): login.rpc_id(1,account.text.strip_edges()))
	multiplayer.connection_failed.connect(on_connection_failed)
	multiplayer.server_disconnected.connect(func(): reset_menu("Serwer rozłączony."))

func update_world_overlays():
	get_viewport().disable_3d = not panel.in_session
	var playing := panel.in_session and not panel.visible
	hud.visible = playing
	if not playing:
		if chatting(): close_skull_chat()
		if skull_events: skull_events.silence()
		cancel_combat()
		sprint_latched = false
		loot_inspector.hide()
	camera.set_cull_mask_value(TOWN_LABEL_LAYER,playing)

func apply_settings(update_window := true):
	var prefs := panel.prefs
	cellar.set_effects(prefs.option("world_volume"))
	if last_language != L.selected or last_interact != Bindings.keycap("interact"):
		last_language = L.selected
		last_interact = Bindings.keycap("interact")
		refresh_world_labels()
		get_tree().call_group("localized_signs","refresh_language")
	camera.fov = prefs.option("fov")
	arms.fit(camera.fov)
	sensitivity = 0.003 * float(prefs.option("sensitivity")) / 100.0
	master_volume = 0.0 if prefs.option("mute_all") else float(prefs.option("volume")) / 100.0
	muted_in_background = prefs.option("mute_background")
	y_sign = -1.0 if prefs.option("invert_y") else 1.0
	toggle_sprint = prefs.option("toggle_sprint")
	if not toggle_sprint: sprint_latched = false
	hit_stop = prefs.option("hit_stop")
	if not hit_stop: impact_pause = 0.0
	aim.configure(prefs)
	hud.show_tracker = prefs.option("quest_tracker")
	foreground_limit = maxi(0,int(prefs.option("limit")))
	background_limit = maxi(0,int(prefs.option("background_fps")))
	update_mute(get_window().has_focus())
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(master_volume,0.0001)))
	soundscape.apply_settings(prefs)
	battle_audio.set_gain(float(prefs.option("effects")) / 100.0,float(prefs.option("world_volume")) / 100.0)
	bell_audio.volume_db = linear_to_db(maxf(0.00001,float(prefs.option("world_volume"))/100.0))
	if update_window: prefs.apply_window(get_window())
	fps.visible = prefs.option("fps")
	show_ranges = prefs.option("ranges")
	show_crosshair = prefs.option("crosshair")
	show_numbers = prefs.option("numbers")
	camera_shake = prefs.option("shake")
	aim.visible = alive and not in_refuge and show_crosshair and equipped != Weapon.SKULL
	camera.far = clampf(prefs.option("distance"),45,180)
	var sun: DirectionalLight3D = get_node("PopielnyTrakt/Slonce")
	var shadows := int(prefs.option("shadows"))
	sun.shadow_enabled = shadows > 0
	sun.directional_shadow_max_distance = minf(maxi(shadows,1),camera.far)
	get_viewport().msaa_3d = clampi(prefs.option("msaa"),0,2)
	if DisplayServer.get_name() == "headless": return
	var sync := DisplayServer.VSYNC_ENABLED if prefs.option("vsync") else DisplayServer.VSYNC_DISABLED
	if DisplayServer.window_get_vsync_mode() != sync:
		DisplayServer.window_set_vsync_mode(sync)

func refresh_world_labels():
	# These nodes survive a language change while a character is in the world.
	chest_sign.text = L.t("[E] Skrzynia treningowa")
	for drop: Sprite3D in drop_nodes.values():
		if drop.has_meta("loot_item"):
			var label := drop.get_node("ItemName") as Label3D
			label.text = Gear.title(drop.get_meta("loot_item"))

func update_mute(focused: bool):
	Engine.max_fps = foreground_limit
	if not focused:
		sprint_latched = false
		if background_limit > 0 and (foreground_limit == 0 or background_limit < foreground_limit):
			Engine.max_fps = background_limit
	AudioServer.set_bus_mute(0,master_volume <= 0 or (muted_in_background and not focused))

func _notification(what: int):
	if server_only or not is_instance_valid(panel): return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		cancel_combat()
		update_mute(false)
	if what == NOTIFICATION_APPLICATION_FOCUS_IN: update_mute(true)

func resume_game():
	if panel.tree_panel or panel.inventory_open or panel.journal_open or panel.map_open or panel.trophy_page: panel.clear_page()
	panel.shop_views.clear()
	panel.waypoint_source = ""
	panel.dialog_npc = ""
	panel.journal_open = false
	panel.vault_open = false
	panel.map_open = false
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
	connect_deadline = 0
	if multiplayer.has_multiplayer_peer():
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null
	clear_world_view()
	panel.signed_in = false
	panel.training = false
	training_server = false
	training_ground.hide()
	panel.roster.clear()
	panel.in_session = false
	panel.home()
	panel.show()
	status.text = L.t(message)
	hud.hide()

func clear_world_view():
	if scene: scene.end(false)
	cellar.present(false,false,0,false)
	if sites: sites.present(0)
	last_checkpoint = -1
	next_scene = 0
	warning_seen = false
	close_skull_chat()
	if skull_chat: skull_chat.reset()
	skull_memory.reset()
	if skull_events: skull_events.reset()
	arms.reset()
	quest_path.clear()
	portal.sync(0)
	skill_hint = false
	bell_audio.stop()
	battle_audio.stop_all()
	soundscape.menu()
	hud.trophies.reset()
	treasure_toast.clear()
	for chest: TreasureChest in chests.values():
		chest.hide()
		chest.restore(false)
	notice_until = 0
	notice.text = ""
	entering_character = ""
	hud.hide()
	panel.in_session = false
	update_world_overlays()
	alive = false
	equip(Weapon.SWORD)
	sword.hide()
	enemy_view.clear()
	summon_view.clear()
	for child in get_children():
		if child is SkillVisual: child.queue_free()
	aim.hide()
	last_hits = 0
	for body in figures.values():
		body.queue_free()
	figures.clear()
	for projectile in shot_nodes.values():
		projectile.queue_free()
	shot_nodes.clear()
	for coin in drop_nodes.values(): coin.queue_free()
	drop_nodes.clear()
	newest_drop_seen = 0
	destinations.clear()
	motion_steps.clear()
	swing = 0
	strike_pending = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func host():
	var peer := WebSocketMultiplayerPeer.new()
	var port := TRAINING_PORT if training_server else PORT
	multiplayer.server_relay = false
	if peer.create_server(port, "127.0.0.1" if local_server else "*") != OK:
		if server_only: get_tree().quit(1)
		else: status.text = L.t("Port %d jest zajęty.") % port
		return
	multiplayer.multiplayer_peer = peer
	if recover_character_save() != OK:
		push_error("Nie udało się przywrócić pliku zapisu postaci: " + save_path)
		get_tree().quit(1)
		return
	lives.load(save_path)
	load_cave_run()
	print("Krypta nasłuchuje na porcie ",port)


func join_game(practice := false):
	if connect_deadline > 0: return
	var key := account.text.strip_edges()
	if key.length() != 48 or not key.is_valid_hex_number(false):
		status.text = L.t("Klucz konta musi mieć 48 znaków szesnastkowych.")
		return
	if practice and panel.signed_in: reset_menu("")
	if not practice: panel.save_value("address",address.text.strip_edges())
	endpoint = "ws://127.0.0.1:%d" % TRAINING_PORT if practice else address.text.strip_edges().trim_suffix("/")
	local_port = 0
	for port in [PORT,TRAINING_PORT]:
		if endpoint in ["ws://localhost:%d" % port,"ws://127.0.0.1:%d" % port]:
			local_port = port
			endpoint = "ws://127.0.0.1:%d" % port
			break
	local_attempts = 0
	connect_deadline = Time.get_ticks_msec() + 12000
	connect_peer()

func connect_peer():
	var peer := WebSocketMultiplayerPeer.new()
	if peer.create_client(endpoint) != OK:
		reset_menu("Sprawdź adres ws:// lub wss://")
		return
	multiplayer.multiplayer_peer = peer
	panel.show_loading(L.t("Uruchamianie lokalnego serwera…" if local_attempts > 0 else "Łączenie z serwerem…"))

func on_connection_failed():
	if connect_deadline == 0: return
	if local_port == 0:
		reset_menu(L.t("Brak połączenia z %s. Sprawdź adres i dostępność serwera.") % endpoint)
		return
	if local_attempts == 0:
		var args := PackedStringArray(["--headless"])
		if OS.has_feature("editor"):
			args.append_array(["--path", ProjectSettings.globalize_path("res://")])
		args.append_array(["--", "--server", "--local"])
		if local_port == TRAINING_PORT: args.append("--training")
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
		if lives.save(save_path) != OK:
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
	panel.show_loading(L.t("Wchodzenie na Trakt…"))
	var result := rpc_id(1,"enter_world",character_id,true) if compact_server else rpc_id(1,"enter_world",character_id)
	if result != OK:
		reset_menu("Utracono połączenie. Zaloguj się ponownie.")

func request_deletion(character_id: String):
	if not panel.signed_in or panel.in_session or panel.deleting_id != character_id: return
	connect_deadline = Time.get_ticks_msec() + 8000
	if rpc_id(1,"delete_character",character_id) != OK:
		reset_menu("Utracono połączenie. Zaloguj się ponownie.")

# The camp and the world read the same equipped items. Older saves kept
# the first amulets directly in their slot before ownership lists existed.
func load_outfit(character_id: String, actor: Dictionary) -> Array:
	var charm: String = lives.get_value(character_id,"charm","")
	var owned: Array = lives.get_value(character_id,"owned",[charm] if charm in ["power","magic"] else [])
	for slot in Bag.NAMES:
		var item: String = charm if slot == "charm" else lives.get_value(character_id,slot,"")
		actor[slot] = item if Gear.slot(item) == slot and item in owned else ""
	if not WeaponData.can_use_shield(actor.melee_weapon): actor.offhand = ""
	return owned

const QUEST_SCHEMA := 2

# Old jobs had fewer objectives. Keep the next live interaction, ready
# hand-ins and paid rewards intact. A roster preview must not modify saves.
func load_quests(character_id: String, bell_accepted: bool) -> Dictionary:
	var states: Dictionary = lives.get_value(character_id,"quests",{}).duplicate()
	if lives.get_value(character_id,"quest_schema",1) < QUEST_SCHEMA:
		const STAGES := {
			"Kupiec":[0,1,4,5],
			"Zielarka":[2,4,5],
			"Strazniczka":[0,1,4,5],
			Quests.RAID:[0,2,3,4,5]
		}
		for id in STAGES:
			if not states.has(id): continue
			var old: int = states[id]
			if old >= 0: states[id] = STAGES[id][mini(old,STAGES[id].size()-1)]
		if bell_accepted: states[Quests.STORY] = 2
	return states

func send_roster(id:int, preferred := "", deleted_id := ""):
	var list: Array = lives.get_value(sessions[id],"roster",[]).duplicate(true)
	# Advertise on the wire only. Older clients ignore unknown roster fields
	# and keep getting the original four arguments until they opt in.
	if not list.is_empty(): list[0].snapshot_codec = Snapshot.CODEC
	for entry in list:
		Classes.upgrade(entry)
		entry.gold = lives.get_value(entry.id,"gold",0)
		entry.hp = lives.get_value(entry.id,"hp",5)
		entry.max_hp = lives.get_value(entry.id,"max_hp",5)
		load_outfit(entry.id,entry)
		entry.xp = lives.get_value(entry.id,"xp",0)
		entry.chapel = lives.get_value(entry.id,"chapel",0)
		entry.story_accepted = lives.get_value(entry.id,"story_accepted",entry.chapel == 1)
		entry.quests = load_quests(entry.id,entry.story_accepted)
		if not training_server: entry.trakt_step = Chapter.saved(lives,entry.id).trakt_step
	receive_roster.rpc_id(id,list,preferred,training_server,deleted_id)

@rpc("authority","reliable")
func login_failed(message:String):
	reset_menu(L.message(message))

@rpc("authority","reliable")
func receive_roster(list:Array, preferred := "", practice := false, deleted_id := ""):
	compact_server = not list.is_empty() and list[0].get("snapshot_codec","") == Snapshot.CODEC
	if not list.is_empty(): list[0].erase("snapshot_codec")
	training_server = practice
	training_ground.visible = practice
	for chest: TreasureChest in chests.values(): chest.collision_layer = 0 if practice else 1
	panel.training = practice
	entering_character = ""
	if panel.in_session: clear_world_view()
	connect_deadline = 0
	panel.selected_id = preferred if not preferred.is_empty() else str(panel.prefs.get_value("game","last_character",""))
	var message := ""
	if not deleted_id.is_empty():
		message = L.t("Postać została usunięta.")
		for i in panel.roster.size():
			var old: Dictionary = panel.roster[i]
			if old.id != deleted_id: continue
			skull_memory.remove_character(endpoint,account.text.strip_edges(),deleted_id,practice)
			message = L.t("Usunięto postać „%s”.") % old.name
			panel.selected_id = "" if list.is_empty() else str(list[mini(i,list.size()-1)].id)
			break
		if panel.prefs.has_section_key("journal",deleted_id):
			panel.prefs.erase_section_key("journal",deleted_id)
		if panel.prefs.get_value("game","last_character","") == deleted_id:
			panel.prefs.set_value("game","last_character",panel.selected_id)
		panel.prefs.save(panel.PATH)
	panel.roster = list
	panel.signed_in = true
	panel.home()
	panel.show()
	status.text = message
	hud.hide()

@rpc("authority","reliable")
func show_error(message:String):
	if panel.signed_in and not panel.in_session:
		connect_deadline = 0
		if not entering_character.is_empty() or not panel.deleting_id.is_empty(): panel.home()
		entering_character = ""
		panel.show()
		hud.hide()
	status.text = L.message(message)

@rpc("any_peer","reliable")
func create_character(character_name:String, model:int, points: Variant):
	var id := multiplayer.get_remote_sender_id()
	if not server_only or not sessions.has(id) or players.has(id): return
	var list: Array = lives.get_value(sessions[id],"roster",[])
	var clean := character_name.strip_edges()
	var stats := Economy.starting_stats(points)
	if stats.is_empty():
		show_error.rpc_id(id,"Rozdaj dokładnie 4 punkty statystyk.")
		return
	if list.size() >= 4 or clean.length() < 2 or clean.length() > 20 or model < People.FIRST_HERO or model >= People.COUNT or not clean.is_valid_filename():
		show_error.rpc_id(id,"Sprawdź imię i liczbę wolnych miejsc.")
		return
	for entry in list:
		if clean.nocasecmp_to(entry.name) == 0:
			show_error.rpc_id(id,"Masz już postać o tym imieniu.")
			return
	var updated := list.duplicate()
	var entry := {"id":Crypto.new().generate_random_bytes(16).hex_encode(),"name":clean,"model":model,"oath":""}
	entry.class_id = Classes.id(entry)
	updated.append(entry)
	var new_id: String = entry.id
	equip_starter(new_id,entry.class_id)
	set_starting_stats(new_id,stats)
	lives.set_value(sessions[id],"roster",updated)
	if lives.save(save_path) != OK:
		lives.set_value(sessions[id],"roster",list)
		lives.erase_section(new_id)
		show_error.rpc_id(id,"Błąd zapisu postaci na serwerze.")
		return
	send_roster(id,updated.back().id)

# Bootstrap only at creation. Training and legacy migrations must never
# charge for the four points, even when they all went into dexterity.
func set_starting_stats(new_id: String, stats: Dictionary):
	var ranks := {}
	for stat in Economy.ATTRIBUTES:
		lives.set_value(new_id,stat,stats[stat])
		ranks[stat] = 0
	lives.set_value(new_id,"hp",stats.max_hp)
	lives.set_value(new_id,"mana",stats.max_mana)
	lives.set_value(new_id,"training_ranks",ranks)

func equip_starter(new_id: String, profession: String):
	# Bag.restore places owned items without a slot in the backpack on first entry.
	var item: String = Classes.INFO[profession][2]
	lives.set_value(new_id,"potions",1)
	lives.set_value(new_id,"scrolls",1)
	lives.set_value(new_id,"owned",[item])

@rpc("any_peer","reliable")
func change_appearance(character_id: String, model: int):
	var id := multiplayer.get_remote_sender_id()
	if not server_only or not sessions.has(id) or players.has(id): return
	var account_id: String = sessions[id]
	var roster: Array = lives.get_value(account_id,"roster",[])
	var updated := roster.duplicate(true)
	for entry in updated:
		if entry.id != character_id: continue
		Classes.upgrade(entry)
		var original := int(entry.get("model",entry.get("cloak",0)))
		if model < 0 or model >= People.COUNT or (model < People.FIRST_HERO and model != original): return
		if model == original: entry.erase("appearance")
		else: entry.appearance = model
		lives.set_value(account_id,"roster",updated)
		if lives.save(save_path) != OK:
			lives.set_value(account_id,"roster",roster)
			show_error.rpc_id(id,"Nie udało się zapisać wyglądu postaci.")
			return
		send_roster(id,character_id)
		return
	show_error.rpc_id(id,"Wybierz postać ze swojej listy.")

@rpc("any_peer","reliable")
func delete_character(character_id: String):
	var id := multiplayer.get_remote_sender_id()
	if not server_only or not sessions.has(id) or players.has(id): return
	var result := remove_roster_character(sessions[id],character_id)
	if result == ERR_DOES_NOT_EXIST:
		show_error.rpc_id(id,"Wybierz postać ze swojej listy.")
	elif result != OK:
		show_error.rpc_id(id,"Nie udało się zapisać zmiany. Postać nadal jest na liście.")
	else:
		send_roster(id,"",character_id)

func remove_roster_character(owner: String, character_id: String) -> Error:
	var roster: Array = lives.get_value(owner,"roster",[])
	var index := roster.find_custom(func(entry): return entry.id == character_id)
	if index < 0: return ERR_DOES_NOT_EXIST
	var remaining := roster.duplicate()
	remaining.remove_at(index)
	var progress := {}
	if lives.has_section(character_id):
		for key in lives.get_section_keys(character_id):
			progress[key] = lives.get_value(character_id,key)
		lives.erase_section(character_id)
	lives.set_value(owner,"roster",remaining)

	var result := replace_character_save()
	if result != OK:
		lives.set_value(owner,"roster",roster)
		for key in progress: lives.set_value(character_id,key,progress[key])
	return result

func replace_character_save() -> Error:
	var temporary := save_path + ".tmp"
	var file := FileAccess.open(temporary,FileAccess.WRITE)
	if file == null: return FileAccess.get_open_error()
	var data := lives.encode_to_text().to_utf8_buffer()
	var complete := file.store_buffer(data)
	file.close()
	var result := ERR_FILE_CANT_WRITE
	if complete and FileAccess.get_size(temporary) == data.size():
		if OS.get_name() == "Windows" and FileAccess.file_exists(save_path):
			result = replace_save_with_backup(temporary)
		else:
			result = DirAccess.rename_absolute(temporary,save_path)
	if result != OK: DirAccess.remove_absolute(temporary)
	return result

func replace_save_with_backup(temporary: String) -> Error:
	# Windows removes an existing rename target first. Keep the old file until the new one is in place.
	var previous := save_path + ".before-delete"
	var result := DirAccess.rename_absolute(save_path,previous)
	if result != OK: return result
	result = DirAccess.rename_absolute(temporary,save_path)
	recover_character_save()
	return result

func recover_character_save() -> Error:
	var previous := save_path + ".before-delete"
	if not FileAccess.file_exists(previous): return OK
	if not FileAccess.file_exists(save_path): return DirAccess.rename_absolute(previous,save_path)
	DirAccess.remove_absolute(previous)
	return OK

@rpc("any_peer","reliable")
func enter_world(character_id:String, compact := false):
	var id := multiplayer.get_remote_sender_id()
	if not server_only or not sessions.has(id) or players.has(id): return
	for entry in lives.get_value(sessions[id],"roster",[]):
		if entry.id == character_id:
			var hero: Dictionary = entry.duplicate()
			Classes.upgrade(hero)
			add_player(id,hero)
			if compact: compact_peers[id] = true
			chapter.enter(id)
			send_view(id,public_players(),enemy_snapshot())
			return
	show_error.rpc_id(id,"Wybierz postać ze swojej listy.")

func player_spawn(id: int) -> Vector3:
	var origin := start_marker.global_position
	if training_server: origin = training_entry.global_position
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
	combat.clear_actor(id)
	var walker := CharacterBody3D.new()
	walker.collision_layer = 0
	var collider := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = BODY_RADIUS
	shape.height = 1.8
	collider.shape = shape
	walker.add_child(collider)
	walker.position = player_spawn(id) + Vector3.UP * BODY_CENTER
	add_child(walker)
	walkers[id] = walker
	tokens[id] = entry.id
	var hp := int(lives.get_value(entry.id,"hp",5))
	players[id] = {"character_id":entry.id,"p":Vector2(walker.position.x,walker.position.z),"hp":hp,"potions":lives.get_value(entry.id,"potions",0),"kills":lives.get_value(entry.id,"kills",0),"name":entry.name,"model":People.index(entry),"next":0,"cast":0,"hits":0}
	var p: Dictionary = players[id]
	p.class_id = Classes.id(entry)
	p.gold = lives.get_value(entry.id,"gold",0)
	for stat in Economy.ATTRIBUTES:
		p[stat] = lives.get_value(entry.id,stat,Economy.BASE_STATS[stat])
	# Legacy bows and knives used strength. New heroes always save dexterity.
	if not lives.has_section_key(entry.id,"dexterity"): p.dexterity = p.strength
	p.oath = entry.get("oath","spring")
	p.xp = lives.get_value(entry.id,"xp",0)
	p.talent_training = training_server
	if not training_server: p.trophies = Trophies.restore(lives.get_value(entry.id,"trophies",{}))
	p.quest_schema = QUEST_SCHEMA
	p.talent_schema = Talents.SCHEMA
	p.talents = Talents.restore(p,lives.get_value(entry.id,"talents",[]),lives.get_value(entry.id,"talent_schema",1) != Talents.SCHEMA)
	p.combo = 0
	p.dodge_ready = 0
	p.veil_until = 0
	p.leech_ready = 0
	p.interrupt_ready = 0
	p.chapel = lives.get_value(entry.id,"chapel",0)
	# Old saves at stage 1 own the bell heart. Stage 2 already received the reward.
	p.story_accepted = lives.get_value(entry.id,"story_accepted",p.chapel == 1)
	p.expedition = Expedition.restore(lives.get_value(entry.id,"expedition",{}))
	p.cave_size = cave.get_node("Potwory").get_child_count()
	p.cave_remaining = p.cave_size
	p.cave_run_id = ""
	p.cave_tier = 0
	p.quests = load_quests(entry.id,p.story_accepted)
	if lives.has_section_key(entry.id,"training_ranks"):
		p.training_ranks = lives.get_value(entry.id,"training_ranks").duplicate()
	else:
		p.training_ranks = Economy.legacy_training_ranks(p)
	if not p.training_ranks.has("dexterity"):
		p.training_ranks.dexterity = maxi(0,p.dexterity-2)
	p.vault = lives.get_value(entry.id,"vault",[]).duplicate()
	p.waystones = Town.restore_waystones(lives.get_value(entry.id,"waystones",[]),lives.get_value(entry.id,"mill_known",false))
	p.mill_known = "KamienMlyna" in p.waystones
	p.travel_after = 0
	p.stamina = float(p.max_stamina)
	p.sprint = false
	p.facing = PI
	p.motion = &"idle"
	p.fireball_in_hand = false
	p.gesture = &""
	p.gesture_until = 0
	p.attack_serial = 0
	p.rest_until = 0
	p.mana = lives.get_value(entry.id,"mana",p.max_mana)
	p.chest_claimed = lives.get_value(entry.id,"chest_claimed",[])
	p.treasures = lives.get_value(entry.id,"treasures",[]).duplicate()
	p.owned = load_outfit(entry.id,p)
	p.scrolls = lives.get_value(entry.id,"scrolls",0)
	Bag.restore(p,lives.get_value(entry.id,"bag",{}))
	inputs[id] = Vector2.ZERO

@rpc("any_peer","reliable")
func use_item(item: String):
	if server_only: apply_item(multiplayer.get_remote_sender_id(),item)

func apply_item(id: int, item: String):
	if not players.has(id) or players[id].hp <= 0: return
	var p: Dictionary = players[id]
	if item == "portal_scroll":
		portals.scroll(id)
		return
	if item.begins_with("trophy/"):
		claim_trophy(id,item)
		return
	if item.begins_with("talent/"):
		change_talents(id,item)
		return
	if item.begins_with("cave/"):
		cave_contract_action(id,item)
		return
	if item.begins_with("quest/"):
		if Chapter.campaign(p): return
		var request := item.split("/")
		if request.size() != 3 or town.nearby(p.p) != request[2]: return
		var previous := p.duplicate(true)
		var story := request[2] == "Strazniczka" and request[1] in ["accept_bell","claim_bell"]
		var prize: String = Quests.RINGS.get(request[1],"")
		var value := 0
		if not prize.is_empty() and request[2] == "Strazniczka" and Quests.progress(p.quests,Quests.RAID) == Quests.goal(Quests.RAID):
			if prize in p.owned: value = Economy.sell_price(prize)
			elif Bag.first_free(p.bag).is_empty():
				tell_player(id,"Zwolnij miejsce na pierścień. Warta zaczeka z nagrodą.")
				return
		var changed := bell_task(id,request[1]) if story else Quests.speak(p,request[2],request[1],value)
		if changed:
			if save_gear(id) != OK:
				players[id] = previous
				save_gear(id)
				tell_player(id,"Serwer nie zapisał zadania. Spróbuj ponownie.")
				return
			var update := "Przyjęto zadanie · " + str(Quests.JOBS[request[2]].title)
			if story: update = "Przyjęto zadanie · " + Quests.STORY_TITLE if p.story_accepted else "Odebrano nagrodę · " + Journey.REWARD_TEXT
			if request[1] == "claim": update = "Odebrano nagrodę · " + Quests.reward_text(request[2])
			if request[1] == "accept_orders": update = "Przyjęto zadanie · " + Quests.ORDERS.title
			if not prize.is_empty():
				var bonus := "%d złota za duplikat" % value if value > 0 else Gear.title(Gear.base(prize))
				update = "Odebrano · %s · %s" % [Quests.reward_text(Quests.RAID),bonus]
			tell_player(id,update)
		return
	var operation := item.get_slice("/",0)
	if operation in ["move","vault","buy","buy_equip","sell","take","train","sort","potion"]:
		var previous := p.duplicate(true)
		var changed := false
		match operation:
			"potion":
				changed = item == "potion" and Economy.drink_potion(p)
			"move":
				var fields := item.split("/",true)
				changed = fields.size() == 5 and Bag.transfer(p,fields[1],fields[2],fields[3],fields[4])
			"vault":
				var fields := item.split("/",true)
				changed = fields.size() == 3 and town.nearby(p.p) == "Schowek" and Bag.store_or_take(p,fields[1],fields[2])
			_:
				changed = Economy.trade(p,item,training_server)
		if changed and (p.get("melee_weapon","") != previous.get("melee_weapon","") or p.get("offhand","") != previous.get("offhand","")):
			combat.cancel(id)
		if changed and save_gear(id) != OK:
			p.assign(previous)
			cache_gear(id)
			tell_player(id,"Serwer nie zapisał zmiany ekwipunku. Spróbuj ponownie.")

func change_talents(id: int, request: String):
	var p: Dictionary = players[id]
	var previous: Array = p.talents
	if request == "talent/reset":
		if not Talents.reset_blocked(p).is_empty(): return
		p.talents = []
	else:
		var parts := request.split("/")
		if parts.size() != 4 or parts[0] != "talent": return
		var key := parts[2]
		# A double click on the same rank must never buy two ranks.
		if parts[3] != str(Talents.rank(p,key)): return
		match parts[1]:
			"learn":
				if not Talents.blocked(p,key).is_empty(): return
				p.talents = previous + [key]
			"refund":
				if not Talents.refund_blocked(p,key).is_empty(): return
				p.talents = Talents.refunded(p,key)
			_: return
	if save_gear(id) != OK:
		p.talents = previous
		cache_gear(id)
		tell_player(id,"Nie udało się zapisać talentów. Spróbuj ponownie.")
		return
	if p.talents.size() < previous.size():
		effects.clear_actor(id)
		skills.clear_actor(id)
		combat.clear_actor(id)
		necromancy.dismiss(id)

func cave_contract_action(id: int, request: String):
	var p: Dictionary = players[id]
	var fields := request.split("/")
	if fields.size() != 3 or town.nearby(p.p) != "Strazniczka": return
	if fields[2] != str(p.expedition.clears): return
	var previous := p.duplicate(true)
	var message := ""
	match fields[1]:
		"accept":
			if p.chapel != 2 or p.story_accepted: return
			if not Expedition.accept(p.expedition,p.chapel): return
			message = "Warta zaznacza wejście do wyrobiska przy rozstajach."
		"claim":
			var prize: String = p.expedition.prize
			message = "Zapłata Warty: %d złota · %d PD" % [Expedition.gold(p.expedition),Expedition.xp(p.expedition)]
			if not prize.is_empty():
				if prize in p.owned: message += " · +%d złota za duplikat" % Economy.sell_price(prize)
				else: message += " · " + Gear.title(prize)
			if not Expedition.claim(p):
				if p.expedition.state == "ready": tell_player(id,"Zwolnij jedno miejsce w plecaku na nagrodę.")
				return
		_: return
	if save_gear(id) != OK:
		players[id] = previous
		save_gear(id)
		tell_player(id,"Nie udało się zapisać zlecenia. Spróbuj ponownie.")
		return
	tell_player(id,message)

func restore_cave_enemies():
	for enemy in enemies:
		if enemy.cave_id.is_empty(): continue
		enemy.expedition_tier = cave_run.tier
		enemy.respawn()
		if enemy.cave_id in cave_run.slain: enemy.hp = 0

func current_cave_ids(saved: Array) -> Array:
	var cleared := []
	for enemy in enemies:
		if not enemy.cave_id.is_empty() and enemy.cave_id in saved: cleared.append(enemy.cave_id)
	return cleared

func load_cave_run():
	cave_run = lives.get_value("world","excavation",{}).duplicate(true)
	if not cave_run.is_empty():
		cave_run.slain = current_cave_ids(cave_run.slain)
		restore_cave_enemies()

func join_cave_run(id: int) -> bool:
	var p: Dictionary = players[id]
	var contract: Dictionary = p.expedition.duplicate(true)
	var active: bool = contract.state == "active"
	var tier := Expedition.depth(contract) if active else 0
	var occupied := false
	for peer in players:
		if players[peer].hp > 0 and Cave.inside(players[peer].p):
			occupied = true
			break

	var fresh_run := cave_run.is_empty()
	if not fresh_run:
		var cleared: bool = cave_run.slain.size() >= p.cave_size
		if occupied and cleared and active:
			tell_player(id,"Poprzednia drużyna oczyściła wyrobisko. Poczekaj, aż wyjdzie.")
			return false
		if not occupied:
			if active: fresh_run = contract.run != cave_run.id or cleared
			elif contract.state == "ready" and contract.run == cave_run.id: fresh_run = false
			else: fresh_run = cave_run.tier > 0 or cleared
	var wave := cave_run
	if fresh_run:
		var slain := current_cave_ids(contract.slain) if active else []
		wave = {"id":Crypto.new().generate_random_bytes(12).hex_encode(),"tier":tier,"slain":slain}
	var notice := ""
	if active and wave.tier >= tier:
		if contract.run == wave.id or contract.slain.is_empty() or not occupied:
			contract.run = wave.id
			contract.slain = wave.slain.duplicate()
		else: notice = "Dołączasz do innej wyprawy. Jej ukończenie zaliczy także twoje zlecenie."
	elif active: notice = "Pomagasz na niższej głębi. Własne zlecenie zaczniesz po wyjściu drużyny."

	if fresh_run or contract != p.expedition:
		cache_gear(id)
		lives.set_value(tokens[id],"expedition",contract)
		lives.set_value("world","excavation",wave)
		if lives.save(save_path) != OK:
			lives.set_value(tokens[id],"expedition",p.expedition)
			if cave_run.is_empty(): lives.erase_section_key("world","excavation")
			else: lives.set_value("world","excavation",cave_run)
			tell_player(id,"Serwer nie zapisał wyprawy. Spróbuj ponownie.")
			return false
		p.expedition = contract
		if fresh_run:
			cave_run = wave
			restore_cave_enemies()
	p.cave_tier = wave.tier
	p.cave_run_id = wave.id
	p.cave_remaining = p.cave_size - wave.slain.size()
	if not notice.is_empty(): tell_player(id,notice)
	return true

func record_cave_death(enemy: Enemy):
	if enemy.hp > 0 or cave_run.is_empty() or enemy.cave_id in cave_run.slain: return
	cave_run.slain.append(enemy.cave_id)
	lives.set_value("world","excavation",cave_run)
	for id in players:
		var actor: Dictionary = players[id]
		if not Cave.inside(actor.p): continue
		actor.cave_remaining = actor.cave_size - cave_run.slain.size()
		var contract: Dictionary = actor.expedition
		if actor.hp <= 0 or contract.state != "active" or cave_run.tier < Expedition.depth(contract): continue
		if actor.cave_remaining == 0:
			contract.run = cave_run.id
			contract.slain = cave_run.slain.duplicate()
			Expedition.finish(contract,actor)
			tell_player(id,"Wyrobisko oczyszczone. Przy żyle możesz zabrać rudę. Warta czeka przy bramie.")
		elif contract.run == cave_run.id:
			contract.slain = cave_run.slain.duplicate()
		lives.set_value(tokens[id],"expedition",contract)
	if lives.save(save_path) != OK: push_error("Nie udało się zapisać postępu wyrobiska.")

func cache_gear(id: int):
	if players[id].has("trophies"): lives.set_value(tokens[id],"trophies",players[id].trophies)
	lives.set_value(tokens[id],"scrolls",players[id].get("scrolls",0))
	if Chapter.campaign(players[id]):
		lives.set_value(tokens[id],"zepsucie",Chapter.state(players[id]))
	lives.set_value(tokens[id],"quest_schema",QUEST_SCHEMA)
	lives.set_value(tokens[id],"talent_schema",Talents.SCHEMA)
	lives.set_value(tokens[id],"treasures",players[id].get("treasures",[]))
	for key in ["talents","training_ranks","expedition","quests","vault","mill_known","waystones","xp","chapel","story_accepted","chest_claimed","charm","potions","hp","kills","gold","strength","dexterity","spell_power","max_hp","max_mana","mana","max_stamina","owned","head","armor","gloves","legs","ring","melee_weapon","offhand","bag"]:
		lives.set_value(tokens[id],key,players[id][key])

func save_gear(id: int) -> Error:
	cache_gear(id)
	return lives.save(save_path)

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
	compact_peers.erase(id)
	portals.tickets.erase(id)
	chapter.discard(id)
	if players.has(id):
		save_gear(id)
		necromancy.dismiss(id)
		skills.clear_actor(id)
		combat.clear_actor(id)
		effects.clear_actor(id)
	for enemy in enemies:
		if enemy.target == id: enemy.target = 0
		enemy.contributors.erase(id)
		if enemy.swing_target == id: enemy.swing_target = 0
	for key in shots.keys():
		if shots[key].owner == id: shots.erase(key)
	if walkers.has(id):
		walkers[id].queue_free()
		walkers.erase(id)
	players.erase(id)
	tokens.erase(id)
	inputs.erase(id)

@rpc("any_peer","unreliable_ordered")
func move(direction:Vector2, sprint:bool = false, look_yaw:float = NAN, fireball_in_hand := false):
	var id := multiplayer.get_remote_sender_id()
	if multiplayer.is_server() and inputs.has(id) and direction.is_finite():
		inputs[id] = direction.limit_length()
		players[id].sprint = sprint
		players[id].fireball_in_hand = fireball_in_hand
		if is_finite(look_yaw):
			players[id].facing = wrapf(look_yaw + PI,-PI,PI)
		elif not direction.is_zero_approx():
			players[id].facing = atan2(direction.x,direction.y)

enum Action { DRAW, SPELL, QUICK, POWER, DEFEND, LOWER, CANCEL }

@rpc("any_peer","reliable")
func combat_input(action: int, angle: float, vertical: float, direction: Vector2):
	if server_only: perform_input(multiplayer.get_remote_sender_id(),action,angle,vertical,direction)

func perform_input(id: int, action: int, angle: float, vertical: float, direction: Vector2):
	if not players.has(id) or not is_finite(angle) or not is_finite(vertical) or not direction.is_finite(): return
	match action:
		Action.DRAW,Action.SPELL: combat.begin(id,action == Action.SPELL)
		Action.QUICK,Action.POWER: combat.release(id,angle,vertical,action == Action.POWER)
		Action.DEFEND,Action.LOWER: combat.defend(id,action == Action.DEFEND,angle,direction)
		Action.CANCEL: combat.cancel(id)

func may_attack(id: int) -> bool:
	if not players.has(id): return false
	var p: Dictionary = players[id]
	return p.hp > 0 and not Town.safe(p.p) and tick >= maxi(p.next,p.cast)

func attack(id: int, angle: float, vertical := 0.0, heavy := false):
	if not is_finite(angle) or not is_finite(vertical) or not may_attack(id): return
	var p: Dictionary = players[id]
	var item := Gear.base(p.get("melee_weapon",""))
	var stats := Economy.weapon_stats(item,p)
	if stats.kind == "shield": return
	var move_data := combat.spend(id,p,stats.stamina,stats.mana,heavy)
	if move_data.is_empty(): return
	# Snapshot the attack, including the weapon, before a player can switch gear.
	if not move_data.spark and Gear.LEGEND_EFFECTS.has(item): move_data.legend = item
	var direction := -Basis.from_euler(Vector3(clampf(vertical,-1.2,1.2),angle,0.0)).z
	p.next = tick + stats.ticks
	p.attack_serial += 1
	p.fireball_in_hand = false
	p.facing = wrapf(angle+PI,-PI,PI)
	var damage := Economy.main_damage(p)
	if stats.kind in ["bow","magic"]:
		var bow: bool = stats.kind == "bow"
		p.gesture = &"shoot" if bow else &"cast"
		p.gesture_until = tick + mini(10,stats.ticks)
		if move_data.spark: damage = maxi(1,ceili(Economy.spell_damage(p)*0.65))
		var shot := add_shot(id,direction,damage,"arrow" if bow else "arcane",stats.reach,item)
		if not move_data.spark: effects.launch_weapon(shot,p)
		move_data.bow = bow
		shot.technique = move_data
		if bow and move_data.power: shot.v *= 1.45
		emit_battle_sound("bow" if bow else "spell",p.p)
		return
	p.gesture = &"melee"
	p.gesture_until = tick + mini(8,stats.ticks)
	var sound := "heavy_swing" if move_data.power or stats.ticks >= 14 else ("quick_swing" if stats.ticks <= 8 else "swing")
	emit_battle_sound(sound,p.p)
	var victim := melee_target(p.p,angle,stats.reach,stats.grip,id)
	if victim:
		var extra := combat.bonus(move_data,victim,damage)
		effects.physical_hit(id,victim,damage,"power_hit" if move_data.power else "hit",item,extra)
		combat.landed(id,victim,move_data,damage+extra)

# Prefer the aimed-at body to a nearer bystander. Thrusting weapons have
# a narrower arc. No point-blank hits behind the player or through walls.
func melee_target(origin: Vector2, angle: float, reach: float, grip: String, owner_id := 0) -> Enemy:
	var forward := Vector2(-sin(angle),-cos(angle))
	var best := INF
	var victim: Enemy
	for enemy in enemies:
		if not enemy.available_for(owner_id): continue
		var offset := enemy.pos-origin
		var distance := offset.length()
		# A rat's nose and shoulders lead its ground pivot. Include the
		# forward half of the body, even when fighting with short weapons.
		var rat := enemy.kind == "rat"
		if enemy.hp <= 0 or distance > reach + (0.40 if rat else 0.0): continue
		var alignment := forward.dot(offset.normalized()) if distance > 0.01 else 1.0
		if alignment <= 0.0: continue
		var narrow := grip == "thrust"
		if alignment < (0.66 if narrow else 0.38) and absf(forward.cross(offset)) > (0.68 if rat else 0.45): continue
		var score := 1.0-alignment + distance*0.095
		if score < best and clear_path(origin,enemy.pos):
			victim = enemy
			best = score
	return victim

func clear_path(start: Vector2, end: Vector2) -> bool:
	if start.is_equal_approx(end): return true
	var query := PhysicsRayQueryParameters3D.create(Vector3(start.x,0.6,start.y),Vector3(end.x,0.6,end.y))
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func deal_damage(id: int, enemy: Enemy, damage: int, hit_sound := "hit", secondary := false):
	if enemy.hp <= 0 or not enemy.available_for(id): return
	if enemy.channel_until > tick and not secondary:
		enemy.channel_until = 0
		enemy.stagger_until = tick+18
		damage += 3
	if enemy.story_step == 71 and tick % 80 < 38 and players.has(id):
		var toward: Vector2 = players[id].p - enemy.pos
		if toward.dot(Vector2(sin(enemy.facing),cos(enemy.facing))) > 0: damage = maxi(1,damage/3)
	var dealt := enemy.hit(damage,tick)
	if not hit_sound.is_empty(): emit_battle_sound(hit_sound,enemy.pos,enemy.story_owner)
	if players.has(id):
		if not secondary:
			players[id].hits += 1
			necromancy.mark(id,enemy)
		enemy.contributors[id] = true
		if enemy.hp > 0 and enemy.pos.distance_to(players[id].p) <= CHASE_RADIUS:
			if not enemy.patrol or (not enemy.patrol.returning and enemy.patrol.in_bounds(players[id].p)):
				if not enemy.target: alert_pack(enemy,id,players[id].p)
				enemy.target = id
	if enemy.hp == 0:
		if enemy.story_owner:
			if players.has(id):
				if not enemy.raised: chapter.defeated(id,enemy)
		elif enemy.training:
			drop_serial += 1
			drops[drop_serial] = {"p":enemy.pos,"ready":tick+14,"value":1}
			if players.has(id):
				players[id].kills += 1
				save_gear(id)
		else:
			reward_encounter(enemy,id)
			if not enemy.cave_id.is_empty(): record_cave_death(enemy)
	var point := Vector3(enemy.pos.x,1.28 if enemy.kind == "rat" else 2.95,enemy.pos.y)
	if Enemy.uses_skeleton_model(enemy.kind):
		point.y = SkeletonFoe.body_height(enemy.kind == "warden") + 0.28
	elif enemy.kind == "zombie":
		point.y = ZombieFoe.HEIGHT + 0.28
	elif Enemy.is_orc(enemy.kind):
		point.y = OrcFoe.body_height(enemy.kind) + 0.28
	var peers := multiplayer.get_peers()
	for viewer in players:
		if not enemy.available_for(viewer): continue
		if viewer == 1: show_damage(point, dealt)
		elif viewer in peers:
			show_damage.rpc_id(viewer, point, dealt)

func reward_encounter(enemy: Enemy, killer: int):
	var first_kill: bool = players.has(killer) and players[killer].xp == 0
	# The mine overseer uses a zombie body, but drops from the boss pool.
	var loot_kind := "warden" if enemy.is_overseer() else enemy.kind
	drop_serial += 1
	drops[drop_serial] = {"p":enemy.pos,"ready":tick+14,"value":Enemy.COINS[enemy.kind].pick_random()}
	if first_kill or randf() < Enemy.DROP_CHANCE[loot_kind]:
		drop_serial += 1
		drops[drop_serial] = {"p":enemy.pos+Vector2(0.35,0),"ready":tick+14,"item":Gear.encounter_roll(loot_kind)}
	for id in enemy.contributors:
		if not players.has(id): continue
		var p: Dictionary = players[id]
		if p.hp <= 0 or (id != killer and enemy.pos.distance_to(p.p) > 18.0): continue
		var job := Quests.record_kill(p.quests,enemy.kind,enemy.home) if enemy.cave_id.is_empty() and not Chapter.campaign(p) else ""
		var before := Journey.level(p.xp)
		Journey.gain_xp(p,Enemy.XP[enemy.kind])
		Trophies.earn(p,enemy.kind)
		if id == killer: p.kills += 1
		var message := ""
		if before < Journey.level(p.xp): message = "Nowy poziom %d    ·    +1 życia i many    ·    Talenty [T]" % Journey.level(p.xp)
		if Chapter.campaign(p): chapter.defeated(id,enemy)
		elif enemy.cave_id.is_empty() and enemy.kind == "warden" and Quests.bell_stage(p.quests,p.chapel,p.story_accepted) == 2:
			p.chapel = 1
			message = "Zdobywasz serce dzwonu. Zanieś je pod dzwonnicę."
		if enemy.cave_id.is_empty(): save_gear(id)
		else: cache_gear(id) # record_cave_death commits rewards and the cleared spawn together.
		if not message.is_empty(): tell_player(id,message)
		if not job.is_empty(): tell_player(id,Quests.objective(job,p.quests[job]))

func tell_player(id: int, message: String, brief := false):
	if id == 1: receive_notice(message,brief)
	elif id in multiplayer.get_peers(): receive_notice.rpc_id(id,message,brief)

@rpc("authority","reliable")
func receive_notice(message: String, brief := false):
	message = L.message(message)
	# A failed cast should never push a quest reward out of the notice area.
	if brief:
		if skill_hint or Time.get_ticks_msec() >= notice_until:
			skill_hint = true
			notice.text = message
			notice_until = Time.get_ticks_msec() + 1250
		return
	if skill_hint:
		skill_hint = false
		notice_until = 0
	# Dialogue covers the HUD, including any error when claiming a reward.
	if panel.tree_panel: panel.tree_panel.notice.text = message
	elif panel.loadout: panel.loadout.notify(message)
	elif panel.merchant: panel.merchant.notify(message)
	elif panel.trophy_page and message == L.t(Trophies.SAVE_ERROR): panel.trophy_page.hint.text = message
	elif not panel.dialog_npc.is_empty():
		panel.feedback.text = message
		panel.feedback.show()
	# A loot pickup can arrive in the same frame as a level-up.
	if Time.get_ticks_msec() >= notice_until: notice.text = message
	else: notice.text = notice.text.get_slice("\n",notice.text.get_slice_count("\n")-1) + "\n" + message
	notice_until = Time.get_ticks_msec() + 3800

func emit_battle_sound(cue: String, where: Vector2, owner := 0):
	var peers := multiplayer.get_peers()
	for id in players:
		if owner and id != owner: continue
		var listener: Vector2 = players[id].p
		if listener.distance_squared_to(where) > BattleAudio.REACH * BattleAudio.REACH: continue
		if id == 1: play_battle_sound(cue,where)
		elif id in peers: play_battle_sound.rpc_id(id,cue,where)

@rpc("authority","unreliable")
func play_battle_sound(cue: String, where: Vector2):
	if battle_audio and panel.in_session: battle_audio.play_at(cue,where)

@rpc("authority","reliable")
func sound_bell():
	if not bell_audio.playing: bell_audio.play()

func bell_task(id: int, action: String) -> bool:
	var p: Dictionary = players[id]
	if action == "accept_bell" and p.chapel == 0 and not p.story_accepted:
		if not Quests.unlocked(Quests.STORY,p.quests): return false
		p.quests[Quests.STORY] = 0
		p.story_accepted = true
		return true
	if action != "claim_bell" or p.chapel != 2 or not p.story_accepted: return false
	if "bellheart" not in p.owned:
		var space := Bag.first_free(p.bag)
		if space.is_empty():
			tell_player(id,"Zwolnij jedno miejsce w plecaku na relikwię.")
			return false
		p.bag[space] = "bellheart"
		p.owned.append("bellheart")
	p.story_accepted = false
	p.gold += 15
	return true

func ring_chapel_bell(id: int):
	var p: Dictionary = players[id]
	if not p.story_accepted or p.chapel != 1 or p.hp <= 0 or bell_site.distance_to(p.p) > Journey.BELL_REACH: return
	p.chapel = 2
	if save_gear(id) != OK:
		p.chapel = 1
		cache_gear(id)
		tell_player(id,"Nie udało się zapisać zadania. Spróbuj ponownie.")
		return
	tell_player(id,"Dzwon znów bije. Wróć do Warty po nagrodę.")
	for viewer in players:
		if viewer == 1: sound_bell()
		else: sound_bell.rpc_id(viewer)

static func damage_label() -> Label3D:
	var number := Label3D.new()
	number.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	number.font_size = 48
	number.pixel_size = 0.008
	number.outline_size = 8
	return number

func recycle_damage(number: Label3D):
	if idle_numbers.size() >= 16:
		number.queue_free()
	else:
		number.hide()
		idle_numbers.append(number)

@rpc("authority","reliable")
func show_damage(point: Vector3, amount: int):
	if not show_numbers or not camera: return
	var number: Label3D
	if idle_numbers.is_empty():
		number = damage_label()
		add_child(number)
	else:
		number = idle_numbers.pop_back()
	number.text = str(amount)
	number.modulate = Color("#ffd48b")
	# Keep the digits clear of the health and status rows, independent of
	# the camera distance. When the head is high, float beside the face.
	var depth := maxf(0.5,-camera.to_local(point).z)
	var per_pixel := 2.0 * depth * tan(deg_to_rad(camera.fov)*0.5) / get_viewport().get_visible_rect().size.y
	var at := camera.unproject_position(point) if not camera.is_position_behind(point) else Vector2.ZERO
	var ceiling := 14.0
	for card in [hud.location_card,hud.quest_card]:
		if card.visible and at.x > card.position.x-18 and at.x < card.position.x+card.size.x+18:
			ceiling = maxf(ceiling,card.position.y+card.size.y+14)
	var high := at.y-ceiling < 68
	number.pixel_size = per_pixel * 0.47
	number.offset = Vector2(102,-110) if high else Vector2(0,136)
	number.position = point
	number.show()
	var flight := number.create_tween().set_parallel(true)
	var drift := Vector2(65,55) if high else Vector2(randf_range(-26,26),minf(68,(at.y-ceiling)/0.47-136))
	flight.tween_property(number,"offset",number.offset + drift,0.8)
	flight.tween_property(number,"modulate:a",0.0,0.35).set_delay(0.45)
	flight.chain().tween_callback(recycle_damage.bind(number))

func collect_drops():
	if drops.is_empty() or players.is_empty(): return
	var changed := {}
	for key in drops.keys():
		var drop: Dictionary = drops[key]
		if tick < drop.ready: continue
		var item: String = drop.get("item","")
		var nearest := PICKUP_RADIUS
		var winner := 0
		for id in players:
			var p: Dictionary = players[id]
			var distance: float = p.p.distance_to(drop.p)
			if p.hp <= 0 or distance > nearest: continue
			if not item.is_empty() and item not in p.owned and Bag.first_free(p.bag).is_empty(): continue
			winner = id
			nearest = distance
		if winner == 0: continue
		var p: Dictionary = players[winner]
		p.pickup_at = tick
		if item.is_empty():
			p.gold += drop.value
		elif item in p.owned:
			var gold := Economy.sell_price(item)
			p.gold += gold
			tell_player(winner,"Powtórzony łup: %s   ·   +%d złota" % [Gear.title(item),gold])
		else:
			p.bag[Bag.first_free(p.bag)] = item
			p.owned.append(item)
			tell_player(winner,"Do plecaka: " + Gear.title(item))
		changed[winner] = true
		drops.erase(key)
	# Coins and items often land together. Persist each winner once this tick.
	for winner in changed: save_gear(winner)

func nearby_drops(at: Vector2) -> Dictionary:
	var nearby := {}
	for key in drops:
		var drop: Dictionary = drops[key]
		if at.distance_squared_to(drop.p) <= LOOT_RANGE * LOOT_RANGE:
			nearby[key] = drop
	return nearby

func drop_in_range(point: Vector2, eye: Vector2, underground: bool) -> bool:
	return Cave.inside(point) == underground and eye.distance_squared_to(point) <= LOOT_RANGE * LOOT_RANGE

func sync_drops(visible_drops: Dictionary, underground: bool):
	if visible_drops.is_empty() and drop_nodes.is_empty(): return
	var previous_drop := newest_drop_seen
	var eye := Vector2(camera.position.x,camera.position.z) if camera else Vector2.ZERO
	for key in drop_nodes.keys():
		if not visible_drops.has(key) or not drop_in_range(visible_drops[key].p,eye,underground):
			drop_nodes[key].hide()
			drop_nodes[key].queue_free()
			drop_nodes.erase(key)
	for key in visible_drops:
		newest_drop_seen = maxi(newest_drop_seen,key)
		var point: Vector2 = visible_drops[key].p
		if drop_nodes.has(key) or not drop_in_range(point,eye,underground): continue
		var sprite := Sprite3D.new()
		var item: String = visible_drops[key].get("item","")
		if item.is_empty():
			sprite.texture = preload("res://art/arena/coin.png")
			sprite.hframes = 6
			sprite.pixel_size = 0.009
			match int(visible_drops[key].value):
				1: sprite.texture = preload("res://art/arena/bronze.png")
				5: sprite.texture = preload("res://art/arena/silver.png")
		else:
			sprite.texture = Gear.texture(item)
			sprite.set_meta("loot_item",item)
			# High-resolution inventory art must not turn into a three-metre pickup.
			sprite.pixel_size = minf(0.016,0.52/sprite.texture.get_width())
			if Gear.tier(item) == Gear.Rarity.LEGENDARY:
				WeaponData.LegendaryVisual.mark_loot(sprite)
			var label := Label3D.new()
			label.name = "ItemName"
			label.text = Gear.title(item)
			label.modulate = Gear.COLORS[Gear.tier(item)]
			label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			label.pixel_size = 0.003
			label.position.y = 0.45
			label.visibility_range_end = 10.0
			sprite.add_child(label)
		sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR if sprite.texture.get_width() > 64 and not item.is_empty() else BaseMaterial3D.TEXTURE_FILTER_NEAREST
		add_child(sprite)
		drop_nodes[key] = sprite
		sprite.position = Vector3(point.x,0.26,point.y)
		# A pile seen before changing zones is already lying on the ground.
		if key > previous_drop:
			sprite.position.y = 0.65
			var arc := sprite.create_tween()
			arc.tween_property(sprite,"position:y",1.3,0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			arc.tween_property(sprite,"position:y",0.26,0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		if item.is_empty():
			sprite.create_tween().set_loops().tween_method(func(frame: float): sprite.frame = mini(5,int(frame)),0.0,6.0,0.72)

@rpc("any_peer","reliable")
func summon_guard():
	var id := multiplayer.get_remote_sender_id()
	if server_only and not combat.busy(id): necromancy.cast(id)

@rpc("any_peer","reliable")
func use_class_skill(angle: float, vertical: float):
	var id := multiplayer.get_remote_sender_id()
	if server_only and not combat.busy(id): skills.cast(id,angle,vertical)

func request_skill():
	var p := panel.wearer
	if p.is_empty(): return
	var kind := Classes.id(p)
	var data: Dictionary = ClassSkills.SKILLS[kind]
	var cooldown: int = p.get("skill_cooldown",0)
	var magic: bool = data.resource == "mana"
	if in_refuge: receive_notice(L.t("%s działa poza azylem.") % L.t(data.name),true)
	elif cooldown > 0: receive_notice(L.t("%s  ·  Odnowienie za %d s") % [L.t(data.name),ceili(cooldown*STEP)],true)
	elif (shown_mana if magic else shown_stamina) < data.cost:
		receive_notice(L.t("%s  ·  Potrzebujesz %d pkt %s.") % [L.t(data.name),data.cost,L.t("many" if magic else "kondycji")],true)
	elif strike_pending or drawing or guard_down or p.get("recovery_ticks",0) > 0: return
	elif multiplayer.is_server(): skills.cast(1,yaw,pitch)
	elif kind == "necromancer": summon_guard.rpc_id(1)
	else: use_class_skill.rpc_id(1,yaw,pitch)

func emit_combat_fx(kind: String, origin: Vector2, target: Vector2, profession: String):
	var peers := multiplayer.get_peers()
	for id in players:
		var observer: Vector2 = players[id].p
		if observer.distance_squared_to(target) > 24.0*24.0 or Cave.inside(observer) != Cave.inside(target): continue
		if id == 1: show_combat_fx(kind,origin,target,profession)
		elif id in peers: show_combat_fx.rpc_id(id,kind,origin,target,profession)

@rpc("authority","unreliable")
func show_combat_fx(kind: String, origin: Vector2, target: Vector2, profession: String):
	if panel.in_session: CombatFx.play(self,kind,origin,target,profession)

func emit_skill(kind: String, points: PackedVector2Array, radius := 0.0, pulses := 3):
	var peers := multiplayer.get_peers()
	for id in players:
		var observer: Vector2 = players[id].p
		if observer.distance_squared_to(points[0]) > 40.0*40.0 or Cave.inside(observer) != Cave.inside(points[0]): continue
		if id == 1: show_skill(kind,points,radius,pulses)
		elif id in peers: show_skill.rpc_id(id,kind,points,radius,pulses)

@rpc("authority","reliable")
func show_skill(kind: String, points: PackedVector2Array, radius := 0.0, pulses := 3):
	if panel.in_session: SkillVisual.play(self,kind,points,radius,pulses)

func launch(id: int, direction: Vector3, heavy := false):
	if not may_attack(id): return
	var magnitude := direction.length_squared()
	if not is_finite(magnitude) or magnitude < 0.5: return
	var p: Dictionary = players[id]
	var move_data := combat.spend(id,p,0,Economy.CAST_COST,heavy)
	if move_data.is_empty(): return
	p.fireball_in_hand = true
	p.cast = tick + 12
	p.attack_serial += 1
	p.gesture = &"cast"
	p.gesture_until = tick + 10
	if Vector2(direction.x,direction.z).length_squared() > 0.0001:
		p.facing = atan2(direction.x,direction.z)
	var damage := Economy.spell_damage(p)
	if move_data.spark: damage = maxi(1,ceili(damage*0.65))
	var shot := add_shot(id,direction.normalized(),damage,"arcane" if move_data.spark else "fireball",INF)
	if not move_data.spark: effects.cast_fireball(shot,p.talents)
	shot.technique = move_data
	emit_battle_sound("spell",p.p)

func add_shot(id: int, direction: Vector3, damage: int, kind: String, reach: float, item := "") -> Dictionary:
	shot_number += 1
	var origin: Vector2 = players[id].p
	var speed := 23.0 if kind == "arrow" else (16.0 if kind == "arcane" else 13.0)
	shots[shot_number] = {"owner":id,"damage":damage,"kind":kind,"weapon":item,
		"origin":origin,"p":Vector3(origin.x,1.55,origin.y),"v":direction * speed,"remaining":reach}
	return shots[shot_number]

# Only hostile attacks can select a guard. Players, rewards and quest
# progress always use the owner's positive peer ID.
func combatant(id: int) -> Dictionary:
	return necromancy.units.get(id,{}) if id < 0 else players.get(id,{})

func combatant_ids() -> Array:
	var ids := players.keys()
	if not necromancy.units.is_empty(): ids.append_array(necromancy.units.keys())
	return ids

func fire_enemy_projectile(enemy: Enemy):
	var target := combatant(enemy.swing_target)
	if target.is_empty() or target.hp <= 0 or Town.safe(target.p): return
	# Snapshot data only. Training slots are cleared together with their shots.
	var source := enemies.find(enemy)
	if source < 0: return
	var spec: Dictionary = Enemy.PROJECTILES[enemy.kind]
	var forward := Vector3(sin(enemy.facing),0,cos(enemy.facing))
	shot_number += 1
	shots[shot_number] = {"owner":0,"source":source,"kind":spec.kind,
		"p":Vector3(enemy.pos.x,spec.height,enemy.pos.y),"v":forward * float(spec.speed),
		"remaining":enemy.attack_reach(),"release":tick}
	emit_battle_sound(spec.sound,enemy.pos)

# Enemy shots fly horizontally at chest height. Test the swept segment up to
# the first wall, so even a fast arrow can hit only the first player or allied guard in its path.
func enemy_shot_hit(shot: Dictionary, start: Vector3, end: Vector3) -> bool:
	var enemy := enemies[shot.source]
	var radius := BODY_RADIUS + float(Enemy.PROJECTILES[enemy.kind].radius)
	var a := Vector2(start.x,start.z)
	var b := Vector2(end.x,end.z)
	var victim := 0
	var closest := INF
	for id in combatant_ids():
		var body := combatant(id)
		if body.hp <= 0 or Town.safe(body.p): continue
		var point: Vector2 = body.p
		var t := 0.0
		if a.distance_squared_to(point) > radius*radius:
			if a.is_equal_approx(b): continue
			t = Geometry2D.segment_intersects_circle(a,b,point,radius)
		if t < 0.0 or t > 1.0 or t >= closest: continue
		if not clear_path(a.lerp(b,t),point): continue
		victim = id
		closest = t
	if victim == 0: return false
	var actor := combatant(victim)
	receive_enemy_hit(victim,enemy,actor.p-(b-a).normalized())
	return true

func emit_blast(point: Vector2, kind: String):
	var peers := multiplayer.get_peers()
	for id in players:
		if point.distance_squared_to(players[id].p) > 30.0*30.0: continue
		if id == 1: show_blast(point,kind)
		elif id in peers: show_blast.rpc_id(id,point,kind)

@rpc("authority","unreliable")
func show_blast(point: Vector2, kind: String):
	if panel.in_session: ProjectileVisual.blast(self,point,TalentCombat.RADIUS,kind)

func projectile_target(start: Vector3, end: Vector3, ignore: Enemy = null, origin := Vector2.INF, owner_id := 0) -> Enemy:
	const HIT_RADIUS := 0.85
	var victim: Enemy
	var closest := INF
	for enemy in enemies:
		if not enemy.available_for(owner_id): continue
		if enemy == ignore or enemy.hp <= 0: continue
		var center := Vector3(enemy.pos.x,1.25,enemy.pos.y)
		if enemy.kind == "rat":
			# Forgive a level shot in close quarters, where the head is
			# already below the reticle. At distance still aim at the body.
			var source := Vector2(start.x,start.z) if origin == Vector2.INF else origin
			center.y = 0.62 + 0.24 * (1.0-smoothstep(1.7,3.0,source.distance_to(enemy.pos)))
		var nearest: Vector3
		if Enemy.uses_skeleton_model(enemy.kind) or Enemy.is_orc(enemy.kind):
			var height := OrcFoe.body_height(enemy.kind) if Enemy.is_orc(enemy.kind) else SkeletonFoe.body_height(enemy.kind == "warden")
			var feet := Vector3(enemy.pos.x,0.0,enemy.pos.y)
			var points := Geometry3D.get_closest_points_between_segments(start,end,feet + Vector3.UP * HIT_RADIUS,feet + Vector3.UP * (height - HIT_RADIUS))
			nearest = points[0]
			center = points[1]
		else:
			nearest = Geometry3D.get_closest_point_to_segment(center,start,end)
		var distance := start.distance_squared_to(nearest)
		if nearest.distance_squared_to(center) <= HIT_RADIUS*HIT_RADIUS and distance < closest:
			if not clear_path(Vector2(nearest.x,nearest.z),enemy.pos): continue
			victim = enemy
			closest = distance
	return victim

func advance_shots():
	effects.release_echoes()
	for key in shots.keys():
		var shot:Dictionary = shots[key]
		var start:Vector3 = shot.p
		var remaining: float = shot.get("remaining",INF)
		var step: Vector3 = shot.v * STEP
		# Sweep out to the weapon tip on release, including players at point-blank range.
		if shot.get("release",-1) == tick: step = step.normalized() * 1.05
		step = step.limit_length(remaining)
		var end := start + step
		var wall := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(start,end))
		if not wall.is_empty(): end = wall.position
		var hostile := shot.has("source")
		var contact_sound := "arrow_hit" if shot.get("kind","fireball") in ["arrow","orc_arrow"] else "magic_hit"
		var victim: Enemy = null if hostile else projectile_target(start,end,null,shot.get("origin",Vector2.INF),shot.owner)
		if victim:
			var technique: Dictionary = shot.get("technique",{})
			if not technique.is_empty():
				shot.damage += combat.bonus(technique,victim,shot.damage)
				if technique.power: emit_battle_sound("power_hit",victim.pos,victim.story_owner)
			match shot.get("kind","fireball"):
				"fireball": effects.fire_impact(shot,victim)
				"arrow": effects.arrow_impact(shot,victim)
				"arcane": effects.magic_hit(shot,victim)
				"ghost": deal_damage(shot.owner,victim,shot.damage,contact_sound,true)
				_: deal_damage(shot.owner,victim,shot.damage,contact_sound)
			if not technique.is_empty(): combat.landed(shot.owner,victim,technique,shot.damage,shot)
			shots.erase(key)
		elif (hostile and enemy_shot_hit(shot,start,end)) or not wall.is_empty():
			emit_battle_sound(contact_sound,Vector2(end.x,end.z))
			shots.erase(key)
		elif remaining <= step.length() + 0.0001 or not projectile_in_world(end):
			shots.erase(key)
		else:
			shot.p = end
			shot.remaining = remaining - step.length()

func projectile_in_world(point: Vector3) -> bool:
	if point.y < 0 or point.y > 4: return false
	var pos := Vector2(point.x,point.z)
	if Cellar.inside(pos): return (pos-Cellar.CENTER).abs().x <= Cellar.Layout.HALF_WIDTH and absf(pos.y-Cellar.CENTER.y) <= 10
	if Cave.inside(pos): return cave.walkable(pos)
	return preload("res://valley_layout.gd").contains(pos)

func chatting() -> bool:
	return skull_chat != null and skull_chat.visible

func open_skull_chat():
	if chatting() or equipped != Weapon.SKULL or not alive or panel.visible or scene.visible or not Chapter.companion(panel.wearer): return
	if skull_events: skull_events.silence()
	if not skull_chat:
		skull_chat = SkullChat.new()
		add_child(skull_chat)
		skull_chat.close_requested.connect(close_skull_chat)
	sprint_latched = false
	loot_inspector.hide()
	hud.location_card.hide()
	notice.hide()
	hud.belt.hide()
	hud.set_action("","")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	skull_chat.voice.set_volume(panel.prefs.option("skull_volume"))
	skull_chat.open(skull)
	get_viewport().set_input_as_handled()

func close_skull_chat():
	if not chatting(): return
	skull_chat.close()
	hud.location_card.show()
	notice.show()
	hud.belt.visible = alive
	if alive and not panel.visible and panel.in_session:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func equip(slot: Weapon):
	if slot == Weapon.SKULL and (not alive or not Chapter.companion(panel.wearer)): slot = before_skull
	if equipped != slot:
		if alive and not in_refuge and slot != Weapon.SKULL:
			if slot == Weapon.FIREBALL: soundscape.play_fx("focus",-12.0)
			else: soundscape.draw_weapon(held_item)
		if slot == Weapon.SKULL:
			before_skull = equipped
			arms.reset()
			if not skull:
				skull = SkullView.new()
				camera.add_child(skull)
			skull.set_gloves(sword.gloves_id)
			skull.draw()
		else:
			if skull_events: skull_events.silence()
			if skull: skull.hide()
			close_skull_chat()
			if alive and not in_refuge: arms.draw_weapon()
		cancel_combat()
		swing = 0
		impact_pause = 0
		strike_pending = false
	equipped = slot
	arms.visible = slot != Weapon.SKULL
	aim.visible = alive and not in_refuge and show_crosshair and slot != Weapon.SKULL
	sword.visible = alive and not in_refuge and slot == Weapon.SWORD
	held_fire.visible = alive and not in_refuge and slot == Weapon.FIREBALL
	hud.set_weapon(slot,in_refuge,alive,held_item,shown_stamina,shown_mana,panel.wearer)
	if chatting(): hud.belt.hide()

func nearby_treasure(p: Dictionary) -> String:
	if training_server or not p.has("treasures"): return ""
	for key in chests:
		if key not in p.treasures and chests[key].in_reach(p.p): return key
	return ""

func at_hearth(p: Dictionary) -> bool:
	return not training_server and p.hp > 0 and p.p.distance_to(hearth_site) <= Economy.REACH

func claim_trophy(id: int, action: String):
	var p: Dictionary = players[id]
	if not at_hearth(p): return
	var reward := Trophies.prepare(p,action)
	if reward.is_empty(): return
	var previous_gold: int = p.gold
	if not commit_loot(id,reward):
		tell_player(id,Trophies.SAVE_ERROR)
		return
	var item := action.get_slice("/",4)
	if item == "gold":
		tell_player(id,"Za trofea otrzymujesz · %d złota" % (reward.gold - previous_gold))
		return
	var title := Gear.title(item)
	if item == "potion": title = "2 mikstury zdrowia"
	tell_player(id,"Za trofea otrzymujesz · %s" % title)

# Commit both sides of the exchange together, including the claim counter.
func commit_loot(id: int, progress: Dictionary) -> bool:
	var p: Dictionary = players[id]
	var previous := {}
	for field in progress: previous[field] = p[field]
	p.merge(progress,true)
	cache_gear(id)
	if replace_character_save() == OK: return true
	p.merge(previous,true)
	cache_gear(id)
	return false

# As with other stations the client sends only the interaction, never a reward or position.
func open_treasure(id: int):
	var p: Dictionary = players[id]
	var key := nearby_treasure(p)
	if key.is_empty(): return
	var loot := Treasure.prepare(key,p)
	if loot.is_empty(): return
	if loot.has("error"):
		tell_player(id,loot.error)
		return
	if p.has("trophies"):
		loot.progress.trophies = p.trophies
		Trophies.earn(loot.progress)
	if not commit_loot(id,loot.progress):
		tell_player(id,"Nie udało się zapisać łupu. Skrzynia pozostała zamknięta.")
		return
	# Send the animation and receipt only to the owner, once the save is durable.
	loot.erase("progress")
	if id == 1: receive_treasure(p.character_id,key,loot)
	elif id in multiplayer.get_peers(): receive_treasure.rpc_id(id,p.character_id,key,loot)

@rpc("authority","reliable")
func receive_treasure(character: String, key: String, loot: Dictionary):
	if server_only or not panel.in_session or panel.wearer.get("character_id","") != character: return
	if not chests.has(key) or training_server: return
	chests[key].play(loot)
	if alive and not panel.visible: arms.gesture(&"reach")
	battle_audio.play_at("treasure",Treasure.SITES[key].p)

@rpc("any_peer","reliable")
func press_station():
	if not server_only: return
	activate_station(multiplayer.get_remote_sender_id())

func activate_station(id: int):
	if not players.has(id) or players[id].hp <= 0: return
	var actor: Dictionary = players[id]
	if portals.return_trip(id): return
	var gate := cave.portal(actor.p)
	if Chapter.campaign(actor) and gate == "Wejscie" and actor.chapel != 2 and actor.expedition.state == "idle": return
	if not gate.is_empty():
		if tick < actor.travel_after: return
		if gate == "Wejscie" and not join_cave_run(id): return
		var arrival := cave.point("Powrot") + Vector2(0,-3) if gate == "Wejscie" else cave.point("Wejscie") + Vector2(0,3)
		skills.clear_actor(id)
		combat.clear_actor(id)
		actor.p = arrival
		actor.travel_after = tick + 12
		walkers[id].position = Vector3(arrival.x,start_marker.global_position.y + BODY_CENTER,arrival.y)
		inputs[id] = Vector2.ZERO
		return
	if cave.near_ore(actor.p) and Expedition.sample_available(actor.expedition,actor.get("cave_run_id","")):
		collect_ore(id)
		return
	var found := "" if Chapter.campaign(actor) else quest_sites.nearby(actor.quests,actor.p)
	if not found.is_empty():
		actor.quests[found] += 1
		if save_gear(id) != OK:
			actor.quests[found] -= 1
			cache_gear(id)
			tell_player(id,"Serwer nie zapisał znaleziska. Spróbuj ponownie.")
			return
		tell_player(id,Quests.discovery(found,actor.quests[found]))
		return
	var site := town.nearby(actor.p)
	if Town.WAYSTONES.has(site):
		travel_stone(id,site)
		return
	if site == "Zielarka" or hearth_site.distance_to(players[id].p) <= Economy.REACH:
		var p: Dictionary = players[id]
		if p.hp != p.max_hp or p.mana != p.max_mana:
			p.hp = p.max_hp
			p.mana = p.max_mana
			save_gear(id)
			tell_player(id,"Ruta opatruje rany. Życie i mana odnowione." if site == "Zielarka" else "Odpoczywasz przy ogniu. Życie i mana odnowione.")
		elif site == "Zielarka": tell_player(id,"Ruta: Masz dość sił na drogę. Wróć, gdy będziesz potrzebować pomocy.")
		return
	if not Chapter.campaign(actor) and bell_site.distance_to(players[id].p) <= Journey.BELL_REACH:
		ring_chapel_bell(id)
		return
	if not training_server:
		open_treasure(id)
		return
	if tick < spawn_lock: return
	var site_data := Training.nearby(actor.p)
	if site_data.is_empty(): return
	var origin := Vector2(training_marker.global_position.x,training_marker.global_position.z)
	var group: Array = site_data.foes
	var offsets: Array = Training.FORMATIONS[group.size()]
	for key in shots.keys():
		if shots[key].get("source",-1) >= training_index: shots.erase(key)
	skills.rain.clear()
	skills.echoes.clear()
	enemies.resize(training_index)
	for i in group.size():
		enemies.append(Enemy.new(group[i],origin + Vector2(offsets[i]),true))
	actor.hp = actor.max_hp
	actor.mana = actor.max_mana
	actor.stamina = float(actor.max_stamina)
	save_gear(id)
	spawn_lock = tick + 20

func collect_ore(id: int):
	var p: Dictionary = players[id]
	if not Expedition.sample_available(p.expedition,cave_run.get("id","")): return
	if "iron_sample" in p.owned:
		tell_player(id,"Masz już próbkę rudy. Dobromir odkupi ją za 4 złota.")
		return
	var free := Bag.first_free(p.bag)
	if free.is_empty():
		tell_player(id,"Zwolnij jedno miejsce w plecaku na próbkę rudy.")
		return
	p.bag[free] = "iron_sample"
	p.owned.append("iron_sample")
	p.expedition.ore_taken = true
	if save_gear(id) != OK:
		p.bag.erase(free)
		p.owned.erase("iron_sample")
		p.expedition.ore_taken = false
		cache_gear(id)
		tell_player(id,"Nie udało się zapisać próbki. Spróbuj ponownie.")
		return
	emit_battle_sound("mine",p.p)
	tell_player(id,"Ruda z wyrobiska trafia do plecaka. Dobromir zapłaci za nią 4 złota.")

@rpc("any_peer","reliable")
func request_waypoint(source: String, destination: String):
	if server_only and not destination.is_empty():
		travel_stone(multiplayer.get_remote_sender_id(),source,destination)

@rpc("authority","reliable")
func offer_waypoints(source: String, destinations: Array):
	# The reply can arrive after the player moved away or opened another screen.
	if server_only or not panel.in_session or panel.visible or scene.visible or chatting(): return
	if not alive or nearby_site != source or not Town.WAYSTONES.has(source): return
	panel.open_waypoints(source,destinations)
	panel.show()

func travel_stone(id: int, site: String, destination := ""):
	if not players.has(id) or not Town.WAYSTONES.has(site): return
	var p: Dictionary = players[id]
	if p.hp <= 0 or tick < p.travel_after or town.nearby(p.p) != site: return
	var known: Array = p.waystones
	if not destination.is_empty():
		if site not in known or destination == site: return
		if not Town.WAYSTONES.has(destination) or destination not in known: return
	for foe in enemies:
		if foe.hp > 0 and (necromancy.owns(id,foe.target) or foe.strike_at > 0 and necromancy.owns(id,foe.swing_target)):
			tell_player(id,"Zgub pościg, aby użyć kamienia.")
			return
	if site not in known:
		var updated := known.duplicate()
		updated.append(site)
		var previous_trophies: Dictionary = p.get("trophies",{})
		Trophies.earn(p)
		p.waystones = updated
		p.mill_known = "KamienMlyna" in updated
		if save_gear(id) != OK:
			p.waystones = known
			if p.has("trophies"): p.trophies = previous_trophies
			p.mill_known = "KamienMlyna" in known
			cache_gear(id)
			tell_player(id,"Nie udało się zapisać odkrycia. Dotknij kamienia ponownie.")
			return
		p.travel_after = tick + 12
		tell_player(id,"Odkryto kamień: %s. Użyj go ponownie, by podróżować." % Town.WAYSTONES[site])
		return
	if destination.is_empty():
		# Using a known stone always previews the network, even with one exit.
		# A separate click goes through every proximity and pursuit check again.
		var options := known.duplicate()
		options.erase(site)
		if id == 1: offer_waypoints(site,options)
		elif id in multiplayer.get_peers(): offer_waypoints.rpc_id(id,site,options)
		return
	skills.clear_actor(id)
	combat.clear_actor(id)
	p.p = town.point(destination) + Vector2(0,1.45)
	walkers[id].position = Vector3(p.p.x,start_marker.global_position.y + BODY_CENTER,p.p.y)
	inputs[id] = Vector2.ZERO
	p.travel_after = tick + 24
	tell_player(id,Town.WAYSTONES[destination])

func submit_action(action: Action, direction := Vector2.ZERO):
	if not multiplayer.has_multiplayer_peer(): return
	if multiplayer.is_server():
		perform_input(1,action,yaw,pitch,direction)
	elif multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		combat_input.rpc_id(1,action,yaw,pitch,direction)

func cancel_combat():
	if drawing or guard_down or strike_pending:
		submit_action(Action.CANCEL)
		swing = 0
	drawing = false
	strike_pending = false
	guard_down = false
	charge = 0.0
	guard_pose = 0.0
	step_pose = 0.0
	power_swing = false
	reaction = 0.0

func move_input() -> Vector2:
	return Vector2(
		int(Input.is_key_pressed(Bindings.active.right))-int(Input.is_key_pressed(Bindings.active.left)),
		int(Input.is_key_pressed(Bindings.active.backward))-int(Input.is_key_pressed(Bindings.active.forward))
	).limit_length().rotated(-yaw)

func combat_mouse(event: InputEventMouseButton):
	if equipped == Weapon.SKULL:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT: open_skull_chat()
		return
	if event.button_index not in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]: return
	if event.pressed: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if in_refuge: return
	if event.button_index == MOUSE_BUTTON_RIGHT:
		if event.pressed:
			if guard_down or panel.wearer.get("defense_ticks",0) > 0: return
			if shown_stamina < Style.defense_cost(profession):
				receive_notice(Style.note(profession,"stamina"),true)
				return
			cancel_combat()
			swing = 0
			guard_down = true
			if profession in ["rogue","ranger"]: step_pose = 0.25
			submit_action(Action.DEFEND,move_input())
		elif guard_down:
			guard_down = false
			submit_action(Action.LOWER)
		return
	if event.pressed:
		if drawing or strike_pending or swing*swing_seconds > 0.19: return
		if guard_down:
			guard_down = false
			submit_action(Action.LOWER)
		drawing = true
		charge = 0.0
		charge_delay = maxf(swing*swing_seconds,panel.wearer.get("recovery_ticks",0)*STEP)
		submit_action(Action.SPELL if equipped == Weapon.FIREBALL else Action.DRAW)
	elif drawing:
		drawing = false
		power_swing = charge >= 1.0
		charge = 0.0
		swing_seconds = (12 if equipped == Weapon.FIREBALL else WeaponData.stats(held_item).ticks)*STEP
		swing = 1.0
		reverse_swing = not reverse_swing
		strike_pending = true

func _input(event):
	if server_only: return
	if scene and scene.visible:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_ESCAPE: scene.cancel()
			elif event.keycode == Bindings.active.interact: scene.advance()
			elif scene.evidence.visible and event.keycode in [KEY_1,KEY_2,KEY_3]:
				scene.evidence.inspect(event.keycode-KEY_1)
			elif event.keycode in [KEY_ENTER,KEY_SPACE]:
				if scene.evidence.visible and get_viewport().gui_get_focus_owner() in scene.evidence.cards: return
				scene.advance()
			else: return
			get_viewport().set_input_as_handled()
		return
	if chatting():
		if event is InputEventKey and event.keycode == KEY_ESCAPE and event.pressed and not event.echo:
			if skull_chat.memories.visible: skull_chat.toggle_memory()
			else: close_skull_chat()
			get_viewport().set_input_as_handled()
		return
	if panel and panel.loading:
		if panel.loading.preview and event is InputEventKey and event.pressed and not event.echo:
			match event.keycode:
				KEY_ESCAPE: panel.close_loading()
				KEY_LEFT: panel.loading.set_plate(panel.loading.scene_index-1)
				KEY_RIGHT: panel.loading.set_plate(panel.loading.scene_index+1)
				_: return
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.keycode != KEY_ESCAPE and panel.merchant and panel.merchant.search.has_focus():
		return
	if event is InputEventKey and event.keycode == KEY_T and event.pressed and not event.echo and alive:
		if panel.tree_panel: resume_game()
		else:
			panel.open_talents()
			panel.show()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.keycode == KEY_J and event.pressed and not event.echo and alive:
		if panel.journal_open: resume_game()
		else:
			panel.open_journal()
			panel.show()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.keycode == KEY_M and event.pressed and not event.echo and alive:
		if panel.map_open: resume_game()
		else:
			panel.open_map()
			panel.show()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.keycode in [KEY_I,KEY_C] and event.pressed and not event.echo and alive:
		var want_stats: bool = event.keycode == KEY_C
		if panel.inventory_open and not panel.shop_open and panel.stats_open == want_stats: resume_game()
		elif not panel.visible or panel.session_actions or panel.inventory_open or panel.map_open or panel.tree_panel:
			panel.inventory(false,want_stats)
			panel.show()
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
		get_viewport().set_input_as_handled()
		return
	if panel.visible or not alive: return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == Bindings.active.skull:
			if not Chapter.companion(panel.wearer): return
			equip(before_skull if equipped == Weapon.SKULL else Weapon.SKULL)
			get_viewport().set_input_as_handled()
			return
		if toggle_sprint and event.keycode == Bindings.active.sprint:
			sprint_latched = not sprint_latched
			return
		if event.keycode == Bindings.active.route:
			if not panel.journal_entries.has(panel.tracked_npc):
				receive_notice("Wybierz zadanie do śledzenia w dzienniku [J].")
			else:
				var active := quest_path.toggle(panel)
				hud.set_route(active)
				panel.quest_audio.turn()
				receive_notice("Szlak do celu · 6 s" if active else "Szlak do celu wyłączony.",true)
			get_viewport().set_input_as_handled()
			return
		if event.keycode == Bindings.active.potion:
			use_item.rpc_id(1,"potion")
			return
		if event.keycode == Bindings.active.interact:
			if Portal.available(panel.wearer):
				arms.gesture(&"reach")
				if multiplayer.is_server(): activate_station(1)
				else: press_station.rpc_id(1)
				return
			if equipped == Weapon.SKULL:
				open_skull_chat()
				return
			var location := Vector2(camera.position.x,camera.position.z)
			var story_action := chapter.interaction(panel.wearer)
			if story_action != Chapter.NONE and Story.npc(story_action).is_empty():
				begin_scene(story_action)
				return
			if nearby_site == "Schowek" or Quests.JOBS.has(nearby_site):
				if nearby_site == "Schowek":
					play_battle_sound("chest",location)
					panel.open_vault()
				else: panel.open_dialogue(nearby_site)
				panel.show()
				return
			var at_chest := training_server and Economy.CHEST.distance_to(location) <= Economy.REACH
			if at_chest or Economy.SHOP.distance_to(location) <= Economy.REACH:
				if at_chest: play_battle_sound("chest",location)
				panel.inventory(true,false,at_chest)
				panel.show()
				return
			var hero := panel.wearer
			var entry := field_record(hero)
			if not entry.is_empty():
				cancel_combat()
				sprint_latched = false
				if skull_events: skull_events.silence()
				arms.gesture(&"reach")
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
				hud.set_action("","")
				hud.hide()
				panel.quest_audio.turn()
				scene.read_record(entry,hero.trakt_step)
				get_viewport().set_input_as_handled()
				return
			if not hero.is_empty() and not world_action(hero).is_empty() and nearby_treasure(hero).is_empty():
				var pull: bool = not Chapter.campaign(hero) and hero.chapel == 1 and bell_site.distance_to(location) <= Journey.BELL_REACH
				arms.gesture(&"pull" if pull else &"reach")
			if multiplayer.is_server(): activate_station(1)
			else: press_station.rpc_id(1)
			if not hero.is_empty() and at_hearth(hero) and Trophies.count(hero) >= Trophies.COSTS[0]:
				panel.open_trophies()
				panel.show()
				get_viewport().set_input_as_handled()
		if event.keycode == Bindings.active.weapon: equip(Weapon.SWORD)
		if event.keycode == Bindings.active.fireball: equip(Weapon.FIREBALL)
		if event.keycode == Bindings.active.skill and equipped != Weapon.SKULL: request_skill()
	if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		yaw-=event.relative.x*sensitivity
		pitch=clampf(pitch-event.relative.y*sensitivity*y_sign,-1.2,1.2)
	if event is InputEventMouseButton: combat_mouse(event)

func _physics_process(dt):
	if not multiplayer.has_multiplayer_peer() or multiplayer.multiplayer_peer.get_connection_status()!=MultiplayerPeer.CONNECTION_CONNECTED: return
	if not server_only and hud.visible:
		if alive and not chatting() and not drop_nodes.is_empty(): loot_inspector.inspect_world(camera,drop_nodes)
		elif loot_inspector.visible: loot_inspector.hide()
	elapsed+=dt
	if elapsed<STEP: return
	elapsed-=STEP
	if alive:
		var blocked := panel.visible or chatting() or scene.visible
		var direction := Vector2.ZERO if blocked else move_input()
		var sprint := not blocked and (sprint_latched if toggle_sprint else Input.is_key_pressed(Bindings.active.sprint))
		# This protocol flag only tells other clients to hide the held weapon.
		var sheathed := equipped != Weapon.SWORD
		if multiplayer.is_server():
			inputs[1]=direction
			players[1].sprint=sprint
			players[1].fireball_in_hand = sheathed
			players[1].facing=wrapf(yaw + PI,-PI,PI)
		else: move.rpc_id(1,direction,sprint,yaw,sheathed)
	if not multiplayer.is_server(): return
	tick+=1
	for id in players:
		chapter.tick_wave(id)
		var p:Dictionary=players[id]
		if p.hp<=0: continue
		if tick % 60 == 0: p.mana = mini(p.max_mana,p.mana + Economy.mana_regen(p))
		combat.advance(id,p)
		var running: bool = p.sprint and inputs[id] != Vector2.ZERO and p.stamina >= 0.25 and combat.sprint_allowed(id)
		if running:
			p.stamina -= Economy.sprint_cost(p)
			p.rest_until = tick + 20
		elif tick >= p.rest_until and (not p.sprint or inputs[id] == Vector2.ZERO):
			Economy.restore_stamina(p,0.22)
		var speed := 4.0
		if running: speed = Economy.sprint_speed(p)
		var walker: CharacterBody3D = walkers[id]
		walker.position = Vector3(p.p.x,start_marker.global_position.y + BODY_CENTER,p.p.y)
		var step := combat.movement(id,p,inputs[id]*STEP*speed)
		walker.move_and_collide(Vector3(step.x,0,0))
		walker.move_and_collide(Vector3(0,0,step.y))
		var resolved := Vector2(walker.position.x,walker.position.z)
		if Cave.inside(p.p) and not cave.walkable(resolved):
			resolved = p.p
			walker.position = Vector3(resolved.x,start_marker.global_position.y + BODY_CENTER,resolved.y)
		# Use the distance allowed by collisions so pushing into a wall looks stationary.
		if resolved.distance_squared_to(p.p) < 0.0001:
			p.motion = &"idle"
		else:
			p.motion = &"run" if running else &"walk"
		p.p = resolved
	skills.advance()
	necromancy.advance()
	for enemy in enemies: advance_enemy(enemy)
	advance_shots()
	collect_drops()
	if players.is_empty(): return
	# Send visual data once per frame. Talent modifiers and charge metadata
	# stay on the server even when several players share a projectile.
	visible_shots.clear()
	for key in shots:
		var shot: Dictionary = shots[key]
		visible_shots[key] = {"p":shot.p,"kind":shot.get("kind","fireball"),"v":shot.v,
			"weapon":shot.get("weapon",""),"cursed":shot.get("cursed",false)}
	var encounter_state := enemy_snapshot()
	var public := public_players()
	for id in players: send_view(id,public,encounter_state)

func public_players() -> Dictionary:
	var public := {}
	for id in players:
		var actor: Dictionary = players[id]
		public[id] = {"p":actor.p,"model":actor.model,"hp":actor.hp,"max_hp":actor.max_hp,"name":actor.name,
			"facing":actor.facing,"motion":actor.gesture if tick < actor.gesture_until else actor.motion,
			"attack_serial":actor.attack_serial,
			"melee_weapon":Gear.base(actor.get("melee_weapon","")),
			"head":Gear.base(actor.get("head","")),"legs":Gear.base(actor.get("legs","")),
			"armor":Gear.base(actor.get("armor","")),"gloves":Gear.base(actor.get("gloves","")),
			"charm":Gear.base(actor.get("charm","")),
			"offhand":WeaponData.compatible_offhand(actor.get("melee_weapon",""),actor.get("offhand","")),
			"weapon_drawn":actor.hp > 0 and not actor.fireball_in_hand and not Town.safe(actor.p)}
	necromancy.snapshot(public)
	return public

func send_view(id: int, public: Dictionary, encounters: Array):
	if id != 1:
		# Each view is a full snapshot, including the equipped models. If the
		# previous one hasn't drained, leave room for reliable messages and
		# send the latest state on the next tick that can accept it.
		var socket: WebSocketPeer = multiplayer.multiplayer_peer.get_peer(id)
		if not socket or socket.get_ready_state() != WebSocketPeer.STATE_OPEN: return
		if socket.get_current_outbound_buffered_amount() > 0: return
	var view := public.duplicate()
	var actor: Dictionary = players[id]
	view[id] = actor.duplicate()
	portals.snapshot(id,view[id])
	effects.snapshot(view[id])
	necromancy.private_snapshot(view[id],public[id])
	skills.snapshot(view[id])
	combat.snapshot(id,view[id])
	view[id].recovery_ticks = maxi(0,maxi(actor.next,actor.cast)-tick)
	# Keep the spawn watermark even when a far-away pile is omitted.
	view[id].drop_serial = drop_serial
	if Chapter.campaign(actor):
		encounters = chapter.for_viewer(id,encounters)
	var loot := nearby_drops(actor.p)
	if id == 1:
		draw_state(view,encounters,visible_shots,loot)
		return
	if compact_peers.has(id):
		var packet := Snapshot.pack(view,encounters,visible_shots,loot)
		if not packet.is_empty():
			draw_state.rpc_id(id,packet)
			return
	draw_state.rpc_id(id,view,encounters,visible_shots,loot)

func enemy_snapshot() -> Array:
	var result := []
	for enemy in enemies:
		if not enemy.story_owner: result.append(enemy.snapshot(tick))
	return result

# Unseen camps repopulate; a party sorting drops won't have enemies appear at its feet.
func surface_spawn_clear(enemy: Enemy) -> bool:
	var radius := Enemy.notice_radius(enemy.kind) + 1.5
	for p in players.values():
		if p.hp > 0 and enemy.home.distance_squared_to(p.p) <= radius * radius:
			return false
	return true

# Alerted fighters never relay the call to another group or through a wall.
func alert_pack(enemy: Enemy, target: int, point: Vector2):
	if not enemy.patrol or enemy.patrol.pack.is_empty() or Town.safe(point): return
	for ally in enemies:
		if ally == enemy or ally.hp <= 0 or ally.target or not ally.patrol: continue
		if ally.patrol.pack != enemy.patrol.pack or ally.patrol.returning: continue
		if ally.pos.distance_to(enemy.pos) > Enemy.Patrol.ALERT_RANGE: continue
		if ally.pos.distance_to(point) > CHASE_RADIUS or not ally.patrol.in_bounds(point): continue
		if clear_path(ally.pos,enemy.pos) and clear_path(ally.pos,point):
			ally.target = target

func surface_approach(enemy: Enemy, goal: Vector2, step: float) -> Vector2:
	var forward := enemy.pos.direction_to(goal)
	var separation := Vector2.ZERO
	if enemy.target != 0:
		for other in enemies:
			if other == enemy or other.hp == 0 or other.target != enemy.target: continue
			var away := enemy.pos - other.pos
			var space := away.length()
			if space >= 1.15: continue
			var normal := away / space if space > 0.001 else other.home.direction_to(enemy.home)
			separation += normal * (1.15 - space)
	var bearing := (forward + separation * 1.6).normalized()
	var travel := minf(step,enemy.pos.distance_to(goal))
	var dest := enemy.pos + bearing * travel
	if enemy_navigation.clear(enemy.pos,dest): return dest
	# Slide along a fence or cart, retaining a component toward the player.
	for turn: float in [PI / 4,-PI / 4,PI / 2,-PI / 2]:
		dest = enemy.pos + forward.rotated(turn) * travel
		if enemy_navigation.clear(enemy.pos,dest): return dest
	return enemy.pos

func advance_enemy(enemy: Enemy):
	var patrol := enemy.patrol
	if patrol: patrol.walking = false
	if not enemy.bleeds.is_empty(): effects.advance_wounds(enemy,enemy.bleeds)
	if not enemy.poisons.is_empty(): effects.advance_wounds(enemy,enemy.poisons)
	if enemy.hp == 0:
		if not enemy.story_owner and enemy.cave_id.is_empty() and tick >= enemy.respawn_at and (enemy.training or surface_spawn_clear(enemy)):
			enemy.respawn()
		return
	if enemy.channel_until > tick: return
	if tick < enemy.stagger_until:
		enemy.motion = "hurt"
		return
	if enemy.strike_at > 0:
		if not enemy.locks_aim():
			var victim := combatant(enemy.swing_target)
			if not victim.is_empty(): enemy.face(victim.p - enemy.pos)
		if tick < enemy.strike_at:
			enemy.motion = "windup"
			return
		resolve_enemy_strike(enemy)
		return
	var target := enemy.target
	var body := combatant(target)
	if body.is_empty() or body.hp <= 0 or Town.safe(body.p) or enemy.pos.distance_to(body.p) > CHASE_RADIUS:
		target = 0
	if target and patrol and (not patrol.in_bounds(body.p) or not patrol.in_bounds(enemy.pos)):
		target = 0
		patrol.returning = not patrol.trail.is_empty()
	if target == 0 and not (patrol and patrol.returning):
		var radius := Enemy.notice_radius(enemy.kind)
		var nearest_squared := radius * radius
		for id in combatant_ids():
			if enemy.story_owner and not necromancy.owns(enemy.story_owner,id): continue
			var candidate := combatant(id)
			var distance_squared := enemy.pos.distance_squared_to(candidate.p)
			if distance_squared > nearest_squared or candidate.hp <= 0 or Town.safe(candidate.p): continue
			if patrol and not patrol.in_bounds(candidate.p): continue
			if clear_path(enemy.pos,candidate.p):
				target = id
				body = candidate
				nearest_squared = distance_squared
	if target and target != enemy.target: alert_pack(enemy,target,body.p)
	enemy.target = target
	var goal: Vector2 = body.p if target else enemy.home
	var distance := enemy.pos.distance_to(goal)
	var reach := enemy.attack_reach()
	enemy.motion = "idle"
	if target and distance <= reach and clear_path(enemy.pos,goal):
		enemy.face(goal - enemy.pos)
		if tick >= enemy.next_attack:
			enemy.swing_target = target
			combat.engage(target)
			enemy.strike_at = tick + (Enemy.OVERSEER_WINDUP if enemy.is_overseer() else int(Enemy.WINDUP[enemy.kind]))
			enemy.motion = "windup"
			return
	elif (distance > 0.01 or patrol) and tick >= maxi(enemy.freeze_until,enemy.pinned_until):
		var running := target != 0 and distance > 2.5
		var step := STEP * float(Enemy.SPEED[enemy.kind])
		if tick < enemy.chill_until: step *= 0.5
		var dest: Vector2
		if not target and patrol:
			dest = patrol.advance(enemy_navigation,enemy.pos,step,tick)
		elif Cave.inside(enemy.home):
			var waypoint := goal if enemy_navigation.clear(enemy.pos,goal) else cave.route_point(enemy.pos,goal)
			dest = enemy.pos.move_toward(waypoint,step * (1.8 if running else 1.15))
			if not enemy_navigation.clear(enemy.pos,dest): dest = enemy.pos
		else:
			if patrol: goal = patrol.pursue(enemy_navigation,enemy.pos,goal,tick)
			dest = surface_approach(enemy,goal,step * (1.8 if running else 1.15))
		if dest != enemy.pos and not Town.safe(dest):
			if target and patrol: patrol.remember(enemy_navigation,enemy.pos,dest)
			enemy.face(dest - enemy.pos)
			enemy.pos = dest
			enemy.motion = "run" if running else "walk"
	if tick < enemy.attack_until: enemy.motion = "attack"
	if tick < enemy.hurt_until: enemy.motion = "hurt"

func resolve_enemy_strike(enemy: Enemy):
	enemy.strike_at = 0
	enemy.motion = "attack"
	enemy.attack_until = tick + 6
	enemy.next_attack = tick + Enemy.COOLDOWN[enemy.kind]
	if Enemy.PROJECTILES.has(enemy.kind):
		fire_enemy_projectile(enemy)
		return
	if enemy.story_step == 22: enemy.next_attack += 10
	elif enemy.kind == "warden" and enemy.hp <= Enemy.HEALTH.warden / 2:
		enemy.next_attack -= 12
	var victims := combatant_ids() if enemy.kind == "warden" or enemy.is_overseer() else [enemy.swing_target]
	for id in victims:
		if enemy.story_owner and not necromancy.owns(enemy.story_owner,id): continue
		var p := combatant(id)
		if p.is_empty(): continue
		if p.hp <= 0 or Town.safe(p.p): continue
		if enemy.pos.distance_to(p.p) > enemy.attack_reach():
			if id == enemy.swing_target: combat.avoided(id,enemy)
			continue
		if enemy.locks_aim() and not enemy.is_overseer():
			var forward := Vector2(sin(enemy.facing),cos(enemy.facing))
			if forward.dot(p.p - enemy.pos) < 0:
				combat.avoided(id,enemy)
				continue
		if not clear_path(enemy.pos,p.p): continue
		receive_enemy_hit(id,enemy)

func receive_enemy_hit(id: int, enemy: Enemy, origin := Vector2.INF):
	var raw := int(Enemy.DAMAGE[enemy.kind]) + ceili(enemy.expedition_tier * 0.5)
	if enemy.story_step == 22: raw = 2
	if enemy.story_step == 21: raw = 1
	if id < 0:
		necromancy.hit(id,raw)
		return
	var p: Dictionary = players[id]
	if tick < p.get("shield_until",0):
		skills.shield_hit(id,p,enemy)
		emit_battle_sound("block",p.p,enemy.story_owner)
		return
	var incoming := maxi(1,raw - Economy.defense(p))
	var damage := combat.mitigate(id,p,enemy.pos if origin == Vector2.INF else origin,incoming)
	if damage <= 0 or effects.evaded(id,enemy): return
	if damage == incoming and damage < maxi(1,raw - Economy.armor_defense(p)):
		emit_battle_sound("block",p.p,enemy.story_owner)
	if not effects.survive(id,p,damage): p.hp = maxi(0,p.hp-damage)
	if p.hp == 0:
		chapter.retry_defense(p)
		necromancy.dismiss(id)
		skills.clear_actor(id)
		combat.clear_actor(id)
		effects.clear_actor(id)
	save_gear(id)

@rpc("authority","unreliable_ordered")
func draw_state(payload: Variant,encounters:Array = [],projectiles:Dictionary = {},visible_drops:Dictionary = {}):
	if payload is PackedByteArray:
		var parts := Snapshot.unpack(payload)
		if parts.is_empty(): return
		apply_view(parts[0],parts[1],parts[2],parts[3])
	elif payload is Dictionary:
		apply_view(payload,encounters,projectiles,visible_drops)

func apply_view(state:Dictionary,encounters:Array,projectiles:Dictionary,visible_drops:Dictionary):
	var me:int=multiplayer.get_unique_id()
	if not state.has(me): return
	var p: Dictionary = state[me]
	var entering := not panel.in_session
	if entering and (not p.has_all(Chapter.PROGRESS) or p.get("quest_schema",1) != QUEST_SCHEMA or p.get("talent_schema",1) != Talents.SCHEMA or not p.has_all(["chapel","story_accepted","quests","training_ranks","expedition","cave_size","cave_remaining","cave_tier","talents","class_id","dexterity","max_stamina"])):
		reset_menu("Zaktualizuj i uruchom ponownie serwer Traktu.")
		return
	if entering and (entering_character.is_empty() or p.character_id != entering_character): return
	loot_inspector.wearer = p
	var below := Cave.inside(p.p)
	var leaving_mine := Cave.inside(Vector2(camera.position.x,camera.position.z)) and not below and cave.point("Wejscie").distance_to(p.p) < 5
	cave.present(camera,below)
	var seconds: int = p.get("return_seconds",0)
	portal.sync(seconds)
	if not entering and seconds > 0 and not panel.wearer.has("return_seconds"):
		if panel.inventory_open: resume_game()
		arms.gesture(&"reach")
		play_battle_sound("magic_hit",p.p)
	var indoors := Cellar.inside(p.p)
	town.get_parent().set_surface_visible(not below and not indoors)
	var active_story: bool = Chapter.campaign(p)
	if active_story:
		sites.visible = not below and not indoors
		cellar.present(indoors,p.trakt_step >= 13 and p.trakt_step <= 24,p.seals,Chapter.companion(p))
		sites.present(p.trakt_step,p.count)
		var objective_point := chapter.goal(p,encounters)
		goal_marker.position = Vector3(objective_point.x,0,objective_point.y)
		goal_marker.set_meta(&"trakt_step",p.trakt_step)
	else:
		sites.hide()
	if not training_server and p.has("treasures"):
		for key in chests:
			var chest: TreasureChest = chests[key]
			if entering: chest.restore(key in p.treasures)
			chest.present(p.p,below)
	var eye := Vector3(p.p.x,start_marker.global_position.y + EYE_HEIGHT,p.p.y)
	var snap: bool = entering or (not alive and p.hp > 0) or camera.position.distance_squared_to(eye) > 400
	track_motion(camera,eye,snap)
	if snap:
		camera.reset_physics_interpolation()
		yaw = 2.55 if leaving_mine else 0.0
		pitch = 0.0
		camera.rotation = Vector3.ZERO
		if entering or (not panel.visible and not chatting()):
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if p.hp > 0 else Input.MOUSE_MODE_VISIBLE
	if entering: newest_drop_seen = p.get("drop_serial",0)
	sync_drops(visible_drops,below)
	newest_drop_seen = maxi(newest_drop_seen,p.get("drop_serial",0))
	enemy_view.sync_enemies(encounters,camera,show_ranges,true)
	summon_view.sync(state,camera,me)
	if entering:
		connect_deadline = 0
		entering_character = ""
		skull_memory.bind(endpoint,account.text.strip_edges(),p.character_id,training_server,p.trakt_step)
		panel.in_session = true
		panel.prefs.set_value("game","last_character",p.character_id)
		panel.prefs.save(panel.PATH)
		status.text = ""
		panel.hide()
		panel.home()
	if skill_hint and p.get("skill_cooldown",0) > panel.wearer.get("skill_cooldown",0):
		skill_hint = false
		notice_until = 0
		notice.text = ""
	if not entering and not panel.visible and p.hp > 0 and equipped != Weapon.SKULL and not panel.wearer.is_empty():
		var old := panel.wearer
		if p.potions < old.get("potions",0): arms.gesture(&"potion")
		elif p.get("skill_cooldown",0) > old.get("skill_cooldown",0): arms.gesture(&"skill")
		elif p.get("pickup_at",0) > old.get("pickup_at",0): arms.gesture(&"pickup")
	profession = Classes.id(p)
	power_hit = p.get("power_hit",false)
	reaction = float(p.get("reaction_ticks",0))/6.0
	if not entering and p.hp < previous_hp: flinch = 0.21
	previous_hp = p.hp
	if not entering and int(p.hits) > last_hits:
		flash = 0.23
		if hit_stop and swing > 0 and equipped == Weapon.SWORD and WeaponData.stats(held_item).kind == "melee":
			impact_pause = 0.065 if power_hit else 0.035
	last_hits = p.hits
	var was_armed := alive and not in_refuge
	alive=p.hp>0
	in_refuge = Town.safe(p.p)
	soundscape.sync(p,encounters,indoors,below,in_refuge,not panel.visible and not scene.visible and not chatting(),panel.shop_open)
	if not alive: arms.reset()
	elif not in_refuge and not was_armed and equipped != Weapon.SKULL: arms.draw_weapon()
	if not alive or in_refuge: cancel_combat()
	elif guard_down and p.get("combat_note","") in ["break","stamina"] and not p.get("guarding",false):
		guard_down = false
	shown_stamina = p.stamina
	shown_mana = p.mana
	var item := Gear.base(p.get("melee_weapon",""))
	var offhand := WeaponData.compatible_offhand(item,p.get("offhand",""))
	sword.set_gloves(Gear.base(p.get("gloves","")))
	if skull and skull.gloves_id != sword.gloves_id: skull.set_gloves(sword.gloves_id)
	if held_item != item or held_offhand != offhand:
		cancel_combat()
		held_item = item
		held_offhand = offhand
		sword.set_weapon(item,offhand)
		if equipped == Weapon.SWORD and alive and not in_refuge: arms.draw_weapon()
		swing_seconds = WeaponData.stats(item).ticks * STEP
		swing = 0
		impact_pause = 0
		strike_pending = false
	if panel.trophy_page:
		if not alive or (not panel.trophy_page.preview_only and not at_hearth(p)): resume_game()
		elif panel.trophy_page.serial != p.trophies.round:
			resume_game()
			soundscape.play_fx("coin" if p.gold > panel.wearer.gold else "pack",-9.0)
	panel.update_inventory(p)
	hud.slots[4].visible = Chapter.companion(p)
	if not alive and scene.visible: scene.end(false)
	hud.set_recovery(p.get("recovery_ticks",0),STEP)
	equip(equipped)
	var local_shots := {}
	for key in projectiles:
		var point: Vector3 = projectiles[key].p
		if Cave.inside(Vector2(point.x,point.z)) != below: continue
		local_shots[key] = true
		if not shot_nodes.has(key):
			var visual := ProjectileVisual.create(projectiles[key])
			add_child(visual)
			visual.position = point
			shot_nodes[key] = visual
		track_motion(shot_nodes[key],point)
	for key in shot_nodes.keys():
		if not local_shots.has(key):
			motion_steps.erase(shot_nodes[key])
			shot_nodes[key].queue_free()
			shot_nodes.erase(key)
	for id in figures.keys():
		# A peer may re-enter with a different appearance between snapshots.
		if not state.has(id) or Cave.inside(state[id].p) != below or figures[id].get_meta("model") != state[id].model:
			motion_steps.erase(figures[id])
			figures[id].queue_free()
			figures.erase(id)
	for id in state:
		if id == me or Cave.inside(state[id].p) != below: continue
		var other: Dictionary = state[id]
		var at := Vector3(other.p.x,start_marker.global_position.y,other.p.y)
		var heading: float = other.get("facing",PI)
		var body: Node3D = figures.get(id)
		if body == null:
			if not People.ready_to_show(other.model): continue
			body = People.spawn(other.model)
			body.position = at
			body.rotation.y = heading
			body.set_meta("model",other.model)
			body.set_meta("plate_offset",1.85)
			add_child(body)
			figures[id] = body
			hud.make_plate(body,Color("#69ab8c"))
		track_motion(body,at,body.position.distance_squared_to(at) > 400)
		body.set_meta("facing",heading)
		var living: bool = other.hp > 0
		if body.visible != living:
			body.visible = living
			body.process_mode = Node.PROCESS_MODE_INHERIT if living else Node.PROCESS_MODE_DISABLED
		var item_id: String = other.get("melee_weapon","")
		var pose: StringName = other.get("motion",&"idle") if living else &"idle"
		var drawn: bool = other.get("weapon_drawn",pose == &"melee")
		var grip_changed: bool = item_id != body.get_meta("weapon_id","")
		People.set_weapon(body,item_id,drawn,other.get("offhand",""))
		People.set_outfit(body,other)
		var serial: int = other.get("attack_serial",0)
		var new_attack: bool = serial != body.get_meta("attack_serial",serial) and pose in [&"melee",&"cast",&"shoot"]
		body.set_meta("attack_serial",serial)
		if new_attack or grip_changed or body.get_meta("motion",&"") != pose:
			body.set_meta("motion",pose)
			People.animate(body,pose,new_attack)
		var plate = body.get_meta("plate")
		if plate.actor_name != other.name: plate.actor_name = other.name
		plate.update_health(other.hp,other.max_hp)
	nearby_site = town.nearby(p.p)
	if not panel.waypoint_source.is_empty() and (nearby_site != panel.waypoint_source or not alive): resume_game()
	town.greet_players(state)
	town.show_waystones(p.get("waystones",["KamienOsady"]))
	if not panel.dialog_npc.is_empty() and (nearby_site != panel.dialog_npc or not alive): resume_game()
	var journal: Dictionary = Chapter.state(p) if active_story else p.quests
	if entering or panel.quest_states != journal or panel.expedition != p.expedition or panel.story_stage != p.chapel or panel.story_accepted != p.story_accepted:
		town.show_jobs(journal,p.expedition,p.chapel,p.story_accepted)
		quest_sites.display({} if active_story else p.quests)
	panel.sync_quests(journal,p.chapel,p.character_id,p.expedition,p.cave_size,p.story_accepted)
	quest_path.sync(panel,p,encounters)
	hud.set_route(quest_path.enabled)
	panel.update_map(p,yaw)
	if panel.map_open and panel.waypoint_source.is_empty():
		if below: panel.chart.mark_cave_enemies(encounters)
		else: panel.chart.mark_surface_enemies(encounters)
	if panel.vault_open:
		if nearby_site == "Schowek" and alive: panel.refresh_vault(p)
		else: resume_game()
	var title := ""
	var objective := ""
	if active_story and panel.tracked_npc == "Zepsucie":
		title = Story.title(p.trakt_step)
		objective = Story.objective_with_count(journal)
		if indoors and p.trakt_step >= 31: objective = "Exit through the cellar stairs." if L.english() else "Wyjdź z piwnicy po schodach."
		if not indoors and p.trakt_step in [21,22,23,24]: objective = "Return to the mill cellar." if L.english() else "Wróć do piwnicy młyna."
	elif panel.tracked_npc == Quests.STORY:
		title = Quests.STORY_TITLE
		objective = L.t(Quests.objective(Quests.STORY,Quests.bell_stage(p.quests,p.chapel,p.story_accepted)))
	elif panel.tracked_npc == Expedition.TRACK:
		title = Expedition.TITLE
		if Expedition.depth(p.expedition) > 0: title = L.t("Próba głębi %d") % Expedition.depth(p.expedition)
		objective = Expedition.objective(p.expedition,p.cave_size,p.chapel)
	elif Quests.JOBS.has(panel.tracked_npc) or panel.tracked_npc == Quests.RAID:
		var job := Quests.job_for(panel.tracked_npc)
		title = job.title
		var stage := Quests.progress(p.quests,panel.tracked_npc)
		objective = L.t(Quests.objective(panel.tracked_npc,stage))
	var zone := Journey.level_progress(p.xp)
	if below:
		var stratum := L.t("Głębia %d") % p.cave_tier if p.cave_tier > 0 else L.t("Pierwsze wyrobisko")
		zone = L.t("%s   ·   Pozostali wrogowie %d/%d") % [stratum,p.cave_remaining,p.cave_size]
		if p.cave_remaining == 0: zone = L.t("Oczyszczone   ·   Wyjście przy torach [E]")
	hud.refresh(p,L.t(Journey.region(p.p)),zone,L.t(title),objective,state.size(),in_refuge)
	hud.combat(p,charge,guard_pose,Style.accent(profession),Style.note(profession,p.get("combat_note","")))
	if active_story: sync_chapter(p,encounters)
	if alive:
		if not chatting() and not scene.visible:
			var prompt := L.t("Porozmawiaj z czaszką") if equipped == Weapon.SKULL and not Portal.available(p) else world_action(p)
			hud.set_action(Bindings.keycap("interact"),prompt)
	else:
		hud.set_action("N",L.t("Odrodź się w osadzie"))
		if not panel.visible: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if not panel.visible and Input.is_key_pressed(KEY_N):
			if me==1: new_life(1)
			else: rebirth.rpc_id(1)

func field_record(p: Dictionary) -> String:
	if training_server or not Chapter.campaign(p) or not nearby_site.is_empty(): return ""
	var record := Records.nearby(p.p)
	if not record.is_empty() and not nearby_treasure(p).is_empty(): return ""
	return record

func world_action(p: Dictionary) -> String:
	if Portal.available(p): return L.t("Wróć przez portal · %d s") % p.return_seconds
	var story_prompt := chapter.prompt(p)
	if not story_prompt.is_empty(): return story_prompt
	var gate := cave.portal(p.p)
	if gate == "Wejscie" and Chapter.campaign(p) and p.chapel != 2 and p.expedition.state == "idle":
		return "Entrance sealed" if L.english() else "Wejście zapieczętowane"
	if not gate.is_empty(): return L.t("Wejdź do wyrobiska" if gate == "Wejscie" else "Wyjdź na Trakt")
	if cave.near_ore(p.p) and Expedition.sample_available(p.expedition,p.get("cave_run_id","")):
		return L.t("Zabierz próbkę rudy")
	var found := "" if Chapter.campaign(p) else quest_sites.nearby(p.quests,p.p)
	if not found.is_empty(): return L.t(QuestSites.prompt(found,p.quests))
	if not nearby_site.is_empty():
		if Town.WAYSTONES.has(nearby_site):
			if nearby_site not in p.waystones: return L.t("Przebudź kamień · %s") % L.t(Town.WAYSTONES[nearby_site])
			return "Waystone map" if L.english() else "Mapa podróży"
		return L.t(str(Town.PROMPTS[nearby_site]).trim_prefix("[E] "))
	if hearth_site.distance_to(p.p) <= Economy.REACH:
		if Trophies.count(p) >= Trophies.COSTS[0]: return L.t("Odpocznij i wymień trofea")
		return L.t("Odpocznij przy ogniu")
	if not Chapter.campaign(p) and p.chapel == 1 and bell_site.distance_to(p.p) <= Journey.BELL_REACH: return L.t("Pociągnij za linę dzwonu")
	var treasure := nearby_treasure(p)
	if not treasure.is_empty():
		var seal := Treasure.seal(treasure,p)
		if not seal.is_empty(): return L.t("Pieczęć · %s") % L.t(seal)
		return L.t("Otwórz · %s") % L.t(Treasure.SITES[treasure].title)
	var entry := field_record(p)
	if not entry.is_empty():
		return ("Read · " if L.english() else "Czytaj · ") + Records.Yards.title(entry)
	if training_server:
		if Economy.CHEST.distance_to(p.p) <= Economy.REACH: return L.t("Otwórz skrzynię treningową")
		var summoning := Training.nearby(p.p)
		if not summoning.is_empty(): return L.t(summoning.prompt)
	return ""

@rpc("any_peer","reliable")
func rebirth():
	if multiplayer.is_server(): new_life(multiplayer.get_remote_sender_id())

func new_life(id:int):
	if players.has(id) and players[id].hp==0:
		players[id].hp=players[id].max_hp
		players[id].mana=players[id].max_mana
		players[id].stamina=float(players[id].max_stamina)
		var origin := player_spawn(id)
		players[id].p = Vector2(origin.x,origin.z)
		walkers[id].position = origin + Vector3.UP * BODY_CENTER
		save_gear(id)

# Render each 20 Hz movement step at a steady speed. A duplicate snapshot must
# not restart the blend. Brief bursts can leave at most half a step of backlog.
class MotionStep:
	var target: Vector3
	var remaining := 0.0

	func _init(at: Vector3):
		target = at

	func advance(node: Node3D, dt: float):
		if remaining <= 0.0: return
		if dt >= remaining or is_equal_approx(dt,remaining):
			node.position = target
			remaining = 0.0
		else:
			node.position = node.position.lerp(target,dt/remaining)
			remaining -= dt

func track_motion(node: Node3D, target: Vector3, snap := false):
	var step := motion_steps.get(node) as MotionStep
	if not step:
		step = MotionStep.new(node.position)
		motion_steps[node] = step
	if snap:
		node.position = target
		step.remaining = 0.0
	elif target != step.target:
		step.remaining = minf(step.remaining + STEP,1.5 * STEP)
	step.target = target

func _process(dt):
	if server_only:
		if local_server and multiplayer.has_multiplayer_peer():
			idle_time = idle_time + dt if multiplayer.get_peers().is_empty() else 0.0
			if idle_time > 20.0: get_tree().quit()
		return
	soundscape.speaking = scene.visible or chatting() or skull_events.voice.playing or scene.voice.playing or panel.sample.playing or not panel.dialog_npc.is_empty()
	if not notice.text.is_empty() and Time.get_ticks_msec() >= notice_until:
		notice.text = ""
		if panel.tree_panel: panel.tree_panel.notice.text = ""
		if not panel.dialog_npc.is_empty(): panel.feedback.hide()
	if connect_deadline > 0 and Time.get_ticks_msec() >= connect_deadline:
		reset_menu(L.t("Serwer %s nie odpowiedział na czas.") % endpoint)
	if not panel.in_session and enemy_nodes.is_empty() and figures.is_empty(): return
	for node in motion_steps: motion_steps[node].advance(node,dt)
	var follow := 1.0-exp(-25.0*dt)
	for id in figures:
		var body: Node3D = figures[id]
		var heading: float = body.get_meta("facing")
		if body.rotation.y != heading:
			body.rotation.y = heading if absf(angle_difference(body.rotation.y,heading)) < 0.001 else lerp_angle(body.rotation.y,heading,follow)
	enemy_view.update_facing(follow)
	for node in destinations:
		var goal: Vector3 = destinations[node]
		if node.position != goal:
			node.position = goal if node.position.is_equal_approx(goal) else node.position.lerp(goal,follow)
	flash=maxf(0,flash-dt)
	aim.mark(flash > 0)
	fps_timer -= dt
	if fps_timer <= 0:
		fps.text = "%d FPS" % Engine.get_frames_per_second()
		fps_timer = 0.5
	for key in shot_nodes:
		var projectile: Node3D = shot_nodes[key]
		if projectile is Sprite3D and projectile.hframes > 1:
			projectile.frame = int(Time.get_ticks_msec()/120.0)%4
	if not alive:
		sprint_latched = false
		swing = 0
	if drawing:
		charge_delay = maxf(0,charge_delay-dt)
		if charge_delay == 0.0 and charge < 1 and not hud.spark:
			charge = minf(1,charge + dt/(Style.charge_ticks(profession)*STEP))
			if charge == 1: play_battle_sound("power_draw",Vector2(camera.position.x,camera.position.z))
	step_pose = maxf(0,step_pose-dt)
	var guarding := step_pose > 0 if profession in ["rogue","ranger"] else guard_down
	guard_pose = move_toward(guard_pose,1.0 if guarding else 0.0,dt*11.0)
	aim.combat(charge,guard_pose,Style.accent(profession),power_hit)
	if impact_pause > 0:
		impact_pause = maxf(0,impact_pause-dt)
	else:
		swing = move_toward(swing,0,dt/swing_seconds)
	var phase := 1.0-swing
	if strike_pending and phase >= 0.34:
		strike_pending = false
		submit_action(Action.POWER if power_swing else Action.QUICK)
	if sword.visible: sword.combat_pose(phase,charge,guard_pose,power_swing,reverse_swing,reaction,profession)
	if held_fire.visible: sword.casting_pose(phase,charge,guard_pose,power_swing,reaction,profession)
	if alive and equipped != Weapon.SKULL:
		var active := drawing or guard_down or swing > 0
		if active and (not arms.action.is_empty() or arms.drawing > 0):
			arms.cancel()
		var moving: StringName = &"idle" if panel.visible or active else panel.wearer.get("motion",&"idle")
		arms.advance(dt,moving,Vector2(yaw,pitch),camera_shake)
	# Kick and roll only affect presentation, never the direction sent to the server.
	flinch = maxf(0,flinch-dt)
	var roll := (0.024 if power_hit else 0.012)*sin(PI*flash/0.23) if camera_shake and flash > 0 else 0.0
	var kick := 0.026*sin(PI*flinch/0.21) if camera_shake and flinch > 0 else 0.0
	var rotation_goal := Vector3(pitch+kick,yaw,roll+kick*0.4)
	if camera.rotation != rotation_goal: camera.rotation = rotation_goal


func box(size:Vector3,pos:Vector3,color:Color,parent: Node3D = self) -> MeshInstance3D:
	var mesh:=MeshInstance3D.new()
	mesh.mesh=BoxMesh.new()
	mesh.mesh.size=size
	mesh.position=pos
	var material:=StandardMaterial3D.new()
	material.albedo_color=color
	mesh.material_override=material
	parent.add_child(mesh)
	return mesh

func load_world():
	var world := preload("res://popielny_trakt.tscn").instantiate()
	world.get_node("Wedrowiec").free()
	add_child(world)
	town = world.get_node("Rynek")
	cave = world.get_node("Jaskinia")
	cave.get_node("Wnetrze").hide()
	quest_sites = world.get_node("Slady")
	cellar = Cellar.new()
	cellar.name = "Piwnica"
	world.add_child(cellar)
	if not server_only:
		sites = Sites.new()
		sites.name = "Zepsucie"
		world.add_child(sites)
		goal_marker = Marker3D.new()
		goal_marker.name = "Trop"
		world.add_child(goal_marker)
	var bell: Vector3 = world.get_node("ZabudowaniaTraktu/Dzwon").global_position
	bell_site = Vector2(bell.x,bell.z)
	hearth_site = town.point("Ognisko")
	start_marker = world.get_node("PunktyStartowe/Gracz")
	training_entry = world.get_node("PunktyStartowe/WejscieNaPolane")
	training_marker = world.get_node("PunktyStartowe/Trening")
	if not training_server:
		for key in Treasure.SITES:
			var chest := TreasureChest.new(key,server_only)
			chests[key] = chest
			chest.hide()
			add_child(chest)
	if server_only:
		if training_server: Training.add_colliders(world)
		for group in [world.get_node("PunktyStartowe/Potwory"),cave.get_node("Potwory")]:
			for marker in group.get_children():
				if not marker is EnemySpawn: continue
				if not training_server and marker.name == &"DzwonnikPrzyKaplicy": continue
				var pos: Vector3 = marker.global_position
				var enemy := Enemy.new(marker.species,Vector2(pos.x,pos.z))
				if not marker.patrol.is_empty(): enemy.patrol = Enemy.Patrol.new(marker)
				if group.get_parent() == cave: enemy.cave_id = str(marker.name)
				enemies.append(enemy)
		training_index = enemies.size()

func build_room():
	training_ground = Node3D.new()
	training_ground.hide()
	add_child(training_ground)
	for site in Training.STATIONS:
		var stone: Training = preload("res://training_stone.tscn").instantiate()
		training_ground.add_child(stone)
		stone.place(site)
	var chest := Vector3(Economy.CHEST.x,0.34,Economy.CHEST.y)
	box(Vector3(1.45,0.68,0.82),chest,Color("#70472f"),training_ground)
	box(Vector3(1.51,0.18,0.87),chest+Vector3.UP*0.36,Color("#a36f40"),training_ground)
	for x in [-0.48,0.48]:
		box(Vector3(0.10,0.82,0.89),chest+Vector3(x,0.06,0),Color("#49474a"),training_ground)
	box(Vector3(0.17,0.20,0.08),chest+Vector3(0,0.20,0.44),Color("#d4ae60"),training_ground)
	chest_sign = Label3D.new()
	chest_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	chest_sign.pixel_size = 0.005
	chest_sign.visibility_range_end = 12
	chest_sign.position = chest+Vector3.UP*1.1
	training_ground.add_child(chest_sign)

func sync_enemies(encounters: Array):
	enemy_view.sync_enemies(encounters, camera, show_ranges)

func _exit_tree():
	if not server_only: People.release()

# Story commands are independent of the model, voice and companion window.
@rpc("any_peer","reliable")
func story_action(expected: int, seal: int):
	if server_only: chapter.confirm(multiplayer.get_remote_sender_id(),expected,seal)

func request_story(expected: int):
	var seal := Chapter.seal_at(panel.wearer) if expected == 23 else 0
	if multiplayer.is_server(): chapter.confirm(1,expected,seal)
	else: story_action.rpc_id(1,expected,seal)
	next_scene = Time.get_ticks_msec()+600

func begin_scene(step: int):
	if step == Chapter.NONE or scene.visible or not alive: return
	if step < 0 or step == 23 or Story.scene(step).is_empty():
		request_story(step)
		return
	cancel_combat()
	sprint_latched = false
	close_skull_chat()
	if skull_events: skull_events.silence()
	var actor: Node = cellar.relic if step in [20,24] else (skull if equipped == Weapon.SKULL else null)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.set_action("","")
	hud.hide()
	scene.start(step,actor,panel.prefs.option("skull_volume"))

func end_scene(step: int, confirmed: bool):
	if confirmed and alive: request_story(step)
	update_world_overlays()
	if alive and not panel.visible and panel.in_session: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func sync_chapter(p: Dictionary, encounters: Array):
	var checkpoint: int = p.trakt_step
	if not alive: return
	if last_checkpoint != checkpoint:
		if last_checkpoint == 24 and checkpoint == 30:
			receive_notice(Bindings.format("Kostek joins you. Draw or put away [5]. Talk [E] or LMB." if L.english() else "Kostek dołącza do ciebie. Wyjmij lub schowaj [5]. Rozmowa [E] lub LPM."))
		elif last_checkpoint in [22,23,50,62,71,72] and checkpoint > last_checkpoint:
			var lines := Story.scene(last_checkpoint)
			if not lines.is_empty():
				var last: Array = lines.back()
				receive_notice(last[0] + "   ·   " + last[1])
				if last[0] in ["Kostek","???"]:
					scene.voice.set_volume(panel.prefs.option("skull_volume"))
					scene.voice.whisper()
		elif last_checkpoint == 73 and checkpoint == 74:
			bell_audio.play()
		last_checkpoint = checkpoint
	if scene.visible or panel.visible or chatting(): return
	if Time.get_ticks_msec() >= next_scene and ((checkpoint == 20 and Cellar.inside(p.p)) or Chapter.can_read_receipt(p)):
		begin_scene(checkpoint)
	if checkpoint == 72:
		var channel := false
		for foe: Dictionary in encounters:
			if foe.get("channel",false): channel = true
		if channel and not warning_seen:
			receive_notice("Kostek   ·   " + ("Rise! Strike the crown now!" if L.english() else "Powstać! Teraz, uderz w koronę!"))
			scene.voice.set_volume(panel.prefs.option("skull_volume"))
			scene.voice.whisper()
		warning_seen = channel
