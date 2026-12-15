extends VBoxContainer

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
var rarity_picker := OptionButton.new()
var sort_picker := OptionButton.new()
var search := LineEdit.new()
var listing := ScrollContainer.new()
var rows := VBoxContainer.new()
var empty := Label.new()
var detail := ScrollContainer.new()
var selected := ""
var capacity := Label.new()
var purse := Label.new()
var summary := Label.new()
var entries := {}
var hero := {}
var loadout := []
var stock := {}
var card_width := 300

func setup(tab: Mode, viewport_size: Vector2):
	mode = tab
	add_theme_constant_override("separation",8)
	var nav := HBoxContainer.new()
	add_child(nav)
	if mode != Mode.CHEST:
		var names := ["Kup","Mistrzowskie","Sprzedaj"]
		for i in names.size():
			var button := Button.new()
			button.text = names[i]
			button.custom_minimum_size.x = 94
			button.toggle_mode = true
			button.button_pressed = mode == i
			button.focus_mode = FOCUS_ALL
			if mode == i:
				button.mouse_filter = MOUSE_FILTER_IGNORE
				button.focus_mode = FOCUS_NONE
			else:
				button.pressed.connect(change_mode.emit.bind(i))
			nav.add_child(button)
	else:
		var hint := Label.new()
		hint.text = "Po jednej sztuce na postać"
		nav.add_child(hint)
	capacity.size_flags_horizontal = SIZE_EXPAND_FILL
	capacity.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	capacity.add_theme_color_override("font_color",Style.MUTED)
	purse.add_theme_color_override("font_color",Row.GOLD)
	nav.add_child(capacity)
	nav.add_child(VSeparator.new())
	nav.add_child(Row.coin(20))
	nav.add_child(purse)

	var filters := HBoxContainer.new()
	add_child(filters)
	var categories := ["Wszystkie typy"] + Economy.CATEGORIES.values() + Economy.TYPES.values() + ["Mikstury"]
	if mode in [Mode.SELL,Mode.CHEST]: categories.append_array(["Materiały","Z rytami"])
	picker(filters,category_picker,categories)
	picker(filters,rarity_picker,["Rzadkość","Zwykłe","Rzadkie","Epickie","Legendarne"])
	for i in Gear.TIERS.size():
		var swatch := GradientTexture2D.new()
		swatch.width = 10
		swatch.height = 10
		swatch.gradient = Gradient.new()
		swatch.gradient.colors = PackedColorArray([Gear.COLORS[i],Gear.COLORS[i]])
		rarity_picker.set_item_icon(i+1,swatch)
	picker(filters,sort_picker,["Najtańsze","Najdroższe","Rzadkość ↓","Nazwa A–Z"])
	if mode == Mode.CHEST:
		sort_picker.set_item_disabled(Order.CHEAPEST,true)
		sort_picker.set_item_disabled(Order.EXPENSIVE,true)
		sort_picker.select(Order.NAME)
	search.placeholder_text = "Szukaj po nazwie"
	search.clear_button_enabled = true
	search.max_length = 60
	search.size_flags_horizontal = SIZE_EXPAND_FILL
	search.text_changed.connect(func(_value): filter_rows())
	filters.add_child(search)

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation",10)
	add_child(body)
	for scroll in [listing,detail]:
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		body.add_child(scroll)
	listing.follow_focus = true
	listing.size_flags_horizontal = SIZE_EXPAND_FILL
	var column := VBoxContainer.new()
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	listing.add_child(column)
	column.add_child(rows)
	rows.add_theme_constant_override("separation",3)
	empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	empty.add_theme_color_override("font_color",Style.MUTED)
	column.add_child(empty)

	var footer := HBoxContainer.new()
	add_child(footer)
	summary.size_flags_horizontal = SIZE_EXPAND_FILL
	summary.clip_text = true
	summary.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	summary.add_theme_color_override("font_color",Style.MUTED)
	summary.add_theme_font_size_override("font_size",13)
	footer.add_child(summary)
	for command in [["Ekwipunek  [I]","bag",equipment],["Wróć do gry  [Esc]","back",close]]:
		var button := Button.new()
		button.text = command[0]
		Style.set_action_icon(button,command[1],18)
		button.pressed.connect(command[2].emit)
		footer.add_child(button)
	fit(viewport_size)
	var products := []
	match mode:
		Mode.BUY: products = Economy.STORE_ITEMS + Gear.MASTERWORKS.keys()
		Mode.MASTER: products = Gear.MASTERWORKS.keys()
		Mode.CHEST: products = Economy.training_items
	for item in products: add_item(item)
	filter_rows()

func fit(viewport_size: Vector2):
	custom_minimum_size.x = clampf(viewport_size.x-104,660,1000)
	listing.custom_minimum_size.y = clampf(viewport_size.y-208,200,468)
	card_width = clampi(int(custom_minimum_size.x*0.37),266,334)
	detail.custom_minimum_size.x = card_width + 10
	if not selected.is_empty(): show_details()

func picker(parent: Control, input: OptionButton, options: Array):
	for option in options: input.add_item(option)
	input.add_theme_font_size_override("font_size",14)
	input.item_selected.connect(func(_i): filter_rows())
	parent.add_child(input)

func add_item(item: String, source := ""):
	var price: int = Economy.sell_price(item) if mode == Mode.SELL else Economy.PRICES.get(item,0)
	var row := Row.new(item,price,mode == Mode.CHEST)
	entries[item] = row
	offers[item] = row.button
	rows.add_child(row)
	row.mouse_entered.connect(inspect.bind(item))
	row.button.mouse_entered.connect(inspect.bind(item))
	row.button.focus_entered.connect(inspect.bind(item))
	var command := "buy/" + item
	if mode == Mode.CHEST: command = "take/" + item
	elif mode == Mode.SELL: command = "sell/%s/%s" % [source,item]
	row.button.pressed.connect(requested.emit.bind(command))

func precedes(a: Row, b: Row) -> bool:
	match sort_picker.selected:
		Order.CHEAPEST:
			if a.price != b.price: return a.price < b.price
		Order.EXPENSIVE:
			if a.price != b.price: return a.price > b.price
		Order.RARITY:
			if a.tier != b.tier: return a.tier > b.tier
	return a.title.naturalnocasecmp_to(b.title) < 0

func filter_rows():
	var group := category_picker.get_item_text(category_picker.selected)
	var tier := rarity_picker.selected - 1
	rarity_picker.add_theme_color_override("font_color",Gear.COLORS[tier] if tier >= 0 else Style.PAPER)
	var term := search.text.strip_edges()
	var ordered := entries.values()
	ordered.sort_custom(precedes)
	var first := ""
	var count := 0
	for row: Row in ordered:
		var matches_type := category_picker.selected == 0 or row.category == group or (group == "Z rytami" and Gear.rune_count(row.item) > 0)
		var shown := matches_type and (tier < 0 or row.tier == tier) and (term.is_empty() or row.title.findn(term) >= 0)
		row.visible = shown
		row.product.visible = shown
		row.button.visible = shown
		if row.cost: row.cost.visible = shown
		if shown:
			if count == 0: first = row.item
			if row.get_index() != count: rows.move_child(row,count)
			count += 1
	empty.visible = count == 0
	empty.text = "Plecak jest pusty." if entries.is_empty() else "Brak pasujących przedmiotów. Zmień filtr lub wyszukiwaną nazwę."
	update_summary(count)
	listing.scroll_vertical = 0
	inspect(first)

func update_summary(count: int):
	summary.text = "Przedmioty  %d / %d" % [count,entries.size()]
	if mode == Mode.MASTER: summary.text += "     ·     Rozliczone głębie  %d" % Economy.veteran_clears(hero)

func inspect(item: String):
	if item == selected: return
	if entries.has(selected): entries[selected].select(false)
	selected = item
	if entries.has(selected): entries[selected].select(true)
	show_details()

func show_details():
	for child in detail.get_children():
		detail.remove_child(child)
		child.queue_free()
	if selected.is_empty(): return
	var card := Inspector.Details.new(selected,hero,"",card_width)
	card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_child(card)
	detail.scroll_vertical = 0

func sale_rows(bag: Dictionary):
	selected = ""
	offers.clear()
	entries.clear()
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	for i in Bag.SIZE:
		var key := Bag.bag_key(i)
		if bag.has(key): add_item(bag[key],key)
	filter_rows()
	if entries.is_empty(): show_details()

func refresh(p: Dictionary):
	# A snapshot arrives every tick. Only reprice or compare on relevant changes.
	hero = p
	var equipped := [p.strength,p.spell_power,p.oath]
	for slot in Bag.NAMES: equipped.append(p.get(slot,""))
	var state := {"gold":p.gold,"alive":p.hp > 0,"bag":p.bag,"potions":p.potions,
		"owned":p.owned,"claimed":p.get("chest_claimed",[]),"clears":Economy.veteran_clears(p)}
	var compare := equipped != loadout
	if not compare and state == stock: return
	if mode == Mode.SELL and p.bag != stock.get("bag"):
		sale_rows(p.bag)
		compare = true
	stock = state.duplicate(true)
	loadout = equipped
	purse.text = "%d złota" % p.gold
	capacity.text = "Plecak  %d / %d" % [p.bag.size(),Bag.SIZE]
	for row: Row in entries.values():
		if compare: row.describe(p)
		if mode == Mode.SELL:
			var reason := "Osobisty" if row.price == 0 else ""
			if p.hp <= 0: reason = "Postać poległa"
			row.update_action("Sprzedaj 1" if row.item == "potion" else "Sprzedaj",reason,true)
		else:
			var reason := Economy.item_status(p,row.item,mode == Mode.CHEST)
			row.update_action("Odbierz" if mode == Mode.CHEST else "Kup",reason,mode == Mode.CHEST or p.gold >= row.price)
	if entries.has("potion"):
		entries.potion.subtitle.text = "Zwykły  ·  W plecaku  %d" % p.potions
	if mode == Mode.MASTER: update_summary(entries.values().filter(func(row): return row.visible).size())
	if compare: show_details()
