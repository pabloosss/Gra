extends Node2D

# The tip is at local (0,0). Draw at the same viewport coordinates delivered
# to the GUI, including when Windows or an editor scales the native window.
var enabled := true
var inside := true
var focused := true

func _ready():
	z_index = 4000
	get_parent().visibility_changed.connect(sync_menu)
	get_window().mouse_entered.connect(set_inside.bind(true))
	get_window().mouse_exited.connect(set_inside.bind(false))
	get_viewport().size_changed.connect(refresh_position)
	hide()
	sync_menu()

func _exit_tree():
	release_pointer()

func _notification(what: int):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		focused = what == NOTIFICATION_APPLICATION_FOCUS_IN
		if is_node_ready(): sync_menu()

func set_inside(value: bool):
	inside = value
	sync_menu()

func refresh_position():
	global_position = get_viewport().get_mouse_position()

func sync_menu():
	var open: bool = get_parent().is_visible_in_tree()
	if open and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var active := open and enabled and focused and inside
	set_process(active)
	set_process_input(active)
	if active:
		refresh_position()
		update_pointer()
	else:
		release_pointer()

func release_pointer():
	hide()
	if Input.mouse_mode == Input.MOUSE_MODE_HIDDEN:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _input(event: InputEvent):
	if event is InputEventMouse:
		global_position = event.position

func _process(_delta: float):
	update_pointer()

func update_pointer():
	# Popup windows have their own coordinate space. Keep the system pointer
	# for them, for text editing and for drag-and-drop feedback.
	var view := get_viewport()
	if view.gui_is_dragging() or view.gui_get_hovered_control() is LineEdit:
		release_pointer()
		return
	for popup in view.get_embedded_subwindows():
		if popup is PopupPanel and popup.theme_type_variation == &"TooltipPanel": continue
		if popup.visible and (popup is Popup or popup is AcceptDialog):
			release_pointer()
			return
	if not visible:
		refresh_position()
		show()
	if Input.mouse_mode != Input.MOUSE_MODE_HIDDEN:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN

func _draw():
	var arrow := PackedVector2Array([Vector2.ZERO,Vector2(12,10),Vector2(7,11),
		Vector2(10,17),Vector2(7,18.5),Vector2(4,12.5),Vector2(0,16),Vector2.ZERO])
	draw_polyline(arrow,Color("#120e09"),2.0,true)
	draw_colored_polygon(arrow,Color("#f6cb80"))
	draw_colored_polygon(PackedVector2Array([Vector2.ZERO,Vector2(4,10),Vector2(0,16)]),Color("#fff6e3"))
