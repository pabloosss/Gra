extends Control
## A reusable wax seal for a claimed reward. No font glyphs, particles or timers
## left running once the travelling light has settled.
const GOLD := Color("#e8b465")
const LIGHT := Color("#fff1b5")
var progress := 1.0
var animation: Tween

func _init():
	mouse_filter = MOUSE_FILTER_IGNORE

func imprint():
	if animation: animation.kill()
	animation = create_tween()
	animation.tween_method(_advance,0.0,1.0,0.92)

func _advance(value: float):
	progress = value
	queue_redraw()

func _draw():
	var at := size * .5
	var r := minf(at.x,at.y)
	if r < 2: return
	var t := progress
	var impact := smoothstep(.0,.21,t)
	var flash := sin(PI*t)
	var radius := r*(1.3 - .3*impact)
	if t < 1:
		for i in 6:
			draw_circle(at,r*(1.0+i*.26),Color(1.0,.62,.20,flash*.105))
		draw_arc(at,r*(.75+1.6*t),0,TAU,48,Color(1.0,.84,.42,flash*.87),1.6,true)
		for i in 22:
			var dir := Vector2.from_angle(i*2.4)
			var tip := at + dir*r*(.95+t*(1.27+.5*sin(i*10.0)))
			draw_line(tip,tip-dir*r*.23,Color(1.0,.81,.41,flash),1.45,true)
	# Twelve pleats in the wax and a brass ring with a lit upper rim.
	var wax := PackedVector2Array()
	for i in 48:
		wax.append(at+Vector2.from_angle(TAU*i/48.0)*radius*(1.0+.056*cos(i*PI*.5)))
	draw_colored_polygon(wax,Color("#153831"))
	draw_polyline(wax,GOLD,1.3,true)
	draw_circle(at,radius*.92,Color("#0c171c"),true,-1,true)
	draw_circle(at,radius*.79,Color("#205548"),true,-1,true)
	draw_arc(at,radius*.825,0,TAU,48,GOLD,maxf(1.0,r*.078),true)
	draw_arc(at,radius*.825,PI,TAU*.86,24,LIGHT,maxf(1.0,r*.082),true)
	draw_arc(at,radius*.68,.2,PI-.5,16,Color("#93d8b8"),1.0,true)
	var a := at+Vector2(-.49,-.05)*radius
	var b := at+Vector2(-.13,.34)*radius
	var c := at+Vector2(.51,-.39)*radius
	if t > .14:
		var tick := PackedVector2Array([a,a.lerp(b,smoothstep(.14,.30,t))])
		if t > .30: tick.append(b.lerp(c,smoothstep(.30,.57,t)))
		draw_polyline(tick,Color("#082623"),radius*.27,true)
		draw_polyline(tick,LIGHT,radius*.18,true)
