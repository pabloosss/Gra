extends VBoxContainer

signal requested(command: String)
signal close

const L := preload("res://language.gd")
const Style := preload("res://crypt_theme.gd")
const Classes := preload("res://hero_classes.gd")
const Talents := preload("res://talents.gd")
const Icon := preload("res://talent_icon.gd")
const TIERS := 7

# Locked talents still take focus so their requirements can be read.
class Sigil extends Button:
	signal quick_action(refund: bool)
	var caption := Label.new()
	var glyph: Control
	var rank := 0
	var available := false
	var chosen := false
	var color: Color
	var radius: float
	var parents: Array

	func _init(id: String, tint: Color, talent: Dictionary):
		color = tint
		parents = talent.requires
		var blank := StyleBoxEmpty.new()
		for state in ["normal","hover","focus","pressed","hover_pressed"]:
			add_theme_stylebox_override(state,blank)
		mouse_default_cursor_shape = CURSOR_POINTING_HAND
		glyph = Icon.new(id)
		add_child(glyph)
		caption.text = talent.title
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		caption.mouse_filter = MOUSE_FILTER_IGNORE
		caption.add_theme_constant_override("outline_size",3)
		caption.add_theme_color_override("font_outline_color",Color("#120f13"))
		add_child(caption)

	func _gui_input(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_RIGHT:
				quick_action.emit(true)
			elif event.button_index == MOUSE_BUTTON_LEFT and event.double_click:
				quick_action.emit(false)

	func place(center: Vector2, width: int, step: int, font_size: int):
		caption.add_theme_font_size_override("font_size",font_size)
		while font_size > 9 and caption.get_minimum_size().x > width:
			font_size -= 1
			caption.add_theme_font_size_override("font_size",font_size)
		var height := caption.get_minimum_size().y
		var diameter := mini(step-int(height)-1,45)
		radius = diameter*0.5
		size = Vector2(width,step)
		position = (center-size*0.5).round()
		glyph.size = Vector2.ONE*(diameter-3)
		glyph.position = Vector2(size.x*0.5-radius+1.5,1.5)
		caption.size = Vector2(size.x,height)
		caption.position = Vector2(0,diameter+1)

	func update_style():
		glyph.modulate = Color.WHITE if rank or available or chosen else Color(0.82,0.79,0.81,0.81)
		var ink := color if rank else Style.PAPER if available else Style.MUTED
		caption.add_theme_color_override("font_color",Color("#ffe6a9") if chosen else ink)
		queue_redraw()

	func _draw():
		var c := Vector2(size.x*0.5,radius)
		var rim := color if rank else Style.GOLD if available else Color("#6a5a58")
		var box := Rect2(c-Vector2.ONE*radius,Vector2.ONE*radius*2.0)
		var gold := Color("#ffe4a0")
		if chosen or rank:
			for i in range(1,5):
				draw_rect(box.grow(i*1.35),Color(gold if chosen else color,0.06))
		draw_rect(box.grow(2),Color("#100d0e"))
		draw_rect(box,Color("#120f14").lerp(color,0.19 if rank else 0.06))
		draw_rect(box,rim,false,1.5 if rank else 1.0)
		draw_rect(box.grow(-2),Color(rim,0.36),false,0.8)
		if chosen:
			draw_rect(box.grow(1.6),gold,false,1.3)
			var tip := c-Vector2(radius+5,0)
			draw_colored_polygon(PackedVector2Array([tip,tip+Vector2(-7,-5),tip+Vector2(-7,5)]),gold)
		if chosen or rank == Talents.MAX_RANK:
			for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,1)]:
				var tip: Vector2 = c + corner*(radius+1.5)
				var line := PackedVector2Array([tip-Vector2(corner.x*6,0),tip,tip-Vector2(0,corner.y*6)])
				draw_polyline(line,gold if chosen else rim,1.8,true)
		var step := minf(10,radius*0.65)
		for i in Talents.MAX_RANK:
			var spot := c + Vector2(radius+6,step*(1-i))
			var jewel := PackedVector2Array([spot+Vector2.UP*step*0.44,spot+Vector2.RIGHT*step*0.36,
				spot+Vector2.DOWN*step*0.44,spot+Vector2.LEFT*step*0.36,spot+Vector2.UP*step*0.44])
			draw_polyline(jewel,Color("#0c090c"),3.2,true)
			draw_colored_polygon(jewel.slice(0,4),color if i < rank else Style.INK)
			draw_polyline(jewel,rim,1.0,true)
			if i < rank: draw_circle(spot,step*0.14,Color.WHITE,true,-1,true)

class Branch extends Control:
	var heading := Label.new()
	var total := Label.new()
	var color: Color
	var slots: Dictionary
	var nodes := {}
	var centers := {}
	var progress := 0

	func _init(data: Dictionary, hero: Dictionary):
		color = data.color
		slots = data.slots
		size_flags_horizontal = SIZE_EXPAND_FILL
		heading.text = L.t(data.title)
		heading.add_theme_color_override("font_color",color)
		heading.add_theme_font_override("font",Style.heading_font())
		heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		add_child(heading)
		total.add_theme_color_override("font_color",color)
		total.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		total.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		add_child(total)
		for id in slots:
			var button := Sigil.new(id,color,Talents.node(hero,id))
			nodes[id] = button
			add_child(button)
		resized.connect(arrange)

	func update_points(amount: int):
		progress = amount
		total.text = "%d / %d" % [progress,nodes.size()*Talents.MAX_RANK]
		queue_redraw()

	func arrange():
		if size.x < 1 or size.y < 200: return
		var compact := size.x < 255
		var header := 22 if compact else 26
		heading.add_theme_font_size_override("font_size",14 if compact else 16)
		heading.position = Vector2(10,0)
		heading.size = Vector2(heading.get_minimum_size().x,header)
		total.add_theme_font_size_override("font_size",12 if compact else 14)
		total.position = Vector2(size.x-65,0)
		total.size = Vector2(55,header)
		var step := (size.y-header-6)/TIERS
		var font_size := 10 if compact else 11 if size.x < 335 else 13
		var width := floori(size.x*0.5)-3
		for id in slots:
			var spot: Vector2 = slots[id]
			var node: Sigil = nodes[id]
			var center := Vector2(size.x*spot.x,header+5+(spot.y+0.5)*step)
			node.place(center,width,floori(step),font_size)
			centers[id] = node.position+Vector2(node.size.x*0.5,node.radius)
		queue_redraw()

	func _draw():
		if centers.is_empty(): return
		var bg := Color("#121116")
		var corners := PackedVector2Array([Vector2.ZERO,Vector2(size.x,0),size,Vector2(0,size.y)])
		var top := bg.lerp(color,0.105)
		draw_polygon(corners,PackedColorArray([top,top,bg,bg]))
		draw_rect(Rect2(Vector2.ONE*0.5,size-Vector2.ONE),Style.BORDER.lerp(color,0.27),false)
		# A faint compass sits below the paths and never obscures the sigils.
		var hub := Vector2(size.x*0.5,size.y*0.5+14)
		var radius := minf(size.y-38,size.x-10)*0.46
		if radius <= 0: return
		var faint := Color(color,0.072)
		for r in [radius,radius*0.94,radius*0.62]:
			draw_circle(hub,r,faint,false,1,true)
		for i in 16:
			var dir := Vector2.UP.rotated(i*TAU/16)
			var tip := hub + dir*radius
			var base := hub + dir*radius*0.62
			draw_line(tip,tip-dir*6,faint,1.3,true)
			if i % 2 == 0:
				var spread := dir.orthogonal()*radius*0.175
				draw_polyline(PackedVector2Array([base-spread,tip,base+spread]),faint,1,true)
		var y := heading.size.y
		draw_rect(Rect2(1,1,size.x-2,y-1),Color("#08060866"))
		draw_line(Vector2(1,y),Vector2(size.x-1,y),Color(color,0.3),1,true)
		var max_points := nodes.size()*Talents.MAX_RANK
		if progress:
			var end := Vector2(1+(size.x-2)*progress/max_points,y)
			draw_line(Vector2(1,y),end,color,2,true)
			if progress < max_points:
				draw_colored_polygon(PackedVector2Array([end+Vector2.UP*3.2,end+Vector2.RIGHT*3.2,
					end+Vector2.DOWN*3.2,end+Vector2.LEFT*3.2]),color)
				draw_circle(end,1.3,Color.WHITE,true,-1,true)
		for id in slots:
			var node: Sigil = nodes[id]
			for key in node.parents:
				var parent: Sigil = nodes[key]
				var tone := Color("#776961").lerp(color,0.28)
				if parent.rank: tone = parent.color if node.rank else Style.GOLD if node.available else tone
				if node.chosen: tone = Color("#ffe5a0")
				var start: Vector2 = centers[key]
				var end: Vector2 = centers[id]
				var link := PackedVector2Array([start,end])
				if start.x == end.x:
					# Route the vertical frost links around the caption.
					var side := 1 if slots[key].x > 0.5 else -1
					var bend := Vector2(side*maxf(parent.caption.get_minimum_size().x*0.5+6,parent.radius+17),0)
					var bevel := Vector2(side*6,0)
					link = PackedVector2Array([start,start+bend-bevel,start+bend+Vector2.DOWN*6,
						end+bend+Vector2.UP*6,end+bend-bevel,end])
				draw_polyline(link,Color("#0c090c"),4.4,true)
				draw_polyline(link,tone,2.2 if parent.rank or node.chosen else 1.4,true)
		# Break the links underneath the captions instead of crossing the letters.
		for node: Sigil in nodes.values():
			var span := node.caption.get_minimum_size().x + 3
			var rect := Rect2(node.position+node.caption.position+Vector2((node.size.x-span)*0.5,0),
				Vector2(span,node.caption.size.y))
			draw_rect(rect,top.lerp(bg,rect.position.y/size.y))

var bar := HBoxContainer.new()
var buttons := {}
var selected := ""
var crest := Icon.new("bleed")
var profession := Label.new()
var points := Label.new()
var learn := Button.new()
var refund := Button.new()
var reset := Button.new()
var confirm := Button.new()
var cancel := Button.new()
var back := Button.new()
var portrait := Icon.new("bleed")
var description := Label.new()
var current := Label.new()
var requirement := Label.new()
var branches := HBoxContainer.new()
var title := Label.new()
var rank_label := Label.new()
var notice := Label.new()
var question := Label.new()
var hero := {}
var class_id := ""
var snapshot := []
var pinned := ""
var info := PanelContainer.new()
var refund_reasons := {}

func setup(viewport_size: Vector2):
	add_theme_constant_override("separation",5)
	bar.size_flags_horizontal = SIZE_EXPAND_FILL
	bar.size_flags_vertical = SIZE_SHRINK_CENTER
	var face := Style.heading_font()
	crest.custom_minimum_size = Vector2(26,26)
	crest.size_flags_vertical = SIZE_SHRINK_CENTER
	bar.add_child(crest)
	profession.add_theme_font_override("font",face)
	bar.add_child(profession)
	points.add_theme_color_override("font_color",Style.GOLD)
	points.size_flags_horizontal = SIZE_EXPAND_FILL
	bar.add_child(points)
	question.text = L.t("Zwrócić wszystkie punkty?")
	question.size_flags_horizontal = SIZE_EXPAND_FILL
	bar.add_child(question)
	reset.text = L.t("Zwróć punkty")
	confirm.text = L.t("Zwróć wszystkie")
	cancel.text = L.t("Anuluj")
	back.text = L.t("Wróć  [Esc]")
	Style.set_action_icon(back,"back",18)
	for button in [reset,confirm,cancel,back]: bar.add_child(button)
	reset.pressed.connect(ask_reset.bind(true))
	cancel.pressed.connect(ask_reset.bind(false))
	confirm.pressed.connect(reset_all)
	back.pressed.connect(close.emit)
	ask_reset(false)
	add_child(branches)
	branches.add_theme_constant_override("separation",6)
	info.add_theme_stylebox_override("panel",Style.surface(Color("#171417"),Style.BORDER,6))
	add_child(info)
	var row := HBoxContainer.new()
	info.add_child(row)
	portrait.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(portrait)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.size_flags_vertical = SIZE_SHRINK_CENTER
	words.add_theme_constant_override("separation",0)
	row.add_child(words)
	title.add_theme_font_override("font",face)
	var heading := HBoxContainer.new()
	words.add_child(heading)
	heading.add_child(title)
	rank_label.add_theme_color_override("font_color",Style.GOLD)
	heading.add_child(rank_label)
	# Live notifications must not move the talent under the cursor.
	notice.size_flags_horizontal = SIZE_EXPAND_FILL
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	notice.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	notice.add_theme_font_size_override("font_size",12)
	notice.add_theme_color_override("font_color",Style.GOLD)
	heading.add_child(notice)
	current.add_theme_color_override("font_color",Style.MUTED)
	for label in [current,description,requirement]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_constant_override("line_spacing",-2)
		words.add_child(label)
	var actions := VBoxContainer.new()
	actions.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(actions)
	Style.primary(learn)
	learn.disabled = true
	learn.pressed.connect(learn_selected)
	actions.add_child(learn)
	refund.text = L.t("Cofnij  ·  1 pkt")
	refund.disabled = true
	refund.pressed.connect(refund_selected)
	actions.add_child(refund)
	fit(viewport_size)

func build_tree():
	selected = ""
	pinned = ""
	ask_reset(false)
	notice.text = ""
	buttons.clear()
	for child in branches.get_children():
		branches.remove_child(child)
		child.queue_free()
	profession.text = Classes.title(hero)
	crest.talent = {
		"barbarian":"rage","knight":"aegis","mage":"nova",
		"ranger":"volley","rogue":"ambush","necromancer":"curse"
	}[class_id]
	profession.add_theme_color_override("font_color",Talents.trees(hero)[0].color)
	var rows := []
	for i in TIERS: rows.append([])
	for data in Talents.trees(hero):
		var branch := Branch.new(data,hero)
		branches.add_child(branch)
		for id in data.slots:
			var button: Sigil = branch.nodes[id]
			rows[int(data.slots[id].y)].append(button)
			buttons[id] = button
			button.mouse_entered.connect(preview.bind(id))
			button.mouse_exited.connect(restore_pin)
			button.focus_entered.connect(pin.bind(id))
			button.pressed.connect(choose.bind(id))
			button.quick_action.connect(quick_action.bind(id))

	# Automatic focus search would jump diagonally between rows.
	for line in rows:
		for i in line.size():
			var node: Button = line[i]
			node.focus_neighbor_left = node.get_path_to(line[maxi(0,i-1)])
			node.focus_neighbor_right = node.get_path_to(line[mini(line.size()-1,i+1)])

	focus_first.call_deferred()

func focus_first():
	if is_visible_in_tree() and pinned.is_empty() and not buttons.is_empty():
		buttons.values()[0].grab_focus()

func fit(viewport_size: Vector2):
	custom_minimum_size.x = clampf(viewport_size.x-104,660,1100)
	var compact := custom_minimum_size.x < 780
	info.custom_minimum_size.y = 105 if compact else 112
	branches.custom_minimum_size.y = clampf(viewport_size.y-info.custom_minimum_size.y-89,254,475)
	portrait.custom_minimum_size = Vector2.ONE*(50 if compact else 62)
	title.add_theme_font_size_override("font_size",15 if compact else 17)
	points.add_theme_font_size_override("font_size",12 if compact else 15)
	profession.add_theme_font_size_override("font_size",15 if compact else 17)
	rank_label.add_theme_font_size_override("font_size",12 if compact else 14)
	for label in [current,description,requirement]:
		label.add_theme_font_size_override("font_size",11 if compact else 12)
	bar.add_theme_constant_override("separation",5 if compact else 8)
	for button in [reset,confirm,cancel,back]:
		button.add_theme_font_size_override("font_size",13 if compact else 15)
	for button in [learn,refund]:
		button.add_theme_font_size_override("font_size",12 if compact else 14)
		button.custom_minimum_size = Vector2(116,32) if compact else Vector2(142,36)
	if not hero.is_empty(): update_heading()

func update_heading():
	var compact := custom_minimum_size.x < 780
	var budget := Talents.budget(hero)
	var level := (L.t("Poz. %d") if compact else L.t("Poziom %d")) % Talents.level(hero)
	if hero.get("talent_training",false): level = L.t("Trening")
	var free := Talents.available(hero)
	points.text = L.t(" ·  %s   ·   Wolne punkty   %d / %d") % [level,free,budget]
	if compact or budget < Talents.MAX_POINTS:
		points.text = L.t(" ·  %s  ·  Wolne %d/%d") % [level,free,budget]
	if budget < Talents.MAX_POINTS: points.text += L.t("  ·  Limit %d") % Talents.MAX_POINTS

func refresh(p: Dictionary):
	if not p.has("talents"): return
	hero = p
	var reason := Talents.reset_blocked(p)
	var state := [L.english(),Classes.id(p),p.talents,Talents.level(p),p.hp > 0,reason,p.get("talent_training",false)]
	if state == snapshot: return
	snapshot = state.duplicate(true)
	refund_reasons.clear()
	if class_id != Classes.id(p) or profession.text != Classes.title(p):
		class_id = Classes.id(p)
		build_tree()
	update_heading()
	reset.disabled = not reason.is_empty()
	reset.tooltip_text = reason
	if reset.disabled: ask_reset(false)
	for branch: Branch in branches.get_children():
		branch.update_points(Talents.spent(p,branch.get_index()))
	for id in buttons:
		var node: Sigil = buttons[id]
		node.rank = Talents.rank(p,id)
		node.available = Talents.blocked(p,id).is_empty()
		node.update_style()
	if selected.is_empty(): selected = buttons.keys()[0]
	var was_learning := learn.has_focus()
	var was_refunding := refund.has_focus()
	preview(selected)
	if buttons.has(pinned) and ((was_learning and learn.disabled) or (was_refunding and refund.disabled)):
		buttons[pinned].grab_focus()

func preview(id: String):
	if hero.is_empty() or question.visible or not buttons.has(id): return
	if buttons.has(selected):
		buttons[selected].chosen = false
		buttons[selected].update_style()
		buttons[selected].get_parent().queue_redraw()
	selected = id
	var button: Sigil = buttons[id]
	button.chosen = true
	button.update_style()
	button.get_parent().queue_redraw()
	var data: Dictionary = Talents.node(hero,id)
	var reason := Talents.blocked(hero,id)
	var rank := button.rank
	portrait.talent = id
	title.text = data.title
	title.add_theme_color_override("font_color",button.color)
	rank_label.text = L.t("Ranga %d / %d") % [rank,Talents.MAX_RANK]
	current.visible = rank > 0 and rank < Talents.MAX_RANK
	if current.visible: current.text = L.t("Ranga %d   ·   ") % rank + Talents.describe(hero,id,rank)
	description.text = (L.t("Ranga %d   ·   ") % (rank+1) if current.visible else "") + data.text
	learn.disabled = not reason.is_empty()
	learn.text = L.t("Rozwiń  ·  1 pkt") if rank else L.t("Poznaj  ·  1 pkt")
	if rank == Talents.MAX_RANK: learn.text = L.t("Pełna ranga")
	if not refund_reasons.has(id): refund_reasons[id] = Talents.refund_blocked(hero,id)
	refund.tooltip_text = refund_reasons[id]
	refund.disabled = not refund.tooltip_text.is_empty()
	requirement.text = reason
	if reason.is_empty():
		if not rank: requirement.text = L.t("Kliknij, aby wybrać   ·   Dwuklik wydaje 1 pkt")
		elif refund.disabled: requirement.text = L.t("Dwuklik, aby rozwinąć   ·   Zwrot  ·  ") + refund.tooltip_text
		else: requirement.text = L.t("Dwuklik, aby rozwinąć   ·   PPM, aby cofnąć rangę")
	requirement.add_theme_color_override("font_color",Style.TRACK if rank == Talents.MAX_RANK else Style.EMBER if learn.disabled else Style.GOLD)

func pin(id: String):
	if question.visible or not buttons.has(id): return
	pinned = id
	preview(id)

func choose(id: String):
	if question.visible or not buttons.has(id): return
	pin(id)
	if not learn.disabled: learn.grab_focus()

func restore_pin():
	if not pinned.is_empty(): preview(pinned)

func quick_action(undo: bool, id: String):
	if question.visible: return
	pin(id)
	if not undo: learn_selected()
	elif refund.disabled:
		requirement.text = refund.tooltip_text
		requirement.add_theme_color_override("font_color",Style.EMBER)
	else: refund_selected()

func learn_selected():
	# A hover preview must never replace a deliberate choice on Enter.
	if selected != pinned or not buttons.has(selected): return
	if not question.visible and not hero.is_empty() and Talents.blocked(hero,selected).is_empty():
		requested.emit("talent/learn/%s/%d" % [selected,Talents.rank(hero,selected)])

func refund_selected():
	if selected != pinned or not buttons.has(selected): return
	if not question.visible and not hero.is_empty() and Talents.refund_blocked(hero,selected).is_empty():
		requested.emit("talent/refund/%s/%d" % [selected,Talents.rank(hero,selected)])

func ask_reset(show_prompt: bool):
	var was_confirming := question.visible
	question.visible = show_prompt
	confirm.visible = show_prompt
	cancel.visible = show_prompt
	reset.visible = not show_prompt
	points.visible = not show_prompt
	profession.visible = not show_prompt
	crest.visible = not show_prompt
	if show_prompt:
		learn.disabled = true
		refund.disabled = true
		cancel.grab_focus()
	elif not selected.is_empty():
		preview(selected)
		if was_confirming: buttons[selected].grab_focus()

func reset_all():
	if question.visible and Talents.reset_blocked(hero).is_empty():
		requested.emit("talent/reset")
	ask_reset(false)
