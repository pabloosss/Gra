extends PanelContainer

var bars := {}
var numbers := {}

func _ready():
	position = Vector2(16, 12)
	var skin := preload("res://crypt_theme.gd").surface(Color("#171a1ed9"),Color("#635745bb"),10)
	add_theme_stylebox_override("panel",skin)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation",1)
	add_child(rows)
	for key in ["Życie", "Mana", "Kondycja"]:
		var row := HBoxContainer.new()
		rows.add_child(row)
		var title := Label.new()
		title.custom_minimum_size.x = 78
		title.add_theme_font_size_override("font_size",14)
		title.text = key
		row.add_child(title)
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(115, 10)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.show_percentage = false
		var fill := StyleBoxFlat.new()
		fill.bg_color = {"Życie":Color("#cf5153"),"Mana":Color("#519be0"),"Kondycja":Color("#6fb573")}[key]
		fill.set_corner_radius_all(2)
		bar.add_theme_stylebox_override("fill",fill)
		row.add_child(bar)
		bars[key] = bar
		var number := Label.new()
		number.add_theme_font_size_override("font_size",14)
		number.custom_minimum_size.x = 53
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(number)
		numbers[key] = number
	hide()

func refresh(p: Dictionary):
	show()
	set_value("Życie",p.hp,p.max_hp)
	set_value("Mana",p.mana,p.max_mana)
	set_value("Kondycja",floori(p.stamina),20)

func set_value(key: String, current: int, maximum: int):
	bars[key].max_value = maximum
	bars[key].value = current
	numbers[key].text = "%d / %d" % [current,maximum]
