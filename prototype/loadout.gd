extends VBoxContainer

const L := preload("res://language.gd")
const People := preload("res://people.gd")
const Bag := preload("res://backpack.gd")
const Gear := preload("res://gear.gd")
const Economy := preload("res://economy.gd")
const Journey := preload("res://journey.gd")
const Style := preload("res://crypt_theme.gd")
const Cell := preload("res://item_cell.gd")
const Emblems := preload("res://stat_emblems.gd")
const Report := preload("res://inventory_report.gd")
const Stats := preload("res://character_stats.gd")
const Inspector := preload("res://item_inspector.gd")
const DEFAULT_HINT := "Klik przypina · PPM używa"
const SIDES := [["head","armor","melee_weapon","legs"],["charm","gloves","offhand","ring"]]

signal requested(command: String)
signal trade(item: String)
signal stats
signal talents
signal close

var cells := {}
var hero := {}
var selected := ""
var pinned := "":
	set(value):
		if pinned == value: return
		if cells.has(pinned): cells[pinned].pinned = false
		pinned = value
		if cells.has(pinned): cells[pinned].pinned = true
var last_state := []
var model_state := []
var preview_model: Callable
var body := HBoxContainer.new()
var character := VBoxContainer.new()
var storage := VBoxContainer.new()
var stage := Style.Portrait.new()
var identity := Label.new()
var level := Label.new()
var numbers := []
var attack_icon: TextureRect
var grid := GridContainer.new()
var capacity := Label.new()
var actions := VBoxContainer.new()
var detail := ScrollContainer.new()
var controls := HBoxContainer.new()
var meters := {}
var expand := Button.new()
var report := Report.new()
var use := Button.new()
var sell := Button.new()
var shop := Button.new()
var hint := Label.new()
var hint_until := 0
var sort_type := Button.new()
var sort_rarity := Button.new()
var card_width := 260
var training := false

func setup(viewport_size: Vector2, make_preview: Callable, practice: bool):
	training = practice
	body.add_theme_constant_override("separation",9)
	add_child(body)
	make_panel(character)
	make_panel(storage)
	body.add_child(actions)
	actions.add_theme_constant_override("separation",7)

	var top := HBoxContainer.new()
	character.add_child(top)
	heading(top,identity)
	identity.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	identity.clip_text = true
	identity.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	identity.size_flags_horizontal = SIZE_EXPAND_FILL
	level.add_theme_font_size_override("font_size",13)
	level.add_theme_color_override("font_color",Style.MUTED)
	top.add_child(level)
	top.draw.connect(func():
		if hero.is_empty(): return
		var xp := Journey.level_xp(hero.xp)
		var progress := 1.0 if xp.y == 0 else float(xp.x)/xp.y
		top.draw_rect(Rect2(0,top.size.y+1,top.size.x,2),Style.BORDER)
		top.draw_rect(Rect2(0,top.size.y+1,top.size.x*progress,2),Color("#82c7bd")))
	var resources := HBoxContainer.new()
	resources.add_theme_constant_override("separation",6)
	character.add_child(resources)
	for key in ["max_hp","max_mana","stamina"]:
		var group := HBoxContainer.new()
		group.size_flags_horizontal = SIZE_EXPAND_FILL
		group.add_theme_constant_override("separation",2)
		resources.add_child(group)
		group.add_child(Stats.symbol(key,16))
		var meter := Stats.Meter.new()
		meters[key] = meter
		meter.tint = Color(Emblems.PAINT[key][1])
		meter.size_flags_horizontal = SIZE_EXPAND_FILL
		meter.custom_minimum_size.y = 19
		meter.tooltip_text = L.t(Economy.NAMES[key])
		group.add_child(meter)
		meter.add_child(meter.amount)
		meter.amount.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		meter.amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		meter.amount.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		meter.amount.add_theme_constant_override("outline_size",3)
		meter.amount.add_theme_font_size_override("font_size",12)
	stage.clip_contents = true
	stage.size_flags_vertical = SIZE_EXPAND_FILL
	character.add_child(stage)
	# Leave the head between the two equipment columns even when zoomed.
	preview_model = make_preview.call(stage,1,1,true,0.0,27.0)
	var display := stage.get_child(0) as Control
	display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	display.set_drag_forwarding(Callable(),portrait_accepts,portrait_drop)
	for side in SIDES:
		for key in side:
			var slot := VBoxContainer.new()
			slot.add_theme_constant_override("separation",0)
			slot.mouse_filter = MOUSE_FILTER_IGNORE
			stage.add_child(slot)
			add_cell(slot,key)
			var label := Label.new()
			label.text = L.t(Bag.NAMES[key])
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.add_theme_font_size_override("font_size",11)
			label.add_theme_constant_override("outline_size",3)
			label.add_theme_color_override("font_color",Style.PAPER)
			label.mouse_filter = MOUSE_FILTER_IGNORE
			slot.add_child(label)
	stage.resized.connect(place_worn)
	var values := HBoxContainer.new()
	character.add_child(values)
	values.draw.connect(func():
		for i in range(1,3):
			var x := roundf(values.size.x*i/3.0)
			values.draw_line(Vector2(x,5),Vector2(x,values.size.y-4),Style.BORDER))
	for text in ["Obrażenia","Obrona","Kula ognia"]:
		var meter := VBoxContainer.new()
		meter.add_theme_constant_override("separation",0)
		meter.size_flags_horizontal = SIZE_EXPAND_FILL
		values.add_child(meter)
		var title := Label.new()
		title.text = L.t(text)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_color_override("font_color",Style.MUTED)
		title.add_theme_font_size_override("font_size",12)
		meter.add_child(title)
		var readout := HBoxContainer.new()
		readout.alignment = BoxContainer.ALIGNMENT_CENTER
		readout.add_theme_constant_override("separation",4)
		meter.add_child(readout)
		var emblem := TextureRect.new()
		if numbers.is_empty(): attack_icon = emblem
		emblem.texture = Emblems.icon(["strength","defense","fireball"][numbers.size()])
		emblem.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		emblem.custom_minimum_size = Vector2(17,17)
		emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		readout.add_child(emblem)
		var value := Label.new()
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		value.add_theme_color_override("font_color",[Style.GOLD,Color("#8ecdb6"),Color("#ffac82")][numbers.size()])
		value.add_theme_font_size_override("font_size",17)
		readout.add_child(value)
		numbers.append(value)

	var bag_header := HBoxContainer.new()
	storage.add_child(bag_header)
	var bag_title := Label.new()
	bag_title.text = L.t("Plecak")
	heading(bag_header,bag_title)
	capacity.size_flags_horizontal = SIZE_EXPAND_FILL
	capacity.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	capacity.add_theme_font_size_override("font_size",14)
	bag_header.add_child(capacity)
	bag_header.draw.connect(func():
		if hero.is_empty(): return
		var ink := Style.EMBER if hero.bag.size() >= Bag.SIZE else Style.GOLD
		for i in Bag.SIZE:
			var start := roundf((bag_header.size.x+2)*i/Bag.SIZE)
			var end := roundf((bag_header.size.x+2)*(i+1)/Bag.SIZE)-2
			bag_header.draw_rect(Rect2(start,bag_header.size.y+1,end-start,2),
				ink if i < hero.bag.size() else Style.BORDER))
	var center := CenterContainer.new()
	center.size_flags_vertical = SIZE_EXPAND_FILL
	storage.add_child(center)
	grid.columns = 4
	grid.add_theme_constant_override("h_separation",4)
	grid.add_theme_constant_override("v_separation",4)
	center.add_child(grid)
	for i in Bag.SIZE: add_cell(grid,Bag.bag_key(i))
	var legend := Label.new()
	legend.text = L.t("Sortuj według")
	legend.add_theme_color_override("font_color",Style.MUTED)
	legend.add_theme_font_size_override("font_size",12)
	storage.add_child(legend)
	var sorting := HBoxContainer.new()
	storage.add_child(sorting)
	for button in [sort_type,sort_rarity]:
		button.text = L.t("Typu") if button == sort_type else L.t("Rzadkości")
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size",13)
		button.pressed.connect(requested.emit.bind("sort/type" if button == sort_type else "sort/rarity"))
		sorting.add_child(button)

	expand.toggle_mode = true
	expand.add_theme_font_size_override("font_size",13)
	expand.toggled.connect(show_report)
	actions.add_child(expand)
	actions.add_child(report)
	show_report(false)
	detail.size_flags_vertical = SIZE_EXPAND_FILL
	detail.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	actions.add_child(detail)
	actions.add_child(controls)
	use.size_flags_horizontal = SIZE_EXPAND_FILL
	use.pressed.connect(activate_selected)
	Style.primary(use)
	controls.add_child(use)
	sell.text = L.t("Do skupu")
	sell.pressed.connect(func(): trade.emit(cells[selected].item))
	controls.add_child(sell)

	var footer := HBoxContainer.new()
	add_child(footer)
	hint.text = L.t(DEFAULT_HINT)
	hint.clip_text = true
	hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hint.size_flags_horizontal = SIZE_EXPAND_FILL
	hint.add_theme_font_size_override("font_size",13)
	hint.add_theme_color_override("font_color",Style.MUTED)
	footer.add_child(hint)
	shop.pressed.connect(trade.emit.bind(""))
	footer.add_child(shop)
	for command in [["Statystyki  [C]","stats",stats],["Talenty  [T]","talents",talents],["Wróć  [Esc]","back",close]]:
		var button := Button.new()
		button.text = L.t(command[0])
		Style.set_action_icon(button,command[1],18)
		button.pressed.connect(command[2].emit)
		footer.add_child(button)
	fit(viewport_size)

func make_panel(column: VBoxContainer):
	var outer := PanelContainer.new()
	outer.add_theme_stylebox_override("panel",Style.surface(Style.INK,Style.BORDER,9))
	body.add_child(outer)
	outer.add_child(column)

func heading(parent: Control, title: Label):
	title.add_theme_color_override("font_color",Style.GOLD)
	title.add_theme_font_override("font",Style.heading_font())
	title.add_theme_font_size_override("font_size",18)
	parent.add_child(title)

func add_cell(parent: Control, key: String):
	var cell := Cell.new()
	cell.setup(key)
	cell.embedded = true
	cell.size_flags_horizontal = SIZE_SHRINK_CENTER
	parent.add_child(cell)
	cells[key] = cell
	cell.moved.connect(func(source,target,item,displaced):
		requested.emit("move/%s/%s/%s/%s" % [source,target,item,displaced]))
	cell.consumed.connect(requested.emit)
	cell.bag_full.connect(notify.bind(L.t("Zwolnij pole w plecaku.")))
	cell.mouse_entered.connect(inspect.bind(key))
	cell.focus_entered.connect(pin.bind(key))
	cell.pressed.connect(func():
		if not cell.item.is_empty() or key == "melee_weapon": expand.button_pressed = false
		pin(key))
	cell.mouse_exited.connect(restore_pin)

func portrait_accepts(_position: Vector2, data: Variant) -> bool:
	if not data is Dictionary or not data.get("item") is String: return false
	var slot := Gear.slot(data.item)
	return cells.has(slot) and cells[slot]._can_drop_data(Vector2.ZERO,data)

func portrait_drop(_position: Vector2, data: Variant):
	cells[Gear.slot(data.item)]._drop_data(Vector2.ZERO,data)

func place_worn():
	var area := stage.size
	var step := area.y/SIDES[0].size()
	var pixels := clampi(int(minf(step-20,area.x*0.18)),36,60)
	for i in SIDES.size():
		for j in SIDES[i].size():
			var cell: Cell = cells[SIDES[i][j]]
			cell.custom_minimum_size = Vector2.ONE*pixels
			var slot := cell.get_parent() as Control
			slot.size = Vector2(maxi(pixels,51),pixels+16)
			slot.position = Vector2(4 if i == 0 else area.x-slot.size.x-4,step*(j+0.5)-slot.size.y*0.5).round()

func fit(viewport_size: Vector2):
	var width := clampi(int(viewport_size.x)-104,660,1060)
	var height := clampi(int(viewport_size.y)-126,303,538)
	custom_minimum_size.x = width
	body.custom_minimum_size.y = height
	var gear_width := roundi(width*0.365)
	var bag_width := roundi(width*0.29)
	character.get_parent().custom_minimum_size.x = gear_width
	storage.get_parent().custom_minimum_size.x = bag_width
	actions.custom_minimum_size.x = width-gear_width-bag_width-18
	card_width = int(actions.custom_minimum_size.x)-12
	var pixels := floori(minf((bag_width-30)/4.0,(height-115)/4.0))
	for cell in grid.get_children(): cell.custom_minimum_size = Vector2.ONE*pixels
	if not selected.is_empty(): show_details()

func notify(message: String):
	hint_until = Time.get_ticks_msec()+3000
	hint.text = message
	hint.tooltip_text = message
	hint.add_theme_color_override("font_color",Style.EMBER)

func pin(key: String):
	if cells[key].item.is_empty() and key != "melee_weapon": return
	pinned = key
	inspect(key)

func restore_pin():
	if not pinned.is_empty(): inspect(pinned)

func inspect(key: String):
	if key == selected or hero.is_empty(): return
	if cells[key].item.is_empty() and key != "melee_weapon": return
	if cells.has(selected): cells[selected].selected = false
	selected = key
	cells[key].selected = true
	show_details()

func show_report(open: bool):
	expand.text = L.t("−   Zwiń statystyki") if open else L.t("+   Statystyki i modyfikatory")
	detail.visible = not open
	controls.visible = not open
	report.visible = open
	for cell in cells.values(): cell.embedded = not open
	if open and not hero.is_empty():
		report.refresh(hero)
		report.scroll_vertical = 0

func show_details():
	for child in detail.get_children():
		detail.remove_child(child)
		child.queue_free()
	var cell: Cell = cells[selected]
	var warning := cell.equip_warning()
	if not Bag.is_bag(selected) and not cell.item.is_empty() and Bag.first_free(hero.bag).is_empty():
		warning = L.t("Zwolnij pole w plecaku na zdejmowany przedmiot.")
	var card := Inspector.Details.new(cell.item,hero,warning,card_width,true)
	card.size_flags_horizontal = SIZE_EXPAND_FILL
	card.size_flags_vertical = SIZE_SHRINK_BEGIN
	detail.add_child(card)
	detail.scroll_vertical = 0
	var packed := Bag.is_bag(selected)
	var potion := cell.item == "potion"
	var full: bool = potion and hero.hp >= hero.get("max_hp",hero.hp)
	use.text = L.t("Zdejmij") if not packed else L.t("Załóż")
	if cell.item.is_empty(): use.text = L.t("Broń podstawowa")
	elif cell.item == "portal_scroll": use.text = L.t("Do osady")
	elif potion: use.text = L.t("Pełne zdrowie") if full else L.t("Wypij")
	elif Gear.slot(cell.item).is_empty(): use.text = L.t("Materiał")
	use.disabled = full or hero.hp <= 0 or not warning.is_empty() or (cell.item not in Bag.STACKS and Gear.slot(cell.item).is_empty())
	use.tooltip_text = warning
	sell.visible = shop.visible and not training and packed and Economy.sell_price(cell.item) > 0
	sell.disabled = hero.hp <= 0

func activate_selected():
	if not selected.is_empty() and not use.disabled: cells[selected].activate()

func refresh(p: Dictionary):
	hero = p
	meters.max_hp.set_amount(p.hp,p.get("max_hp",p.hp))
	meters.max_mana.set_amount(p.get("mana",0),p.get("max_mana",0))
	var limit := int(p.get("max_stamina",Economy.BASE_STAMINA))
	meters.stamina.set_amount(p.get("stamina",limit),limit)
	if hint_until and Time.get_ticks_msec() >= hint_until:
		hint_until = 0
		hint.text = L.t(DEFAULT_HINT)
		hint.tooltip_text = ""
		hint.add_theme_color_override("font_color",Style.MUTED)
	var near: bool = p.has("p") and p.p.distance_to(Economy.CHEST if training else Economy.SHOP) <= Economy.REACH
	var state := [p.bag,p.potions,p.get("scrolls",0),p.strength,p.get("dexterity",2),p.spell_power,p.oath,p.get("name",""),p.xp,near,p.hp > 0,p.hp >= p.get("max_hp",p.hp)]
	state.append_array([p.get("class_id",""),p.get("talents",[]),p.get("talent_training",false)])
	for key in Bag.NAMES: state.append(p.get(key,""))
	var model := People.portrait(p)
	if model != model_state:
		model_state = model
		preview_model.callv(model)
	if state == last_state: return
	last_state = state.duplicate(true)
	if report.visible: report.refresh(p)
	shop.visible = near
	shop.text = L.t("Skrzynia") if training else L.t("Kram")
	identity.text = p.get("name",L.t("Postać"))
	level.text = L.t("Poziom %d") % Journey.level(p.xp)
	level.tooltip_text = Journey.level_progress(p.xp)
	level.get_parent().queue_redraw()
	capacity.get_parent().queue_redraw()
	capacity.text = "%d / %d" % [p.bag.size(),Bag.SIZE]
	capacity.add_theme_color_override("font_color",Style.EMBER if p.bag.size() >= Bag.SIZE else Style.GOLD)
	var attribute := Gear.WeaponData.scaling(p.get("melee_weapon",""))
	attack_icon.texture = Emblems.icon(attribute)
	attack_icon.tooltip_text = Gear.title(p.get("melee_weapon","")) + "\n" + L.t("Skalowanie · ") + L.t(Economy.NAMES[attribute])
	numbers[0].add_theme_color_override("font_color",Emblems.tint(attribute))
	numbers[0].text = str(Economy.main_damage(p))
	numbers[1].text = str(Economy.defense(p))
	numbers[2].text = str(Economy.spell_damage(p))
	sort_type.disabled = p.bag.is_empty() or p.hp <= 0
	sort_rarity.disabled = sort_type.disabled
	# Keep the inspected object through a server sort, drag or change of equipment.
	var tracked: String = cells[pinned].item if cells.has(pinned) else ""
	for key in cells:
		var cell: Cell = cells[key]
		var item := Bag.item_at(p,key)
		cell.wearer = p
		cell.show_item(item,Bag.quantity(p,item))
		cell.selected = false
		if not tracked.is_empty() and item == tracked: pinned = key
	if cells.has(pinned) and cells[pinned].item != tracked: pinned = ""
	if not pinned.is_empty(): selected = pinned
	# A fresh hero's starter is in the bag. Show the real item and its equip
	# action first, keeping the fallback sword's tooltip on the empty slot.
	if selected.is_empty() and cells.melee_weapon.item.is_empty() and cells.offhand.item.is_empty():
		for i in Bag.SIZE:
			var key := Bag.bag_key(i)
			if Gear.slot(cells[key].item) in ["melee_weapon","offhand"]:
				selected = key
				break
	if selected.is_empty() or cells[selected].item.is_empty(): selected = "melee_weapon"
	cells[selected].selected = true
	show_details()
