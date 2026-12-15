extends Button

const Gear := preload("res://gear.gd")
const Bag := preload("res://backpack.gd")
const Economy := preload("res://economy.gd")
const Inspector := preload("res://item_inspector.gd")
signal moved(source: String, target: String, item: String, displaced: String)
signal consumed
signal bag_full
var wearer := {}
var key := ""
var item := ""
var count := -1
var occupied_by_weapon := false

func setup(location: String):
	key = location
	theme_type_variation = &"EquipmentSlot"
	custom_minimum_size = Vector2(49,45)
	expand_icon = true
	icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_theme_constant_override("icon_max_width",28)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	show_item("",0)

func show_item(value: String, quantity: int):
	var blocked := key == "offhand" and not Gear.WeaponData.can_use_shield(wearer.get("melee_weapon",""))
	if value == item and quantity == count and occupied_by_weapon == blocked: return
	occupied_by_weapon = blocked
	item = value
	count = quantity
	if item.is_empty():
		icon = Gear.texture("") if key == "melee_weapon" else null
	else:
		icon = Gear.texture(item)
	text = "2R" if occupied_by_weapon else ""
	queue_redraw()
	tooltip_text = Bag.NAMES.get(key,"Wolne pole") if item.is_empty() else Economy.item_tip(item)
	if key == "melee_weapon" and item.is_empty(): tooltip_text = Economy.item_tip("")
	if occupied_by_weapon: tooltip_text = "Obie ręce zajmuje broń. Założenie tarczy przeniesie ją do plecaka."

func _draw():
	if item.is_empty() and key != "melee_weapon": return
	var tier := Gear.tier(item)
	var edge: Color = Gear.COLORS[tier]
	if tier == Gear.Rarity.COMMON: edge.a = 0.42
	draw_rect(Rect2(Vector2.ZERO,size).grow(-3.5),edge,false,1.0)
	if item == "potion":
		var font := get_theme_font("font")
		var pos := Vector2(0,size.y - 6)
		draw_string_outline(font,pos,str(count),HORIZONTAL_ALIGNMENT_RIGHT,size.x-6,13,4,Color.BLACK)
		draw_string(font,pos,str(count),HORIZONTAL_ALIGNMENT_RIGHT,size.x-6,13,Color.WHITE)

func equip_warning() -> String:
	if wearer.is_empty() or not Bag.is_bag(key): return ""
	var target := Gear.slot(item)
	if not target.is_empty() and not Bag.transfer(wearer,key,target,item,Bag.item_at(wearer,target),true):
		return "Zwolnij pole w plecaku na zdejmowany przedmiot."
	return ""

func _get_tooltip(_position: Vector2) -> String:
	if item.is_empty() and key != "melee_weapon": return tooltip_text
	if wearer.is_empty(): return tooltip_text
	var tip := Economy.compare_tip(wearer,item)
	var warning := equip_warning()
	return tip if warning.is_empty() else tip + "\n" + warning

func _make_custom_tooltip(_description: String) -> Object:
	if item.is_empty() and key != "melee_weapon": return null
	return Inspector.Details.new(item,wearer,equip_warning())

func _gui_input(event):
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT or not event.double_click or not event.pressed: return
	if item.is_empty() or wearer.is_empty(): return
	if item == "potion":
		consumed.emit()
	else:
		var target := Gear.slot(item) if Bag.is_bag(key) else Bag.first_free(wearer.bag)
		if target.is_empty() and Bag.is_bag(key): return
		var displaced := Bag.item_at(wearer,target)
		if target.is_empty() or not Bag.transfer(wearer,key,target,item,displaced,true):
			bag_full.emit()
		else: moved.emit(key,target,item,displaced)
	accept_event()

func _get_drag_data(_position: Vector2):
	if item.is_empty(): return null
	var ghost := TextureRect.new()
	ghost.texture = icon
	ghost.custom_minimum_size = Vector2(36,36)
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	set_drag_preview(ghost)
	return {"source":key,"item":item}

func _can_drop_data(_position: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.has_all(["source","item"]) and not wearer.is_empty() and Bag.transfer(wearer,data.source,key,data.item,item,true)

func _drop_data(_position: Vector2, data: Variant):
	moved.emit(data.source,key,data.item,item)
