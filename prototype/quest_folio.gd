extends VBoxContainer

const L := preload("res://language.gd")

signal entry_selected(id: String)
signal prize_selected(action: String)
signal track_requested(id: String)

const CryptStyle := preload("res://crypt_theme.gd")
const STATUS := {"offered":"Dostępne", "active":"W toku", "ready":"Do odbioru", "done":"Rozliczone", "locked":"Zablokowane"}
const ROLES := {"Kupiec":"Kupiec", "Zielarka":"Zielarka", "Strazniczka":"Strażniczka bramy"}
const PORTRAITS := {
	"Kupiec":preload("res://art/portraits/dobromir.webp"),
	"Zielarka":preload("res://art/portraits/ruta.webp"),
	"Strazniczka":preload("res://art/portraits/warta.webp")
}
const PAPER := Color("#f3ebdd")
const FADED := Color("#c7baaa")
const AMBER := Color("#f4ca83")
const JADE := Color("#99d6b7")
const Gear := preload("res://gear.gd")
const Inspector := preload("res://item_inspector.gd")
const Product := Inspector.Product
const Economy := preload("res://economy.gd")

# Vector marks keep completed and current objectives distinct without relying
# on the player's font containing a particular check mark or arrow glyph.
class StepMark extends Control:
	var state: int

	func _init(delta: int):
		state = delta
		custom_minimum_size = Vector2(18,18)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw():
		var at := Vector2(9,10)
		if state < 0:
			draw_circle(at,7,Color("#294337"))
			draw_polyline(PackedVector2Array([at+Vector2(-4,0),at+Vector2(-1,3),at+Vector2(4,-3)]),JADE,1.8,true)
		elif state == 0:
			var diamond := PackedVector2Array([at-Vector2(0,7),at+Vector2(6,0),at+Vector2(0,7),at-Vector2(6,0),at-Vector2(0,7)])
			draw_polyline(diamond,AMBER,1.4,true)
			draw_circle(at,2.4,AMBER)
		else:
			draw_circle(at,3.8,Color("#948571"),false,1.3,true)

var selected_prize := ""
var first_option: Button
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
	if not is_inside_tree(): return
	var width := get_viewport_rect().size.x
	contents.add_theme_constant_override("separation",3 if get_viewport_rect().size.y < 480 else 5)
	# Allow for the menu frame, its vertical scrollbar, and the card margins.
	var narrow := width < 705
	custom_minimum_size.x = clampf(width - (76 if width < 620 else 120),230,766)
	columns.vertical = narrow
	if sidebar:
		sidebar.visible = not narrow
		compact_list.visible = narrow
	if portrait:
		var compact_portrait := width < 540
		columns.vertical = compact_portrait
		portrait_caption.vertical = not compact_portrait
		portrait.custom_minimum_size = Vector2(112,142) if narrow else Vector2(152,178)
		if compact_portrait: portrait.custom_minimum_size = Vector2(66,72)
	contents.custom_minimum_size.x = 0

static func label(parent: Control, words: String, height: int, tint: Color, serif := false) -> Label:
	var text := Label.new()
	text.text = words
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_font_size_override("font_size",height)
	text.add_theme_color_override("font_color",tint)
	text.add_theme_constant_override("outline_size",0)
	text.add_theme_constant_override("line_spacing",1)
	if serif: text.add_theme_font_override("font",CryptStyle.heading_font())
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(text)
	return text

func sheet():
	var paper := PanelContainer.new()
	var material := CryptStyle.surface(Color("#19171a"),Color("#675039"),14)
	material.border_width_top = 2
	paper.add_theme_stylebox_override("panel",material)
	paper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(paper)
	paper.add_child(contents)

static func divider(parent: Control):
	var line := ColorRect.new()
	line.custom_minimum_size.y = 1
	line.color = Color("#594838")
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)

func sheet_title(data: Dictionary, subtitle: String):
	var row := HBoxContainer.new()
	contents.add_child(row)
	var title := VBoxContainer.new()
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_constant_override("separation",0)
	row.add_child(title)
	label(title,data.title,23,AMBER,true)
	label(title,subtitle,13,JADE if data.get("status","") == "ready" else FADED)
	if sidebar:
		var step_info := label(row,L.t("Etap %d / %d") % [data.index + 1,data.steps.size()],13,CryptStyle.GOLD)
		step_info.autowrap_mode = TextServer.AUTOWRAP_OFF
		step_info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	else:
		var quill := TextureRect.new()
		quill.texture = CryptStyle.Emblems.icon("journal")
		quill.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		quill.custom_minimum_size = Vector2(32,32)
		quill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		quill.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		quill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(quill)
	divider(contents)

func hint(words: String):
	if words.is_empty(): return
	var box := PanelContainer.new()
	var skin := CryptStyle.surface(Color("#21272d"),Color("#536d7c"),10)
	skin.set_border_width_all(0)
	skin.border_width_left = 2
	box.add_theme_stylebox_override("panel",skin)
	contents.add_child(box)
	label(box,words,14,Color("#d1e0e9"))

func reward(data: Dictionary):
	divider(contents)
	var wording := "Odebrano" if data.status == "done" else "Nagroda"
	var item: String = data.get("reward_item","")
	var row := Product.new(item)
	contents.add_child(row)
	if not item.is_empty():
		var icon := TextureRect.new()
		icon.texture = Gear.ui_texture(item)
		icon.custom_minimum_size = Vector2(34,34)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)
		row.wearer = wearer
		row.tooltip_text = Economy.compare_tip(wearer,item)
	var caption := label(row,wording,14,AMBER)
	caption.autowrap_mode = TextServer.AUTOWRAP_OFF
	caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var text := label(row,data.reward,14,PAPER)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	if data.has("choices"):
		prizes(data.choices,portrait != null and data.status == "ready")

# A click selects the item. The separate claim button commits the choice.
func prizes(choices: Dictionary, picking: bool):
	var group := ButtonGroup.new()
	for action: String in choices:
		var item: String = choices[action]
		var physical := Gear.base(item) == "iron_ring"
		var summary := L.t("+3 do obrażeń fizycznych") if physical else L.t("+3 do obrażeń magicznych")
		summary += L.t("  ·  +1 do leczenia miksturą")
		var owned: bool = item in wearer.get("owned",[])
		if owned: summary = L.t("Masz ten przedmiot. W zamian otrzymasz %d złota.") % Economy.sell_price(item)
		if picking:
			var option := Inspector.Offer.new(item)
			option.wearer = wearer
			option.tooltip_text = Economy.compare_tip(wearer,item)
			option.toggle_mode = true
			option.button_group = group
			option.text = "%s\n%s" % [Gear.title(Gear.base(item)),summary]
			option.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			option.alignment = HORIZONTAL_ALIGNMENT_LEFT
			option.add_theme_font_size_override("font_size",14)
			option.custom_minimum_size.y = 56
			for style in ["normal","hover","pressed","hover_pressed"]:
				var chosen: bool = style.ends_with("pressed")
				var shade := Color("#423120") if chosen else Color("#31293b") if style == "hover" else Color("#211d27")
				var highlight: Color = AMBER if chosen else Gear.COLORS[Gear.tier(item)]
				var skin := CryptStyle.surface(shade,highlight if chosen else highlight.darkened(0.55),7)
				skin.set_content_margin(SIDE_LEFT,61)
				skin.border_width_left = 4 if chosen else 1
				option.add_theme_stylebox_override(style,skin)
			var icon := Inspector.Socket.new(item,false)
			option.add_child(icon)
			icon.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
			icon.offset_left = 10
			icon.offset_top = -21
			icon.size = Vector2(42,42)
			option.pressed.connect(func():
				selected_prize = action
				prize_selected.emit(action))
			contents.add_child(option)
			if not first_option: first_option = option
		else:
			var row := Product.new(item)
			row.wearer = wearer
			row.tooltip_text = Economy.compare_tip(wearer,item)
			contents.add_child(row)
			var icon := Inspector.Socket.new(item,false)
			icon.custom_minimum_size = Vector2(36,36)
			row.add_child(icon)
			var copy := VBoxContainer.new()
			copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
			copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			copy.add_theme_constant_override("separation",0)
			row.add_child(copy)
			label(copy,Gear.title(Gear.base(item)),14,Gear.COLORS[Gear.tier(item)])
			label(copy,summary,13,FADED)

static func face(npc: String) -> TextureRect:
	var image := TextureRect.new()
	image.texture = PORTRAITS[npc]
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return image

func journal(data: Dictionary, initial_id: String, tracked: String):
	entries = data
	tracked_id = tracked
	if entries.is_empty():
		sheet()
		sheet_title({"title":"Brak przyjętych zadań"},"Osada pod Dzwonnicą")
		label(contents,L.t("Poszukaj mieszkańca ze złotym wykrzyknikiem nad głową. Podejdź i naciśnij [E], żeby porozmawiać."),16,PAPER,true)
		hint("Na mapie [M] wybierz Plan osady. Wykrzyknik oznacza dostępne zadanie, a złoty znak zapytania wskazuje, gdzie odbierzesz nagrodę.")
		fit()
		return
	sidebar = VBoxContainer.new()
	sidebar.custom_minimum_size.x = 231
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
		item.custom_minimum_size.y = 53
		item.add_theme_font_size_override("font_size",14)
		for state: String in ["normal","hover","pressed","hover_pressed"]:
			var chosen := state.ends_with("pressed")
			var fill := Color("#483125") if chosen else (Color("#342c28") if state == "hover" else Color("#19171a"))
			var tile := CryptStyle.surface(fill,CryptStyle.GOLD if chosen else Color("#54443a"),10)
			tile.set_content_margin(SIDE_BOTTOM,21)
			tile.set_content_margin(SIDE_LEFT,52)
			tile.set_content_margin(SIDE_RIGHT,6)
			tile.border_width_left = 3 if chosen else 1
			item.add_theme_stylebox_override(state,tile)
		var giver := face(id if PORTRAITS.has(id) else "Strazniczka")
		item.add_child(giver)
		giver.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
		giver.offset_left = 7
		giver.offset_top = -20
		giver.size = Vector2(38,40)
		var status := Label.new()
		status.text = L.t(STATUS[data_row.status]) + (L.t("   ·   śledzone") if id == tracked else "")
		status.add_theme_font_size_override("font_size",12)
		status.add_theme_color_override("font_color",AMBER if data_row.status == "ready" else JADE if id == tracked else FADED)
		status.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item.add_child(status)
		status.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		status.offset_left = 52
		status.offset_bottom = -3
		status.offset_top = -20
		sidebar.add_child(item)
		buttons[id] = item
		item.pressed.connect(choose.bind(id))
		compact_list.add_item("%s   ·   %s" % [data_row.title,L.t(STATUS[data_row.status])])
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
		line.add_child(StepMark.new(i - data.index))
		var step := label(line,text,15,AMBER if current else JADE if i < data.index else FADED)
		step.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint(data.hint)
	reward(data)
	if data.status in ["active","ready"]:
		var track := Button.new()
		track.text = "Przestań śledzić" if id == tracked_id else "Śledź na mapie"
		track.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		if id != tracked_id: CryptStyle.set_action_icon(track,"map",18)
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
	portrait = face(npc)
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
	label(contents,words,16,PAPER,true)
	if data.status == "active":
		var line := HBoxContainer.new()
		contents.add_child(line)
		line.add_child(StepMark.new(0))
		var goal := label(line,data.steps[data.index],15,AMBER)
		goal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if data.status != "done": hint(data.hint)
	reward(data)
	fit()
