extends MeshInstance3D
## One transient, depth-tested surface per cast. No colliders or damage on clients.
const DURATION := {"barbarian":0.65,"knight":0.92,"mage":0.57,"ranger":1.95,"rogue":0.48}
const BLOOD := Color("#ff3621")
const GOLD := Color("#ffba43")
const STORM := Color("#389bff")
const LEAF := Color("#49ffb2")
const SHADE := Color("#ab54ff")
const UP := Vector3.UP
const RIM: Array[Vector2] = [
	Vector2(0,0.53),Vector2(0.22,0.38),Vector2(0.43,0.41),Vector2(0.33,-0.22),
	Vector2(0,-0.55),Vector2(-0.33,-0.22),Vector2(-0.43,0.41),Vector2(-0.22,0.38)
]

static var glow: StandardMaterial3D

var kind: String
var points := PackedVector3Array()
var strokes := ImmediateMesh.new()
var rng := RandomNumberGenerator.new()
var eye := Vector3.ZERO
var age := 0.0
var reach := 4.0
var duration := 1.0
var next_frame := 0.0
var fade := 1.0

static func play(parent: Node3D, ability: String, path: PackedVector2Array, radius := 0.0, pulses := 3):
	if not DURATION.has(ability) or path.is_empty(): return
	if ability in ["mage","ranger"] and path.size() < 2: return
	if ability == "rogue" and path.size() < 3: return
	var effect := new()
	effect.kind = ability
	effect.reach = radius if radius > 0 else (3.2 if ability == "ranger" else 4.0)
	effect.duration = 0.65*pulses if ability == "ranger" else DURATION[ability]
	for p in path: effect.points.append(Vector3(p.x,0,p.y))
	parent.add_child(effect)

func _ready():
	if not glow:
		glow = StandardMaterial3D.new()
		glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		glow.cull_mode = BaseMaterial3D.CULL_DISABLED
		glow.vertex_color_use_as_albedo = true
		glow.vertex_color_is_srgb = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh = strokes
	_process(0.0)

func _process(delta: float):
	age += delta
	var t: float = age / duration
	if t >= 1.0:
		queue_free()
		return
	if age < next_frame: return
	next_frame = age + 1.0/40.0
	var camera := get_viewport().get_camera_3d()
	if camera: eye = camera.global_position
	strokes.clear_surfaces()
	strokes.surface_begin(Mesh.PRIMITIVE_TRIANGLES,glow)
	fade = 1.0-smoothstep(0.55,1.0,t)
	match kind:
		"barbarian": whirlwind(t)
		"knight": bastion(t)
		"mage": lightning()
		"ranger": rain()
		"rogue": shadow_step(t)
	strokes.surface_end()

func vertex(v: Vector3, color: Color):
	strokes.surface_set_color(Color(color,color.a*fade))
	strokes.surface_add_vertex(v)

func band(a: Vector3, b: Vector3, c: Vector3, d: Vector3, edge: Color, tail: Color):
	vertex(a,edge)
	vertex(b,edge)
	vertex(c,tail)
	vertex(c,tail)
	vertex(d,tail)
	vertex(a,edge)

# A narrow core surrounded by two fading strips. Keep blades readable edge-on.
func streak(a: Vector3, b: Vector3, width: float, hue: Color, intensity := 1.0, taper := 1.0):
	var side := (b-a).cross(eye-a).normalized()*width
	var inner := Color(hue,intensity)
	var outer := Color(hue,0.0)
	band(a,b,b+side*taper,a+side,inner,outer)
	band(a,b,b-side*taper,a-side,inner,outer)
	var core := Color(hue.lerp(Color.WHITE,0.78),intensity)
	band(a-side*0.14,b-side*0.14*taper,b+side*0.14*taper,a+side*0.14,core,core)

func ray(angle: float) -> Vector3:
	return Vector3(cos(angle),0,sin(angle))

func ring(center: Vector3, radius: float, width: float, hue: Color):
	var a := Vector3.RIGHT
	for i in range(1,49):
		var b := ray(i*TAU/48.0)
		band(center+a*radius,center+b*radius,center+b*(radius-width),center+a*(radius-width),hue,Color(hue,0))
		a = b

func sparks(center: Vector3, hue: Color, t: float, radius: float):
	for i in 12:
		var dir := (ray(i*2.4)+UP*(sin(i*4.2)+0.4)).normalized()
		var end := center+dir*radius*(0.2+t)*(0.8+0.2*cos(i*27.3))
		streak(end-dir*0.19,end,0.043,hue,1.0-t,0.0)

func whirlwind(t: float):
	var origin := points[0]
	var radius := lerpf(1.6,reach,1.0-(1.0-t)**3)
	for j in 3:
		var head := j*TAU/3.0 + t*8.7
		var previous := Vector3.ZERO
		var previous_tail := Vector3.ZERO
		for i in 21:
			var u := i/20.0
			var dir := ray(head-u*1.98)
			var height := 1.01+0.29*sin(4.0*t+2.0*j)-0.44*u
			var tip := origin+dir*(radius-0.72*u)+UP*height
			var tail := tip+(UP*0.37-dir*0.2)*sin(PI*u)
			if i:
				var strength := minf(1.0,(1.0-u)*1.75)
				band(previous,tip,tail,previous_tail,Color(BLOOD,0.91*strength),Color(BLOOD,0))
				streak(previous,tip,0.12*strength,BLOOD,strength)
				streak(previous_tail,tail,0.038*strength,BLOOD,strength*0.73)
			else:
				sparks(tip,BLOOD,t,0.92)
			previous = tip
			previous_tail = tail

func bastion(t: float):
	var origin := points[0]
	var radius := lerpf(1.4,reach,1.0-(1.0-t)**4)
	ring(origin+UP*0.085,radius,0.46,GOLD)
	ring(origin+UP*0.1,radius-0.52,0.09,GOLD)
	var rise := 0.45+0.75*sin(t*PI)
	for i in 10:
		var dir := ray(i*TAU/10.0)
		var right := dir.cross(UP)
		var center := origin+dir*(radius-0.3)+UP*rise
		var last := center+right*RIM[-1].x+UP*RIM[-1].y
		for corner: Vector2 in RIM:
			var edge := center+right*corner.x+UP*corner.y
			streak(last,edge,0.053,GOLD)
			vertex(last,Color(GOLD,0.24))
			vertex(edge,Color(GOLD,0.24))
			vertex(center,Color(GOLD,0))
			last = edge
		var crest := center+UP*0.07
		streak(crest,center-UP*0.36,0.12,GOLD,1.0,0.0)
		streak(crest,center+UP*0.37,0.099,GOLD,1.0,0.0)
		for side in [right,-right]:
			streak(crest,crest+side*0.32+UP*0.085,0.11,GOLD,1.0,0.0)
			streak(crest-UP*0.13,crest+side*0.26-UP*0.05,0.052,GOLD,0.82,0.0)
			var foot: Vector3 = origin+dir*(radius-0.3)+side*0.57
			streak(foot,foot+UP*1.72,0.08,GOLD,0.71,0.0)

func lightning():
	# Stable forks for a few frames, then a different discharge along the same chain.
	rng.seed = 1234+int(age*16.0)
	var start := points[0]+UP*1.29
	var forward := points[0].direction_to(points[1])
	start += forward*0.29 + forward.cross(UP)*0.42
	for i in range(1,points.size()):
		var end := points[i]+UP*1.03-points[0].direction_to(points[i])*0.47
		var previous := start
		var side := (end-start).normalized().cross(UP)
		var count := clampi(ceili(start.distance_to(end)*3.0),7,36)
		for j in range(1,count+1):
			var u := float(j)/count
			var jitter := side*rng.randf_range(-0.24,0.24)+UP*rng.randf_range(-0.25,0.35)
			var tip := start.lerp(end,u) + jitter*sin(u*PI)
			if i > 1: tip += UP*sin(u*PI)*0.64
			var width := 0.12*minf(1.0,u*1.62) if i == 1 else 0.123
			streak(previous,tip,width,STORM)
			if j % 4 == 2 and (i > 1 or u > 0.42):
				var fork := tip + jitter*1.34
				streak(tip,fork,0.069,STORM,0.92,0.6)
				streak(fork,fork+UP*rng.randf_range(-0.5,0.5)+side*0.25,0.04,STORM,0.66,0.0)
			previous = tip
		sparks(end,STORM,age*1.5,0.96)
		start = end

func rain():
	var center := points[1]
	var pulse := int(age/0.65)
	var phase := fmod(age,0.65)/0.65
	ring(center+UP*0.07,reach,0.22,LEAF)
	ring(center+UP*0.06,reach*phase,0.18,Color(LEAF,1.0-phase))
	var forward := points[0].direction_to(center)
	var dir := (UP-forward*0.27).normalized()
	var wing := forward.cross(UP)
	for i in 25:
		var base := center+ray(i*2.4+pulse*0.9)*((reach-0.2)*sqrt(i/25.0))
		var fall := clampf(phase*2.55+1.0-fmod(i*0.37,1.0)*1.7,0,1)
		var tip := base+dir*(1.0-fall)*5.5
		var tail := tip+dir*0.95
		var brightness := 1.0-smoothstep(0.8,1.0,phase)
		streak(tip,tail,0.031,LEAF,brightness)
		for side in [-1,1]:
			var offset: Vector3 = wing*side*0.062
			vertex(tip,Color(Color.WHITE,brightness))
			vertex(tip+dir*0.18+offset,Color(LEAF,brightness))
			vertex(tip+dir*0.128,Color(LEAF,brightness))
			streak(tail-dir*0.21,tail+offset,0.039,LEAF,brightness,0.0)
		if fall < 1:
			var broad := wing*0.066
			band(tail-broad,tail+broad,tail+broad+dir*1.85,tail-broad+dir*1.85,Color(LEAF,0.45),Color(LEAF,0))

func shadow_step(t: float):
	var forward := points[1].direction_to(points[2])
	var right := forward.cross(UP)
	var distance := points[1].distance_to(points[2])
	var center := points[2]+UP*1.18-forward*minf(0.81,distance*0.58)
	for i in 5:
		var offset := UP*(0.34+i*0.21)+right*(0.36 if i%2 else -0.36)
		var end := points[1]+offset-forward*0.22
		streak((points[0]+offset).lerp(end,t),end,0.075,SHADE,0.68)
	for sign_x in [-1.0,1.0]:
		var diagonal: Vector3 = right*sign_x*0.55+UP*0.42
		var span := minf(1.0,0.38+t*3.4)
		var start := center+diagonal*span
		var end := center-diagonal*span
		streak(center,start,0.086,SHADE,1.0,0.0)
		streak(center,end,0.086,SHADE,1.0,0.0)
		# Taper the matching ribbon to a point on both sides.
		band(start,center,center-UP*0.105,start,SHADE,Color(SHADE,0))
		band(center,end,end,center-UP*0.105,SHADE,Color(SHADE,0))
	sparks(center,SHADE,t,0.61)
