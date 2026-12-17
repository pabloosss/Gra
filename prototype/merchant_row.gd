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

var layout := BoxContainer.new()
var trade := HBoxContainer.new()
var name_label := Label.new()
var icon_frame := PanelContainer.new()
var source := ""
var actionable := false
var keyword: String

func _init(id: String, value: int, chest: bool):
	item = id
	title = Gear.title(item)
	tier = Gear.tier(item)
	category = Economy.category(item)
	keyword = simplified(title)
	price = value
	size_flags_horizontal = SIZE_EXPAND_FILL
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	var tint: Color = Gear.COLORS[tier]
	normal = Style.surface(Color("#201b20").lerp(tint,0.028),Color("#584641"),6)
	highlight = Style.surface(Color("#372a26").lerp(tint,0.045),Style.GOLD,6)
	highlight.set_border_width_all(2)
	select(false)
	layout.add_theme_constant_override("separation",4)
	layout.mouse_filter = MOUSE_FILTER_PASS
	add_child(layout)
	product = Inspector.Product.new(item)
	product.pinned = true
	product.mouse_filter = MOUSE_FILTER_PASS
	product.size_flags_horizontal = SIZE_EXPAND_FILL
	product.add_theme_constant_override("separation",6)
	layout.add_child(product)
	icon_frame.mouse_filter = MOUSE_FILTER_IGNORE
	icon_frame.size_flags_vertical = SIZE_SHRINK_CENTER
	var frame := Style.surface(Color("#100f14").lerp(tint,0.07),tint.darkened(0.28),3)
	frame.set_content_margin(SIDE_TOP,3)
	frame.set_content_margin(SIDE_BOTTOM,3)
	icon_frame.add_theme_stylebox_override("panel",frame)
	product.add_child(icon_frame)
	var icon := TextureRect.new()
	icon.mouse_filter = MOUSE_FILTER_IGNORE
	icon.texture = Gear.ui_texture(item)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_frame.add_child(icon)
	var words := VBoxContainer.new()
	words.mouse_filter = MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation",0)
	product.add_child(words)
	name_label.text = Gear.title(Gear.base(item))
	name_label.add_theme_color_override("font_color",tint)
	name_label.add_theme_constant_override("line_spacing",0)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_color_override("font_color",Style.MUTED)
	subtitle.add_theme_font_size_override("font_size",12)
	for label in [name_label,subtitle]:
		label.clip_text = true
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.mouse_filter = MOUSE_FILTER_IGNORE
		words.add_child(label)
	trade.add_theme_constant_override("separation",4)
	trade.size_flags_vertical = SIZE_SHRINK_CENTER
	layout.add_child(trade)
	button = Inspector.Offer.new(item)
	button.pinned = true
	button.disabled = true
	button.set_meta("offer_row",product)
	button.size_flags_horizontal = SIZE_EXPAND_FILL
	button.clip_text = true
	button.add_theme_font_size_override("font_size",13)
	button.add_theme_color_override("font_color",Color("#ffdc99"))
	button.add_theme_color_override("font_disabled_color",Style.MUTED)
	for kind in ["normal","disabled","hover","pressed"]:
		var ink := Color("#4b342b") if kind == "normal" else Color("#211b1e") if kind == "disabled" else Color("#785339")
		button.add_theme_stylebox_override(kind,Style.surface(ink,Style.BORDER if kind == "disabled" else Color("#92704c"),4))
	if not chest:
		cost = Inspector.Product.new(item)
		cost.pinned = true
		cost.mouse_filter = MOUSE_FILTER_PASS
		cost.add_theme_constant_override("separation",3)
		amount = Label.new()
		amount.mouse_filter = MOUSE_FILTER_IGNORE
		amount.text = str(price) if price > 0 else "—"
		amount.add_theme_color_override("font_color",GOLD)
		amount.add_theme_font_size_override("font_size",14)
		cost.add_child(amount)
		if price > 0: cost.add_child(coin(16))
		trade.add_child(cost)
		button.set_meta("price_label",cost)
	trade.add_child(button)

static func simplified(value: String) -> String:
	var result := value.to_lower()
	for char in "ąćęłńóśźż":
		result = result.replace(char,"acelnoszz"["ąćęłńóśźż".find(char)])
	return result

func fit(tiles: bool, width: int):
	layout.vertical = tiles
	var compact := tiles and width < 179
	var extent := 42 if compact else 50 if tiles else 39
	icon_frame.custom_minimum_size = Vector2.ONE*extent
	product.custom_minimum_size.y = 56 if tiles else 41
	name_label.clip_text = not tiles
	name_label.custom_minimum_size.y = 18
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if tiles else TextServer.AUTOWRAP_OFF
	name_label.max_lines_visible = 2 if tiles else 1
	name_label.add_theme_font_size_override("font_size",13 if compact else 14 if tiles or width < 435 else 15)
	if item != "potion":
		var suffix := category if Gear.rune_count(item) == 0 else Gear.rune_names(item)
		subtitle.text = (Gear.TIERS[tier] if Gear.rune_count(item) == 0 else suffix) if tiles else "%s  ·  %s" % [Gear.TIERS[tier],suffix]
	if cost: cost.custom_minimum_size.x = 40 if tiles else 52
	button.custom_minimum_size = Vector2(0 if tiles else 116,26 if tiles else 31)

func select(on: bool):
	add_theme_stylebox_override("panel",highlight if on else normal)

func describe(p: Dictionary):
	var tip := Economy.compare_tip(p,item)
	product.tooltip_text = tip
	button.tooltip_text = tip
	if cost: cost.tooltip_text = tip

func update_action(action: String, reason: String, affordable: bool):
	actionable = reason.is_empty()
	button.text = action if actionable else reason
	button.add_theme_font_size_override("font_size",12 if reason.length() > 12 else 13)
	button.disabled = not reason.is_empty()
	if cost: amount.add_theme_color_override("font_color",GOLD if affordable else Color("#ff9885"))
