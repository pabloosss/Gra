extends Control

# Shared by the game and the settings preview. Use logical pixels so it
# stays centered with fractional UI scale and arbitrary window aspect.
const PALETTE := [Color.WHITE,Color("#ffc96b"),Color("#7affe0"),Color("#ecff6b"),Color("#ff8580")]
var shape := 0
var tint := Color.WHITE
var radius := 6.0
var highlight := true
var hit := false

func _init():
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func configure(prefs: ConfigFile):
	shape = clampi(prefs.option("reticle"),0,3)
	tint = PALETTE[clampi(prefs.option("reticle_color"),0,PALETTE.size()-1)]
	radius = 6.0*clampf(prefs.option("reticle_size")/100.0,0.6,1.8)
	highlight = prefs.option("hit_marker")
	visible = prefs.option("crosshair")
	queue_redraw()

func mark(active: bool):
	if hit == active: return
	hit = active
	queue_redraw()

func _draw():
	var center := size*0.5
	var marked := hit and highlight
	for outline in [true,false]:
		var color := Color("#100e15d9") if outline else Color("#ff6946") if marked else tint
		var width := 3.2 if outline else 1.5
		match -1 if marked else shape:
			1: draw_circle(center,radius*0.28 + (1.0 if outline else 0.0),color,true,-1,true)
			2: draw_arc(center,radius*0.85,0,TAU,40,color,width,true)
			_:
				for i in 4:
					var v := Vector2.RIGHT.rotated(PI*0.5*i + (PI*0.25 if marked else 0.0))
					var gap := radius*0.44 if shape == 3 or marked else 0.0
					draw_line(center+v*gap,center+v*(radius+(0.8 if outline else 0.0)),color,width,true)
