extends MeshInstance3D

const Chart := preload("res://trakt_chart.gd")
const Guide := preload("res://quest_guide.gd")
const GLOW := preload("res://quest_path.gdshader")

# Trakt and the mine share the same ground plane. Clear the cobbles and rails,
# while retaining normal depth testing against walls, props and combatants.
const HEIGHT := 0.145
const HALF_WIDTH := 0.54
const REACH := 27.0
const SPACING := 0.34

const DURATION := 6.0
var remaining := 0.0
var enabled := false
var chart: Chart
var _world: Node3D
var _hero := ""
var _dirty := false
var _ribbon := ImmediateMesh.new()
var _origin := Vector2.INF
var _forward := Vector2.ZERO
var _phase := 0.0

func _init():
	set_process(false)
	hide()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 0.6
	mesh = _ribbon
	var glow := ShaderMaterial.new()
	glow.shader = GLOW
	material_override = glow

func toggle(panel) -> bool:
	if enabled or not panel.journal_entries.has(panel.tracked_npc) or not is_instance_valid(panel.map_world):
		clear()
		return false
	enabled = true
	remaining = DURATION
	material_override.set_shader_parameter("strength_scale",1.0)
	set_process(true)
	_hero = panel.journal_owner
	if _world != panel.map_world:
		if chart: chart.queue_free()
		_world = panel.map_world
		# A private atlas keeps the same A* weights, hunt rules and mine portals
		# even when M is closed, panned, showing an offer or in town-plan mode.
		chart = Chart.new()
		chart.hide()
		add_child(chart)
		chart.setup(_world,panel.training)
		chart.route_changed.connect(func(_label): _dirty = true)
	return true

func _process(dt: float):
	remaining -= dt
	if remaining <= 0.0:
		clear()
	elif remaining < 1.0:
		material_override.set_shader_parameter("strength_scale",smoothstep(0.0,1.0,remaining))

func clear():
	set_process(false)
	remaining = 0.0
	enabled = false
	hide()
	_ribbon.clear_surfaces()
	if chart: chart.target = null
	_hero = ""
	_origin = Vector2.INF
	_dirty = false

func sync(panel, player: Dictionary, encounters: Array):
	if not enabled: return
	var id: String = panel.tracked_npc
	if panel.journal_owner != _hero or not panel.journal_entries.has(id) \
			or not is_instance_valid(_world) or panel.map_world != _world:
		clear()
		return
	if player.hp <= 0:
		hide()
		return
	var path := Guide.target_path(id,panel.quest_states,panel.story_stage,panel.expedition,panel.story_accepted)
	var goal := _world.get_node_or_null(path) as Node3D
	if not goal:
		clear()
		return
	chart.locate(player.p,0,panel.story_stage)
	chart.target = goal
	if Chart.Cave.inside(player.p): chart.mark_cave_enemies(encounters)
	else: chart.mark_surface_enemies(encounters)
	# Locate, objective and patrol can all change during one snapshot.
	if _dirty:
		_dirty = false
		_rebuild(chart.trail)
	visible = _ribbon.get_surface_count() > 0

func _ground(p: Vector2) -> Vector3:
	return Vector3(p.x,HEIGHT,p.y)

func _vertex(point: Vector3, uv: Vector2, uv2: Vector2):
	_ribbon.surface_set_uv(uv)
	_ribbon.surface_set_uv2(uv2)
	_ribbon.surface_add_vertex(point)

func _quad(center: Vector2, variant: float, distance: float):
	# A square seal at the destination, or a tiny spark facing the camera.
	for corner in [Vector2(-1,-1),Vector2(-1,1),Vector2(1,1),Vector2(1,1),Vector2(1,-1),Vector2(-1,-1)]:
		var radius := 0.98 if variant == 1.0 else 0.0
		_vertex(_ground(center+corner*radius),corner,Vector2(distance,variant))

func _rebuild(points: PackedVector2Array):
	_ribbon.clear_surfaces()
	if points.is_empty(): return
	# Keep the spacing of the runes fixed in the world as the atlas advances
	# the start by a metre, including when a moving enemy changes the far end.
	if _origin.distance_squared_to(points[0]) < 25.0:
		_phase += (points[0]-_origin).dot(_forward)
	else: _phase = 0.0
	_origin = points[0]
	# The shader only needs the distance to the destination for the last
	# 1.5 m. Avoid scanning the entire valley beyond the visible ribbon.
	var length := 0.0
	for i in range(1,points.size()):
		length += points[i-1].distance_to(points[i])
		if length > REACH+1.5: break
	_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	if length <= REACH: _quad(points[-1],1.0,length)
	var travelled := 0.0
	var left := Vector2.ZERO
	var step := ceilf(_phase/SPACING)*SPACING - _phase
	for i in range(1,points.size()):
		var a := points[i-1]
		var b := points[i]
		var segment := a.distance_to(b)
		if segment < 0.001: continue
		var forward := a.direction_to(b)
		var side := forward.orthogonal()
		if travelled == 0:
			_forward = forward
			left = side * HALF_WIDTH
		var end := minf(travelled+segment,REACH)
		if end < travelled+segment: b = a + forward * (end-travelled)
		var right := side * HALF_WIDTH
		if end < REACH and i+1 < points.size():
			# A capped mitre joins adjacent sections without cracks at bends.
			var joint := (side+b.direction_to(points[i+1]).orthogonal()).normalized()
			right = joint * (HALF_WIDTH / maxf(0.7,joint.dot(side)))
		for j in [0,1,2,2,1,3]:
			var s := -1.0 if j%2 == 0 else 1.0
			var distance := travelled if j < 2 else end
			var point := a+left*s if j < 2 else b+right*s
			_vertex(_ground(point),Vector2(_phase+distance,s),Vector2(length-distance,0))
		while step < end:
			var id := roundf((step+_phase)/SPACING)
			var point := a+forward*(step-travelled)+side*0.31*sin(id*3.74)
			_quad(point,2.0+fposmod(id,257.0),step)
			step += SPACING
		left = right
		travelled = end
		if end >= REACH: break
	_ribbon.surface_end()
