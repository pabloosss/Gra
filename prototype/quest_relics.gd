extends Node3D

const Quests := preload("res://quests.gd")
const SITES := {"Zielarka":["Srebrnik",0,"[E] Zerwij gałązkę srebrnika"],"Strazniczka":["Ksiega",1,"[E] Zabierz księgę warty"]}

func nearby(states: Dictionary, pos: Vector2) -> String:
	for npc in SITES:
		var site: Array = SITES[npc]
		if Quests.progress(states,npc) != site[1]: continue
		var point: Vector3 = get_node(NodePath(site[0])).global_position
		if pos.distance_squared_to(Vector2(point.x,point.z)) <= 2.1 * 2.1: return npc
	return ""

func display(states: Dictionary):
	for npc in SITES:
		var site: Array = SITES[npc]
		get_node(NodePath(site[0])).visible = Quests.progress(states,npc) == site[1]
