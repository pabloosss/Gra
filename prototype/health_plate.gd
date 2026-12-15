extends VBoxContainer

var actor_name := "":
	set(value):
		actor_name = value
		if not caption.text.is_empty(): refresh_caption()
var target: Node3D
var caption := Label.new()
var bleeding := Label.new()
var gauge := ProgressBar.new()

func setup(actor: Node3D, tint: Color):
	target = actor
	target.visibility_changed.connect(update_visibility)
	target.tree_exiting.connect(queue_free,Object.CONNECT_ONE_SHOT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 0)
	custom_minimum_size.x = 80
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", 14)
	caption.add_theme_constant_override("outline_size", 4)
	add_child(caption)
	# Keep the gauge at the same height when a timed effect starts or ends.
	caption.add_child(bleeding)
	bleeding.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bleeding.offset_top = -18
	bleeding.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bleeding.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bleeding.text = "Krwawienie"
	bleeding.add_theme_font_size_override("font_size",12)
	bleeding.add_theme_constant_override("outline_size",4)
	bleeding.add_theme_color_override("font_color",Color("#ff847a"))
	bleeding.hide()
	gauge.max_value = 5
	gauge.show_percentage = false
	gauge.custom_minimum_size.y = 6
	gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part in ["background", "fill"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#251d21") if part == "background" else tint
		style.set_corner_radius_all(2)
		gauge.add_theme_stylebox_override(part, style)
	add_child(gauge)

func update_health(hp: int, maximum := 5, is_bleeding := false):
	bleeding.visible = hp > 0 and is_bleeding
	if caption.text.is_empty() or gauge.value != hp or gauge.max_value != maximum:
		gauge.max_value = maximum
		gauge.value = hp
		refresh_caption()

func refresh_caption():
	caption.text = ("%s   " % actor_name if not actor_name.is_empty() else "") + "%d / %d HP" % [int(gauge.value),int(gauge.max_value)]

func update_visibility():
	set_process(target.is_visible_in_tree())
	if not is_processing():
		bleeding.hide()
		hide()

func _process(_delta):
	if not is_instance_valid(target):
		queue_free()
		return
	var camera := get_viewport().get_camera_3d()
	var head := target.global_position + Vector3.UP * float(target.get_meta("plate_offset", 1.18))
	visible = target.is_visible_in_tree() and camera != null and camera.global_position.distance_squared_to(head) <= 16.0 * 16.0 and camera.is_position_in_frustum(head)
	if visible:
		position = camera.unproject_position(head) - Vector2(size.x * 0.5, size.y)
