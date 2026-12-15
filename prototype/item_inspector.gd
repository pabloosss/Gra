extends PanelContainer

const Economy := preload("res://economy.gd")
const Gear := preload("res://gear.gd")
const Style := preload("res://crypt_theme.gd")

# The same card is used in the shop, in Godot popups and at the crosshair.
class Details extends PanelContainer:
	const COLORS := {
		"stat":Style.PAPER, "type":Style.MUTED, "note":Style.MUTED,
		"bonus":Color("#91e889"), "gain":Color("#91e889"), "loss":Color("#ff8b79"),
		"neutral":Style.MUTED, "compare":Style.GOLD, "price":Color("#ffce69"),
		"requirement":Style.EMBER
	}
	const PADDING := 11
	const ICON := 38
	const GAP := 9
	static var title_font: SystemFont
	static var detail_font: FontVariation
	var body := VBoxContainer.new()
	var text_width: int

	func _init(item: String, wearer := {}, warning := "", width := 300):
		custom_minimum_size.x = width
		text_width = width - 2*PADDING
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tint: Color = Gear.COLORS[Gear.tier(item)]
		var skin := Style.surface(Color("#141218fa"),tint.lerp(Style.BORDER,0.28),PADDING)
		skin.border_width_top = 2
		skin.set_content_margin(SIDE_TOP,10)
		skin.set_content_margin(SIDE_BOTTOM,9)
		add_theme_stylebox_override("panel",skin)
		body.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var lines := Economy.item_lines(item,wearer)
		var compact := lines.size() >= 11
		body.add_theme_constant_override("separation",1 if compact else 3)
		add_child(body)
		var heading := header(item,tint)
		var price := ""
		for row in lines:
			match row.kind:
				"title": line(heading,row.text,tint,17,true)
				"type": line(heading,row.text,Style.MUTED,13)
				"price": price = row.text
				_:
					if row.kind == "compare": divider()
					line(body,row.text,COLORS.get(row.kind,Style.PAPER),13 if compact or row.kind in ["note","requirement"] else 14)
		if not warning.is_empty(): line(body,warning,COLORS.loss,13)
		if not price.is_empty():
			divider()
			line(body,price,COLORS.price,14)

	func _enter_tree():
		# A custom tooltip is automatically wrapped in a second themed panel.
		var popup := get_parent()
		if popup is PopupPanel and popup.theme_type_variation == &"TooltipPanel":
			popup.add_theme_stylebox_override("panel",StyleBoxEmpty.new())

	func header(item: String, tint: Color) -> VBoxContainer:
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation",GAP)
		body.add_child(row)
		var frame := PanelContainer.new()
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		frame.custom_minimum_size = Vector2(ICON,ICON)
		frame.add_theme_stylebox_override("panel",Style.surface(Color("#100f14").lerp(tint,0.08),tint.darkened(0.25),3))
		row.add_child(frame)
		var icon := TextureRect.new()
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.texture = Gear.texture(item)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		frame.add_child(icon)
		var heading := VBoxContainer.new()
		heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
		heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		heading.add_theme_constant_override("separation",0)
		row.add_child(heading)
		divider()
		return heading

	func divider():
		var rule := ColorRect.new()
		rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rule.custom_minimum_size.y = 1
		rule.color = Style.BORDER
		body.add_child(rule)

	func line(parent: Control, words: String, tint: Color, pixels: int, title := false):
		var label := Label.new()
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# The popup asks for the minimum height before the first layout pass.
		label.size.x = text_width if parent == body else text_width - ICON - GAP
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.text = words
		label.add_theme_constant_override("line_spacing",0)
		label.add_theme_color_override("font_color",tint)
		label.add_theme_font_size_override("font_size",pixels)
		if title:
			if not title_font: title_font = Style.heading_font()
			label.add_theme_font_override("font",title_font)
		elif "→" in words:
			# Avoid resolving a system font per comparison arrow on every hover.
			if not detail_font:
				var symbols := SystemFont.new()
				symbols.font_names = PackedStringArray(["Segoe UI Symbol","DejaVu Sans"])
				detail_font = FontVariation.new()
				detail_font.base_font = label.get_theme_font("font")
				detail_font.fallbacks = [symbols]
			label.add_theme_font_override("font",detail_font)
		parent.add_child(label)

class Offer extends Button:
	var item: String
	var wearer := {}
	var warning := ""
	var pinned := false
	func _init(id: String):
		item = id
	func _get_tooltip(_point: Vector2) -> String:
		if pinned and is_inside_tree() and get_viewport().gui_get_hovered_control() == self: return ""
		return tooltip_text
	func _make_custom_tooltip(text: String) -> Object:
		if pinned or text.is_empty(): return null
		return Details.new(item,wearer,warning)

class Product extends HBoxContainer:
	var item: String
	var wearer := {}
	var warning := ""
	var pinned := false
	func _init(id: String):
		item = id
	func _get_tooltip(_point: Vector2) -> String:
		if pinned and is_inside_tree() and get_viewport().gui_get_hovered_control() == self: return ""
		return tooltip_text
	func _make_custom_tooltip(text: String) -> Object:
		if pinned or text.is_empty(): return null
		return Details.new(item,wearer,warning)

var wearer := {}
var last_item := ""
var last_loadout := []

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 2
	add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	hide()

func inspect_world(camera: Camera3D, drops: Dictionary):
	var item := aimed_item(camera,drops)
	if item.is_empty():
		hide()
		return
	var loadout := [wearer.get("strength"),wearer.get("spell_power"),wearer.get("oath")]
	for slot in Economy.Bag.NAMES: loadout.append(wearer.get(slot))
	if item != last_item or loadout != last_loadout:
		last_item = item
		last_loadout = loadout
		if get_child_count(): get_child(0).free()
		add_child(Details.new(item,wearer))
		reset_size()
	show()
	var screen := get_viewport_rect().size
	position.x = minf(screen.x*0.5+24,screen.x-size.x-8)
	position.y = maxf(8,(screen.y-size.y)*0.5)

func aimed_item(camera: Camera3D, drops: Dictionary) -> String:
	var closest: Sprite3D
	var depth := camera.far
	var view := camera.global_transform.affine_inverse()
	for sprite: Sprite3D in drops.values():
		if not sprite.has_meta("loot_item") or not sprite.is_visible_in_tree(): continue
		var offset := view * sprite.global_position
		if -offset.z <= camera.near or -offset.z >= depth: continue
		var half_size := sprite.texture.get_size() * sprite.pixel_size * 0.5
		if absf(offset.x) > half_size.x + 0.06 or absf(offset.y) > half_size.y + 0.06:
			# The floating name is often easier to point at than a small loot icon.
			if not sprite.get_child_count(): continue
			var label := sprite.get_child(0) as Label3D
			if not label or not label.visible: continue
			var title := view * label.global_position
			if title.length_squared() > label.visibility_range_end * label.visibility_range_end: continue
			if absf(title.y) > 0.09 or absf(title.x) > label.get_aabb().size.x * 0.5: continue
		depth = -offset.z
		closest = sprite
	if not closest: return ""
	var query := PhysicsRayQueryParameters3D.create(camera.global_position,closest.global_position)
	if not camera.get_world_3d().direct_space_state.intersect_ray(query).is_empty(): return ""
	return closest.get_meta("loot_item")
