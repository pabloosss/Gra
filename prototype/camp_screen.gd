extends Control

const L := preload("res://language.gd")
const Stage := preload("res://camp_stage.gd")
const Style := preload("res://crypt_theme.gd")
const People := preload("res://people.gd")
const Journey := preload("res://journey.gd")

const OATH_EFFECT := {
	"spring":"Mikstury leczą o 2 więcej.",
	"iron":"Broń biała i łuki zadają +1 obrażeń.",
	"ember":"Kula ognia i broń magiczna zadają +1 obrażeń."
}

var stage := Stage.new()
var top := HBoxContainer.new()
var tools := HBoxContainer.new()
var footer := PanelContainer.new()
var info := HBoxContainer.new()
var heading := Label.new()

func build(entries: Array, creator: bool):
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(stage)
	stage.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	stage.setup(entries,creator)
	add_child(top)
	top.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	top.offset_top = 9
	label(top,heading,Style.GOLD,26,true)
	heading.size_flags_horizontal = SIZE_EXPAND_FILL
	heading.clip_text = true
	top.add_child(tools)
	tools.add_theme_constant_override("separation",1)
	var skin := Style.surface(Color("#151215"),Color("#866542"),16)
	skin.set_corner_radius_all(0)
	skin.border_width_bottom = 0
	skin.border_width_left = 0
	skin.border_width_right = 0
	skin.shadow_color = Color("#110e1477")
	skin.shadow_size = 8
	add_child(footer)
	footer.add_theme_stylebox_override("panel",skin)
	footer.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	footer.grow_vertical = GROW_DIRECTION_BEGIN
	footer.add_child(info)
	info.add_theme_constant_override("separation",16)
	footer.resized.connect(fit_stage)
	resized.connect(fit)

func label(parent: Control, item: Label, tint: Color, pixels: int, serif := false):
	item.add_theme_color_override("font_color",tint)
	item.add_theme_font_size_override("font_size",pixels)
	if serif: item.add_theme_font_override("font",Style.heading_font())
	parent.add_child(item)

func fit_stage():
	stage.offset_bottom = -footer.size.y

func fit():
	var narrow := size.x < 760
	var margin := 12 if narrow else 21
	top.offset_left = margin
	top.offset_right = -margin
	heading.add_theme_font_size_override("font_size",20 if narrow else 26)
	for button: Button in tools.get_children():
		button.text = "" if narrow else L.t(button.get_meta("caption"))
		button.tooltip_text = L.t(button.get_meta("caption")) if narrow else ""
	footer.offset_top = -clampf(size.y*0.19,102,114)
	fit_stage()
