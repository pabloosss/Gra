extends VBoxContainer

signal requested(command: String)
signal close

const Style := preload("res://crypt_theme.gd")
const Talents := preload("res://talents.gd")
const Icon := preload("res://talent_icon.gd")

# Locked talents still take focus so their requirements can be read.
class Sigil extends Button:
	var caption := Label.new()
	var glyph: Control
	var owned := false
	var available := false
	var chosen := false
	var color: Color
	var radius: float
	var major: bool

	func _init(id: String, tint: Color):
		color = tint
		major = Talents.NODES[id].cost == 2
		var blank := StyleBoxEmpty.new()
		for state in ["normal","hover","focus","pressed","hover_pressed"]:
			add_theme_stylebox_override(state,blank)
		mouse_default_cursor_shape = CURSOR_POINTING_HAND
		glyph = Icon.new(id)
		add_child(glyph)
		caption.text = Talents.NODES[id].title
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		caption.mouse_filter = MOUSE_FILTER_IGNORE
		caption.add_theme_constant_override("outline_size",3)
		caption.add_theme_color_override("font_outline_color",Color("#120f13"))
		add_child(caption)

	func place(center: Vector2, width: float, diameter: int, font_size: int):
		radius = diameter*0.5
		caption.add_theme_font_size_override("font_size",font_size)
		var label_size := caption.get_minimum_size()
		size = Vector2(maxf(width,label_size.x),diameter+label_size.y+1)
		position = (center-Vector2(size.x*0.5,radius)).round()
		glyph.size = Vector2.ONE*(diameter-5)
		glyph.position = Vector2(size.x*0.5-radius+2.5,2.5)
		caption.size = Vector2(size.x,label_size.y)
		caption.position = Vector2(0,diameter+1)

	func update_style():
		glyph.modulate = Color.WHITE if owned or available or chosen else Color(0.7,0.68,0.68,0.83)
		var ink := color if owned else Style.PAPER if available else Style.MUTED
		caption.add_theme_color_override("font_color",Color("#ffe6a9") if chosen else ink)
		queue_redraw()

	func _draw():
		var c := Vector2(size.x*0.5,radius)
		var rim := color if owned else Style.GOLD if available else Color("#77655a")
		var box := Rect2(c-Vector2.ONE*radius,Vector2.ONE*radius*2.0)
		var gold := Color("#ffe4a0")
		if chosen or owned:
			for i in range(1,6):
				draw_rect(box.grow(i*1.6),Color(gold if chosen else color,0.055))
		draw_rect(box.grow(2),Color("#100d0e"))
		draw_rect(box,Color("#120f14").lerp(color,0.19 if owned else 0.06))
		draw_rect(box,rim,false,1.8 if owned else 1.2)
		draw_rect(box.grow(-2),Color(rim,0.36),false,0.8)
		if chosen: draw_rect(box.grow(3.0),gold,false,1.4)
		# Two-point talents have a double frame with extended corners.
		if major or chosen:
			for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,1)]:
				var tip: Vector2 = c + corner*(radius+2.0)
				var line := PackedVector2Array([tip-Vector2(corner.x*7,0),tip,tip-Vector2(0,corner.y*7)])
				draw_polyline(line,gold if chosen else rim,2,true)
		var badge := c + Vector2(radius,radius-3)
		draw_circle(badge,7.2,Color("#171317"),true,-1,true)
		draw_circle(badge,7.2,rim,false,1,true)
		if owned:
			draw_polyline(PackedVector2Array([badge+Vector2(-4,0),badge+Vector2(-1,3),badge+Vector2(4,-3)]),color,2,true)
		elif available:
			draw_line(badge-Vector2(4,0),badge+Vector2(4,0),rim,2,true)
			draw_line(badge-Vector2(0,4),badge+Vector2(0,4),rim,2,true)
		else:
			draw_arc(badge+Vector2(0,-1),2.3,PI,TAU,8,Style.MUTED,1.3,true)
			draw_rect(Rect2(badge+Vector2(-3,-1),Vector2(6,5)),Style.MUTED)

class Branch extends Control:
	var heading := Label.new()
	var color: Color
	var slots: Dictionary
	var nodes := {}
	var centers := {}

	func _init(data: Dictionary, face: Font):
		color = data.color
		slots = data.slots
		size_flags_horizontal = SIZE_EXPAND_FILL
		heading.text = data.title
		heading.add_theme_color_override("font_color",Style.GOLD)
		heading.add_theme_font_override("font",face)
		heading.add_theme_font_size_override("font_size",18)
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(heading)
		for id in slots:
			var tint := color
			if id in ["frost","frostbite","shatter"]: tint = Color("#84ceff")
			elif id in ["dodge","counter","breath","veil"]: tint = Color("#70dabb")
			var button := Sigil.new(id,tint)
			nodes[id] = button
			add_child(button)
		resized.connect(arrange)

	func arrange():
		heading.position = Vector2(0,1)
		heading.size = Vector2(size.x,25)
		var step := (size.y-30)/5.0
		var font_size := 12 if size.x < 390 else 13 if size.x < 485 else 14
		var diameter := clampi(floori(step)-font_size-14,22,54)
		for id in slots:
			var spot: Vector2 = slots[id]
			var node: Sigil = nodes[id]
			var width := floorf(size.x*0.237)
			var center := Vector2(size.x*spot.x,30+spot.y*step+(step-font_size-5)*0.5).round()
			centers[id] = center
			node.place(center,width,diameter+(4 if node.major else 0),font_size)
		queue_redraw()

	func _draw():
		if centers.is_empty(): return
		var bg := Color("#141116")
		var corners := PackedVector2Array([Vector2.ZERO,Vector2(size.x,0),size,Vector2(0,size.y)])
		var top := bg.lerp(color,0.075)
		draw_polygon(corners,PackedColorArray([top,top,bg,bg]))
		draw_rect(Rect2(Vector2.ONE*0.5,size-Vector2.ONE),Style.BORDER,false)
		var half := heading.get_minimum_size().x*0.5 + 12
		var x := size.x*0.5
		for side in [-1,1]:
			var edge := Vector2(x+side*half,14)
			draw_line(edge,Vector2(x+side*(x-12),14),Style.BORDER,1,true)
			draw_colored_polygon(PackedVector2Array([edge+Vector2.UP*3,edge+Vector2.RIGHT*3,
				edge+Vector2.DOWN*3,edge+Vector2.LEFT*3]),Style.GOLD)
		for id in slots:
			var node: Sigil = nodes[id]
			for key in Talents.NODES[id].requires:
				var parent: Sigil = nodes[key]
				var tone := Color("#786152")
				if parent.owned: tone = parent.color.darkened(0.22) if node.owned else Style.GOLD
				if node.chosen: tone = Color("#ffe5a0")
				var start: Vector2 = centers[key]
				var end: Vector2 = centers[id]
				draw_line(start,end,Color("#0c090c"),4.4,true)
				draw_line(start,end,tone,2.0 if parent.owned or node.chosen else 1.25,true)
		# Break the links underneath the captions instead of crossing the letters.
		for node: Sigil in nodes.values():
			var span := node.caption.get_minimum_size().x + 5
			var rect := Rect2(node.position+node.caption.position+Vector2((node.size.x-span)*0.5,0),
				Vector2(span,node.caption.size.y))
			draw_rect(rect,top.lerp(bg,rect.position.y/size.y))

class Divider extends Control:
	func _draw():
		var mid := Vector2(size.x*0.5,size.y*0.5)
		draw_line(Vector2(mid.x,0),Vector2(mid.x,size.y),Color("#a34539"),2)
		for point in [Vector2(mid.x,9),mid,Vector2(mid.x,size.y-9)]:
			var gem := PackedVector2Array([point+Vector2.UP*8,point+Vector2.RIGHT*4,
				point+Vector2.DOWN*8,point+Vector2.LEFT*4,point+Vector2.UP*8])
			draw_colored_polygon(gem.slice(0,4),Color("#9c322d"))
			draw_polyline(gem,Style.GOLD,1,true)

var bar := HBoxContainer.new()
var buttons := {}
var selected := ""
var points := Label.new()
var learn := Button.new()
var reset := Button.new()
var confirm := Button.new()
var cancel := Button.new()
var back := Button.new()
var portrait := Icon.new("bleed")
var description := Label.new()
var requirement := Label.new()
var branches := HBoxContainer.new()
var title := Label.new()
var notice := Label.new()
var question := Label.new()
var hero := {}
var snapshot := []
var pinned := ""

func setup(viewport_size: Vector2):
	add_theme_constant_override("separation",6)
	bar.size_flags_horizontal = SIZE_EXPAND_FILL
	bar.size_flags_vertical = SIZE_SHRINK_CENTER
	var face := Style.heading_font()
	points.add_theme_color_override("font_color",Style.GOLD)
	points.size_flags_horizontal = SIZE_EXPAND_FILL
	bar.add_child(points)
	question.text = "Zwrócić wszystkie punkty?"
	question.size_flags_horizontal = SIZE_EXPAND_FILL
	bar.add_child(question)
	reset.text = "Zwróć punkty"
	confirm.text = "Zwróć wszystkie"
	cancel.text = "Anuluj"
	back.text = "Wróć  [Esc]"
	Style.set_action_icon(back,"back",18)
	for button in [reset,confirm,cancel,back]: bar.add_child(button)
	reset.pressed.connect(ask_reset.bind(true))
	cancel.pressed.connect(ask_reset.bind(false))
	confirm.pressed.connect(reset_all)
	back.pressed.connect(close.emit)
	ask_reset(false)
	add_child(branches)
	branches.add_theme_constant_override("separation",0)
	var rows := [[],[],[],[],[]]
	for data in Talents.TREES:
		if branches.get_child_count() > 0:
			var spine := Divider.new()
			spine.custom_minimum_size.x = 12
			branches.add_child(spine)
		var branch := Branch.new(data,face)
		branches.add_child(branch)
		for id in data.slots:
			var button: Sigil = branch.nodes[id]
			rows[roundi(data.slots[id].y)].append(button)
			buttons[id] = button
			button.mouse_entered.connect(preview.bind(id))
			button.mouse_exited.connect(restore_pin)
			button.focus_entered.connect(pin.bind(id))
			button.pressed.connect(choose.bind(id))

	# Automatic focus search would jump diagonally between rows.
	for line in rows:
		for i in line.size():
			var node: Button = line[i]
			node.focus_neighbor_left = node.get_path_to(line[maxi(0,i-1)])
			node.focus_neighbor_right = node.get_path_to(line[mini(line.size()-1,i+1)])

	var info := PanelContainer.new()
	info.add_theme_stylebox_override("panel",Style.surface(Color("#171417"),Style.BORDER,12))
	add_child(info)
	var row := HBoxContainer.new()
	info.add_child(row)
	portrait.custom_minimum_size = Vector2(59,59)
	portrait.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(portrait)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation",2)
	row.add_child(words)
	title.add_theme_font_override("font",face)
	title.add_theme_font_size_override("font_size",18)
	var heading := HBoxContainer.new()
	words.add_child(heading)
	heading.add_child(title)
	# Live notifications must not move the talent under the cursor.
	notice.size_flags_horizontal = SIZE_EXPAND_FILL
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	notice.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	notice.add_theme_font_size_override("font_size",13)
	notice.add_theme_color_override("font_color",Style.GOLD)
	heading.add_child(notice)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_size_override("font_size",14)
	words.add_child(description)
	requirement.add_theme_font_size_override("font_size",13)
	requirement.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(requirement)
	Style.primary(learn)
	learn.size_flags_vertical = SIZE_SHRINK_CENTER
	learn.custom_minimum_size.x = 164
	learn.disabled = true
	learn.pressed.connect(learn_selected)
	row.add_child(learn)
	# Reserve the description's second line to keep the graph steady on hover.
	description.custom_minimum_size.y = 43
	fit(viewport_size)
	focus_first.call_deferred()

func focus_first():
	if is_visible_in_tree() and pinned.is_empty():
		buttons[Talents.TREES[0].slots.keys()[0]].grab_focus()

func fit(viewport_size: Vector2):
	custom_minimum_size.x = clampf(viewport_size.x-104,660,1000)
	branches.custom_minimum_size.y = clampf(viewport_size.y-194,255,480)

func refresh(p: Dictionary):
	if not p.has("talents"): return
	hero = p
	var reason := Talents.reset_blocked(p)
	var state := [p.talents,Talents.level(p),p.hp > 0,reason,p.get("talent_training",false)]
	if state == snapshot: return
	snapshot = state.duplicate(true)
	var level := "Trening" if p.get("talent_training",false) else "Poziom %d" % Talents.level(p)
	points.text = "%s     ·     Wolne punkty   %d / %d" % [level,Talents.available(p),Talents.budget(p)]
	reset.disabled = not reason.is_empty()
	reset.tooltip_text = reason
	if reset.disabled: ask_reset(false)
	for id in buttons:
		var node: Sigil = buttons[id]
		node.owned = id in p.talents
		node.available = Talents.blocked(p,id).is_empty()
		node.update_style()
	if selected.is_empty(): selected = Talents.TREES[0].slots.keys()[0]
	var was_learning := learn.has_focus()
	preview(selected)
	if was_learning and learn.disabled: buttons[selected].grab_focus()

func preview(id: String):
	if hero.is_empty() or question.visible: return
	if buttons.has(selected):
		buttons[selected].chosen = false
		buttons[selected].update_style()
	selected = id
	var button: Sigil = buttons[id]
	button.chosen = true
	button.update_style()
	for branch in branches.get_children(): branch.queue_redraw()
	var data: Dictionary = Talents.NODES[id]
	var reason := Talents.blocked(hero,id)
	portrait.talent = id
	title.text = data.title
	title.add_theme_color_override("font_color",button.color)
	description.text = data.text
	learn.disabled = not reason.is_empty()
	learn.text = "Poznany" if button.owned else "Naucz się   ·   %d pkt" % data.cost
	requirement.text = reason
	if reason.is_empty():
		requirement.text = "Dostępny" if hero.get("talent_training",false) else "Dostępny od poziomu %d" % data.level
		if selected != pinned: requirement.text += "   ·   Kliknij talent, aby go wybrać."
	requirement.add_theme_color_override("font_color",Style.TRACK if button.owned else Style.EMBER if learn.disabled else Style.GOLD)

func pin(id: String):
	if question.visible: return
	pinned = id
	preview(id)

func choose(id: String):
	pin(id)
	if not learn.disabled: learn.grab_focus()

func restore_pin():
	if not pinned.is_empty(): preview(pinned)

func learn_selected():
	# A hover preview must never replace a deliberate choice on Enter.
	if selected != pinned: return
	if not question.visible and not hero.is_empty() and Talents.blocked(hero,selected).is_empty():
		requested.emit("talent/learn/"+selected)

func ask_reset(show_prompt: bool):
	var was_confirming := question.visible
	question.visible = show_prompt
	confirm.visible = show_prompt
	cancel.visible = show_prompt
	reset.visible = not show_prompt
	points.visible = not show_prompt
	if show_prompt:
		learn.disabled = true
		cancel.grab_focus()
	elif not selected.is_empty():
		preview(selected)
		if was_confirming: buttons[selected].grab_focus()

func reset_all():
	if question.visible and Talents.reset_blocked(hero).is_empty():
		requested.emit("talent/reset")
	ask_reset(false)
