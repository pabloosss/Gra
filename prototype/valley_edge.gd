extends MeshInstance3D

# Replace the perimeter box's visual mesh only. Its child StaticBody3D remains
# identical on the server and on the client. A whole bank uses one draw call.
const ROCK := Color("#343544")
const SHALE := Color("#51576a")
const MOSS := Color("#394a49")
const PINE := Color("#111c2c")
const NEEDLES := Color("#1b3946")

func _ready():
	if "--server" in OS.get_cmdline_user_args(): return
	var span := (mesh as BoxMesh).size
	var across := span.x > span.z
	var along := Vector3.RIGHT if across else Vector3.BACK
	var outside := Vector3.BACK*signf(position.z) if across else Vector3.RIGHT*signf(position.x)
	var width := maxf(span.x,span.z)
	var origin := Vector3.DOWN*position.y-outside*0.5
	var rng := RandomNumberGenerator.new()
	rng.seed = str(name).hash()
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous := PackedVector3Array()
	var columns := ceili(width / 1.65)
	for i in columns + 1:
		var s := (float(i)/columns - 0.5)*width
		var point := origin + along*s
		var axis := point + along*rng.randf_range(-0.49,0.49)
		var crest := 4.75 + 0.68*sin(s*0.29) + 1.3*cos(s*0.088+2.6) + rng.randf_range(-0.4,0.95)
		var ridge := PackedVector3Array([
			point + Vector3.DOWN*0.55,
			axis + Vector3.UP*rng.randf_range(0.45,1.2) + outside*rng.randf_range(-0.08,0.24),
			point + Vector3.UP*crest*0.6 + outside*rng.randf_range(-0.1,0.6),
			axis + Vector3.UP*crest*0.8 + outside*rng.randf_range(0.25,1.6),
			point + Vector3.UP*crest + outside*rng.randf_range(1.7,3.8),
			point + Vector3.UP*(crest - 1.0) + outside*6.8
		])
		if not previous.is_empty():
			var rock := ROCK.lerp(SHALE,rng.randf())
			if rng.randf() < 0.35: rock = rock.lerp(MOSS,0.65)
			for j in 5:
				var tint := rock.darkened(rng.randf_range(0.03,0.3)+(0.36 if j==0 else 0.0))
				face(surface,tint,previous[j],ridge[j],previous[j+1])
				face(surface,tint.lerp(MOSS if j == 4 else SHALE,rng.randf_range(0.15,0.63)),
					previous[j+1],ridge[j],ridge[j+1])
		previous = ridge
		# Leave occasional windows between groves, especially along the main road.
		if across and absf(s) < 9.0: continue
		var chance := 0.59+0.29*sin(0.42*s)
		if rng.randf() < chance:
			var trunk := point + outside*rng.randf_range(4.0,12.0)
			fir(surface,trunk,along,outside,crest+rng.randf_range(1.9,9.4),rng)
		if rng.randf() < 0.57:
			var trunk := point + outside*rng.randf_range(13.0,25.0)
			fir(surface,trunk,along,outside,rng.randf_range(7.0,17.0),rng)
	mesh = surface.commit()
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://art/trakt/escarpment.gdshader")
	skin.set_shader_parameter("stone",preload("res://art/village/popiol.webp"))
	material_override = skin
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func face(surface: SurfaceTool, tint: Color, a: Vector3, b: Vector3, c: Vector3):
	surface.set_color(tint)
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)

# Slightly bent trunks, with pointed, overhanging layers. The two sides of each
# bough meet in a lit fold, so silhouettes are legible at grazing angles.
func fir(surface: SurfaceTool, base: Vector3, along: Vector3, outside: Vector3,
		height: float, rng: RandomNumberGenerator):
	var lean := Vector3.UP*height + along*rng.randf_range(-0.84,0.84)
	var span := along*height*rng.randf_range(0.12,0.205)
	var tint := PINE.lerp(NEEDLES,rng.randf())
	for i in 5:
		var crown := base + lean*(1.0-0.155*i)
		var foot := base + lean*(0.676-0.155*i)
		var width := span * (0.366+0.155*i)
		var fold := foot + Vector3.UP*height*0.055 - outside*width.length()*0.72
		face(surface,tint,crown,foot-width,fold)
		face(surface,tint.lerp(SHALE,0.21),crown,fold,foot+width*1.1)
