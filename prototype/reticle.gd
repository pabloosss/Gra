extends Control

# Shared by the game and the settings preview. Use logical pixels so it
# stays centered with fractional UI scale and arbitrary window aspect.
const PALETTE := [Color.WHITE,Color("#ffc96b"),Color("#7affe0"),Color("#ecff6b"),Color("#ff8580")]
const INK := Color("#100e15d9")
const READY := Color("#ffdf91")
const RECOIL := 0.12
var shape := 0
var tint := Color.WHITE
var radius := 6.0
var highlight := true
var hit := false
var heavy := false
var pulse := 0.0
var charge := 0.0
var guard := 0.0
var accent := Color.WHITE

func _init():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)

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
	pulse = RECOIL if active and highlight and is_visible_in_tree() else 0.0
	set_process(pulse > 0)
	queue_redraw()

func _process(delta: float):
	pulse = maxf(0,pulse-delta)
	if pulse <= 0: set_process(false)
	queue_redraw()

func combat(power: float, block: float, color: Color, power_hit: bool):
	if charge == power and guard == block and color == accent and power_hit == heavy: return
	charge = clampf(power,0.0,1.0)
	guard = clampf(block,0.0,1.0)
	accent = color
	heavy = power_hit
	queue_redraw()

func _draw():
	var center := size*0.5
	if charge > 0 or guard > 0: draw_stance(center)
	for outline in [true,false]:
		var color := INK if outline else tint
		var width := 3.2 if outline else 1.5
		match shape:
			1: draw_circle(center,radius*0.28 + (1.0 if outline else 0.0),color,true,-1,true)
			2: draw_arc(center,radius*0.85,0,TAU,40,color,width,true)
			_:
				for i in 4:
					var v := Vector2.RIGHT.rotated(PI*0.5*i)
					var gap := radius*0.44 if shape == 3 else 0.0
					draw_line(center+v*gap,center+v*(radius+(0.8 if outline else 0.0)),color,width,true)
	if hit and highlight: draw_hit(center)

# Leave the configured center visible. Power sweeps below it, guard closes overhead.
func draw_stance(center: Vector2):
	var r := radius+8
	if charge > 0:
		var start := PI*0.84
		var end := PI*0.16
		var full := charge >= 1.0
		draw_arc(center,r,start,end,32,INK,4.0,true)
		draw_arc(center,r,start,lerpf(start,end,charge),32,READY if full else accent,2.4 if full else 1.6,true)
		if full:
			draw_set_transform(center+Vector2.DOWN*r,PI*0.25)
			draw_rect(Rect2(-3,-3,6,6),INK)
			draw_rect(Rect2(-2,-2,4,4),READY)
			draw_set_transform(Vector2.ZERO)
	if guard > 0:
		for side in [-1.0,1.0]:
			var start: float = -PI*0.5 + side*1.25
			var end: float = start - side*1.18*guard
			draw_arc(center,r,start,end,20,INK,4.0,true)
			draw_arc(center,r,start,end,20,accent,2.0,true)

func draw_hit(center: Vector2):
	# A brief, outward kick distinguishes contact from winding up or missing.
	var kick := pow(pulse/RECOIL,2)*4
	var color := READY if heavy else Color("#ff794c")
	for i in 4:
		var v := Vector2.RIGHT.rotated(PI*0.5*i+PI*0.25)
		var a := center+v*(radius*0.75+2.0+kick)
		var b := a+v*(9.0 if heavy else 5.0)
		draw_line(a-v,b+v,INK,4.0,true)
		draw_line(a,b,color,2.5 if heavy else 1.6,true)
