extends Button

const Gear := preload("res://gear.gd")
const Bag := preload("res://backpack.gd")
const Economy := preload("res://economy.gd")
signal moved(source: String, target: String, item: String, displaced: String)
signal consumed
var wearer := {}
var key := ""
var item := ""
var count := -1

func setup(location: String):
	key = location
	custom_minimum_size = Vector2(49,45)
	expand_icon = true
	icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_theme_constant_override("icon_max_width",28)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	show_item("",0)

func show_item(value: String, quantity: int):
	if value == item and quantity == count: return
	item = value
	count = quantity
	icon = null if item.is_empty() else Gear.texture(item)
	text = str(count) if item == "potion" else ""
	self_modulate = Color.WHITE if item.is_empty() else Gear.COLORS[Gear.tier(item)]
	if not item.is_empty() and Gear.tier(item) > 0:
		text = ["","Ⅰ","Ⅱ","✦"][Gear.tier(item)]
	tooltip_text = Bag.NAMES.get(key,"Wolne pole") if item.is_empty() else Economy.item_tip(item)

func _get_tooltip(_position: Vector2) -> String:
	if item.is_empty() or wearer.is_empty() or not Bag.is_bag(key): return tooltip_text
	var target := Gear.slot(item)
	if target.is_empty(): return tooltip_text
	var after := wearer.duplicate()
	after[target] = item
	var equipped: String = wearer[target]
	var current := "wolny slot" if equipped.is_empty() else Gear.title(equipped)
	return "%s\n\nNa postaci: %s\nPo założeniu: miecz %d → %d, ogień %d → %d" % [
		tooltip_text,current,Economy.sword_damage(wearer),Economy.sword_damage(after),
		Economy.spell_damage(wearer),Economy.spell_damage(after)]

func _gui_input(event):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.double_click and item == "potion":
		consumed.emit()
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
	return data is Dictionary and data.has("source") and data.has("item") and data.source != key and Bag.accepts(key,data.item) and Bag.accepts(data.source,item)

func _drop_data(_position: Vector2, data: Variant):
	moved.emit(data.source,key,data.item,item)
