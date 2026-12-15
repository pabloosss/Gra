extends PanelContainer

const Gear := preload("res://gear.gd")
const Economy := preload("res://economy.gd")
const Inspector := preload("res://item_inspector.gd")
const Style := preload("res://crypt_theme.gd")
const GOLD := Color("#ffd179")

var item: String
var title: String
var category: String
var tier: int
var price: int
var product: Inspector.Product
var cost: Inspector.Product
var button: Inspector.Offer
var amount: Label
var subtitle := Label.new()
var normal: StyleBoxFlat
var highlight: StyleBoxFlat

static func coin(pixels: int) -> TextureRect:
	var frame := AtlasTexture.new()
	frame.atlas = preload("res://art/arena/coin.png")
	frame.region = Rect2(0,0,48,48)
	var icon := TextureRect.new()
	icon.texture = frame
	icon.custom_minimum_size = Vector2(pixels,pixels)
	icon.size_flags_vertical = SIZE_SHRINK_CENTER
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = MOUSE_FILTER_IGNORE
	return icon

func _init(id: String, value: int, chest: bool):
	item = id
	title = Gear.title(item)
	tier = Gear.tier(item)
	category = Economy.category(item)
	price = value
	var tint: Color = Gear.COLORS[tier]
	normal = Style.surface(Color("#282326"),Color("#413436"),7)
	highlight = Style.surface(Color("#392e2b"),Style.GOLD,7)
	highlight.border_width_left = 3
	select(false)
	var line := HBoxContainer.new()
	add_child(line)
	product = Inspector.Product.new(item)
	product.pinned = true
	product.size_flags_horizontal = SIZE_EXPAND_FILL
	line.add_child(product)
	var frame := PanelContainer.new()
	frame.mouse_filter = MOUSE_FILTER_IGNORE
	frame.custom_minimum_size = Vector2(36,36)
	frame.size_flags_vertical = SIZE_SHRINK_CENTER
	frame.add_theme_stylebox_override("panel",Style.surface(Color("#141218"),tint.darkened(0.35),3))
	product.add_child(frame)
	var icon := TextureRect.new()
	icon.mouse_filter = MOUSE_FILTER_IGNORE
	icon.texture = Gear.texture(item)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame.add_child(icon)
	var words := VBoxContainer.new()
	words.mouse_filter = MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation",0)
	product.add_child(words)
	var name_label := Label.new()
	name_label.text = Gear.title(Gear.base(item))
	name_label.add_theme_color_override("font_color",tint)
	name_label.resized.connect(func(): name_label.add_theme_font_size_override("font_size",14 if name_label.size.x < 190 else 15))
	var suffix := category if Gear.rune_count(item) == 0 else Gear.rune_names(item)
	subtitle.text = "%s  ·  %s" % [Gear.TIERS[tier],suffix]
	subtitle.add_theme_color_override("font_color",Style.MUTED)
	subtitle.add_theme_font_size_override("font_size",12)
	for label in [name_label,subtitle]:
		label.clip_text = true
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.mouse_filter = MOUSE_FILTER_IGNORE
		words.add_child(label)

	button = Inspector.Offer.new(item)
	button.pinned = true
	button.disabled = true
	button.set_meta("offer_row",product)
	button.custom_minimum_size.x = 114
	button.size_flags_vertical = SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size",13)
	button.add_theme_color_override("font_color",Style.GOLD)
	button.add_theme_color_override("font_disabled_color",Style.MUTED)
	if not chest:
		cost = Inspector.Product.new(item)
		cost.pinned = true
		cost.custom_minimum_size.x = 52
		cost.alignment = BoxContainer.ALIGNMENT_END
		cost.add_theme_constant_override("separation",4)
		amount = Label.new()
		amount.mouse_filter = MOUSE_FILTER_IGNORE
		amount.text = str(price) if price > 0 else "—"
		amount.add_theme_color_override("font_color",GOLD)
		cost.add_child(amount)
		if price > 0: cost.add_child(coin(17))
		line.add_child(cost)
		button.set_meta("price_label",cost)
	line.add_child(button)

func select(on: bool):
	add_theme_stylebox_override("panel",highlight if on else normal)

func describe(p: Dictionary):
	var tip := Economy.compare_tip(p,item)
	product.tooltip_text = tip
	button.tooltip_text = tip
	if cost: cost.tooltip_text = tip

func update_action(action: String, reason: String, affordable: bool):
	button.text = action if reason.is_empty() else reason
	button.disabled = not reason.is_empty()
	if cost: amount.add_theme_color_override("font_color",GOLD if affordable else Color("#ff9885"))
