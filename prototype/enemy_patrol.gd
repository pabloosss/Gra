extends RefCounted

## One server-side route per creature. Keep progress when a fight interrupts a
## leg, then walk back to the exact place where the creature left its route.
const Navigation := preload("res://guard_navigation.gd")
const Spawn := preload("res://enemy_spawn.gd")
const LEASH := 12.0
const ALERT_RANGE := 5.5
const PACE := 0.79

var pack: String
var points := PackedVector2Array()
var walking := false
var returning := false
var waypoint := 1
var direction := 1
var rest := 0
var phase: int
var trail := PackedVector2Array()
var detour := PackedVector2Array()
var repath := 0
var outdoors := false
var cadence := 1.0
var cleared_from := Vector2.INF

func _init(marker: Spawn):
	pack = marker.pack
	phase = str(marker.name).hash()
	var origin := marker.global_position
	points.append(Vector2(origin.x,origin.z))
	outdoors = not Navigation.Cave.inside(points[0])
	# Only the idle walk varies. The pursuit speed stays tied to the species.
	if outdoors: cadence = 0.96 + ((phase >> 8) % 9) * 0.01
	for local: Vector2 in marker.patrol:
		var point := marker.get_parent_node_3d().to_global(Vector3(local.x,0,local.y))
		points.append(Vector2(point.x,point.z))
	reset()

func reset():
	walking = false
	returning = false
	waypoint = 1
	direction = 1
	rest = phase % 16
	cleared_from = Vector2.INF
	trail.clear()
	detour.clear()
	repath = 0

func in_bounds(pos: Vector2) -> bool:
	return points[0].distance_squared_to(pos) <= LEASH * LEASH

func pursue(nav: Navigation, here: Vector2, goal: Vector2, tick: int) -> Vector2:
	if nav.clear(here,goal):
		detour.clear()
		return goal
	# Cache corners while the player is behind a tree, grave or tent.
	while not detour.is_empty() and here.distance_squared_to(detour[-1]) < 0.025:
		detour.resize(detour.size()-1)
	if detour.is_empty() and tick >= repath:
		repath = tick + 16
		detour = nav.detour(here,goal)
	return goal if detour.is_empty() else detour[-1]

func remember(nav: Navigation, here: Vector2, dest: Vector2):
	cleared_from = Vector2.INF
	# A direct segment replaces all intermediate steps. Keep only the bends
	# the capsule actually needs to get back round scenery.
	if trail.is_empty():
		trail.append(here)
	elif trail.size() > 1 and nav.clear(dest,trail[0]):
		trail.resize(1)
	elif not nav.clear(dest,trail[-1]):
		trail.append(here)

func advance(nav: Navigation, here: Vector2, step: float, tick: int) -> Vector2:
	walking = false
	if not trail.is_empty():
		returning = true
		detour.clear()
		var dest := here.move_toward(trail[-1],step*1.35)
		if dest == trail[-1]:
			trail.resize(trail.size()-1)
			if trail.is_empty():
				returning = false
				rest = 8
		return dest
	if rest > 0:
		rest -= 1
		return here
	var dest := here.move_toward(points[waypoint],step*PACE*cadence)
	# A surface leg crosses static scenery. Sweep it once and reuse only if
	# the actor is still at the predicted position. Check cave steps as usual.
	if outdoors and here != cleared_from and nav.clear(here,points[waypoint]):
		cleared_from = here
	if cleared_from == here:
		cleared_from = dest
	elif not nav.clear(here,dest):
		return here
	walking = dest != here
	if dest == points[waypoint]:
		cleared_from = Vector2.INF
		if waypoint == points.size()-1 or waypoint == 0:
			direction = -direction
			rest = 15 + (phase + tick) % 29
		waypoint += direction
	return dest
