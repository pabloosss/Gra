extends Button

const Bag := preload("res://backpack.gd")
const Economy := preload("res://economy.gd")
signal moved(source: String, target: String, item: String, displaced: String)
signal consumed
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
	icon = null if item.is_empty() else load("res://art/shop/%s.png" % item)
	text = str(count) if item == "potion" else ""
	tooltip_text = Economy.LABELS.get(item, Bag.NAMES.get(key,"Wolne pole"))
	if item == "potion": tooltip_text += " · Kliknij dwukrotnie, aby wypić"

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
