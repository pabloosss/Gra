extends CharacterBody3D

func _ready():
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().change_scene_to_file("res://crypt.tscn")
		return
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * 0.003)
		$Camera.rotate_x(-event.relative.y * 0.003)
		$Camera.rotation.x = clampf($Camera.rotation.x,-1.4,1.4)

func _physics_process(delta):
	var axes := Vector3(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),0,int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W)))
	var motion := basis * axes.normalized() * (7.0 if Input.is_key_pressed(KEY_SHIFT) else 4.0)
	velocity.x = motion.x
	velocity.z = motion.z
	velocity.y -= 16 * delta
	move_and_slide()
