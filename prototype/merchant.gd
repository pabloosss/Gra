extends VBoxContainer

const L := preload("res://language.gd")
const Style := preload("res://crypt_theme.gd")
const Economy := preload("res://economy.gd")
const Gear := preload("res://gear.gd")
const Inspector := preload("res://item_inspector.gd")
const Row := preload("res://merchant_row.gd")
const Bag := preload("res://backpack.gd")
enum Mode { BUY, MASTER, SELL, CHEST }
enum Order { CHEAPEST, EXPENSIVE, RARITY, NAME }

signal change_mode(mode: Mode)
signal requested(request: String)
signal equipment
signal close

var mode: Mode
var offers := {}
var category_picker := OptionButton.new()
var style_picker := OptionButton.new()
var rarity_picker := OptionButton.new()
var sort_picker := OptionButton.new()
var search := LineEdit.new()
var reset := Button.new()
var available := Button.new()
var layout := Button.new()
var listing := ScrollContainer.new()
var rows := GridContainer.new()
var empty := Label.new()
var detail := ScrollContainer.new()
var selected := ""
var pinned := "":
	set(value):
		if pinned == value: return
		if entries.has(pinned): entries[pinned].icon_frame.pinned = false
		pinned = value
		if entries.has(pinned): entries[pinned].icon_frame.pinned = true
var summary := Label.new()
var count_label := Label.new()
var entries := {}
var hero := {}
var loadout := []
var stock := {}
var card_width := 300
var equip := Button.new()
var confirm_bar := HBoxContainer.new()
var accept := Button.new()
var cancel := Button.new()
var pending := ""
var last_request := ""
var restore := {}
var result_count := 0
var notice_timer := Timer.new()

func filters() -> Dictionary:
	return {"category":category_picker.selected,"style":style_picker.selected,"rarity":rarity_picker.selected,"order":sort_picker.selected,
		"search":search.text,"english":L.english(),"available":available.button_pressed,"list":layout.button_pressed,
		"selected":pinned,"scroll":listing.scroll_vertical}

func setup(tab: Mode, viewport_size: Vector2, saved := {}):
	mode = tab
	restore = saved
	add_theme_constant_override("separation",7)
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation",5)
	add_child(nav)
	if mode != Mode.CHEST:
		var names := ["Kup","Mistrzowskie","Sprzedaj"]
		for i in names.size():
			var button := Button.new()
			button.text = L.t(names[i])
			button.custom_minimum_size.x = 82
			button.toggle_mode = true
			button.button_pressed = mode == i
			if mode == i:
				button.mouse_filter = MOUSE_FILTER_IGNORE
				button.focus_mode = FOCUS_NONE
				var tab_skin := Style.surface(Color("#552c28"),Style.GOLD,10)
				tab_skin.border_width_bottom = 2
				button.add_theme_stylebox_override("pressed",tab_skin)
				button.add_theme_color_override("font_pressed_color",Color("#ffe0a6"))
			else:
				button.pressed.connect(change_mode.emit.bind(i))
			nav.add_child(button)
	else:
		var hint := Label.new()
		hint.text = L.t("Po jednej sztuce na postać")
		nav.add_child(hint)
	count_label.size_flags_horizontal = SIZE_EXPAND_FILL
	count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count_label.add_theme_color_override("font_color",Style.MUTED)
	count_label.add_theme_font_size_override("font_size",13)
	nav.add_child(count_label)
	available.toggle_mode = true
	available.text = L.t("Tylko dostępne")
	available.add_theme_color_override("font_pressed_color",Color("#b0edbb"))
	available.add_theme_stylebox_override("pressed",Style.surface(Color("#18362d"),Color("#64967a"),10))
	available.button_pressed = saved.get("available",false)
	available.toggled.connect(func(_value): filter_rows())
	nav.add_child(available)
	layout.toggle_mode = true
	layout.button_pressed = saved.get("list",false)
	layout.toggled.connect(func(_value):
		arrange_rows()
		if not pinned.is_empty(): scroll_to_pin.call_deferred())
	layout.custom_minimum_size.x = 79
	nav.add_child(layout)

	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation",5)
	add_child(bar)
	var categories := ["Wszystkie typy"] + Economy.CATEGORIES.values() + Economy.TYPES.values() + ["Mikstury","Zwoje"]
	if mode in [Mode.SELL,Mode.CHEST]: categories.append_array(["Materiały","Z rytami"])
	picker(bar,category_picker,categories)
	picker(bar,style_picker,["Wszystkie style"] + Gear.STYLE_LABELS.values())
	style_picker.tooltip_text = L.t("Styl walki")
	style_picker.set_item_metadata(0,"")
	for i in Gear.STYLE_LABELS.size():
		style_picker.set_item_metadata(i+1,Gear.STYLE_LABELS.keys()[i])
	picker(bar,rarity_picker,["Rzadkość","Zwykłe","Rzadkie","Epickie","Legendarne"])
	for i in Gear.TIERS.size():
		var swatch := GradientTexture2D.new()
		swatch.width = 10
		swatch.height = 10
		swatch.gradient = Gradient.new()
		swatch.gradient.colors = PackedColorArray([Gear.COLORS[i],Gear.COLORS[i]])
		rarity_picker.set_item_icon(i+1,swatch)
	picker(bar,sort_picker,["Najtańsze","Najdroższe","Rzadkość ↓","Nazwa A–Z"])
	if mode == Mode.CHEST:
		sort_picker.set_item_disabled(Order.CHEAPEST,true)
		sort_picker.set_item_disabled(Order.EXPENSIVE,true)
	category_picker.select(saved.get("category",0))
	style_picker.select(saved.get("style",0))
	rarity_picker.select(saved.get("rarity",0))
	sort_picker.select(saved.get("order",Order.NAME if mode == Mode.CHEST else Order.CHEAPEST))
	search.placeholder_text = L.t("Szukaj…")
	search.tooltip_text = L.t("Wpisz nazwę przedmiotu lub cechy, np. Zręczność.")
	search.clear_button_enabled = true
	# Preserve numeric filters across languages, but don't search translated
	# item names for an old query in the other language.
	if saved.get("english",L.english()) == L.english(): search.text = saved.get("search","")
	search.max_length = 60
	search.size_flags_horizontal = SIZE_EXPAND_FILL
	search.text_changed.connect(func(_value): filter_rows())
	bar.add_child(search)
	reset.text = L.t("Wyczyść")
	reset.add_theme_font_size_override("font_size",13)
	reset.pressed.connect(clear_filters)
	bar.add_child(reset)

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation",10)
	add_child(body)
	body.add_child(listing)
	body.add_child(detail)
	detail.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	Style.primary(equip)
	equip.custom_minimum_size.y = 35
	equip.pressed.connect(buy_and_equip)
	equip.hide()
	confirm_bar.hide()
	Style.primary(accept)
	accept.size_flags_horizontal = SIZE_EXPAND_FILL
	cancel.text = L.t("Anuluj")
	confirm_bar.add_child(accept)
	confirm_bar.add_child(cancel)
	accept.pressed.connect(confirm_sale)
	cancel.pressed.connect(cancel_sale)

	listing.follow_focus = true
	listing.mouse_exited.connect(restore_pin)
	detail.mouse_entered.connect(restore_pin)
	equip.mouse_entered.connect(restore_pin)
	listing.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	listing.size_flags_horizontal = SIZE_EXPAND_FILL
	var column := VBoxContainer.new()
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	listing.add_child(column)
	column.add_child(rows)
	rows.add_theme_constant_override("h_separation",6)
	rows.add_theme_constant_override("v_separation",5)
	empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	empty.add_theme_color_override("font_color",Style.MUTED)
	column.add_child(empty)

	var footer := HBoxContainer.new()
	footer.custom_minimum_size.y = 35
	add_child(footer)
	summary.size_flags_horizontal = SIZE_EXPAND_FILL
	summary.clip_text = true
	summary.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	summary.add_theme_color_override("font_color",Style.MUTED)
	summary.add_theme_font_size_override("font_size",13)
	footer.add_child(summary)
	footer.add_child(equip)
	footer.add_child(confirm_bar)
	accept.custom_minimum_size.y = 35
	for command in [["Ekwipunek  [I]","bag",equipment],["Wróć  [Esc]","back",close]]:
		var button := Button.new()
		button.text = L.t(command[0])
		Style.set_action_icon(button,command[1],18)
		button.pressed.connect(command[2].emit)
		footer.add_child(button)
	add_child(notice_timer)
	notice_timer.one_shot = true
	notice_timer.timeout.connect(update_hint)
	fit(viewport_size)
	var products := []
	match mode:
		Mode.BUY: products = Economy.STORE_ITEMS + Gear.MASTERWORKS.keys()
		Mode.MASTER: products = Gear.MASTERWORKS.keys()
		Mode.CHEST: products = Economy.training_items
	for item in products: add_item(item)
	filter_rows()

func fit(viewport_size: Vector2):
	custom_minimum_size.x = clampf(viewport_size.x-104,660,1060)
	# Reserve space for the search field even at 120% UI scale. The full
	# text of each option remains available in the drop-down.
	var compact := custom_minimum_size.x < 825
	var widths := {category_picker:132,style_picker:130,rarity_picker:126,sort_picker:118}
	for input: OptionButton in widths:
		input.fit_to_longest_item = not compact
		input.clip_text = compact
		input.custom_minimum_size.x = widths[input] if compact else 0
		input.add_theme_font_size_override("font_size",12 if compact else 14)
		input.add_theme_constant_override("h_separation",3 if compact else 8)
	listing.custom_minimum_size.y = clampf(viewport_size.y-210,230,470)
	card_width = clampi(int(custom_minimum_size.x*0.36),246,339)
	detail.custom_minimum_size.x = card_width+12
	arrange_rows()
	if not selected.is_empty(): show_details()

func picker(parent: Control, input: OptionButton, options: Array):
	for option in options:
		input.add_item(L.t(option))
		input.set_item_metadata(input.item_count-1,option)
	input.item_selected.connect(func(_i): filter_rows())
	parent.add_child(input)

func clear_filters():
	category_picker.select(0)
	style_picker.select(0)
	rarity_picker.select(0)
	sort_picker.select(Order.NAME if mode == Mode.CHEST else Order.CHEAPEST)
	search.text = ""
	available.set_pressed_no_signal(false)
	filter_rows()

func add_item(item: String, source := ""):
	var price: int = Economy.sell_price(item) if mode == Mode.SELL else Economy.PRICES.get(item,0)
	var row := Row.new(item,price,mode == Mode.CHEST)
	row.source = source
	row.icon_frame.pinned = pinned == item
	entries[item] = row
	offers[item] = row.button
	rows.add_child(row)
	row.mouse_entered.connect(inspect.bind(item))
	row.button.mouse_entered.connect(inspect.bind(item))
	row.mouse_exited.connect(restore_pin)
	row.button.mouse_exited.connect(restore_pin)
	row.button.focus_entered.connect(pin.bind(item))
	row.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			pin(item))
	row.button.pressed.connect(transact.bind(item))

func precedes(a: Row, b: Row) -> bool:
	match sort_picker.selected:
		Order.CHEAPEST:
			if a.price != b.price: return a.price < b.price
		Order.EXPENSIVE:
			if a.price != b.price: return a.price > b.price
		Order.RARITY:
			if a.tier != b.tier: return a.tier > b.tier
	return a.title.naturalnocasecmp_to(b.title) < 0

func filter_rows(preserve := false):
	cancel_sale()
	var group: String = category_picker.get_item_metadata(category_picker.selected)
	var preferred: String = style_picker.get_item_metadata(style_picker.selected)
	style_picker.add_theme_color_override("font_color",Gear.STYLE_COLORS.get(preferred,Style.PAPER))
	var tier := rarity_picker.selected - 1
	rarity_picker.add_theme_color_override("font_color",Gear.COLORS[tier] if tier >= 0 else Style.PAPER)
	var term := Row.simplified(search.text.strip_edges())
	var ordered := entries.values()
	ordered.sort_custom(precedes)
	var first := ""
	result_count = 0
	for row: Row in ordered:
		var matches_type := category_picker.selected == 0 or row.category == group or (group == "Z rytami" and Gear.rune_count(row.item) > 0)
		var shown := matches_type and Gear.fits_style(row.item,preferred) and (tier < 0 or row.tier == tier) and (term.is_empty() or term in row.keyword)
		row.visible = shown and (not available.button_pressed or row.actionable)
		row.product.visible = row.visible
		row.button.visible = row.visible
		if row.cost: row.cost.visible = row.visible
		if row.visible:
			if result_count == 0: first = row.item
			if row.get_index() != result_count: rows.move_child(row,result_count)
			result_count += 1
	empty.visible = result_count == 0
	empty.text = L.t("Plecak jest pusty.") if entries.is_empty() else L.t("Brak pasujących przedmiotów. Wyczyść filtry lub zmień nazwę.")
	count_label.text = L.t("Wyniki  %d / %d") % [result_count,entries.size()]
	arrange_rows()
	if not preserve: listing.scroll_vertical = 0
	if not entries.has(pinned) or not entries[pinned].visible: pinned = ""
	if preserve and entries.has(selected) and entries[selected].visible: first = selected
	if not pinned.is_empty(): first = pinned
	inspect(first)
	update_hint()

func arrange_rows():
	var width := int(custom_minimum_size.x)-int(detail.custom_minimum_size.x)-24
	rows.columns = 1 if layout.button_pressed or result_count <= 2 else 3 if width >= 480 else 2
	layout.text = L.t("Siatka") if layout.button_pressed else L.t("Lista")
	layout.disabled = result_count <= 2
	for row: Row in entries.values():
		row.fit(rows.columns > 1,floori(width/float(rows.columns))-5)

func inspect(item: String):
	if item == selected or not pending.is_empty(): return
	if entries.has(selected): entries[selected].select(false)
	selected = item
	if entries.has(selected): entries[selected].select(true)
	show_details()

func restore_pin():
	if not pinned.is_empty(): inspect(pinned)

func pin(item: String):
	if not pending.is_empty(): return
	pinned = item
	inspect(item)
	update_action()
	update_hint()

func reveal(item: String):
	if not entries.has(item): return
	if not entries[item].visible: clear_filters()
	pin(item)
	scroll_to_pin.call_deferred()

func restore_scroll(offset: int):
	if is_inside_tree(): listing.scroll_vertical = offset

func scroll_to_pin():
	if is_inside_tree() and entries.has(pinned): listing.ensure_control_visible(entries[pinned])

func show_details():
	for child in detail.get_children():
		detail.remove_child(child)
		child.queue_free()
	equip.hide()
	if selected.is_empty(): return
	var card := Inspector.Details.new(selected,hero,"",card_width,true)
	card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_child(card)
	detail.scroll_vertical = 0
	update_action()

func update_action():
	if hero.is_empty() or selected.is_empty() or mode not in [Mode.BUY,Mode.MASTER] or Gear.slot(selected).is_empty():
		equip.hide()
		return
	equip.show()
	var reason := Economy.equip_status(hero,selected)
	equip.text = L.t("Kup i załóż   ·   %d złota") % entries[selected].price if reason.is_empty() else L.t(reason)
	# Only a deliberate selection may spend gold on a combined transaction.
	equip.disabled = not reason.is_empty() or pinned != selected
	equip.tooltip_text = L.t("Kliknij nazwę lub ikonę przedmiotu.") if pinned != selected and reason.is_empty() else ""
	equip.add_theme_font_size_override("font_size",13 if equip.text.length() > 19 else 15)

func buy_and_equip():
	if equip.disabled or not equip.visible or selected != pinned or not Economy.equip_status(hero,selected).is_empty(): return
	send_order("buy_equip/"+selected)

func send_order(command: String):
	last_request = command
	requested.emit(command)

func transact(item: String):
	if not pending.is_empty() or offers[item].disabled: return
	pin(item)
	var row: Row = entries[item]
	if mode == Mode.SELL:
		if row.tier >= Gear.Rarity.EPIC or Gear.rune_count(item) > 0:
			pending = item
			accept.text = L.t("Sprzedaj za %d złota") % row.price
			notice_timer.stop()
			confirm_bar.show()
			cancel.grab_focus()
			update_hint()
		else: send_order("sell/%s/%s" % [row.source,item])
	else: send_order(("take/" if mode == Mode.CHEST else "buy/")+item)

func confirm_sale():
	if pending.is_empty(): return
	var row: Row = entries[pending]
	cancel_sale()
	if not row.button.disabled and Bag.item_at(hero,row.source) == row.item:
		send_order("sell/%s/%s" % [row.source,row.item])

func cancel_sale():
	pending = ""
	confirm_bar.hide()
	update_hint()

func notify(message: String):
	summary.text = message
	summary.tooltip_text = message
	summary.add_theme_color_override("font_color",Style.GOLD)
	notice_timer.start(3.0)

func update_hint():
	if not notice_timer.is_stopped(): return
	summary.add_theme_color_override("font_color",Style.MUTED if pending.is_empty() else Color("#ffbf91"))
	if not pending.is_empty(): summary.text = L.t("Sprzedać przedmiot „%s”?") % Gear.title(Gear.base(pending))
	elif mode == Mode.MASTER: summary.text = L.t("Rozliczone głębie  ·  %d") % Economy.veteran_clears(hero)
	elif not pinned.is_empty(): summary.text = L.t("Przypięto  ·  ")+entries[pinned].title
	else: summary.text = L.t("Kliknij, aby przypiąć przedmiot.")
	summary.tooltip_text = summary.text

func sale_rows(bag: Dictionary):
	cancel_sale()
	if pinned not in bag.values(): pinned = ""
	selected = ""
	offers.clear()
	entries.clear()
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	for i in Bag.SIZE:
		var key := Bag.bag_key(i)
		if bag.has(key): add_item(bag[key],key)
	show_details()

func refresh(p: Dictionary):
	# A snapshot arrives every tick. Only reprice or compare on relevant changes.
	hero = p
	var equipped := [p.strength,p.get("dexterity",2),p.spell_power,p.oath]
	for slot in Bag.NAMES: equipped.append(p.get(slot,""))
	var station := Economy.CHEST if mode == Mode.CHEST else Economy.SHOP
	var near: bool = p.p.distance_to(station) <= Economy.REACH
	var state := {"gold":p.gold,"alive":p.hp > 0,"bag":p.bag,"potions":p.potions,"scrolls":p.get("scrolls",0),"near":near,
		"owned":p.owned,"claimed":p.get("chest_claimed",[]),"clears":Economy.veteran_clears(p)}
	var compare := equipped != loadout
	if not compare and state == stock: return
	if not last_request.is_empty() and not stock.is_empty():
		# Give feedback only once the server snapshot contains the transaction.
		var key := last_request.get_slice("/",last_request.count("/"))
		var action := last_request.get_slice("/",0)
		var arrived: bool = key in p.owned and key not in stock.owned
		var gone: bool = key not in p.owned and key in stock.owned
		if key in Bag.STACKS:
			arrived = Bag.quantity(p,key) > Bag.quantity(stock,key)
			gone = Bag.quantity(p,key) < Bag.quantity(stock,key)
		if action == "sell" and gone:
			notify(L.t("Sprzedano  ·  ")+Gear.title(key))
			last_request = ""
		elif action != "sell" and arrived:
			var verb: String = {"buy":"Kupiono","buy_equip":"Założono","take":"Odebrano"}[action]
			notify(L.t(verb)+"  ·  "+Gear.title(key))
			last_request = ""
	var rebuild: bool = mode == Mode.SELL and p.bag != stock.get("bag")
	if rebuild:
		sale_rows(p.bag)
		compare = true
	stock = state.duplicate(true)
	loadout = equipped
	for row: Row in entries.values():
		if compare: row.describe(p)
		if mode == Mode.SELL:
			var reason := "Osobisty" if row.price == 0 else ""
			if p.hp <= 0: reason = "Postać poległa"
			elif not near: reason = "Za daleko"
			row.update_action("Sprzedaj 1" if row.item in Bag.STACKS else "Sprzedaj",reason,true)
		else:
			var reason := Economy.item_status(p,row.item,mode == Mode.CHEST) if near else "Za daleko"
			if reason == "W posiadaniu":
				if row.item in p.bag.values(): reason = "W plecaku"
				elif row.item in equipped: reason = "Na postaci"
				else: reason = "W schowku"
			row.update_action("Odbierz" if mode == Mode.CHEST else "Kup",reason,mode == Mode.CHEST or p.gold >= row.price)
			if not row.actionable and mode != Mode.CHEST and reason == "Pełny plecak":
				row.actionable = Economy.equip_status(hero,row.item).is_empty()
	for item in Bag.STACKS:
		if entries.has(item): entries[item].subtitle.text = L.t("W plecaku  %d") % Bag.quantity(p,item)
	if rebuild or available.button_pressed: filter_rows(true)
	if not pending.is_empty() and offers[pending].disabled: cancel_sale()
	if not restore.is_empty():
		var item: String = restore.get("selected","")
		if entries.has(item) and entries[item].visible: pin(item)
		restore_scroll.call_deferred(restore.get("scroll",0))
		restore = {}
	if compare: show_details()
	else: update_action()
	update_hint()
