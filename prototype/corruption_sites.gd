extends Node3D
## Surface clues are local to the observer. The server uses the same fixed
## coordinates for interactions, but never builds meshes or changes collision.

const L := preload("res://language.gd")
const Prop := preload("res://corruption_props.gd")
const Roads := preload("res://backroads.gd")
const MILL := preload("res://mill_layout.gd").HATCH - Vector2(1,5)
const HERBS := [Vector2(57,-68),Vector2(72,-85)]
const CRYPT := Vector2(0,-540)
const SITES := {
	1:Roads.TRAILS.west[0], 2:Roads.CAMPS.west[0] + Vector2(1.25,0.35), 3:Vector2(-105,-113),
	12:MILL + Vector2(-2.35,4.55), 32:Vector2(10.3,19.4), 33:Vector2(3.55,13.3),
	41:HERBS[0], 44:Vector2(-2.2,3.8),
	51:Roads.CAMPS.graves[0] + Vector2(2.28,1.7), 52:Vector2(69,-347),
	61:Vector2(-2.2,3.8), 63:Vector2(0,-7),
	70:CRYPT, 73:CRYPT + Vector2(0,-9),
}
const SIGNS := {
	1:["Ślad pękniętej obręczy","Broken wheel track",0.73],
	2:["Rozbity wóz","Broken cart",1.82],
	3:["Kwit woźnicy","Carter’s receipt",1.03],
	12:["Próbka spod żaren","Flour sample",1.35],
	32:["Skład mąki","Flour store",2.01],
	33:["Piec i ława","Oven and bench",2.17],
	41:["Kwitnący srebrnik","Silverleaf in bloom",1.58],
	44:["Przeciwwaga kraty","Gate counterweight",1.87],
	51:["Szuflada z notatkami","Drawer of notes",1.55],
	52:["Stół medyka","Surgeon’s table",1.68],
	61:["Przeciwwaga kraty","Gate counterweight",1.87],
	63:["Królewski sztandar","Royal standard",3.39],
	70:["Wrota krypty","Crypt gate",2.71],
	73:["Korona","Crown",1.16],
}
const MINER := Vector2(-3.63,5.63)

var step := -1
var _server := "--server" in OS.get_cmdline_user_args()
var _language := ""
var _sign := Label3D.new()
var _herb_sign: Label3D
var _harvest := 0
var _pieces := {}
var _motion: Tween
var _leaving: Node3D

static func target(next: int, from: Vector2, count: int) -> Vector2:
	if next != 41: return SITES.get(next,Vector2.INF)
	if count == 1: return HERBS[1]
	if count == 2: return HERBS[0]
	return HERBS[0] if from.distance_squared_to(HERBS[0]) < from.distance_squared_to(HERBS[1]) else HERBS[1]

static func herb_at(at: Vector2, count: int, reach: float) -> int:
	for i in HERBS.size():
		if not (count & (1 << i)) and at.distance_to(HERBS[i]) <= reach: return 1 << i
	return 0

func _init():
	add_child(_sign)
	_sign.hide()
	_sign.name = "Cel"
	_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sign.pixel_size = 0.0038
	_sign.font_size = 38
	_sign.outline_size = 9
	_sign.modulate = Color("#ffe39d")
	_sign.outline_modulate = Color("#241825")
	_sign.visibility_range_end = 17.0
	_sign.visibility_range_end_margin = 2.0
	_sign.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED

# Trace the actual dirt path from the wreck to the bend by the stream.
# The cart and body stand just off it, on opposite sides of the bend.
static func carter_path() -> PackedVector2Array:
	var road: Array = Roads.TRAILS.west
	var cart: Vector2 = SITES[2]
	var body: Vector2 = SITES[3]
	var start := 0
	var end := 0
	for i in road.size():
		if cart.distance_squared_to(road[i]) < cart.distance_squared_to(road[start]): start = i
		if body.distance_squared_to(road[i]) < body.distance_squared_to(road[end]): end = i
	var path := PackedVector2Array([cart + Vector2(0.24,-0.83)])
	for i in range(start+1,end): path.append(road[i])
	path.append(body.move_toward(path[-1],0.65))
	return path

func _piece(id: StringName, point: Vector2, show_it: bool):
	if not show_it:
		if _pieces.has(id):
			var old: Node3D = _pieces[id]
			_pieces.erase(id)
			remove_child(old)
			old.queue_free()
		return
	if _pieces.has(id): return
	var piece := Prop.new(id)
	piece.name = id
	if id == &"SladyButow": piece.boot_path = carter_path()
	piece.position = Vector3(point.x,0,point.y)
	_pieces[id] = piece
	add_child(piece)

func present(next: int, count := 0):
	if _server: return
	var harvest := count if next == 41 else 0
	var unchanged := next == step and harvest == _harvest
	if unchanged and L.selected == _language: return
	_language = L.selected
	_harvest = harvest
	_sign.visible = SIGNS.has(next)
	if _sign.visible:
		var point: Vector2 = SITES[next]
		var sign: Array = SIGNS[next]
		_sign.text = sign[1] if L.english() else sign[0]
		_sign.position = Vector3(point.x,sign[2],point.y)
		if next == 70: _sign.position.z += 0.32 # In front of the bars
		if next == 41 and harvest == 1: _sign.position = Vector3(HERBS[1].x,sign[2],HERBS[1].y)
	elif next == 80:
		_sign.text = "Wounded miner" if L.english() else "Ranny górnik"
		_sign.position = Vector3(MINER.x,1.86,MINER.y)
		_sign.show()
	if next == 41 and harvest == 0:
		if not _herb_sign:
			_herb_sign = _sign.duplicate()
			_herb_sign.name = "Sad"
			add_child(_herb_sign)
		_herb_sign.text = _sign.text
		_herb_sign.position = Vector3(HERBS[1].x,_sign.position.y,HERBS[1].y)
	elif _herb_sign:
		remove_child(_herb_sign)
		_herb_sign.queue_free()
		_herb_sign = null
	if unchanged: return
	var last := step
	step = next
	if is_instance_valid(_leaving):
		remove_child(_leaving)
		_leaving.queue_free()
		_leaving = null
	if last == 63 and step == 64: _depart(&"Choragiew","rotation:z",-1.49,0.65)
	if last == 70 and step == 71: _depart(&"Zamek","position:y",-5.2,0.79)
	var shatter := last == 73 and step == 74
	if shatter: _depart(&"Korona","scale",Vector3.ONE*0.01,0.12)
	_piece(&"Odpryski",SITES[73],shatter)
	_piece(&"Koleiny",SITES[1],step in [1,2,3])
	_piece(&"Pyl",SITES[2],step == 2)
	_piece(&"SladyButow",SITES[2],step == 3)
	_piece(&"Strumien",SITES[3],step >= 2)
	_piece(&"Woznica",SITES[3],step in [2,3])
	_piece(&"Zarna",SITES[12],step in [11,12,13,14])
	_piece(&"Sklad",SITES[32],step >= 32 and step < 74)
	_piece(&"Piec",SITES[33],step >= 32 and step < 74)
	_piece(&"Srebrnik",HERBS[0],step == 41 and not (harvest & 1))
	_piece(&"SrebrnikSad",HERBS[1],step == 41 and not (harvest & 2))
	_piece(&"Suszarnia",Vector2(-4.72,21.88),step in [42,43])
	_piece(&"Korba",SITES[44],step >= 44 and step <= 64)
	_piece(&"Notatki",SITES[51],step == 51)
	_piece(&"Lazaret",SITES[52],step >= 52 and step < 74)
	_piece(&"Opatrunki",SITES[52],step >= 74)
	if has_node("Lazaret/BlaskPieczeci"): $Lazaret/BlaskPieczeci.visible = step == 52
	_piece(&"Choragiew",SITES[63],step == 63)
	_piece(&"Kruzganki",SITES[70],step >= 70)
	_piece(&"Peta",SITES[70],step >= 70 and step < 74)
	_piece(&"Luk",SITES[70],step >= 70 and step <= 74)
	_piece(&"Zamek",SITES[70],step == 70)
	_piece(&"Korona",SITES[73],step == 73)
	if last == 72 and step == 73:
		var crown: Node3D = _pieces[&"Korona"]
		crown.position.y = 1.63
		crown.rotation.z = -1.42
		var fall := crown.create_tween().set_parallel().set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		fall.tween_property(crown,"position:y",0.0,0.81)
		fall.tween_property(crown,"rotation:z",0.0,0.93)
	_piece(&"Rusztowanie",SITES[12],step >= 74)
	_piece(&"Naprawa",MILL,step >= 74)
	_piece(&"Spichlerz",SITES[32],step >= 74)
	_piece(&"Bochny",SITES[33],step >= 74)
	_piece(&"Proporce",Vector2.ZERO,step >= 75)
	_piece(&"Uczta",Vector2(-3.45,10.43),step >= 75)
	_piece(&"Gornik",MINER,step >= 80)
	_gate(last)

# Only play a departure on a live transition. A checkpoint loaded on a new
# client gets the final pose immediately, even after a lost network update.
func _depart(id: StringName, property: NodePath, end: Variant, seconds: float):
	_leaving = _pieces[id]
	_pieces.erase(id)
	_leaving.name = "Odlamki"
	var tween := _leaving.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(_leaving,property,end,seconds)
	tween.tween_callback(_leaving.queue_free)

# Lower the left section of the gate. The gap beside it is the way out
# to fight. Rejoining a siege restores the pose without replaying the test.
func _gate(last: int):
	if _motion and _motion.is_valid(): _motion.kill()
	_piece(&"Krata",Vector2(-1.04,2.77),step >= 44 and step <= 64)
	if not _pieces.has(&"Krata"): return
	var gate: Node3D = _pieces[&"Krata"]
	var down := step in [62,63]
	gate.position.y = 0.0 if down else 2.47
	var trial := last == 44 and step == 45
	var drop := last == 61 and step == 62
	if not trial and not drop and not (last == 63 and step == 64): return
	_motion = create_tween()
	if trial or drop:
		gate.position.y = 2.47
		_motion.tween_property(gate,"position:y",0.0,0.44).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	if not drop:
		if not trial: gate.position.y = 0.0
		_motion.tween_property(gate,"position:y",2.47,0.92).set_delay(0.35)
