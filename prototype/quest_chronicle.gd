extends VBoxContainer

# A tile is a view of one step. Browsing the chronicle never changes the
# character, accepts an offer, or moves the marker to a future objective.
signal track_requested(id: String)
signal map_requested(id: String)
signal close_requested
signal turned

const L := preload("res://language.gd")
const Style := preload("res://crypt_theme.gd")
const Quests := preload("res://quests.gd")
const Expedition := preload("res://expedition.gd")
const ROMAN := ["I","II","III","IV","V"]
const GOLD := Color("#ffd388")
const SILVER := Color("#d6cbb9")
const JADE := Color("#9cdbbc")
const ICONS := [
	preload("res://art/chronicle/icons_01.webp"),
	preload("res://art/chronicle/icons_02.webp"),
	preload("res://art/chronicle/icons_03.webp")
]
const Stamp := preload("res://quest_stamp.gd")
const FRAME := preload("res://art/chronicle/slate.webp")
const MONO := preload("res://chronicle_ink.gdshader")

class Seal extends Button:
	var art: TextureRect
	var state := "locked"
	var chosen := false
	var lit := false
	var tab := false
	var stamp: Stamp

	func _init():
		flat = true
		mouse_default_cursor_shape = CURSOR_POINTING_HAND
		for style in ["normal","hover","pressed","hover_pressed","focus"]:
			add_theme_stylebox_override(style,StyleBoxEmpty.new())
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)
		resized.connect(arrange)

	func arrange():
		if stamp:
			if tab:
				stamp.size = Vector2.ONE*clampf(size.x*.37,14,24)
				stamp.position = size - stamp.size*.91
			else:
				stamp.size = Vector2.ONE*clampf(size.x*.31,20,46)
				stamp.position = size - stamp.size*.87
		if not art: return
		var gap := roundf(size.x*0.058)
		art.position = Vector2(gap,gap)
		art.size = (size-Vector2.ONE*gap*2).max(Vector2.ZERO)

	func set_complete(complete: bool):
		if complete and not stamp:
			stamp = Stamp.new()
			add_child(stamp)
			arrange()
		if stamp: stamp.visible = complete

	func setup_tile():
		art = TextureRect.new()
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.mouse_filter = MOUSE_FILTER_IGNORE
		art.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var ink := ShaderMaterial.new()
		ink.shader = MONO
		art.material = ink
		add_child(art)
		var metal := Control.new()
		metal.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(metal)
		metal.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		metal.draw.connect(ornaments.bind(metal))

	func picture(number: int, status: String):
		state = status
		var atlas := AtlasTexture.new()
		atlas.atlas = ICONS[number / 12]
		var cell := atlas.atlas.get_size() / Vector2(3,4)
		atlas.region = Rect2(Vector2(number%3,(number%12)/3)*cell,cell).grow(-3)
		atlas.filter_clip = true
		art.texture = atlas
		art.material.set_shader_parameter("locked",state == "locked")
		queue_redraw()

	func metal_edge(rect: Rect2, top: Color, bottom: Color, width: float):
		draw_polyline(PackedVector2Array([Vector2(rect.position.x,rect.end.y),rect.position,Vector2(rect.end.x,rect.position.y)]),top,width)
		draw_polyline(PackedVector2Array([Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]),bottom,width)

	func _draw():
		var hot := is_hovered() or (has_focus() and get_viewport().gui_get_focus_owner() == self)
		var r := Rect2(Vector2.ZERO,size)
		var bright := chosen or lit or hot
		var edge := GOLD if bright else Color("#afa18c") if state != "locked" else Color("#8d8982")
		if tab:
			var base := Color("#513620") if chosen else Color("#2c2a29") if hot else Color("#151419")
			draw_rect(r,base)
			metal_edge(r.grow(-1),Color("#06060a"),edge.darkened(0.52),2.0)
			metal_edge(r.grow(-3),edge.darkened(0.2),Color("#463c33"),1.0)
			var font := get_theme_font("font")
			var height := get_theme_font_size("font_size")
			var baseline := (size.y - font.get_height(height))*0.5 + font.get_ascent(height)
			draw_string(font,Vector2(0,baseline-1),text,HORIZONTAL_ALIGNMENT_CENTER,size.x,height,get_theme_color("font_color"))
			if chosen:
				draw_rect(Rect2(3,size.y-5,size.x-6,3),GOLD)
			if not stamp and state in ["ready","active","offered","done"]:
				gem(self,Vector2(size.x/2,size.y-2),6.5,JADE if state == "done" else GOLD)
			return
		var rim := maxf(2,roundf(size.x*0.023))
		draw_rect(Rect2(Vector2(1,4),size).grow(2),Color("#06050ac0"))
		if chosen or hot:
			for i in range(3,13,3):
				draw_rect(r.grow(i),Color(1.0,0.55,0.11,0.042),false,4)
		draw_rect(r,Color("#120f0c"))
		metal_edge(r.grow(-1),edge.darkened(0.20),Color("#080707"),rim)
		metal_edge(r.grow(-rim),edge.darkened(0.48),edge.darkened(0.7),rim)
		metal_edge(r.grow(-2*rim),Color("#14100e"),edge,1.0)
		if chosen or hot: draw_rect(r.grow(1),edge,false,2.0)
		art.self_modulate = Color.WHITE if bright else Color("#e1ded7")
		get_child(1).queue_redraw()

	static func gem(c: Control, at: Vector2, d: float, tint: Color):
		var corners := PackedVector2Array([at+Vector2.UP*d,at+Vector2.RIGHT*d,at+Vector2.DOWN*d,at+Vector2.LEFT*d])
		c.draw_colored_polygon(corners,Color("#151416"))
		c.draw_colored_polygon(PackedVector2Array([at+Vector2.UP*d*0.7,at+Vector2.RIGHT*d*0.7,at+Vector2.DOWN*d*0.7,at+Vector2.LEFT*d*0.7]),tint.darkened(.25))
		c.draw_colored_polygon(PackedVector2Array([at+Vector2.UP*d*0.7,at,at+Vector2.LEFT*d*0.7]),tint.lightened(.45))

	func ornaments(c: Control):
		var d := clampf(roundf(size.x*0.095),9.0,17.0)
		var accent := GOLD if lit or chosen else Color("#988975")
		for corner: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN,Vector2.ONE]:
			var at := corner*size
			var dir := Vector2.ONE-2.0*corner
			c.draw_colored_polygon(PackedVector2Array([at,at+Vector2(dir.x*d*1.65,0),at+dir*d,at+Vector2(0,dir.y*d*1.65)]),Color("#2a2119"))
			gem(c,at+dir*d*0.54,d*0.56,accent)
		var pos := Vector2(size.x/2,-d*0.43)
		gem(c,pos,d*1.48,accent)
		gem(c,pos,d*1.23,Color("#332115") if lit else Color("#17181b"))
		if state == "locked":
			c.draw_arc(pos+Vector2(0,-d*.1),d*.265,PI,TAU,12,SILVER,1.6,true)
			c.draw_rect(Rect2(pos+Vector2(-.37,-.13)*d,Vector2(.74,.52)*d),SILVER)
		elif state == "done":
			c.draw_polyline(PackedVector2Array([pos+Vector2(-.47,0)*d,pos+Vector2(-.1,.35)*d,pos+Vector2(.48,-.35)*d]),JADE,2.5,true)
		else:
			gem(c,pos,d*.74,Color("#ff9e14"))
			c.draw_circle(pos,d*.22,Color("#fff4ab"))

var cards: Dictionary
var campaign := false
var selected := ""
var tracked := ""
var step := 0
var tabs := {}
var tiles: Array[Seal] = []
var title := Label.new()
var chapters := HBoxContainer.new()
var chapter := Label.new()
var grid := GridContainer.new()
var detail := PanelContainer.new()
var box := VBoxContainer.new()
var status := Label.new()
var nameplate := Label.new()
var objective := Label.new()
var hint := Label.new()
var reward := Label.new()
var transcript := RichTextLabel.new()
var buttons := HBoxContainer.new()
var track := Button.new()
var route := Button.new()
var close := Button.new()
var exit_button := Button.new()
var border := StyleBoxEmpty.new()
var margin := 24

func _draw():
	draw_texture_rect(FRAME,Rect2(Vector2.ZERO,size).grow(margin),false)
	var y := title.size.y*0.5
	var mid := size.x*0.5
	var offset := title.get_theme_font("font").get_string_size(title.text,HORIZONTAL_ALIGNMENT_LEFT,-1,title.get_theme_font_size("font_size")).x*0.5+16.0
	for signum in [-1,1]:
		var start := Vector2(mid+signum*offset,y)
		draw_line(start,Vector2(mid+signum*(mid-48.0),y),Color("#8d7047"),1.0,true)
		Seal.gem(self,start,6,Color("#dca853"))
		Seal.gem(self,start+Vector2(signum*8,0),3.7,Color("#b07640"))


func settings(label: Label, tint: Color, serif := false):
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color",tint)
	label.add_theme_constant_override("outline_size",2)
	label.add_theme_constant_override("line_spacing",1)
	if serif: label.add_theme_font_override("font",Style.heading_font())
	label.mouse_filter = MOUSE_FILTER_IGNORE

func setup(parent: PanelContainer, entries: Dictionary, initial_id: String, watching: String):
	cards = entries
	tracked = watching
	parent.add_theme_stylebox_override("panel",border)
	title.text = L.t("Zadania").to_upper()
	campaign = cards.values().front().has("tab")
	settings(title,GOLD,true)
	add_child(title)
	add_child(chapters)
	chapters.add_theme_constant_override("separation",0)
	for id: String in cards:
		var act := Quests.CHAIN.find(id)
		var tab := Seal.new()
		tab.tab = true
		tab.state = cards[id].status
		tab.text = cards[id].get("tab",ROMAN[act] if act >= 0 else L.t("Wyprawy"))
		if cards[id].has("tab") and tab.state == "locked":
			tab.disabled = true
			tab.mouse_default_cursor_shape = CURSOR_ARROW
		if campaign and id == Expedition.TRACK: tab.text = "II"
		if campaign and tab.state == "done":
			tab.set_complete(true)
			tab.tooltip_text = cards[id].title + "   ·   " + ("Complete" if L.english() else "Ukończone")
		if tab.tooltip_text.is_empty(): tab.tooltip_text = cards[id].title
		tab.size_flags_horizontal = SIZE_EXPAND_FILL
		tab.add_theme_font_override("font",Style.heading_font())
		tab.pressed.connect(choose.bind(id))
		tabs[id] = tab
		chapters.add_child(tab)
	settings(chapter,SILVER,true)
	add_child(chapter)
	var center := CenterContainer.new()
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_bottom",5)
	add_child(pad)
	pad.add_child(center)
	center.add_child(grid)
	grid.columns = 3
	if campaign: grid.sort_children.connect(center_last_row)
	for i in 6:
		var tile := Seal.new()
		tile.setup_tile()
		tile.pressed.connect(inspect.bind(i))
		grid.add_child(tile)
		tiles.append(tile)
	add_child(detail)
	var paper := Style.surface(Color("#0c0c10d9"),Color("#826849"),9)
	paper.border_width_top = 2
	detail.add_theme_stylebox_override("panel",paper)
	detail.add_child(box)
	for line: Label in [status,nameplate,objective,hint,reward]:
		settings(line,GOLD if line == nameplate else SILVER,line == nameplate)
		box.add_child(line)
	transcript.hide()
	transcript.selection_enabled = true
	transcript.add_theme_color_override("default_color",SILVER)
	transcript.add_theme_font_size_override("normal_font_size",14)
	box.add_child(transcript)
	box.move_child(reward,-1)
	objective.add_theme_color_override("font_color",Color("#fff9eb"))
	reward.add_theme_color_override("font_color",GOLD)
	add_child(buttons)
	for button in [track,route,close]:
		button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		buttons.add_child(button)
	route.text = L.t("Mapa [M]")
	close.text = L.t("Zamknij [J]")
	Style.primary(route)
	track.pressed.connect(func(): track_requested.emit("" if selected == tracked else selected))
	route.pressed.connect(func(): map_requested.emit(selected))
	close.pressed.connect(close_requested.emit)
	# Overlay the close control without taking any space away from the title.
	title.add_child(exit_button)
	exit_button.text = "×"
	exit_button.tooltip_text = close.text
	exit_button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	exit_button.add_theme_font_size_override("font_size",22)
	exit_button.add_theme_color_override("font_color",Color("#ffc494"))
	exit_button.add_theme_stylebox_override("normal",Style.surface(Color("#581d16"),Color("#a7754a"),3))
	exit_button.pressed.connect(close_requested.emit)
	resized.connect(queue_redraw)
	get_viewport().size_changed.connect(fit)
	choose(initial_id if cards.has(initial_id) else cards.keys().front())
	fit()

func center_last_row():
	if selected.is_empty() or grid.columns != 3 or cards[selected].steps.size() != 5: return
	var offset := (tiles[1].position.x - tiles[0].position.x)*0.5
	for i in [3,4]: tiles[i].position.x = tiles[i-3].position.x + offset

func fit():
	if not is_inside_tree() or selected.is_empty(): return
	var vp := get_viewport_rect().size
	var tiny := vp.y < 500
	var narrow := vp.x < 530
	var width := minf(706,clampf(vp.y*.90,556,706))
	margin = 16 if narrow else 25 if tiny else 29 if vp.y < 640 else 33
	width = clampf(minf(width,vp.x-(44 if vp.x < 620 else 94)-2*margin),224,706)
	custom_minimum_size.x = width
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
		border.set_content_margin(side,margin)
	add_theme_constant_override("separation",2 if tiny else 4)
	box.add_theme_constant_override("separation",0 if tiny else 1)
	var gap := clampi(roundi(width*.107),10,70)
	var count: int = cards[selected].steps.size()
	grid.columns = 3 if count >= 5 else (2 if narrow or count <= 2 else 4)
	if grid.columns == 4: gap = 14
	var tile_size := mini(floori((width-(grid.columns-1)*gap-16)/grid.columns),clampi(floori((vp.y-(320 if tiny else 361 if vp.y < 620 else 402))/2.4),51,170))
	grid.add_theme_constant_override("h_separation",gap)
	grid.add_theme_constant_override("v_separation",roundi(tile_size*.27))
	for tile in tiles: tile.custom_minimum_size = Vector2.ONE*tile_size
	chapter.custom_minimum_size.y = tile_size*.17 + (20 if tiny else 24)
	chapter.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	for tab: Button in tabs.values():
		tab.custom_minimum_size.y = 25 if tiny else 30 if vp.y < 620 else 36
		tab.add_theme_font_size_override("font_size",(11 if tiny else 13) if tab.text == L.t("Wyprawy") else (17 if tiny else 20))
	title.add_theme_font_size_override("font_size",19 if tiny else 22 if vp.y < 620 else 27)
	chapter.add_theme_font_size_override("font_size",14 if tiny else 16)
	status.add_theme_font_size_override("font_size",11 if tiny else 12)
	nameplate.add_theme_font_size_override("font_size",16 if tiny else 18)
	objective.add_theme_font_size_override("font_size",13 if tiny else 14)
	hint.add_theme_font_size_override("font_size",12 if vp.y < 620 else 14)
	# Keep both rows of buttons at the same coordinates as the reader
	# moves between short and long clues.
	hint.custom_minimum_size.y = 2*hint.get_line_height()+1
	transcript.custom_minimum_size.y = clampf(vp.y*0.115,56,120)
	reward.add_theme_font_size_override("font_size",11 if tiny else 12 if vp.y < 620 else 13)
	for button: Button in [track,route,close]:
		button.add_theme_font_size_override("font_size",12 if narrow or tiny else 14)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size.y = 29 if tiny else 34
	exit_button.set_anchors_and_offsets_preset(PRESET_CENTER_RIGHT)
	var w := 24 if tiny else 28
	exit_button.offset_left = -w
	exit_button.offset_right = 0
	exit_button.offset_top = -w/2.0
	exit_button.offset_bottom = w/2.0
	queue_redraw()

func choose(id: String):
	if selected == id or not cards.has(id) or tabs[id].disabled: return
	if not selected.is_empty(): turned.emit()
	selected = id
	var act := Quests.CHAIN.find(id)
	var data: Dictionary = cards[id]
	if campaign:
		title.text = "ACT I   ·   CORRUPTION" if L.english() else "AKT I   ·   ZEPSUCIE"
		if id == Expedition.TRACK: title.text = "ACT II   ·   THE HOLLOW VEINS" if L.english() else "AKT II   ·   GŁUCHE ŻYŁY"
	chapter.text = data.get("caption",data.title)
	if act >= 0: chapter.text = (L.t("Akt %s") % ROMAN[act]) + "   ·   " + data.title
	for key in tabs:
		var tab: Seal = tabs[key]
		tab.chosen = key == id
		var color := GOLD if tab.chosen else Color("#96928d") if tab.state == "locked" else SILVER
		tab.add_theme_color_override("font_color",color)
		tab.queue_redraw()
	for i in tiles.size():
		var tile := tiles[i]
		tile.visible = i < data.steps.size()
		if not tile.visible: continue
		var mode := "locked"
		if i < data.index: mode = "done"
		elif i == data.index: mode = data.status
		tile.lit = mode in ["active","offered","ready"]
		tile.tooltip_text = data.names[i] if act >= 0 else data.steps[i]
		var illustration: int = act*6+i if act >= 0 else 30+i
		if data.has("art"): illustration = data.art[i]
		tile.picture(illustration,mode)
		if campaign: tile.set_complete(mode == "done")
	inspect(mini(data.index,data.steps.size()-1))
	fit()

func inspect(index: int):
	var data: Dictionary = cards[selected]
	step = index
	var current := tiles[index]
	for tile in tiles:
		tile.chosen = current == tile
		tile.queue_redraw()
	var locked := current.state == "locked"
	var done := current.state == "done"
	var states := {"locked":"Zablokowane","done":"Ukończony etap","offered":"Dostępne","ready":"Do odbioru","active":"Obecny cel"}
	if data.has("art") and data.status == "done":
		states.done = "Quest complete" if L.english() else "Ukończono zadanie"
		if data.tab == "E": states.done = "Epilogue complete" if L.english() else "Ukończono epilog"
	status.text = (L.t("Etap %d z %d") % [index+1,data.steps.size()]) + "   ·   " + L.t(states[current.state]) + "   ·   " + data.giver
	status.add_theme_color_override("font_color",JADE if done else SILVER if locked else GOLD)
	nameplate.visible = data.has("names")
	if nameplate.visible: nameplate.text = data.names[index]
	objective.text = data.steps[index]
	transcript.hide()
	transcript.clear()
	if data.has("art"):
		if locked:
			hint.text = L.t("Najpierw ukończ etap „%s”.") % data.steps[data.index]
		elif done and data.scenes.has(index):
			hint.text = ""
			transcript.show()
			for line: Array in data.scenes[index]:
				if transcript.get_total_character_count(): transcript.newline()
				transcript.push_color(JADE if line[0] == "Kostek" else GOLD)
				transcript.add_text(line[0] + "   ")
				transcript.pop()
				transcript.add_text(line[1])
			transcript.scroll_to_line(0)
		else:
			hint.text = data.hints[index] if not done else ""
	elif data.status == "locked":
		hint.text = data.hint
	elif locked:
		hint.text = L.t("Najpierw ukończ etap „%s”.") % (data.names[index-1] if nameplate.visible else data.steps[index-1])
	elif data.status == "done" and index == data.steps.size()-1:
		hint.text = data.hint
	else:
		hint.text = data.hints[index] if nameplate.visible else data.hint if index == data.index else ""
	hint.visible = not hint.text.is_empty()
	reward.visible = not data.reward.is_empty()
	reward.text = L.t("Odebrano" if data.status == "done" else "Nagroda za akt" if nameplate.visible else "Nagroda") + "   ·   " + data.reward
	track.visible = data.status in ["active","ready"]
	track.text = L.t("Przestań śledzić" if tracked == selected else "Śledź na mapie")
	route.visible = data.status in ["offered","active","ready"]
