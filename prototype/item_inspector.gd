extends PanelContainer

const Economy := preload("res://economy.gd")
const Gear := preload("res://gear.gd")
const Style := preload("res://crypt_theme.gd")

# The same card is used by Godot tooltips and by the crosshair in the world.
class Details extends VBoxContainer:
	const WIDTH := 308

	func _init(item: String, description: String):
		custom_minimum_size.x = WIDTH
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_theme_constant_override("separation",5)
		var lines := description.split("\n",true,1)
		add_text(lines[0],Gear.COLORS[Gear.tier(item)],17)
		if lines.size() < 2: return
		var sections := lines[1].split("\n\n",true,1)
		add_text(sections[0],Style.PAPER,14)
		if sections.size() == 2:
			var rule := ColorRect.new()
			rule.custom_minimum_size.y = 1
			rule.color = Style.BORDER
			rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(rule)
			add_text(sections[1],Style.GOLD,14)

	func add_text(words: String, tint: Color, pixels: int):
		var line := Label.new()
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.size.x = WIDTH
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.text = words
		line.add_theme_color_override("font_color",tint)
		line.add_theme_font_size_override("font_size",pixels)
		add_child(line)

class Offer extends Button:
	var item: String
	func _init(id: String):
		item = id
	func _make_custom_tooltip(text: String) -> Object:
		return Details.new(item,text)

class Product extends HBoxContainer:
	var item: String
	func _init(id: String):
		item = id
	func _make_custom_tooltip(text: String) -> Object:
		return Details.new(item,text)

var wearer := {}
var last_item := ""
var last_loadout := []

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 2
	add_theme_stylebox_override("panel",Style.surface(Color("#19151af7"),Style.GOLD,12))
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
		add_child(Details.new(item,Economy.compare_tip(wearer,item)))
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
