extends VBoxContainer

signal entry_selected(id: String)
signal track_requested(id: String)

const CryptStyle := preload("res://crypt_theme.gd")
const QUILL := preload("res://art/ui/gothic/32px/32px_inkwell_and_quill.png")
const STATUS := {"offered":"Dostępne", "active":"W toku", "ready":"Do odbioru", "done":"Rozliczone", "locked":"Zablokowane"}
const ROLES := {"Kupiec":"Kupiec", "Zielarka":"Zielarka", "Strazniczka":"Strażniczka bramy"}
const PORTRAITS := {
	"Kupiec":preload("res://art/portraits/dobromir.webp"),
	"Zielarka":preload("res://art/portraits/ruta.webp"),
	"Strazniczka":preload("res://art/portraits/warta.webp")
}
const INK := Color("#35281e")
const FADED := Color("#65513c")
const SEAL := Color("#7b3225")
const PAPER := Color("#ddcfad")

var entries := {}
var wearer := {}
var buttons := {}
var selected_id := ""
var tracked_id := ""
var columns := BoxContainer.new()
var contents := VBoxContainer.new()
var sidebar: VBoxContainer
var compact_list: OptionButton
var portrait: TextureRect
var portrait_caption: BoxContainer

func _ready():
	add_theme_constant_override("separation",7)
	columns.add_theme_constant_override("separation",10)
	add_child(columns)
	get_viewport().size_changed.connect(fit)

func fit():
	var width := get_viewport_rect().size.x
	# Allow for the menu frame, its vertical scrollbar, and the card margins.
	var narrow := width < 690
	custom_minimum_size.x = clampf(width - (76 if width < 620 else 142),230,756)
	columns.vertical = narrow
	if sidebar:
		sidebar.visible = not narrow
		compact_list.visible = narrow
	if portrait:
		var compact_portrait := width < 540
		columns.vertical = compact_portrait
		portrait_caption.vertical = not compact_portrait
		portrait.custom_minimum_size = Vector2(112,142) if narrow else Vector2(146,170)
		if compact_portrait: portrait.custom_minimum_size = Vector2(66,72)
	contents.custom_minimum_size.x = 0

static func label(parent: Control, words: String, height: int, tint: Color, serif := false) -> Label:
	var text := Label.new()
	text.text = words
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_font_size_override("font_size",height)
	text.add_theme_color_override("font_color",tint)
	text.add_theme_constant_override("outline_size",0)
	if serif: text.add_theme_font_override("font",CryptStyle.heading_font())
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(text)
	return text

func sheet():
	var paper := PanelContainer.new()
	var material := CryptStyle.surface(PAPER,Color("#977c50"),15)
	material.set_corner_radius_all(0)
	material.border_width_left = 4
	material.shadow_color = Color("#07050460")
	material.shadow_size = 3
	paper.add_theme_stylebox_override("panel",material)
	paper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	paper.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	columns.add_child(paper)
	contents.add_theme_constant_override("separation",6)
	paper.add_child(contents)

static func divider(parent: Control):
	var line := ColorRect.new()
	line.custom_minimum_size.y = 1
	line.color = Color("#ae9977")
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)

func sheet_title(data: Dictionary, subtitle: String):
	var row := HBoxContainer.new()
	contents.add_child(row)
	var title := VBoxContainer.new()
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_constant_override("separation",0)
	row.add_child(title)
	label(title,subtitle,13,FADED)
	label(title,data.title,25,INK,true)
	var quill := TextureRect.new()
	quill.texture = QUILL
	quill.custom_minimum_size = Vector2(32,32)
	quill.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	quill.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	quill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(quill)
	divider(contents)

func reward(data: Dictionary):
	divider(contents)
	var wording := "Odebrano" if data.status == "done" else "Zapłata"
	var item: String = data.get("reward_item","")
	var row := preload("res://item_inspector.gd").Product.new(item)
	contents.add_child(row)
	if not item.is_empty():
		var icon := TextureRect.new()
		icon.texture = preload("res://gear.gd").texture(item)
		icon.custom_minimum_size = Vector2(32,32)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)
		row.wearer = wearer
		row.tooltip_text = preload("res://economy.gd").compare_tip(wearer,item)
	var text := label(row,"%s   ·   %s" % [wording,data.reward],14,INK)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL

func journal(data: Dictionary, initial_id: String, tracked: String):
	entries = data
	tracked_id = tracked
	if entries.is_empty():
		sheet()
		sheet_title({"title":"Brak przyjętych zadań"},"Osada pod Dzwonnicą")
		label(contents,"Poszukaj złotego wykrzyknika nad mieszkańcem osady. Podejdź do niego i naciśnij E, żeby porozmawiać.",16,INK,true)
		label(contents,"Na planie osady znajdziesz też miejsca odbioru nagród oznaczone znakiem zapytania.",14,FADED)
		fit()
		return
	sidebar = VBoxContainer.new()
	sidebar.custom_minimum_size.x = 207
	sidebar.add_theme_constant_override("separation",4)
	columns.add_child(sidebar)
	compact_list = OptionButton.new()
	compact_list.fit_to_longest_item = false
	add_child(compact_list)
	move_child(compact_list,0)
	var order := entries.keys()
	order.sort_custom(func(a,b): return entries[a].status == "ready" and entries[b].status != "ready")
	var group := ButtonGroup.new()
	for id: String in order:
		var data_row: Dictionary = entries[id]
		var item := Button.new()
		item.toggle_mode = true
		item.button_group = group
		item.alignment = HORIZONTAL_ALIGNMENT_LEFT
		item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		item.text = data_row.title
		item.custom_minimum_size.y = 50
		item.add_theme_font_size_override("font_size",15)
		for state: String in ["normal","hover","pressed","hover_pressed"]:
			var chosen := state.ends_with("pressed")
			var fill := Color("#44352b") if chosen else (Color("#342c28") if state == "hover" else Color("#211c1c"))
			var tile := CryptStyle.surface(fill,CryptStyle.GOLD if chosen else Color("#54443a"),10)
			tile.set_content_margin(SIDE_BOTTOM,20)
			tile.border_width_left = 3 if chosen else 1
			item.add_theme_stylebox_override(state,tile)
		var status := Label.new()
		status.text = STATUS[data_row.status] + ("   ·   śledzone" if id == tracked else "")
		status.add_theme_font_size_override("font_size",12)
		status.add_theme_color_override("font_color",CryptStyle.GOLD if data_row.status == "ready" else Color("#bfb3a1"))
		status.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item.add_child(status)
		status.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		status.offset_left = 11
		status.offset_bottom = -3
		status.offset_top = -20
		sidebar.add_child(item)
		buttons[id] = item
		item.pressed.connect(choose.bind(id))
		compact_list.add_item("%s   ·   %s" % [data_row.title,STATUS[data_row.status]])
		compact_list.set_item_metadata(compact_list.item_count-1,id)
	compact_list.item_selected.connect(func(index): choose(compact_list.get_item_metadata(index)))
	sheet()
	var fallback: String = tracked if entries.has(tracked) else order.front()
	choose(initial_id if entries.has(initial_id) else fallback)
	fit()
	focus_selection.call_deferred()

func focus_selection():
	if not is_visible_in_tree() or not buttons.has(selected_id): return
	var target: Control = buttons[selected_id] if sidebar.visible else compact_list
	target.grab_focus()

func choose(id: String):
	selected_id = id
	buttons[id].set_pressed_no_signal(true)
	for i in compact_list.item_count:
		if compact_list.get_item_metadata(i) == id: compact_list.select(i)
	for child in contents.get_children():
		contents.remove_child(child)
		child.queue_free()
	entry_selected.emit(id)
	var data: Dictionary = entries[id]
	sheet_title(data,"%s   ·   %s" % [data.giver,data.location] if data.giver != data.location else str(data.location))
	for i in data.steps.size():
		var current: bool = i == data.index
		var text: String = data.steps[i]
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation",8)
		contents.add_child(line)
		var symbol := "✓" if i < data.index else ("▸" if current else "·")
		var marker := label(line,symbol,17,SEAL if current else FADED)
		marker.custom_minimum_size.x = 16
		var step := label(line,text,15,INK if current else FADED)
		step.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if current: step.add_theme_font_override("font",CryptStyle.heading_font())
	if not str(data.hint).is_empty():
		label(contents,data.hint,14,SEAL if data.status != "done" else FADED)
	reward(data)
	if data.status in ["active","ready"]:
		var track := Button.new()
		track.text = "Przestań śledzić" if id == tracked_id else "Śledź na mapie"
		track.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		track.pressed.connect(func(): track_requested.emit("" if id == tracked_id else id))
		contents.add_child(track)

func dialogue(npc: String, data: Dictionary, words: String):
	portrait_caption = BoxContainer.new()
	portrait_caption.add_theme_constant_override("separation",6)
	columns.add_child(portrait_caption)
	var mount := PanelContainer.new()
	mount.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	mount.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	mount.add_theme_stylebox_override("panel",CryptStyle.surface(Color("#2e2521"),Color("#9a7951"),4))
	portrait_caption.add_child(mount)
	portrait = TextureRect.new()
	portrait.texture = PORTRAITS[npc]
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mount.add_child(portrait)
	var identity := VBoxContainer.new()
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.custom_minimum_size.x = 86
	identity.add_theme_constant_override("separation",1)
	portrait_caption.add_child(identity)
	label(identity,ROLES[npc],16,CryptStyle.GOLD,true)
	label(identity,data.location,13,Color("#c5b8a4"))
	sheet()
	sheet_title(data,STATUS[data.status])
	label(contents,words,16,INK,true)
	if not str(data.hint).is_empty() and data.status != "done": label(contents,data.hint,14,SEAL)
	reward(data)
	fit()
