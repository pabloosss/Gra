extends Node3D
## Static physics shared by the client and host. The server owns the quest,
## each client only presents the seals and companion of its current hero.

const Layout := preload("res://mill_layout.gd")
const HATCH := Layout.HATCH
const CENTER := Layout.CENTER
const EXIT := Layout.EXIT
const ALTAR := Layout.ALTAR
const SEALS := Layout.SEALS
const Scenery := preload("res://mill_scenery.gd")
const SkullView := preload("res://skull_view.gd")
const L := preload("res://language.gd")

var relic: SkullView
var room: Node3D
var hatch := Marker3D.new()
var seals: Array[Scenery] = []
var chains: Array[Node3D] = []
var faults: Array[Node3D] = []
var labels: Array[Label3D] = []
var altar_sign: Label3D
var drop_tweens := {}
var water: AudioStreamPlayer3D
var knock: AudioStreamPlayer3D
var rattle: AudioStreamPlayer3D
var gain := 1.0
var mask := -1

static func inside(pos: Vector2) -> bool:
	return Layout.inside(pos)

static func point(at: Vector2, height := 0.0) -> Vector3:
	return Vector3(at.x,height,at.y)

func _ready():
	hatch.name = "Wlaz"
	hatch.position = point(HATCH)
	hatch.hide()
	add_child(hatch)
	var body := StaticBody3D.new()
	body.position = point(CENTER)
	add_child(body)
	_wall(body,Vector3(0,-0.23,0),Vector3(Layout.WIDTH,0.4,20))
	for side in [-1,1]:
		_wall(body,Vector3((Layout.HALF_WIDTH+0.25)*side,2.4,0),Vector3(0.5,5,21))
		_wall(body,Vector3(0,2.4,10.25*side),Vector3(Layout.WIDTH,5,0.5))
	# Keep the middle of the room open for the two waves. Only the solid
	# cores of the three props block movement near the edges.
	_wall(body,Vector3(0,0.64,-8),Vector3(1.17,1.3,1.17))
	_wall(body,Layout.MILLSTONE + Vector3.UP*0.55,Vector3(1.21,1.09,1.21))
	_wall(body,Layout.SLUICE + Vector3(0.6,-0.09,0),Vector3(1.07,1.12,0.81))
	add_to_group("localized_signs")

func _wall(body: StaticBody3D, at: Vector3, size: Vector3):
	var hull := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	hull.shape = shape
	hull.position = at
	body.add_child(hull)

func _label(parent: Node3D, at: Vector3, pl: String, en: String, reach: float) -> Label3D:
	var sign := Label3D.new()
	sign.position = at
	sign.set_meta("pl",pl)
	sign.set_meta("en",en)
	sign.font_size = 38
	sign.pixel_size = 0.0039
	sign.outline_size = 8
	sign.modulate = Color("#ffe4a3")
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.visibility_range_begin = 1.84
	sign.visibility_range_end = reach
	sign.visibility_range_end_margin = 0.7
	sign.layers = 1 << 19
	parent.add_child(sign)
	labels.append(sign)
	return sign

func refresh_language():
	for sign in labels:
		sign.text = sign.get_meta("en" if L.english() else "pl")

func _build_room():
	room = Node3D.new()
	room.name = "PodMlynem"
	room.position = point(CENTER)
	room.hide()
	add_child(room)
	room.add_child(Scenery.new("room"))
	_label(room,point(EXIT-CENTER,2.32),"Wyjście z piwnicy","Cellar exit",15)
	var titles := [["Żarna","Millstones"],["Spust wody","Sluice"],["Postument","Pedestal"]]
	for i in SEALS.size():
		var shrine := Node3D.new()
		shrine.position = point(SEALS[i]-CENTER,1.39 if i < 2 else 0.61)
		shrine.rotation.y = [0.82,-0.82,0.0][i]
		room.add_child(shrine)
		var seal := Scenery.new("seal")
		var fracture := Scenery.new("crack")
		shrine.add_child(seal)
		shrine.add_child(fracture)
		if i < 2:
			_label(seal,Vector3.UP*0.78,titles[i][0],titles[i][1],8.3)
		else:
			altar_sign = _label(seal,Vector3(0,1.84,-1.71),titles[i][0],titles[i][1],8.3)
		seals.append(seal)
		faults.append(fracture)
		var chain := Scenery.new("chain",i)
		room.add_child(chain)
		chains.append(chain)
	refresh_language()
	water = _voice("water",SEALS[1],5.0,23.0)
	rattle = _voice("shackle",ALTAR,2.0,15.0)

func _voice(clip: String, at: Vector2, near: float, far: float) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.position = point(at,0.69)
	player.stream = load("res://art/skull/mill_%s.ogg" % clip)
	player.unit_size = near
	player.max_distance = far
	player.max_db = -4
	add_child(player)
	return player

func set_effects(volume: float):
	gain = clampf(volume/100.0,0.0,1.0)
	_apply_gain()

func _apply_gain():
	if knock: knock.volume_linear = gain*0.52
	if water: water.volume_linear = gain*0.27
	if rattle: rattle.volume_linear = gain*0.72

func _ambience(indoors: bool, at_grate: bool, broken: int):
	if not knock and (indoors or at_grate):
		knock = _voice("knock",HATCH,3.8,14.0)
	_apply_gain()
	if knock:
		knock.position = point(SEALS[0] if indoors else HATCH,0.62)
		knock.max_distance = 15.0 if indoors else 5.0
		var tapping := (indoors or at_grate) and (broken & 1) == 0
		if tapping != knock.playing: knock.playing = tapping
	if water and water.playing != indoors: water.playing = indoors
	if rattle and not indoors: rattle.stop()

func present(indoors: bool, hatch_visible: bool, broken: int, freed: bool):
	var grate := not indoors and hatch_visible
	var occupied := room != null and room.visible
	var changed := grate != hatch.visible or indoors != occupied or broken != mask
	if grate and hatch.get_child_count() == 0:
		hatch.add_child(Scenery.new("hatch"))
		_label(hatch,Vector3(0,0.78,0),"Krata pod młynem","Mill grate",10.0)
		refresh_language()
	hatch.visible = grate
	if indoors and not room: _build_room()
	if room: room.visible = indoors
	if changed: _ambience(indoors,grate,broken)
	if not indoors:
		mask = broken
		return
	if changed:
		for i in SEALS.size():
			_update_seal(i,broken,occupied)
		altar_sign.visible = (broken & 3) == 3
		mask = broken
	if not freed and not relic:
		relic = SkullView.new()
		relic.position = point(ALTAR-CENTER,1.62)
		room.add_child(relic)
	if relic:
		if not freed and (changed or not relic.visible):
			var remaining := 3 - (broken & 1) - ((broken >> 1) & 1) - ((broken >> 2) & 1)
			relic.bind_altar(remaining)
		relic.visible = not freed
		if seals[2].visible:
			# The collar heats up when the jaw is forced to speak.
			var t := relic.reaction_time
			var heat := smoothstep(0.0,0.24,t)*(1.0-smoothstep(0.94,1.77,t))
			seals[2].command_glow(heat if relic.mood == "royal" else 0.0)

# Re-entry restores the result immediately. A live break plays once even
# if a later snapshot arrives before the previous chain hits the floor.
func _update_seal(i: int, broken: int, occupied: bool):
	var bit := 1 << i
	if occupied and ((broken ^ mask) & bit) == 0: return
	if drop_tweens.has(i):
		if drop_tweens[i].is_valid(): drop_tweens[i].kill()
		drop_tweens.erase(i)
	var snapped := (broken & bit) != 0
	seals[i].visible = not snapped
	faults[i].visible = snapped
	var chain := chains[i]
	chain.position.y = 0
	chain.visible = not snapped or occupied
	if not snapped or not occupied: return
	rattle.position = point(SEALS[i],1.0)
	rattle.play()
	_sparks(faults[i])
	var drop := chain.create_tween()
	drop_tweens[i] = drop
	drop.tween_property(chain,"position:y",-2.3,0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	drop.tween_callback(chain.hide)

func _sparks(at: Node3D):
	var sparks := CPUParticles3D.new()
	var chip := BoxMesh.new()
	chip.size = Vector3(0.031,0.067,0.03)
	var ember := StandardMaterial3D.new()
	ember.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ember.albedo_color = Color("#ffc169")
	chip.material = ember
	sparks.mesh = chip
	sparks.amount = 32
	sparks.lifetime = 0.63
	sparks.one_shot = true
	sparks.explosiveness = 0.99
	sparks.direction = Vector3(0,0.88,0.48)
	sparks.spread = 85.0
	sparks.initial_velocity_min = 1.55
	sparks.initial_velocity_max = 3.28
	sparks.angular_velocity_max = 380
	sparks.scale_amount_min = 0.25
	sparks.position = Vector3.BACK*0.16
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sparks.finished.connect(sparks.queue_free)
	at.add_child(sparks)
	sparks.restart()
