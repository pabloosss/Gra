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
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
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
	text = str(count) if item == "potion" else ""
	if occupied_by_weapon: text = "2R"
	var tier := 0 if item.is_empty() else Gear.tier(item)
	for state in ["font_color","font_hover_color","font_pressed_color"]:
		add_theme_color_override(state,Gear.COLORS[tier])
	if tier > 0:
		text = ["","Ⅰ","Ⅱ","✦","◆"][tier]
	tooltip_text = Bag.NAMES.get(key,"Wolne pole") if item.is_empty() else Economy.item_tip(item)
	if key == "melee_weapon" and item.is_empty(): tooltip_text = Economy.item_tip("")
	if occupied_by_weapon: tooltip_text = "Obie ręce zajmuje broń. Założenie tarczy przeniesie ją do plecaka."

func _get_tooltip(_position: Vector2) -> String:
	if item.is_empty() and key != "melee_weapon": return tooltip_text
	if wearer.is_empty(): return tooltip_text
	var tip := Economy.compare_tip(wearer,item)
	if not Bag.is_bag(key): return tip
	var target := Gear.slot(item)
	if not target.is_empty() and not Bag.transfer(wearer,key,target,item,Bag.item_at(wearer,target),true):
		tip += "\nZwolnij pole w plecaku na zdejmowany przedmiot."
	return tip

func _make_custom_tooltip(description: String) -> Object:
	if item.is_empty() and key != "melee_weapon": return null
	return Inspector.Details.new(item,description)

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
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_drag_preview(ghost)
	return {"source":key,"item":item}

func _can_drop_data(_position: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.has_all(["source","item"]) and not wearer.is_empty() and Bag.transfer(wearer,data.source,key,data.item,item,true)

func _drop_data(_position: Vector2, data: Variant):
	moved.emit(data.source,key,data.item,item)
