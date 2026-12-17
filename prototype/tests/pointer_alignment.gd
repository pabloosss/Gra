extends SceneTree

const Menu := preload("res://crypt_menu.gd")
var presses := 0
var menu := Menu.new()
var failures := PackedStringArray()

func _initialize(): run.call_deferred()

func count_press():
	presses += 1

func hover(pixel: Vector2) -> Control:
	var motion := InputEventMouseMotion.new()
	motion.position = pixel
	root.push_input(motion,false)
	return root.gui_get_hovered_control()

func click(pixel: Vector2):
	var event := InputEventMouseButton.new()
	event.position = pixel
	event.button_index = MOUSE_BUTTON_LEFT
	for down in [true,false]:
		event.pressed = down
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		root.push_input(event,false)

func check_button(button: Button):
	# Derive pixels from the layout filling the window, independently of the
	# transform Godot uses for input. A local event would bypass that transform.
	var pixels := Vector2(root.size) / root.get_visible_rect().size
	var rect := button.get_global_rect()
	var center := (rect.get_center() * pixels).round()
	var top := roundf(rect.position.y * pixels.y)
	var bottom := roundf(rect.end.y * pixels.y)
	var context := "%s, %s, %.0f%%" % [button.text,root.size,root.content_scale_factor*100]
	for y in [top - 2,bottom + 2]:
		if hover(Vector2(center.x,y)) == button:
			failures.append("%s · kursor poza przyciskiem, y=%d" % [context,y])
	for y in [top + 2,center.y,bottom - 2]:
		var point := Vector2(center.x,y)
		if hover(point) != button:
			failures.append("%s · brak podświetlenia, y=%d" % [context,y])
			continue
		var tip := root.get_screen_transform() * menu.pointer.global_position
		if not menu.pointer.is_visible_in_tree() or tip.distance_to(point) > 1.0:
			failures.append("%s · grot %s poza kliknięciem %s" % [context,tip,point])
		var before := presses
		click(point)
		if presses != before + 1:
			failures.append("%s · błędna liczba kliknięć, y=%d" % [context,y])

func run():
	root.disable_3d = true
	root.add_child(menu)
	menu.setup(LineEdit.new(),LineEdit.new(),Label.new(),count_press)
	menu.resume_requested.connect(count_press)
	menu.prefs.set_value("game","game_cursor",true)
	menu.preferences_changed.emit()
	for session in [false,true]:
		menu.in_session = session
		menu.home()
		var button := menu.page.get_child(0) as Button if session else menu.entry_button
		if not button:
			failures.append("Brak przycisku w menu pauzy lub logowania.")
			continue
		for dimensions in [Vector2i(1920,1080),Vector2i(1280,800),Vector2i(1024,768)]:
			root.size = dimensions
			for scale in [0.8,1.0,1.2]:
				root.content_scale_factor = scale
				for i in 4: await process_frame
				check_button(button)
	menu.hide()
	if menu.pointer.is_processing(): failures.append("Ukryty kursor nadal przetwarza klatki gry.")
	menu.prefs.set_value("game","game_cursor",false)
	menu.preferences_changed.emit()
	menu.show()
	if menu.pointer.visible or menu.pointer.is_processing():
		failures.append("Po przełączeniu na kursor systemowy pozostał kursor gry.")
	menu.free()
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Kliknięcia w logowaniu i menu pauzy: ",presses)
	quit(0 if failures.is_empty() else 1)
