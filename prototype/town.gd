extends Node3D

const People := preload("res://people.gd")
const REACH := 2.1
const FOLK := {"Kupiec":8,"Zielarka":4,"Strazniczka":10}
const PROMPTS := {
	"Kupiec":"[E] Dobromir · handel",
	"Zielarka":"[E] Ruta · leczenie",
	"Strazniczka":"[E] Warta · zapytaj o Trakt",
	"Schowek":"[E] Otwórz osobisty schowek",
	"KamienOsady":"[E] Kamień osady",
	"KamienMlyna":"[E] Kamień młyna"
}
const BRIEFING := [
	"Szczury ciągną do młyna. Na rozstajach wybierz cmentarz albo wypaloną wieś. Obie drogi prowadzą do Dzwonnika.",
	"Masz serce dzwonu. Lina wisi przed kaplicą. Zostaw w plecaku miejsce na amulet.",
	"Słyszysz? Od kaplicy aż po bramę. Pierwsza warta od dawna, podczas której słychać nasz dzwon."
]
var waiting := FOLK.keys()

func _ready():
	set_process("--server" not in OS.get_cmdline_user_args())

func _process(_delta):
	for key in waiting.duplicate():
		if People.ready_to_show(FOLK[key]):
			var actor := People.spawn(FOLK[key])
			if key == "Kupiec": actor.position.z = -0.75
			get_node(NodePath(key)).add_child(actor)
			waiting.erase(key)
	if waiting.is_empty(): set_process(false)

func point(key: String) -> Vector2:
	var here: Vector3 = get_node(NodePath(key)).global_position
	return Vector2(here.x,here.z)

func nearby(pos: Vector2) -> String:
	for key in PROMPTS:
		if pos.distance_squared_to(point(key)) <= REACH * REACH: return key
	return ""

static func safe(pos: Vector2) -> bool:
	return absf(pos.x) <= 14.0 and pos.y >= 2.0 and pos.y <= 31.0
