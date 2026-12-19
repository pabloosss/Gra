extends RefCounted

const Cave := preload("res://cave.gd")
const Town := preload("res://town.gd")
const STEP := 0.88
const MAX_CELLS := 80
const DIRECTIONS := [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]

var world: Node
var probe := PhysicsShapeQueryParameters3D.new()

func _init(game: Node):
	world = game
	# A human-sized body, slightly narrower than the owner's own capsule.
	# Keep its feet above the floor so ground contact never blocks a stride.
	var body := CapsuleShape3D.new()
	body.radius = 0.29
	body.height = 1.59
	probe.shape = body

func clear(start: Vector2, dest: Vector2) -> bool:
	if Town.safe(dest) or Cave.inside(start) != Cave.inside(dest): return false
	if Cave.inside(dest) and not world.cave.walkable(dest): return false
	if start.is_equal_approx(dest): return true
	probe.transform = Transform3D(Basis.IDENTITY,Vector3(start.x,0.87,start.y))
	probe.motion = Vector3(dest.x-start.x,0,dest.y-start.y)
	return world.get_world_3d().direct_space_state.cast_motion(probe)[0] >= 1.0

# Retain a bend only while it is needed. The owner has already walked a valid
# route, including around long walls which separate the two mine passages.
func follow(guard: Dictionary, owner: Vector2):
	var previous: Vector2 = guard.anchor
	guard.anchor = owner
	if not guard.has("trail"): guard.trail = PackedVector2Array()
	if previous.is_equal_approx(owner): return
	var trail: PackedVector2Array = guard.trail
	if clear(guard.p,owner):
		trail.clear()
	elif trail.is_empty() or not clear(trail[-1],owner):
		trail.append(previous)

func corner(guard: Dictionary, goal: Vector2, chasing: bool) -> Vector2:
	var here: Vector2 = guard.p
	if clear(here,goal):
		guard.erase("detour")
		return goal
	var owner: Vector2 = guard.anchor
	if not chasing and clear(here,owner):
		# Approach the flank through a doorway instead of cutting through its jamb.
		for fraction in [0.65,0.32]:
			var closer := owner.lerp(goal,fraction)
			if owner.distance_squared_to(closer) > 0.95 and clear(here,closer): return closer
		# If the owner occupies the passage, hold position in front of it.
		if here.distance_squared_to(owner) < 1.9: return here
		return owner
	var trail: PackedVector2Array = guard.trail
	if not trail.is_empty() and not clear(here,owner):
		for i in range(trail.size()-1,-1,-1):
			if here.distance_squared_to(trail[i]) < 0.02: continue
			if clear(here,trail[i]):
				for j in i: trail.remove_at(0)
				return trail[0]
	if Cave.inside(here):
		var cell: Vector2 = world.cave.route_point(here,goal)
		if clear(here,cell): return cell
	# A guard returning from a fight may be outside the owner's trail.
	# Search locally on demand, cache the result, and cap work on boxed-in goals.
	var route: PackedVector2Array = guard.get("detour",PackedVector2Array())
	if route.is_empty() and world.tick >= guard.get("repath",0):
		guard.repath = world.tick + 14
		route = detour(here,goal)
		guard.detour = route
	while not route.is_empty():
		var next := route[-1]
		if here.distance_squared_to(next) > 0.02 and clear(here,next): return next
		route.resize(route.size()-1)
	return here

func detour(start: Vector2, goal: Vector2) -> PackedVector2Array:
	var queue: Array[Vector2i] = [Vector2i.ZERO]
	var distance: Array[float] = [0.0]
	var prior := {Vector2i.ZERO: Vector2i.ZERO}
	var route := PackedVector2Array()
	for i in MAX_CELLS:
		if queue.is_empty(): break
		# Expand towards the exit first, not equally in all directions.
		var closest := distance.find(distance.min())
		var cell: Vector2i = queue.pop_at(closest)
		distance.remove_at(closest)
		var point := start + Vector2(cell)*STEP
		if i > 0 and clear(point,goal):
			while cell != Vector2i.ZERO:
				point = start + Vector2(cell)*STEP
				route.append(point)
				if clear(start,point): break
				cell = prior[cell]
			break
		for dir: Vector2i in DIRECTIONS:
			var next := cell+dir
			if prior.has(next) or not clear(point,start+Vector2(next)*STEP): continue
			queue.append(next)
			distance.append((start+Vector2(next)*STEP).distance_squared_to(goal))
			prior[next] = cell
	return route
