extends RefCounted
## Only the server knows the destination. A single private ticket expires
## on a return, a hero switch, disconnect, or after 90 seconds of play.
const Bag := preload("res://backpack.gd")
const Cave := preload("res://cave.gd")
const Town := preload("res://town.gd")
const Portal := preload("res://town_portal.gd")
const RETURN_TICKS := 90*20
var game: Node
var tickets := {}

func _init(world: Node):
	game = world

func _jump(id: int, destination: Vector2):
	var p: Dictionary = game.players[id]
	game.skills.clear_actor(id)
	game.combat.clear_actor(id)
	game.necromancy.dismiss(id)
	p.p = destination
	p.travel_after = game.tick + 12
	game.inputs[id] = Vector2.ZERO
	if game.Chapter.campaign(p): game.chapter.refresh_wave(id)
	game.walkers[id].position = Vector3(destination.x,game.start_marker.global_position.y+game.BODY_CENTER,destination.y)

func scroll(id: int):
	var p: Dictionary = game.players[id]
	if p.get("scrolls",0) <= 0 or game.tick < p.travel_after: return
	if Town.safe(p.p):
		game.tell_player(id,"Zwoju możesz użyć poza osadą.")
		return
	if tickets.has(id) and tickets[id].expires > game.tick:
		game.tell_player(id,"Twoje przejście do osady wciąż jest otwarte.")
		return
	var before := p.duplicate(true)
	if not Bag.consume(p,"portal_scroll"): return
	if game.save_gear(id) != OK:
		p.assign(before)
		game.cache_gear(id)
		game.tell_player(id,"Serwer nie zapisał zmiany ekwipunku. Spróbuj ponownie.")
		return
	tickets[id] = {"from":p.p,"expires":game.tick+RETURN_TICKS,"run":p.get("cave_run_id","")}
	_jump(id,Portal.LANDING)
	game.tell_player(id,"Portal powrotny czeka w osadzie przez 90 s.")

func snapshot(id: int, view: Dictionary):
	if not tickets.has(id): return
	var ticks: int = tickets[id].expires-game.tick
	if ticks <= 0:
		tickets.erase(id)
		return
	view.return_seconds = ceili(ticks/20.0)

func return_trip(id: int) -> bool:
	if not tickets.has(id): return false
	var p: Dictionary = game.players[id]
	if not Portal.in_reach(p.p): return false
	if game.tick < p.travel_after: return true
	var portal: Dictionary = tickets[id]
	if portal.expires <= game.tick:
		tickets.erase(id)
		return true
	var dest: Vector2 = portal.from
	if Cave.inside(dest) and portal.run != game.cave_run.get("id",""):
		game.tell_player(id,"Drużyna rozpoczęła nową wyprawę. Wejdź do wyrobiska od strony młyna.")
		tickets.erase(id)
		return true
	tickets.erase(id)
	_jump(id,dest)
	return true
