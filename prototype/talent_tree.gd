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

	func _init(id: String, tint: Color):
		color = tint
		var blank := StyleBoxEmpty.new()
		for state in ["normal","hover","focus","pressed","hover_pressed"]:
			add_theme_stylebox_override(state,blank)
		mouse_default_cursor_shape = CURSOR_POINTING_HAND
		glyph = Icon.new(id)
		glyph.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(glyph)
		caption.text = Talents.NODES[id].title
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(caption)

	func place(center: Vector2, width: float, diameter: int):
		radius = diameter * 0.5
		size = Vector2(width,diameter+22)
		position = (center-Vector2(width*0.5,radius)).round()
		glyph.size = Vector2.ONE*(diameter-6)
		glyph.position = Vector2(size.x*0.5-radius+3,3).round()
		caption.add_theme_font_size_override("font_size",13 if width < 122 else 14)
		caption.size = Vector2(width,20)
		caption.position = Vector2(0,diameter + 2)

	func update_style():
		glyph.modulate = Color.WHITE if owned or available or chosen else Color(0.65,0.65,0.65,0.76)
		var ink := color if owned else Style.PAPER if available else Style.MUTED
		caption.add_theme_color_override("font_color",Style.GOLD if chosen else ink)
		queue_redraw()

	func _draw():
		var c := Vector2(size.x*0.5,radius)
		var rim := color if owned else Style.GOLD if available else Color("#675952")
		draw_circle(c,radius+4,Color(color,0.24 if owned else 0.08),true,-1,true)
		draw_circle(c,radius,Color("#100f14").lerp(color,0.15 if owned else 0.03),true,-1,true)
		draw_circle(c,radius,rim,false,2 if owned else 1.3,true)
		if chosen:
			draw_circle(c,radius+3,Style.GOLD,false,1.3,true)
		var badge := c + Vector2(radius*0.77,radius*0.64)
		draw_circle(badge,7.5,Color("#171317"),true,-1,true)
		draw_circle(badge,7.5,rim,false,1,true)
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
	var nodes: Array[Sigil] = []
	var centers := PackedVector2Array()

	func _init(data: Dictionary, face: Font):
		color = data.color
		size_flags_horizontal = SIZE_EXPAND_FILL
		heading.text = data.title
		heading.add_theme_color_override("font_color",color)
		heading.add_theme_font_override("font",face)
		heading.add_theme_font_size_override("font_size",18)
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(heading)
		for id in data.ids:
			var button := Sigil.new(id,color)
			nodes.append(button)
			add_child(button)
		resized.connect(arrange)

	func arrange():
		var mid := floorf(size.x*0.5)
		heading.position = Vector2(0,4)
		heading.size = Vector2(size.x,24)
		var diameter := clampi(int((size.y-33)/3.0)-30,36,52)
		var y := 37 + diameter*0.5
		var step := floorf((size.y-y-27-diameter*0.5)/2)
		centers = PackedVector2Array([Vector2(mid,y),Vector2(mid*0.5,y+step),
			Vector2(mid*1.5,y+step),Vector2(mid,y+2*step)])
		for i in nodes.size(): nodes[i].place(centers[i],mid-2,diameter)

	func _draw():
		if centers.is_empty(): return
		var bg := Color("#161316").lerp(color,0.045)
		draw_rect(Rect2(Vector2.ZERO,size),bg)
		draw_rect(Rect2(Vector2.ONE*0.5,size-Vector2.ONE),color.darkened(0.64),false)
		var half := heading.get_minimum_size().x*0.5 + 9
		for side in [-1,1]:
			var x: float = size.x*0.5
			draw_line(Vector2(x+side*half,16),Vector2(x+side*(x-13),16),color.darkened(0.54),1,true)
		# Join the two alternate paths before the final node.
		for i in [1,2]:
			var elbow := Vector2(centers[i].x,centers[0].y)
			var join := Vector2(centers[0].x,centers[i].y)
			var tone := color if nodes[0].owned else color.darkened(0.61)
			draw_polyline(PackedVector2Array([centers[0],elbow,centers[i]]),tone,1.5,true)
			tone = color if nodes[i].owned else color.darkened(0.61)
			draw_line(centers[i],join,tone,1.5,true)
		var center := Vector2(centers[0].x,centers[1].y)
		var end := color if nodes[1].owned or nodes[2].owned else color.darkened(0.61)
		draw_line(center,centers[3],end,1.5,true)
		draw_colored_polygon(PackedVector2Array([center+Vector2.UP*4,center+Vector2.RIGHT*4,
			center+Vector2.DOWN*4,center+Vector2.LEFT*4]),end)

var buttons := {}
var selected := ""
var points := Label.new()
var learn := Button.new()
var reset := Button.new()
var confirm := Button.new()
var cancel := Button.new()
var back := Button.new()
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
	add_theme_constant_override("separation",7)
	var bar := HBoxContainer.new()
	add_child(bar)
	var face := Style.heading_font()
	points.add_theme_color_override("font_color",Style.GOLD)
	points.size_flags_horizontal = SIZE_EXPAND_FILL
	bar.add_child(points)
	question.text = "Zwrócić wszystkie punkty talentów?"
	question.size_flags_horizontal = SIZE_EXPAND_FILL
	bar.add_child(question)
	reset.text = "Zwróć punkty"
	confirm.text = "Zwróć wszystkie"
	cancel.text = "Anuluj"
	back.text = "Wróć do gry  [Esc]"
	Style.set_action_icon(back,"back",18)
	for button in [reset,confirm,cancel,back]: bar.add_child(button)
	reset.pressed.connect(ask_reset.bind(true))
	cancel.pressed.connect(ask_reset.bind(false))
	confirm.pressed.connect(reset_all)
	back.pressed.connect(close.emit)
	ask_reset(false)
	add_child(branches)
	var rows := [[],[],[]]
	for data in Talents.TREES:
		var branch := Branch.new(data,face)
		branches.add_child(branch)
		rows[0].append(branch.nodes[0])
		rows[1].append_array(branch.nodes.slice(1,3))
		rows[2].append(branch.nodes[3])
		for i in data.ids.size():
			var id: String = data.ids[i]
			var button := branch.nodes[i]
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
		buttons[Talents.TREES[0].ids[0]].grab_focus()

func fit(viewport_size: Vector2):
	custom_minimum_size.x = clampf(viewport_size.x-104,660,1000)
	branches.custom_minimum_size.y = clampf(viewport_size.y-235,218,410)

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
	for branch in branches.get_children(): branch.queue_redraw()
	if selected.is_empty(): selected = Talents.TREES[0].ids[0]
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
	var data: Dictionary = Talents.NODES[id]
	var reason := Talents.blocked(hero,id)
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
