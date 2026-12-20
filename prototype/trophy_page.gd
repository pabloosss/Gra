extends VBoxContainer

signal requested(action: String)
signal closed

const Trophies := preload("res://trophies.gd")
const Gear := preload("res://gear.gd")
const Economy := preload("res://economy.gd")
const L := preload("res://language.gd")
const Meter := preload("res://trophy_meter.gd")
const Style := preload("res://crypt_theme.gd")
const Inspector := preload("res://item_inspector.gd")

var serial := 0
var preview_only := false
var meter := Meter.new(false)
var score: Label
var capacity: Label
var hero := {}
var tabs := {}
var rows := VBoxContainer.new()
var hint := Label.new()
var tier := 0

func fit(screen: Vector2):
	custom_minimum_size.x = clampf(screen.x-124,320,720)

func label(parent: Control, words: String, ink: Color, pixels: int) -> Label:
	var line := Label.new()
	line.text = words
	line.mouse_filter = MOUSE_FILTER_IGNORE
	line.add_theme_color_override("font_color",ink)
	line.add_theme_font_size_override("font_size",pixels)
	parent.add_child(line)
	return line

func build(p: Dictionary, screen: Vector2, preview := false):
	preview_only = preview
	serial = p.trophies.round
	fit(screen)
	add_theme_constant_override("separation",7)
	var status := HBoxContainer.new()
	status.add_theme_constant_override("separation",14)
	add_child(status)
	score = label(status,"",Style.GOLD,16)
	meter.size_flags_horizontal = SIZE_EXPAND_FILL
	status.add_child(meter)
	capacity = label(status,"",Style.MUTED,13)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation",7)
	add_child(bar)
	for cost in Trophies.COSTS:
		var tab := Button.new()
		tab.size_flags_horizontal = SIZE_EXPAND_FILL
		tab.custom_minimum_size.y = 37
		tab.toggle_mode = true
		tab.text = "%d   ·   %s" % [cost,L.t(Meter.NAMES[cost])]
		tab.add_theme_font_size_override("font_size",14)
		var tint: Color = Meter.TINT[cost]
		tab.add_theme_color_override("font_pressed_color",tint)
		var frame := Style.surface(Color("#19151b").lerp(tint,0.12),tint.darkened(0.18),7)
		frame.border_width_bottom = 2
		tab.add_theme_stylebox_override("pressed",frame)
		tab.pressed.connect(select.bind(cost))
		bar.add_child(tab)
		tabs[cost] = tab
	hint.add_theme_font_size_override("font_size",14)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(hint)
	rows.add_theme_constant_override("separation",5)
	add_child(rows)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation",14)
	add_child(foot)
	var note := label(foot,L.t("Po 1 trofeum za wroga, zadanie, skrzynię i nowy kamień podróży. Zmień rodzaj wroga, by zdobyć 2."),Style.MUTED,13)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.size_flags_horizontal = SIZE_EXPAND_FILL
	var back := Button.new()
	Style.set_action_icon(back,"back",19)
	back.text = L.t("Wróć do gry  [Esc]" if preview_only else "Zachowaj trofea  [Esc]")
	back.pressed.connect(closed.emit)
	foot.add_child(back)
	refresh(p)

func refresh(p: Dictionary):
	if not hero.is_empty() and Trophies.count(hero) == Trophies.count(p) and hero.bag == p.bag and hero.owned == p.owned: return
	hero = p.duplicate(true)
	var amount := Trophies.count(hero)
	score.text = L.t("Trofea %d/10") % amount
	capacity.text = L.t("Plecak  %d / %d") % [hero.bag.size(),Trophies.Bag.SIZE]
	meter.refresh(hero)
	for price in tabs:
		tabs[price].add_theme_color_override("font_color",Style.MUTED if price > amount else Meter.TINT[price])
	select(tier if tier > 0 else maxi(Trophies.COSTS[0],Trophies.unlocked(amount)))

func select(cost: int):
	tier = cost
	for price in tabs: tabs[price].set_pressed_no_signal(price == cost)
	for control in rows.get_children():
		rows.remove_child(control)
		control.queue_free()
	var remaining := Trophies.count(hero)-cost
	var rewards := Trophies.offers(hero,cost)
	hint.add_theme_color_override("font_color",Style.PAPER if remaining >= 0 else Style.GOLD)
	if remaining < 0: hint.text = L.t("Podgląd nagród  ·  Brakuje %d do tego progu.") % -remaining
	elif preview_only: hint.text = L.t("Nagrody odbierzesz przy ognisku w osadzie [E].")
	elif rewards.size() == 1: hint.text = L.t("Masz już cały sprzęt z tego progu. Możesz wybrać złoto.")
	else: hint.text = L.t("Wybierz jedną nagrodę  ·  Po wymianie zostanie %d/10.") % remaining
	for item: String in rewards:
		add_offer(item,rewards[item],remaining < 0 or preview_only)

func add_offer(item: String, quantity: int, locked: bool):
	var coins := item == "gold"
	var blocked := not Trophies.fits(hero,item)
	var button := Inspector.Offer.new(item)
	button.wearer = hero
	button.disabled = locked or blocked
	button.custom_minimum_size.y = 64
	button.pressed.connect(requested.emit.bind(Trophies.request(hero,tier,item)))
	if not coins: button.tooltip_text = Gear.title(item)
	rows.add_child(button)
	var tint: Color = Style.GOLD if coins else Meter.TINT[tier]
	var skin := Style.surface(Color("#201e24"),Color("#50403a"),6)
	skin.border_width_left = 3
	skin.border_color = tint.darkened(0.55)
	button.add_theme_stylebox_override("normal",skin)
	var hover := skin.duplicate() as StyleBoxFlat
	hover.bg_color = tint.lerp(Style.INK,0.84)
	hover.border_color = tint
	button.add_theme_stylebox_override("hover",hover)
	var row := HBoxContainer.new()
	button.add_child(row)
	row.set_anchors_and_offsets_preset(PRESET_FULL_RECT,PRESET_MODE_MINSIZE,6)
	row.offset_left = 11
	row.offset_right = -14
	row.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation",13)
	var art := Inspector.Socket.new("" if coins else item,false)
	if coins: art.art = Style.Emblems.icon("coin")
	art.custom_minimum_size = Vector2.ONE*48
	row.add_child(art)
	var info := VBoxContainer.new()
	info.mouse_filter = MOUSE_FILTER_IGNORE
	info.size_flags_horizontal = SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation",2)
	row.add_child(info)
	var title := L.t("%d złota") % quantity if coins else Gear.title(Gear.base(item))
	if quantity > 1 and not coins: title = "%d × %s" % [quantity,title]
	var name_line := label(info,title,tint,16)
	name_line.add_theme_font_override("font",Style.heading_font())
	name_line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var detail := L.t("Na zakupy i trening w osadzie.")
	if item == "potion": detail = L.t("Przywraca %d pkt życia.") % Economy.potion_heal(hero)
	elif item == "portal_scroll": detail = L.t("Portal do osady. Masz 90 sekund na powrót w teren.")
	elif not coins:
		var id := Gear.base(item)
		detail = L.t(Economy.EFFECTS[id])+"   ·   "+Gear.rune_names(item)
		var preview := hero.duplicate()
		preview[Gear.slot(item)] = item
		if Economy.active_set(hero).is_empty() and not Economy.active_set(preview).is_empty():
			detail = L.t("Zestaw 2/2")+"   ·   "+detail
	var description := label(info,detail,Style.MUTED,13)
	description.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var verb := L.t("Podgląd") if locked else L.t("Pełny plecak") if blocked else L.t("Odbierz")
	label(row,verb,Style.MUTED if locked else Style.EMBER if blocked else Style.GOLD,14)
