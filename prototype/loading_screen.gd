extends Control

const L := preload("res://language.gd")
const Style := preload("res://crypt_theme.gd")
const Meter := preload("res://loading_bar.gd")
const SCENES := [
	["bell", "Kaplica Popiołu", "Gdy Dzwonnik unosi broń, wyjdź poza ognisty krąg.", "#d68131", "#fff1a7"],
	["mill", "Spalony Młyn", "Za młynem skręć na zachód. Przy rozbitym wozie znajdziesz kolejne szczury.", "#f25c23", "#ffd170"],
	["bone", "Cmentarz przy rozstajach", "Gdy wartownik bierze zamach, zajdź go od tyłu. Nie zdąży się odwrócić.", "#cb2c2a", "#ffac58"],
	["mine", "Wyrobisko Głuchych Żył", "W kopalni otwórz mapę [M], żeby sprawdzić, gdzie zostali przeciwnicy.", "#159dbe", "#8cfff3"],
]
const INK := Color("#090a10")
const GOLD := Color("#ebc181")
static var deck: Array[int] = []
static var last := -1

var progress := Meter.new()
var title := Label.new()
var tip := Label.new()
var percent := Label.new()
var stage: Label
var art: Texture2D
var scene_index := -1
var preview := false
var failed := false
var time := 0.0
var retry: Button
var controls: HBoxContainer
var shadow := GradientTexture2D.new()
signal closed

# Draw once from a shuffled deck per operation, including all retries of a
# single network connection. Do not retain four large textures in the game.
static func next_scene() -> int:
	if deck.is_empty():
		for i in SCENES.size(): deck.append(i)
		deck.shuffle()
		if deck.back() == last: deck.reverse()
	last = deck.pop_back()
	return last

func _init():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	texture_filter = TEXTURE_FILTER_LINEAR
	shadow.width = 128
	shadow.height = 96
	shadow.fill = GradientTexture2D.FILL_RADIAL
	shadow.fill_from = Vector2.ZERO
	shadow.fill_to = Vector2(1,0)
	shadow.gradient = Gradient.new()
	shadow.gradient.colors = PackedColorArray([Color("#05060bea"),Color("#07091300")])
	for label in [title,tip,percent]:
		label.mouse_filter = MOUSE_FILTER_IGNORE
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_constant_override("shadow_offset_y",2)
		label.add_theme_color_override("font_shadow_color",Color("#040408"))
		label.add_theme_constant_override("shadow_outline_size",4)
		add_child(label)
	var serif := FontVariation.new()
	serif.base_font = Style.heading_font()
	serif.spacing_glyph = 1
	title.add_theme_font_override("font",serif)
	title.add_theme_color_override("font_color",Color("#ffe6b4"))
	title.add_theme_color_override("font_outline_color",Color("#25170ebf"))
	title.add_theme_constant_override("outline_size",2)
	tip.add_theme_color_override("font_color",Color("#e4ded4"))
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	percent.add_theme_color_override("font_color",GOLD)
	percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	percent.add_theme_font_size_override("font_size",15)
	progress.displayed_changed.connect(func(p): percent.text = "%d%%" % p)
	add_child(progress)
	resized.connect(arrange)

func begin(status: Label, waiting: bool, index := -1):
	stage = status
	if stage.get_parent(): stage.reparent(self,false)
	else: add_child(stage)
	stage.set_anchors_and_offsets_preset(PRESET_TOP_LEFT)
	stage.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stage.add_theme_font_size_override("font_size",13)
	stage.mouse_filter = MOUSE_FILTER_IGNORE
	stage.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	stage.modulate = Color("#d6c6ab")
	stage.show()
	percent.visible = not waiting
	stage.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if waiting else HORIZONTAL_ALIGNMENT_LEFT
	set_plate(next_scene() if index < 0 else index)

func set_plate(index: int):
	time = 0.0
	scene_index = posmod(index,SCENES.size())
	var plate: Array = SCENES[scene_index]
	art = load("res://art/loading/%s.webp" % plate[0])
	title.text = L.t(plate[1])
	tip.text = L.t(plate[2])
	progress.begin(Color(plate[3]),Color(plate[4]),not percent.visible)
	if preview: stage.text = L.t("Podgląd  ·  %d / %d") % [scene_index+1,SCENES.size()]
	arrange()

func gallery():
	preview = true
	begin(Label.new(),false,0)
	controls = HBoxContainer.new()
	add_child(controls)
	controls.add_theme_constant_override("separation",6)
	for caption: String in ["‹","›","Wróć"]:
		var button := Button.new()
		button.text = L.t(caption)
		button.custom_minimum_size = Vector2(40,34)
		controls.add_child(button)
		if caption == "Wróć": button.pressed.connect(closed.emit)
		else:
			var step := -1 if caption == "‹" else 1
			button.tooltip_text = L.t("Poprzednia ilustracja" if step < 0 else "Następna ilustracja")
			button.pressed.connect(func(): set_plate(scene_index + step))
	controls.get_child(1).grab_focus()
	controls.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	controls.grow_horizontal = GROW_DIRECTION_BEGIN
	controls.offset_right = -24
	controls.offset_left = -24-controls.get_combined_minimum_size().x
	controls.offset_top = 18
	controls.offset_bottom = 54

func show_error():
	failed = true
	progress.hide()
	percent.hide()
	stage.text = "Błąd wczytywania zasobów gry."
	stage.modulate = Color("#ffb5a2")
	stage.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	retry = Button.new()
	retry.theme = Style.new()
	retry.text = L.t("Spróbuj ponownie")
	retry.pressed.connect(func(): get_tree().reload_current_scene.call_deferred())
	add_child(retry)
	retry.grab_focus()
	arrange()

func arrange():
	if not stage or size.x <= 0: return
	var center := size.x*0.5
	var w := minf(size.x-56,clampf(size.x*0.69,570,810))
	var f := clampi(roundi(size.y*0.063),25,38)
	while f > 18 and title.get_theme_font("font").get_string_size(title.text,HORIZONTAL_ALIGNMENT_LEFT,-1,f).x > w-64:
		f -= 1
	title.add_theme_font_size_override("font_size",f)
	title.size = Vector2(size.x,ceilf(f*1.52))
	title.position = Vector2(0,roundf(size.y*0.707-title.size.y*0.5))
	tip.add_theme_font_size_override("font_size",13 if size.y < 500 else 14)
	tip.size = Vector2(minf(size.x-48,w+64),22)
	tip.position = Vector2(roundf(center-tip.size.x*0.5),maxf(title.position.y+title.size.y+1,roundf(size.y*0.787-tip.size.y*0.5)))
	progress.size = Vector2(w,36)
	progress.position = Vector2(center-w*0.5,roundf(size.y*0.874)-18)
	var edge := progress.position.x+Meter.INSET
	var row := progress.position.y+33
	stage.position = Vector2(edge,row)
	stage.size = Vector2(size.x-2*edge-(62 if percent.visible else 0),25)
	percent.position = Vector2(size.x-edge-60,row)
	percent.size = Vector2(60,25)
	if failed:
		stage.position.y = roundf(size.y*0.825)
		retry.size = Vector2(200,36)
		retry.position = Vector2(center-100,size.y-retry.size.y-10)
	queue_redraw()

func _process(delta: float):
	if preview:
		time += delta
		if time >= 6.0:
			time = fmod(time,6.0)
			progress.begin(progress.ember,progress.light,false)
		progress.value = 100.0*smoothstep(0.0,5.25,time)

func _draw():
	if not art or size.x <= 0 or size.y <= 0: return
	var image_size := art.get_size()
	var crop := size / maxf(size.x/image_size.x,size.y/image_size.y)
	# Keep the faces and the belfry high in the frame on wide monitors.
	draw_texture_rect_region(art,Rect2(Vector2.ZERO,size),Rect2((image_size-crop)*Vector2(0.57,0.19),crop))
	var floor_color := Color("#07080e")
	var dark := Color("#07080ed0")
	var y := size.y*0.72
	var start := size.y*0.49
	draw_polygon(PackedVector2Array([Vector2(0,start),Vector2(size.x,start),Vector2(size.x,y),Vector2(0,y)]),
		PackedColorArray([Color(floor_color,0),Color(floor_color,0),dark,dark]))
	draw_polygon(PackedVector2Array([Vector2(0,y),Vector2(size.x,y),size,Vector2(0,size.y)]),
		PackedColorArray([dark,dark,floor_color,floor_color]))
	draw_texture_rect(shadow,Rect2(0,0,410,151),false)
	draw_mark()
	var mid := Vector2(size.x*0.5,title.position.y + title.size.y*0.55)
	var span := title.get_theme_font("font").get_string_size(title.text,HORIZONTAL_ALIGNMENT_LEFT,-1,title.get_theme_font_size("font_size")).x*0.5
	var reach := minf(91,mid.x-span-20)
	for side in [-1,1]:
		var origin := mid + Vector2(side*(span+16),0)
		draw_set_transform(origin,0,Vector2(side,1))
		draw_polyline(PackedVector2Array([Vector2(-3,0),Vector2(1,-3),Vector2(5,0),Vector2(1,3),Vector2(-3,0)]),GOLD,0.9,true)
		draw_colored_polygon(PackedVector2Array([Vector2(5,0),Vector2(15,-1),Vector2(reach,0),Vector2(15,1)]),GOLD)
		draw_line(Vector2(15,2.4),Vector2(reach*0.56,2.4),Color(GOLD,0.62),0.7,true)
	draw_set_transform(Vector2.ZERO)

# A small cast bell inside a pointed chapel window.
func draw_mark():
	draw_set_transform(Vector2(42,36))
	var crest := PackedVector2Array([Vector2(-14,6),Vector2(-14,-7),Vector2(0,-20),Vector2(14,-7),Vector2(14,6),Vector2(0,19),Vector2(-14,6)])
	draw_colored_polygon(crest,Color("#100d0adb"))
	draw_polyline(crest,GOLD,1,true)
	draw_circle(Vector2(0,6),2,GOLD,true,-1,true)
	draw_circle(Vector2(0,-9),1.6,GOLD,true,-1,true)
	draw_colored_polygon(PackedVector2Array([Vector2(-8,4),Vector2(-5,0),Vector2(-4,-6),Vector2(0,-9),Vector2(4,-6),Vector2(5,0),Vector2(8,4)]),GOLD)
	draw_line(Vector2(-4,1),Vector2(-2,-5),Color("#744825"),1.2,true)
	for side in [-1,1]:
		draw_polyline(PackedVector2Array([Vector2(0,-23),Vector2(17*side,-8),Vector2(17*side,7),Vector2(0,22)]),Color("#b28a52"),0.7,true)
	var font := Style.heading_font()
	var line := Vector2(27,5)
	draw_string_outline(font,line,"POPIELNY TRAKT",HORIZONTAL_ALIGNMENT_LEFT,-1,16,3,Color("#0c0a08d8"))
	draw_string(font,line,"POPIELNY TRAKT",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("#f8dda5"))
	draw_set_transform(Vector2.ZERO)
