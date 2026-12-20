extends PanelContainer

const L := preload("res://language.gd")
const Economy := preload("res://economy.gd")
const Gear := preload("res://gear.gd")
const Style := preload("res://crypt_theme.gd")

# Draw the same engraved socket in the bag, at the merchant and in tooltips.
# Ignoring pointer events leaves all interactions to the original owner.
class Socket extends Control:
	var art: Texture2D
	var attribute: String
	var pinned := false:
		set(value):
			if pinned == value: return
			pinned = value
			queue_redraw()
	var quality: int

	func _init(item: String, mark_scaling := true):
		art = Gear.ui_texture(item)
		quality = Gear.tier(item)
		if mark_scaling: attribute = Gear.WeaponData.scaling(item)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func _draw():
		paint(self,art,quality)
		if not attribute.is_empty(): paint_attribute(self,attribute)
		if pinned: paint_pin(self)

	# Reserve the lower left for runes and the upper right for a pinned item.
	static func paint_attribute(canvas: Control, key: String):
		var radius := clampf(roundf(canvas.size.x*0.19),7,11)
		var center := canvas.size - Vector2.ONE*radius
		canvas.draw_circle(center,radius,Color("#100e15"),true,-1,true)
		canvas.draw_circle(center,radius-0.5,Style.Emblems.tint(key).darkened(0.35),false,1,true)
		var inset := Vector2.ONE*(radius-1)
		canvas.draw_texture_rect(Style.Emblems.icon(key),Rect2(center-inset,2*inset),false)

	# The bookmark persists when the player hovers over a different item.
	static func paint_pin(canvas: Control):
		var origin := Vector2(canvas.size.x-14,0)
		var ribbon := PackedVector2Array([origin,origin+Vector2(10,0),origin+Vector2(10,14),
			origin+Vector2(5,11),origin+Vector2(0,14),origin])
		canvas.draw_colored_polygon(ribbon,Color("#852e2b"))
		canvas.draw_polyline(ribbon,Color("#edc47e"),1,true)
		var point := origin+Vector2(5,5)
		canvas.draw_colored_polygon(PackedVector2Array([point+Vector2.UP*3,point+Vector2.LEFT*2,
			point+Vector2.DOWN*3,point+Vector2.RIGHT*2]),Color("#ffe6a4"))

	# A matching seal on the item and its effect also identifies legendary
	# gear while a selection or drag highlight overrides the rim colour.
	static func seal(canvas: Control, center: Vector2, radius: float):
		var jewel := PackedVector2Array()
		var star := PackedVector2Array()
		for i in 8:
			var ray := Vector2.UP.rotated(i*PI/4)*radius
			jewel.append(center+ray*(0.78 if i%2 else 1.0))
			star.append(center+ray*(0.22 if i%2 else 0.73))
		canvas.draw_circle(center,radius,Color("#120d0af0"),true,-1,true)
		canvas.draw_colored_polygon(jewel,Color("#923417"))
		jewel.append(jewel[0])
		canvas.draw_polyline(jewel,Color("#ffb657"),1.1,true)
		canvas.draw_colored_polygon(star,Color("#fff6bc"))

	static func paint(canvas: Control, texture: Texture2D, tier: int, emphasis := Color.TRANSPARENT):
		var rect := Rect2(Vector2.ZERO,canvas.size)
		var center := rect.get_center()
		var rare := tier > Gear.Rarity.COMMON
		var tint: Color = Gear.COLORS[tier] if rare else Color("#bc9a71")
		var active := emphasis.a > 0
		var rim := emphasis if active else tint.darkened(0.13) if rare else Color("#856847") if texture else Color("#54443a")
		var fill := rect.grow(-2.0)
		var shade := Color("#0c0b10")
		var shine := shade.lerp(tint,0.27 if rare else 0.13 if texture else 0.04)
		if active: shine = shine.lerp(rim,0.12)
		canvas.draw_rect(rect,Color("#09080b"))
		canvas.draw_polygon(PackedVector2Array([fill.position,Vector2(fill.end.x,fill.position.y),
			fill.end,Vector2(fill.position.x,fill.end.y)]),PackedColorArray([shade,shade,shine,shine]))
		canvas.draw_rect(rect.grow(-1),rim,false,1.8 if active else 1)
		canvas.draw_rect(rect.grow(-3),Color(tint,0.36 if rare else 0.15),false,1)
		if texture:
			var extent := floorf(minf(rect.size.x,rect.size.y)-8)
			var origin := (center-Vector2.ONE*extent*0.5).round()
			canvas.draw_texture_rect(texture,Rect2(origin+Vector2.DOWN*1.5,Vector2.ONE*extent),false,Color("#000000b0"))
			canvas.draw_texture_rect(texture,Rect2(origin,Vector2.ONE*extent),false)
		if rare or active:
			var edge := rim.lightened(0.25)
			for signum in [Vector2(-1,-1),Vector2(-1,1),Vector2(1,-1),Vector2(1,1)]:
				var pos: Vector2 = center+signum*(center-Vector2.ONE*1.2)
				canvas.draw_polyline(PackedVector2Array([pos-Vector2(signum.x*6,0),pos,pos-Vector2(0,signum.y*6)]),edge,1.5,true)
		if tier == Gear.Rarity.LEGENDARY and texture:
			var radius := clampf(rect.size.x*0.14,4,8)
			seal(canvas,Vector2.ONE*(radius+1),radius)

class LegendEffect extends Label:
	func _init(effect: String, width := 0):
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if width > 0: size.x = width
		text = effect
		add_theme_constant_override("line_spacing",0)
		add_theme_font_size_override("font_size",13)
		add_theme_color_override("font_color",Color("#ffdb9c"))
		var frame := Style.surface(Color("#301c14"),Color("#854921"),7)
		frame.set_content_margin(SIDE_LEFT,28)
		frame.border_width_left = 2
		add_theme_stylebox_override("normal",frame)

	func _draw():
		var center := Vector2(14,roundf(size.y*0.5))
		for step in 4:
			draw_circle(center,12-step,Color("#ff871010"),true,-1,true)
		Socket.seal(self,center,9)

# The same card is used in the shop, in Godot popups and at the crosshair.
class Details extends PanelContainer:
	const COLORS := {
		"stat":Style.PAPER, "note":Style.MUTED, "bonus":Color("#a3e59d"),
		"gain":Color("#94ec9c"), "loss":Color("#ff9386"), "neutral":Style.MUTED,
		"compare":Style.GOLD, "price":Color("#ffd27a"), "requirement":Style.EMBER
	}
	const GAP := 8
	static var title_font: SystemFont
	var body := VBoxContainer.new()
	var text_width: int
	var tint: Color
	var table: GridContainer
	var heading := HBoxContainer.new()

	func _init(item: String, wearer := {}, warning := "", width := 300, embedded := false):
		var pad := (6 if width < 255 else 8) if embedded else 11
		custom_minimum_size.x = width
		text_width = width - 2*pad
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		tint = Gear.COLORS[Gear.tier(item)]
		var skin := Style.surface(Color("#141317fc"),tint.lerp(Style.BORDER,0.55),pad)
		skin.border_width_top = 2
		skin.set_content_margin(SIDE_TOP,pad)
		skin.set_content_margin(SIDE_BOTTOM,pad-2)
		add_theme_stylebox_override("panel",skin)
		body.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var lines := Economy.item_lines(item,wearer)
		var compact := lines.size() >= 11 or embedded and width < 255
		body.add_theme_constant_override("separation",1 if compact else 3)
		add_child(body)
		header(item,lines[0].text,lines[1].text,compact)
		var after_header := body.get_child_count()
		var price := ""
		for row in lines.slice(2):
			if row.kind == "price":
				price = row.text
			elif row.kind == "legend":
				# Keep the power above the fold in the narrow inventory pane.
				var effect := LegendEffect.new(row.text,text_width)
				body.add_child(effect)
				body.move_child(effect,after_header)
			elif row.kind == "scaling":
				scaling_badge(Gear.WeaponData.scaling(item),wearer)
			elif row.kind == "compare" and Gear.slot(item) == "melee_weapon" and wearer.get("melee_weapon","") != item:
				divider()
				var old := HBoxContainer.new()
				old.mouse_filter = Control.MOUSE_FILTER_IGNORE
				old.add_theme_constant_override("separation",4)
				body.add_child(old)
				old.add_child(attribute_icon(Gear.WeaponData.scaling(wearer.get("melee_weapon","")),17))
				line(old,row.text,COLORS.compare,13 if compact else 14,text_width-21).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			elif row.has("before"):
				comparison(row,12 if text_width < 228 else 13 if compact else 14)
			else:
				if row.kind == "compare": divider()
				var small: bool = compact or row.kind in ["note","requirement"]
				var words: String = row.text
				if text_width < 228: words = words.replace("  ·  "," · ")
				line(body,words,COLORS.get(row.kind,Style.PAPER),13 if small else 14,text_width)
		if table:
			# The grid's value columns keep their natural widths. Size the wrapping
			# first column now so a tooltip can reserve its height before layout.
			var remaining := maxi(text_width-ceili(table.get_combined_minimum_size().x),1)
			for i in range(0,table.get_child_count(),table.columns):
				table.get_child(i).size.x = remaining
		if not warning.is_empty(): line(body,warning,COLORS.loss,13,text_width)
		if not price.is_empty():
			divider()
			var value := line(body,price,COLORS.price,13 if compact else 14,text_width)
			value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	func _enter_tree():
		# A custom tooltip is automatically wrapped in a second themed panel.
		var popup := get_parent()
		if popup is PopupPanel and popup.theme_type_variation == &"TooltipPanel":
			popup.add_theme_stylebox_override("panel",StyleBoxEmpty.new())

	func _draw():
		var edge := size.x-1
		var base := body.position.y+heading.size.y+4
		draw_polygon(PackedVector2Array([Vector2(1,2),Vector2(edge,2),Vector2(edge,base),Vector2(1,base)]),
			PackedColorArray([Color(tint,0.15),Color(tint,0.06),Color(tint,0),Color(tint,0)]))
		for x in [2,edge-1]:
			var step := 1 if x == 2 else -1
			draw_polyline(PackedVector2Array([Vector2(x,11),Vector2(x,3),Vector2(x+step*8,3)]),tint,1.3,true)

	func header(item: String, title: String, category: String, compact: bool):
		heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
		heading.add_theme_constant_override("separation",GAP)
		heading.resized.connect(queue_redraw)
		body.add_child(heading)
		var frame := Socket.new(item,false)
		var extent := 42 if compact else 48
		frame.custom_minimum_size = Vector2(extent,extent)
		heading.add_child(frame)
		var words := VBoxContainer.new()
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.add_theme_constant_override("separation",0)
		heading.add_child(words)
		var available := text_width-extent-GAP
		var name_label := line(words,title,tint,16 if compact else 18,available)
		if not title_font: title_font = Style.heading_font()
		name_label.add_theme_font_override("font",title_font)
		line(words,category.replace("  ·  "," · "),Style.MUTED,12 if compact else 13,available)
		if not Gear.slot(item).is_empty() or item.is_empty():
			var tags := HFlowContainer.new()
			tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tags.add_theme_constant_override("h_separation",4)
			tags.add_theme_constant_override("v_separation",1)
			tags.size.x = available
			words.add_child(tags)
			style_tag(tags,Gear.style(item))
			if Gear.base(item) in Gear.PHYSICAL: style_tag(tags,"agility")
		divider()

	func style_tag(tags: Control, style: String):
		var ink: Color = Gear.STYLE_COLORS[style]
		var tag := line(tags,L.t(Gear.STYLE_LABELS[style]),ink,12)
		var skin := Style.surface(Color("#100f14").lerp(ink,0.10),ink.darkened(0.64),5)
		skin.set_content_margin(SIDE_TOP,0)
		skin.set_content_margin(SIDE_BOTTOM,0)
		tag.add_theme_stylebox_override("normal",skin)

	func attribute_icon(key: String, pixels: int) -> TextureRect:
		var symbol := TextureRect.new()
		symbol.texture = Style.Emblems.icon(key)
		symbol.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		symbol.custom_minimum_size = Vector2.ONE*pixels
		symbol.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		symbol.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		symbol.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return symbol

	func scaling_badge(key: String, wearer: Dictionary):
		var ink := Style.Emblems.tint(key)
		var band := PanelContainer.new()
		band.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var skin := Style.surface(Color("#100f14").lerp(ink,0.10),ink.darkened(0.64),6)
		skin.set_content_margin(SIDE_TOP,1)
		skin.set_content_margin(SIDE_BOTTOM,1)
		skin.border_width_left = 2
		band.add_theme_stylebox_override("panel",skin)
		body.add_child(band)
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation",5)
		band.add_child(row)
		var compact := text_width < 228
		var label := line(row,L.t("Skalowanie"),Style.PAPER,12 if compact else 13)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(attribute_icon(key,18 if compact else 21))
		line(row,L.t(Economy.NAMES[key]),ink,13 if compact else 14)
		if text_width >= 242 and wearer.has(key):
			var value := line(row,str(wearer[key]),ink,14)
			var chip := Style.surface(Color("#100f14"),ink.darkened(0.65),5)
			chip.set_content_margin(SIDE_TOP,0)
			chip.set_content_margin(SIDE_BOTTOM,0)
			value.add_theme_stylebox_override("normal",chip)

	func divider():
		var rule := Control.new()
		rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rule.custom_minimum_size.y = 6
		body.add_child(rule)
		rule.draw.connect(func():
			var center := rule.size*0.5
			rule.draw_line(Vector2(0,center.y),Vector2(rule.size.x,center.y),Style.BORDER)
			rule.draw_colored_polygon(PackedVector2Array([center+Vector2.UP*2.7,center+Vector2.RIGHT*4,
				center+Vector2.DOWN*2.7,center+Vector2.LEFT*4]),Style.GOLD.darkened(0.2)))

	func comparison(row: Dictionary, pixels: int):
		if not table:
			table = GridContainer.new()
			table.mouse_filter = Control.MOUSE_FILTER_IGNORE
			table.columns = 4
			table.add_theme_constant_override("v_separation",0)
			table.add_theme_constant_override("h_separation",3 if text_width < 228 else 5)
			body.add_child(table)
		var key := line(table,row.label,Style.PAPER,pixels,text_width)
		key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var old := line(table,row.before,Style.MUTED,pixels)
		old.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var arrow := Control.new()
		arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		arrow.custom_minimum_size.x = 11
		table.add_child(arrow)
		arrow.draw.connect(func():
			var y := arrow.size.y*0.5
			var incline := -3 if row.kind == "gain" else 3 if row.kind == "loss" else 0
			var end := Vector2(10,y+incline)
			var angle := Vector2(9,2*incline).angle()
			var ink: Color = COLORS[row.kind]
			arrow.draw_line(Vector2(1,y-incline),end,ink,1.1,true)
			arrow.draw_polyline(PackedVector2Array([end+Vector2(-4,-3).rotated(angle),end,
				end+Vector2(-4,3).rotated(angle)]),ink,1.3,true))
		var next := line(table,row.after,COLORS[row.kind],pixels)
		next.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		next.draw.connect(func():
			var fill := Color(COLORS[row.kind],0.085)
			var clear := Color(fill,0)
			var bounds := Rect2(-3,0,next.size.x+6,next.size.y)
			next.draw_polygon(PackedVector2Array([bounds.position,Vector2(bounds.end.x,0),
				bounds.end,Vector2(bounds.position.x,bounds.end.y)]),PackedColorArray([clear,fill,fill,clear])))

	func line(parent: Control, words: String, ink: Color, pixels: int, width := 0) -> Label:
		var label := Label.new()
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# The popup asks for the minimum height before the first layout pass.
		if width > 0:
			label.size.x = width
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.text = words
		label.add_theme_constant_override("line_spacing",0)
		label.add_theme_color_override("font_color",ink)
		label.add_theme_font_size_override("font_size",pixels)
		parent.add_child(label)
		return label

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
	var loadout := [L.english(),L.Bindings.active.potion,wearer.get("strength"),wearer.get("dexterity",2),wearer.get("spell_power"),wearer.get("oath")]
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
			# A legendary's light beam can precede its name in the scene tree.
			var label := sprite.get_node_or_null("ItemName") as Label3D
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
