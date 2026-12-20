extends RefCounted

# A single short-lived, depth-tested surface per confirmed manoeuvre. The
# server sends the two positions once. Animation runs at local render speed.
const LIFETIME := {"parry":0.31,"evade":0.27,"power":0.24}
const HUES := preload("res://combat_style.gd").COLORS

static func play(parent: Node, kind: String, origin: Vector2, target: Vector2, profession: String):
	if not LIFETIME.has(kind) or not HUES.has(profession): return
	if not origin.is_finite() or not target.is_finite(): return
	if kind == "evade" and origin.is_equal_approx(target): return
	var flash := Accent.new()
	flash.kind = kind
	flash.duration = LIFETIME[kind]
	flash.profession = profession
	flash.hue = HUES[profession]
	flash.start = Vector3(origin.x,0,origin.y)
	flash.end = Vector3(target.x,0,target.y)
	flash.forward = flash.start.direction_to(flash.end)
	if flash.forward.is_zero_approx(): flash.forward = Vector3.BACK
	flash.right = flash.forward.cross(Vector3.UP)
	parent.add_child(flash)

# Reuse the skill ribbons, including their cached additive material.
class Accent extends "res://skill_visual.gd":
	var profession: String
	var hue: Color
	var start: Vector3
	var end: Vector3
	var forward: Vector3
	var right: Vector3

	func _process(delta: float):
		age += delta
		if age >= duration:
			queue_free()
			return
		if age < next_frame: return
		next_frame = (floorf(age*40)+1.0)/40.0
		var camera := get_viewport().get_camera_3d()
		if camera: eye = camera.global_position
		var t := age/duration
		fade = 1.0-smoothstep(0.23,1.0,t)
		strokes.clear_surfaces()
		strokes.surface_begin(Mesh.PRIMITIVE_TRIANGLES,glow)
		match kind:
			"parry": deflect(t)
			"evade": trail(t)
			"power": impact(t)
		strokes.surface_end()

	func radial(angle: float) -> Vector3:
		return right*cos(angle)+UP*sin(angle)

	func deflect(t: float):
		var center := end-forward*(0.83+t*0.16)+UP*1.36
		var size := 0.18+0.13*(1.0-(1.0-t)**3)
		if profession in ["mage","necromancer"]:
			# A broken circle with inward-facing points leaves the sight open.
			for i in 6:
				var angle := i*TAU/6.0+t*0.54
				var previous := center+radial(angle)*size
				for j in range(1,5):
					var tip := center+radial(angle+j*0.21)*size
					streak(previous,tip,0.013,hue,0.84)
					previous = tip
				var point := center+radial(angle+0.42)*size*0.62
				streak(point,center+radial(angle+0.18)*size,0.014,hue,0.75,0.15)
				streak(point,center+radial(angle+0.66)*size,0.014,hue,0.75,0.15)
		else:
			var previous := center+(right*RIM[-1].x+UP*RIM[-1].y)*size*2
			for corner in RIM:
				var tip := center+(right*corner.x+UP*corner.y)*size*2
				streak(previous,tip,0.019,hue,0.92)
				previous = tip
			for sign_x in [-1,1]:
				streak(center-UP*0.05,center+right*sign_x*size*0.8+UP*0.06,0.024,hue,0.87,0.0)
		shards(center,t,0.41)

	func trail(t: float):
		var head := lerpf(0.39,1.0,smoothstep(0.0,0.58,t))
		for i in 4:
			var side := right*(0.19+i*0.056)*(1 if i%2 else -1)
			var previous := start.lerp(end,t)+side+UP*(0.28+i*0.26)
			for j in range(1,8):
				var u := j/7.0
				var offset := side*(1+0.5*sin(PI*u))+UP*(0.28+i*0.26+sin(PI*u)*0.13)
				var tip := start.lerp(end,lerpf(t,head,u))+offset
				streak(previous,tip,0.033,hue,sin(PI*(u-0.07))*0.73)
				previous = tip

	func impact(t: float):
		var span := start.distance_to(end)
		var center := end-forward*minf(0.46,span*0.33)+UP*1.19
		var size := clampf(span*0.42,0.24,0.64)*(0.57+0.43*(1.0-(1.0-t)**3))
		match profession:
			"barbarian":
				var tip := center+radial(0.24+t*0.65)*size
				for i in range(1,13):
					var tail := center+radial(0.24+t*0.65+i*0.23)*size
					streak(tip,tail,size*0.106*sin(PI*(i-0.5)/12.0),hue)
					tip = tail
			"knight":
				for i in 4:
					streak(center,center+radial(i*PI*0.5)*size*(1.0 if i%2 else 0.62),0.053,hue,0.94,0.0)
			"ranger":
				for i in 3:
					var v := radial(i*TAU/3.0+PI/2)
					var tip := center+v*size*0.42
					for sign_x in [-1,1]:
						streak(tip,center+(v+v.cross(forward)*sign_x*0.3)*size,0.041,hue,0.9,0.0)
			"rogue":
				for i in [-1,1]:
					var cut: Vector3 = (UP+right*i)*0.7*size
					streak(center,center+cut,0.046,hue,1.0,0.0)
					streak(center,center-cut,0.046,hue,1.0,0.0)
			"mage":
				for i in 5:
					var a := i*TAU/5.0+0.4
					var joint := center+radial(a)*size*0.50
					var elbow := center+radial(a+0.53)*size*0.43
					streak(center,joint,0.034,hue)
					streak(joint,elbow,0.029,hue)
					streak(elbow,center+radial(a+0.22)*size,0.027,hue,1.0,0.0)
			"necromancer":
				for i in 3:
					var previous := center-UP*size*0.6
					for j in range(1,9):
						var u := j/8.0
						var tip := center+(UP*(u*1.6-0.6)+ray(i*TAU/3.0+t*2+u*3)*sin(PI*u)*0.73)*size
						streak(previous,tip,0.04,hue,1.0-u*0.5)
						previous = tip
		shards(center,t,size*1.37)

	func shards(center: Vector3, t: float, radius: float):
		for i in 9:
			var v := radial(2.4*i+0.24)+forward*(0.38*cos(i*4.6))
			var tip := center+v*radius*(0.14+t)*(1+0.23*cos(i*15.3))-UP*t*t*0.22
			streak(tip-v*radius*0.19,tip,0.017,hue,1.0-t,0.0)
