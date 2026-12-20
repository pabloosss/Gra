extends Button

const L := preload("res://language.gd")
const Gear := preload("res://gear.gd")
const Bag := preload("res://backpack.gd")
const Economy := preload("res://economy.gd")
const Inspector := preload("res://item_inspector.gd")
const GOLD := Color("#f3cc83")
const RUNES := {"edge":Color("#ff7460"),"cinder":Color("#7bdcff"),"herb":Color("#91e680")}

signal moved(source: String, target: String, item: String, displaced: String)
signal consumed(item: String)
signal bag_full
var wearer := {}
var key := ""
var item := ""
var count := -1
var occupied_by_weapon := false
var embedded := false
var pinned := false:
	set(value):
		if pinned == value: return
		pinned = value
		queue_redraw()
var selected := false:
	set(value):
		if selected == value: return
		selected = value
		queue_redraw()
var art: Texture2D
var attribute := ""
var drop_target := false

func setup(location: String):
	key = location
	custom_minimum_size = Vector2(34,34)
	var blank := StyleBoxEmpty.new()
	for state in ["normal","hover","focus","pressed","hover_pressed","disabled"]:
		add_theme_stylebox_override(state,blank)
	show_item("",0)

func show_item(value: String, quantity: int):
	var blocked := key == "offhand" and not Gear.WeaponData.can_use_shield(wearer.get("melee_weapon",""))
	if value == item and quantity == count and occupied_by_weapon == blocked: return
	occupied_by_weapon = blocked
	item = value
	count = quantity
	# The fallback sword is usable in combat but isn't an equipped item.
	art = Gear.ui_texture(item) if not item.is_empty() else null
	attribute = Gear.WeaponData.scaling(item) if art else ""
	# Preserve hard edges on the hand-drawn 16 px sprites, smooth larger model renders.
	texture_filter = TEXTURE_FILTER_NEAREST if art and art.get_width() <= 32 else TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if not item.is_empty() else CURSOR_ARROW
	tooltip_text = L.t(Bag.NAMES.get(key,"Wolne pole")) if item.is_empty() else Economy.item_tip(item)
	if key == "melee_weapon" and item.is_empty(): tooltip_text = Economy.item_tip("")
	if occupied_by_weapon: tooltip_text = L.t("Obie ręce zajmuje broń. Założenie tarczy przeniesie ją do plecaka.")
	if is_inside_tree() and get_viewport().gui_is_dragging():
		drop_target = _can_drop_data(Vector2.ZERO,get_viewport().gui_get_drag_data())
	queue_redraw()

func _notification(what: int):
	if what == NOTIFICATION_DRAG_BEGIN or what == NOTIFICATION_DRAG_END:
		drop_target = what == NOTIFICATION_DRAG_BEGIN and _can_drop_data(Vector2.ZERO,get_viewport().gui_get_drag_data())
		queue_redraw()

func _draw():
	var rect := Rect2(Vector2.ZERO,size)
	var side := minf(size.x,size.y)
	var center := rect.get_center()
	var marked := is_hovered() or selected or has_focus()
	var valid := drop_target and (is_hovered() or not Bag.is_bag(key))
	var accent := Color("#77edbb") if valid else GOLD if marked else Color.TRANSPARENT
	Inspector.Socket.paint(self,art,Gear.tier(item),accent)
	if not art:
		if not item.is_empty(): stamp("?",center,16)
		elif not Bag.is_bag(key): draw_emblem(center,side)
	if occupied_by_weapon:
		stamp(L.t("2R"),center,13)
	if item in Bag.STACKS:
		var font := get_theme_font("font")
		var pos := Vector2(0,size.y-5)
		draw_string_outline(font,pos,str(count),HORIZONTAL_ALIGNMENT_RIGHT,size.x-5,13,4,Color.BLACK)
		draw_string(font,pos,str(count),HORIZONTAL_ALIGNMENT_RIGHT,size.x-5,13,Color.WHITE)
	if Gear.rune_count(item) > 0:
		var point := Vector2(8,size.y-8)
		for mark in item.split("~").slice(1):
			var gem := PackedVector2Array([point+Vector2.UP*4,point+Vector2.RIGHT*3.2,
				point+Vector2.DOWN*4,point+Vector2.LEFT*3.2,point+Vector2.UP*4])
			draw_colored_polygon(gem.slice(0,4),RUNES.get(mark,GOLD))
			draw_polyline(gem,Color("#0c0a0a"),1.2,true)
			point.x += 8
	if not attribute.is_empty(): Inspector.Socket.paint_attribute(self,attribute)
	if pinned: Inspector.Socket.paint_pin(self)

func stamp(label: String, center: Vector2, pixels: int):
	var font := get_theme_font("font")
	var pos := Vector2(0,center.y+pixels*0.35)
	draw_string_outline(font,pos,label,HORIZONTAL_ALIGNMENT_CENTER,size.x,pixels,4,Color.BLACK)
	draw_string(font,pos,label,HORIZONTAL_ALIGNMENT_CENTER,size.x,pixels,GOLD)

# Empty equipment sockets use engraved silhouettes on a 32-unit square.
func draw_emblem(center: Vector2, side: float):
	var ink := Color("#836e59")
	var cut := Color("#292125")
	var scale_factor := side*0.69/32.0
	draw_set_transform(center-Vector2.ONE*16*scale_factor,0,Vector2.ONE*scale_factor)
	match key:
		"melee_weapon":
			draw_colored_polygon(PackedVector2Array([Vector2(9,18),Vector2(23,4),Vector2(30,2),
				Vector2(28,9),Vector2(14,23)]),ink)
			draw_line(Vector2(13,19),Vector2(26,6),cut,1.3,true)
			draw_line(Vector2(5,15),Vector2(17,27),ink,3,true)
			draw_line(Vector2(3,29),Vector2(11,21),ink,3.5,true)
			draw_circle(Vector2(4,28),2.6,ink)
		"head":
			draw_colored_polygon(PackedVector2Array([Vector2(4,14),Vector2(7,7),Vector2(12,4),Vector2(20,4),
				Vector2(25,7),Vector2(28,14),Vector2(26,24),Vector2(20,28),Vector2(20,18),Vector2(24,16),
				Vector2(18,16),Vector2(17,24),Vector2(15,24),Vector2(14,16),Vector2(8,16),Vector2(12,18),
				Vector2(12,28),Vector2(6,24)]),ink)
			draw_line(Vector2(16,4),Vector2(16,13),cut,1.5,true)
			draw_line(Vector2(4,13),Vector2(28,13),cut,1.5,true)
		"armor":
			draw_colored_polygon(PackedVector2Array([Vector2(2,12),Vector2(5,6),Vector2(12,3),Vector2(13,7),
				Vector2(16,9),Vector2(19,7),Vector2(20,3),Vector2(27,6),Vector2(30,12),Vector2(24,15),
				Vector2(23,22),Vector2(25,27),Vector2(16,30),Vector2(7,27),Vector2(9,22),Vector2(8,15)]),ink)
			for y in [14,20]:
				draw_polyline(PackedVector2Array([Vector2(7,y),Vector2(16,y+4),Vector2(25,y)]),cut,1.6,true)
			draw_line(Vector2(16,10),Vector2(16,17),cut,1.5,true)
		"gloves":
			draw_colored_polygon(PackedVector2Array([Vector2(8,29),Vector2(10,22),Vector2(4,13),Vector2(7,12),
				Vector2(11,15),Vector2(11,5),Vector2(14,5),Vector2(14,12),Vector2(15,2),Vector2(18,2),
				Vector2(18,12),Vector2(20,4),Vector2(23,5),Vector2(22,13),Vector2(25,8),Vector2(28,9),
				Vector2(25,17),Vector2(22,22),Vector2(23,29)]),ink)
			draw_line(Vector2(9,22),Vector2(23,22),cut,1.6,true)
			draw_circle(Vector2(17,17),2.5,cut)
		"offhand":
			var outline := PackedVector2Array([Vector2(16,3),Vector2(28,7),Vector2(26,20),Vector2(22,25),
				Vector2(16,30),Vector2(10,25),Vector2(6,20),Vector2(4,7),Vector2(16,3)])
			draw_polyline(outline,ink,2,true)
			draw_colored_polygon(PackedVector2Array([Vector2(16,6),Vector2(24,9),Vector2(22,19),Vector2(16,25)]),ink)
		"legs":
			draw_colored_polygon(PackedVector2Array([Vector2(7,4),Vector2(25,4),Vector2(27,28),Vector2(19,28),
				Vector2(16,14),Vector2(13,28),Vector2(5,28)]),ink)
			draw_line(Vector2(6,9),Vector2(26,9),cut,1.5,true)
			draw_rect(Rect2(13,5,6,6),cut,false,1.5)
		"charm":
			draw_polyline(PackedVector2Array([Vector2(4,4),Vector2(8,12),Vector2(16,17),
				Vector2(24,12),Vector2(28,4)]),ink,2,true)
			draw_colored_polygon(PackedVector2Array([Vector2(16,15),Vector2(22,21),Vector2(16,30),Vector2(10,21)]),ink)
			draw_circle(Vector2(16,21),2.3,cut,true,-1,true)
		"ring":
			draw_circle(Vector2(16,19),9,ink,false,3,true)
			draw_colored_polygon(PackedVector2Array([Vector2(11,3),Vector2(21,3),Vector2(24,7),
				Vector2(16,14),Vector2(8,7)]),ink)
			draw_line(Vector2(9,7),Vector2(23,7),cut,1.4,true)
	draw_set_transform(Vector2.ZERO)

func equip_warning() -> String:
	if wearer.is_empty() or not Bag.is_bag(key): return ""
	var target := Gear.slot(item)
	if not target.is_empty() and not Bag.transfer(wearer,key,target,item,Bag.item_at(wearer,target),true):
		return L.t("Zwolnij pole w plecaku na zdejmowany przedmiot.")
	return ""

func _get_tooltip(_position: Vector2) -> String:
	if embedded and is_inside_tree() and get_viewport().gui_get_hovered_control() == self: return ""
	if item.is_empty() and key != "melee_weapon": return tooltip_text
	if wearer.is_empty(): return tooltip_text
	var tip := Economy.compare_tip(wearer,item)
	var warning := equip_warning()
	return tip if warning.is_empty() else tip + "\n" + warning

func _make_custom_tooltip(_description: String) -> Object:
	if embedded or (item.is_empty() and key != "melee_weapon"): return null
	return Inspector.Details.new(item,wearer,equip_warning())

func _gui_input(event):
	if event is InputEventMouseButton and event.pressed:
		if event.button_index != MOUSE_BUTTON_RIGHT and not (event.button_index == MOUSE_BUTTON_LEFT and event.double_click): return
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER,KEY_KP_ENTER]:
		pass
	else:
		return
	activate()
	accept_event()

func usable() -> bool:
	return not disabled and not item.is_empty() and wearer.get("hp",0) > 0 and Bag.item_at(wearer,key) == item

func activate():
	if not usable(): return
	if item in Bag.STACKS:
		if Bag.quantity(wearer,item) > 0 and (item != "potion" or wearer.hp < wearer.get("max_hp",0)):
			consumed.emit(item)
		return
	var target := Gear.slot(item) if Bag.is_bag(key) else Bag.first_free(wearer.bag)
	if target.is_empty() and Bag.is_bag(key): return
	var displaced := Bag.item_at(wearer,target)
	if target.is_empty() or not Bag.transfer(wearer,key,target,item,displaced,true):
		bag_full.emit()
	else: moved.emit(key,target,item,displaced)

func _get_drag_data(_position: Vector2):
	if not usable(): return null
	var ghost := TextureRect.new()
	ghost.texture = art
	ghost.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ghost.custom_minimum_size = Vector2(36,36)
	ghost.texture_filter = texture_filter
	set_drag_preview(ghost)
	return {"source":key,"item":item}

func _can_drop_data(_position: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.get("source") is String and data.get("item") is String \
		and not disabled and wearer.get("hp",0) > 0 and Bag.transfer(wearer,data.source,key,data.item,item,true)

func _drop_data(point: Vector2, data: Variant):
	if _can_drop_data(point,data): moved.emit(data.source,key,data.item,item)
