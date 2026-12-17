extends Node3D

signal jobs_changed

const Quests := preload("res://quests.gd")
const People := preload("res://people.gd")
const OFFER := Color("#ffd15c")
const REWARD := Color("#ffe28b")
const IN_PROGRESS := Color("#b7b2aa")
const REACH := 2.1
const GREETING_DISTANCE := 2.8
const WAYSTONES := {
	"KamienOsady":"Osada pod Dzwonnicą",
	"KamienMlyna":"Spalony Młyn",
	"KamienRozstajow":"Rozstaje przy wyrobisku",
	"KamienKaplicy":"Kaplica Popiołu",
}
const FOLK := {"Kupiec":People.DOBROMIR,"Zielarka":4,"Strazniczka":10}
const PROMPTS := {
	"Kupiec":"[E] Porozmawiaj z Dobromirem",
	"Zielarka":"[E] Porozmawiaj z Rutą",
	"Strazniczka":"[E] Porozmawiaj z Wartą",
	"Schowek":"[E] Otwórz osobisty schowek",
	"KamienOsady":"[E] Kamień osady",
	"KamienMlyna":"[E] Kamień młyna",
	"KamienRozstajow":"[E] Kamień rozstajów",
	"KamienKaplicy":"[E] Kamień kaplicy"
}
const BRIEFING := [
	"Szczury ciągną do młyna. Na rozstajach wybierz cmentarz albo wypaloną wieś. Obie drogi prowadzą do Dzwonnika.",
	"Masz serce dzwonu. Pociągnij za linę przy kaplicy i wróć do mnie po nagrodę.",
	"Słyszysz? Od kaplicy aż po bramę. Pierwsza warta od dawna, podczas której słychać nasz dzwon."
]
@export var quest_glow: ShaderMaterial
var waiting := FOLK.keys()
var job_markers := {}
var inhabitants := {}

func _ready():
	for stone in WAYSTONES: get_node(NodePath(stone + "/Nazwa")).text = PROMPTS[stone].trim_prefix("[E] ")
	set_process(DisplayServer.get_name() != "headless" and "--server" not in OS.get_cmdline_user_args())

func _process(_delta):
	for key in waiting.duplicate():
		if People.ready_to_show(FOLK[key]):
			var actor := People.spawn(FOLK[key])
			if key == "Kupiec":
				actor.position.z = -0.75
				actor.scale = Vector3.ONE * 1.12
			get_node(NodePath(key)).add_child(actor)
			inhabitants[key] = actor
			highlight(key)
			if key == "Strazniczka": People.animate(actor,&"watch")
			waiting.erase(key)
	if waiting.is_empty(): set_process(false)

# Every observer sees a villager greet living players within conversational range.
func greet_players(state: Dictionary):
	for npc in inhabitants:
		var motion: StringName = &"watch" if npc == "Strazniczka" else &"idle"
		var position_2d := point(npc)
		for peer in state:
			var traveler: Dictionary = state[peer]
			if traveler.hp > 0 and position_2d.distance_squared_to(traveler.p) <= GREETING_DISTANCE * GREETING_DISTANCE:
				motion = &"talk"
				break
		var actor: Node3D = inhabitants[npc]
		if actor.get_meta("action",&"idle") != motion: People.animate(actor,motion)

func point(key: String) -> Vector2:
	var here: Vector3 = get_node(NodePath(key)).global_position
	return Vector2(here.x,here.z)

static func restore_waystones(saved: Variant, mill_known: bool) -> Array:
	var known := ["KamienOsady"]
	for stone in WAYSTONES:
		if stone != "KamienOsady" and ((saved is Array and stone in saved) or (stone == "KamienMlyna" and mill_known)):
			known.append(stone)
	return known

func nearby(pos: Vector2) -> String:
	for key in PROMPTS:
		var reach := preload("res://economy.gd").REACH if key == "Kupiec" else REACH
		if pos.distance_squared_to(point(key)) <= reach * reach: return key
	return ""

static func safe(pos: Vector2) -> bool:
	return absf(pos.x) <= 14.0 and pos.y >= 2.0 and pos.y <= 31.0

func highlight(npc: String):
	if not inhabitants.has(npc): return
	var available: bool = job_markers.get(npc,"") in ["!","?"]
	for mesh: MeshInstance3D in inhabitants[npc].find_children("*","MeshInstance3D",true,false):
		mesh.material_overlay = quest_glow if available else null

func show_jobs(states: Dictionary, contract := {}, chapel := 0, story_accepted := false):
	var changed := false
	for npc in Quests.JOBS:
		var status := Quests.marker(npc,states,contract,chapel,story_accepted)
		if job_markers.get(npc) == status: continue
		job_markers[npc] = status
		changed = true
		var label: Label3D = get_node(NodePath(npc + "/Nazwa"))
		var icon: Label3D = get_node(NodePath(npc + "/Zadanie"))
		icon.layers = label.layers
		icon.visible = not status.is_empty()
		icon.text = "?" if status == "active" else status
		icon.modulate = IN_PROGRESS if status == "active" else REWARD if status == "?" else OFFER
		highlight(npc)
	if changed: jobs_changed.emit()
