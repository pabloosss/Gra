extends CanvasLayer
## HUD layer independent of the menu. A turn-in made in a dialogue waits
## until the menu closes. Never replay a reward just for loading a save.
const L := preload("res://language.gd")
const Style := preload("res://crypt_theme.gd")
const Stamp := preload("res://quest_stamp.gd")

var pending := {}
var ribbon := PanelContainer.new()
var seal := Stamp.new()
var kicker := Label.new()
var heading := Label.new()
var caption := Label.new()
var fade: Tween

func _ready():
	layer = 8
	var frame := Style.surface(Color("#100f14eb"),Color("#8b6741"),14)
	frame.set_border_width_all(0)
	frame.border_width_top = 1
	frame.border_width_bottom = 1
	ribbon.add_theme_stylebox_override("panel",frame)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",14)
	add_child(ribbon)
	ribbon.add_child(row)
	seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(seal)
	var lines := VBoxContainer.new()
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lines.add_theme_constant_override("separation",2)
	row.add_child(lines)
	for control: Control in [ribbon,row,lines,kicker,heading,caption]:
		control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for line: Label in [kicker,heading,caption]:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_theme_constant_override("outline_size",2)
		line.add_theme_color_override("font_color",Color("#f9eeda"))
		lines.add_child(line)
	kicker.add_theme_color_override("font_color",Color("#a3e4c4"))
	heading.add_theme_color_override("font_color",Color("#ffdb91"))
	heading.add_theme_font_override("font",Style.heading_font())
	ribbon.hide()
	ribbon.minimum_size_changed.connect(ribbon.reset_size)
	get_viewport().size_changed.connect(_fit)

func _fit():
	var viewport := get_viewport().get_visible_rect().size
	var wide := viewport.y >= 830
	var w := minf(viewport.x-32,760 if wide else 646)
	ribbon.custom_minimum_size.x = w
	ribbon.position = Vector2(roundf((viewport.x-w)*.5),clampf(roundf(viewport.y*.22),100,140))
	seal.custom_minimum_size = Vector2.ONE*(60 if wide else 44)
	kicker.add_theme_font_size_override("font_size",15 if wide else 13)
	heading.add_theme_font_size_override("font_size",25 if wide else 20)
	caption.add_theme_font_size_override("font_size",19 if wide else 14 if viewport.y < 500 else 15)
	ribbon.reset_size()

func clear():
	if fade: fade.kill()
	ribbon.hide()
	pending = {}

func queue_seal(entry: Dictionary):
	pending = entry

func present(in_world: bool):
	visible = in_world
	if not in_world or pending.is_empty(): return
	if fade: fade.kill()
	kicker.text = "QUEST COMPLETE" if L.english() else "UKOŃCZONO ZADANIE"
	if pending.tab == "E": kicker.text = "EPILOGUE COMPLETE" if L.english() else "UKOŃCZONO EPILOG"
	heading.text = pending.title
	caption.visible = not pending.reward.is_empty()
	caption.text = pending.reward
	pending = {}
	_fit()
	ribbon.show()
	ribbon.modulate.a = 0
	seal.imprint()
	fade = create_tween()
	fade.tween_property(ribbon,"modulate:a",1.0,.16)
	fade.tween_interval(3.0)
	fade.tween_property(ribbon,"modulate:a",0.0,.55)
	fade.tween_callback(ribbon.hide)
