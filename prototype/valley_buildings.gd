extends "res://pilgrim_trail.gd"
## Fixed scenery is identical for all players. Only the text at a lantern
## depends on a particular traveller's discoveries.
const Yards := preload("res://valley_yards.gd")
const Architecture := preload("res://trakt_architecture.gd")
const BOARD_Z := 3.95
const PAPER := Color("#ffe4aa")
const INK := Color("#492f31")
const SEAL := Color("#ce3f28")
const SALVIA := Color("#66986b")

func _ready():
	var dedicated := "--server" in OS.get_cmdline_user_args()
	var walls := BoxShape3D.new()
	walls.size = Vector3(8,4,6.4)
	var board := BoxShape3D.new()
	board.size = Vector3(1.38,1.3,0.66)
	for yard: Array in Yards.YARDS:
		var point: Vector2 = yard[0]
		var site := StaticBody3D.new()
		site.name = str(yard[2]).capitalize().replace(" ","") + str(get_child_count())
		site.position = Vector3(point.x,0,point.y)
		site.rotation_degrees.y = yard[1]
		var shell := CollisionShape3D.new()
		shell.shape = walls
		shell.position.y = 2
		site.add_child(shell)
		if not dedicated:
			site.add_child(Architecture.build(yard[2]))
		var entry: String = yard[3]
		if not entry.is_empty():
			var lectern := CollisionShape3D.new()
			lectern.shape = board
			lectern.position = Vector3(0,0.65,BOARD_Z)
			site.add_child(lectern)
			if not dedicated: exhibit(site,entry)
		add_child(site)

func exhibit(site: StaticBody3D, id: String):
	# A crooked ledger, pinned paper, wax seal and a distinct object as a clue.
	for batch in [canvas,glass,shadows]:
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
		batch.set_smooth_group(-1)
	pose = Transform3D.IDENTITY
	contact(Vector3(0,0,BOARD_Z),1.1,0.57)
	for side: int in [-1,1]:
		timber(Vector3(side*0.49,0.53,BOARD_Z),Vector3(0.13,1.06,0.23),WOOD)
		timber(Vector3(side*0.49,0.13,BOARD_Z),Vector3(0.18,0.12,0.5),IRON)
	timber(Vector3(0,0.44,BOARD_Z),Vector3(1.18,0.09,0.12),WOOD)
	timber(Vector3(0,1.0,BOARD_Z),Vector3(1.43,0.12,0.61),WOOD)
	timber(Vector3(0,1.05,BOARD_Z+0.29),Vector3(1.47,0.04,0.05),BRASS)
	# Tilt the parchment towards the approaching player.
	pose = Transform3D(Basis(Vector3.RIGHT,-0.98),Vector3(0.08,1.28,BOARD_Z))
	timber(Vector3.ZERO,Vector3(0.74,0.68,0.06),IRON)
	timber(Vector3(0,0,0.039),Vector3(0.61,0.55,0.015),PAPER)
	for row in 5:
		var width := 0.39 if row != 4 else 0.22
		timber(Vector3(-0.2+width*0.5,0.16-row*0.066,0.05),Vector3(width,0.013,0.006),INK)
	rod(Vector3(0.18,-0.19,0.05),Vector3(0.18,-0.19,0.077),0.065,SEAL)
	pose = Transform3D.IDENTITY
	rod(Vector3(-0.56,1,BOARD_Z),Vector3(-0.56,1.53,BOARD_Z),0.055,BRASS)
	beacon(Vector3(-0.56,1.7,BOARD_Z),AMBER)
	# Small tabletop clues are part of the same meshes as the lectern.
	pose = Transform3D(Basis.IDENTITY,Vector3(0.57,1.06,BOARD_Z))
	match id:
		"gate":
			rod(Vector3.ZERO,Vector3.UP*0.43,0.04,BRASS)
			timber(Vector3(0,0.43,0),Vector3(0.18,0.14,0.06),BRASS)
			timber(Vector3(0,0.43,0.031),Vector3(0.1,0.068,0.013),IRON)
			timber(Vector3(0.05,0.1,0),Vector3(0.14,0.067,0.058),BRASS)
		"relay":
			for i in 9:
				var a := Vector3.DOWN.rotated(Vector3.BACK,(i-4.5)*0.51)
				var b := Vector3.DOWN.rotated(Vector3.BACK,(i-3.5)*0.51)
				rod(Vector3.UP*0.18+a*0.15,Vector3.UP*0.18+b*0.15,0.034,BRASS)
		"orchard":
			rod(Vector3.ZERO,Vector3.UP*0.18,0.1,WOOD,0.14)
			for i in 5:
				var tip := Vector3(0.18,0,0).rotated(Vector3.UP,i*TAU/5.0)+Vector3.UP*(0.39+i*0.023)
				rod(Vector3.UP*0.1,tip,0.025,SALVIA,0.018)
				rod(tip,tip+Vector3.UP*0.062,0.052,PAPER,0.032)
		"mill":
			rod(Vector3.ZERO,Vector3.UP*0.22,0.13,SAND,0.155)
			rod(Vector3.UP*0.22,Vector3.UP*0.29,0.15,SAND,0.064)
			rod(Vector3.UP*0.29,Vector3.UP*0.39,0.05,LINEN,0.1)
			rod(Vector3.UP*0.28,Vector3.UP*0.31,0.082,WINE)
		"mine":
			timber(Vector3(0,0.25,0),Vector3(0.055,0.48,0.06),WOOD,-0.18)
			rod(Vector3(-0.17,0.5,0),Vector3(0.14,0.45,0),0.074,STONE,0.024)
		"graves":
			timber(Vector3(0,0.26,0),Vector3(0.12,0.52,0.095),SLATE)
			timber(Vector3(0,0.36,0),Vector3(0.34,0.1,0.085),STONE)
			timber(Vector3(0,0.35,0.06),Vector3(0.08,0.08,0.021),BRASS,PI/4)
		"crossing":
			for i in 3:
				var foot := Vector3((i-1)*0.115,0,0.1 if i == 1 else -0.02)
				var wick := foot + Vector3.UP*(0.19+i*0.07)
				rod(foot,wick,0.052,PAPER)
				rod(wick,wick+Vector3.UP*0.11,0.039,AMBER,0.002,true)
		"ward":
			for i in 2:
				var end := Vector3(0,0.084+i*0.165,-0.13)
				rod(end,end+Vector3.BACK*0.26,0.086,PAPER)
				rod(end+Vector3.BACK*0.26,end+Vector3.BACK*0.27,0.04,TWINE)
		"chapel":
			rod(Vector3.UP*0.05,Vector3.UP*0.28,0.16,BRASS,0.075)
			rod(Vector3.UP*0.28,Vector3.UP*0.38,0.035,BRASS)
			rod(Vector3.UP*0.032,Vector3.UP*0.075,0.18,LINEN)
	# finish() adds one mesh per material. Parent them to the building so
	# culling uses the local yard and no component survives a scene change.
	for batch in [canvas,glass,shadows]:
		finish(batch,batch != canvas)
		var part := get_child(-1) as MeshInstance3D
		remove_child(part)
		part.visibility_range_end = 48
		part.visibility_range_end_margin = 4
		site.add_child(part)
