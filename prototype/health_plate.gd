extends VBoxContainer

const Style := preload("res://crypt_theme.gd")

var actor_name := "":
	set(value):
		actor_name = value
		if not caption.text.is_empty(): refresh_caption()
var target: Node3D
var top_cards: Array[Control] = []
var caption := Label.new()
var statuses := HBoxContainer.new()
var bleeding := Label.new()
var poisoned := Label.new()
var cursed := Label.new()
var pinned := Label.new()
var chilled := Label.new()
var frozen := Label.new()
var interrupted := Label.new()
var gauge := ProgressBar.new()

func setup(actor: Node3D, tint: Color):
	target = actor
	target.visibility_changed.connect(update_visibility)
	target.tree_exiting.connect(queue_free,Object.CONNECT_ONE_SHOT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 0)
	custom_minimum_size.x = 80
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size",13)
	caption.add_theme_color_override("font_color",Color("#fff2db"))
	caption.add_theme_constant_override("outline_size",2)
	var backdrop := Style.surface(Color("#130f13df"),Color("#826549bc"),6)
	backdrop.set_content_margin(SIDE_BOTTOM,1)
	backdrop.set_content_margin(SIDE_TOP,1)
	backdrop.border_width_bottom = 0
	caption.add_theme_stylebox_override("normal",backdrop)
	add_child(caption)
	# Keep the gauge at the same height when a timed effect starts or ends.
	caption.add_child(statuses)
	statuses.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	statuses.grow_horizontal = Control.GROW_DIRECTION_BOTH
	statuses.grow_vertical = Control.GROW_DIRECTION_BEGIN
	statuses.mouse_filter = Control.MOUSE_FILTER_IGNORE
	statuses.add_theme_constant_override("separation",2)
	statuses.minimum_size_changed.connect(statuses.reset_size)
	add_status(interrupted,"Przerwano!",Color("#ffcd68"))
	add_status(frozen,"Zamrożenie",Color("#bcf7ff"))
	add_status(chilled,"Spowolnienie",Color("#82baff"))
	add_status(bleeding,"Krwawienie",Color("#ff847a"))
	add_status(poisoned,"Trucizna",Color("#bcec76"))
	add_status(cursed,"Klątwa",Color("#dca0ff"))
	add_status(pinned,"Przygwożdżenie",Color("#80ebcc"))
	gauge.max_value = 5
	gauge.show_percentage = false
	gauge.custom_minimum_size.y = 7
	gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var trough := Style.surface(Color("#27191d"),Color("#100c0d"),0)
	var fill := Style.surface(tint.darkened(0.08),Color("#1a1212"),0)
	fill.border_width_right = 0
	gauge.add_theme_stylebox_override("background",trough)
	gauge.add_theme_stylebox_override("fill",fill)
	gauge.draw.connect(func():
		if gauge.ratio > 0.0:
			gauge.draw_line(Vector2(1,1.5),Vector2(gauge.size.x*gauge.ratio,1.5),tint.lightened(0.48),1.0))
	add_child(gauge)

func add_status(label: Label, words: String, tint: Color):
	statuses.add_child(label)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text = words
	label.add_theme_font_size_override("font_size",12)
	label.add_theme_stylebox_override("normal",Style.surface(Color("#171319f2"),tint.darkened(0.55),4))
	label.add_theme_constant_override("outline_size",2)
	label.add_theme_color_override("font_color",tint)
	label.hide()

func update_statuses(state: Dictionary):
	bleeding.visible = state.get("bleeding",false)
	poisoned.visible = state.get("poisoned",false)
	cursed.visible = state.get("cursed",false)
	pinned.visible = state.get("pinned",false)
	frozen.visible = state.get("frozen",false)
	chilled.visible = not frozen.visible and state.get("chilled",false)
	interrupted.visible = state.get("interrupted",false)

func update_health(hp: int, maximum := 5, state := {}):
	update_statuses(state if hp > 0 else {})
	if caption.text.is_empty() or gauge.value != hp or gauge.max_value != maximum:
		gauge.max_value = maximum
		gauge.value = hp
		refresh_caption()

func refresh_caption():
	caption.text = ("%s   " % actor_name if not actor_name.is_empty() else "") + "%d / %d HP" % [int(gauge.value),int(gauge.max_value)]

func update_visibility():
	set_process(target.is_visible_in_tree())
	if not is_processing():
		update_statuses({})
		hide()

func _process(_delta):
	if not is_instance_valid(target):
		queue_free()
		return
	var camera := get_viewport().get_camera_3d()
	var head := target.global_position + Vector3.UP * float(target.get_meta("plate_offset", 1.18))
	visible = target.is_visible_in_tree() and camera != null and camera.global_position.distance_squared_to(head) <= 16.0 * 16.0 and camera.is_position_in_frustum(head)
	if visible:
		var at := camera.unproject_position(head) - Vector2(size.x * 0.5, size.y)
		# A nearby foe can project into the quest or map panel. Keep its
		# active debuffs readable together with the health bar.
		var top := statuses.size.y + 2.0
		var width := maxf(size.x,statuses.size.x)
		var left := at.x - (width-size.x)*0.5
		for card in top_cards:
			if card.visible and left < card.position.x+card.size.x and left+width > card.position.x:
				top = maxf(top,card.position.y+card.size.y+statuses.size.y+4)
		at.y = maxf(top,at.y)
		position = at.round()
